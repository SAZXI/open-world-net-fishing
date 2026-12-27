--!strict
--[[
	Client Hybrid Ocean Wave visual controller:
	- Renders a camera-snapped, local-space EditableMesh Gerstner wave tile driven by OceanWaveMath.
	- Smoothly transitions ONLY Amplitude, Steepness, UvScrollSpeed, and EmissiveStrength (~3.5s)
	  with wavelengths/frequencies locked permanently (zero phase snapping).
	- Shelters SunnyIsland and LanternHarbor coves cleanly below Y = 0 (-0.35 * shelterFactor,
	  0.04 wave floor -> max StormSurge crest <= -0.23 studs under cove Water slabs).
	- Uses a clear, transparent mesh with animated vertices and normals.
	- 3-Tier Mobile LOD (High / Medium / Low flat fallback)
	  combining TouchEnabled + rolling 2s frame-time monitor, restoring SunnyIsland.TerrainBlockout.Water
	  and outer Water slabs seamlessly on Low/Fallback.
	- Lightweight underwater camera ColorCorrection + Blur and distance-culled raindrop surface ripples.
	- Visual-only: strictly Anchored=true, CanCollide=false, CanQuery=false, CanTouch=false, CastShadow=false.
	- Zero Sound instances, zero extra HUD pills, zero server/remote changes.
]]

local AssetService = game:GetService("AssetService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local OceanWaveMath = require(Shared:WaitForChild("OceanWaveMath"))
local ZoneMapConfig = require(Shared:WaitForChild("ZoneMapConfig"))

local WorldEnvironmentController = require(script.Parent:WaitForChild("WorldEnvironmentController"))

export type QualityTier = "High" | "Medium" | "Low"

export type LiveWaveParams = {
	amplitude: number,
	steepness: number,
	uvScrollSpeed: number,
	emissiveStrength: number,
	tier: QualityTier,
}

type TierSpec = {
	gridCount: number,
	halfExtent: number,
	updateInterval: number,
}

type EditableTileState = {
	tier: QualityTier,
	gridCount: number,
	halfExtent: number,
	cellSize: number,
	updateInterval: number,
	updateElapsed: number,
	cacheOriginX: number?,
	cacheOriginZ: number?,
	editableMesh: EditableMesh,
	meshPart: MeshPart,
	vertIds: { number },
	normIds: { number },
	uvIds: { number },
	baseLocalX: { number },
	baseLocalZ: { number },
	baseU: { number },
	baseV: { number },
	spatialScales: { number },
	depressions: { number },
}

-- Optional mesh template and rain effect assets.
local OPTIONAL_ASSETS = table.freeze({
	TemplateGridAssetId = "",
	RainRippleFlipbookId = "",
})

local TIER_SPECS: { [QualityTier]: TierSpec } = table.freeze({
	High = table.freeze({
		gridCount = 40,
		halfExtent = 280,
		updateInterval = 0,
	}),
	Medium = table.freeze({
		gridCount = 24,
		halfExtent = 180,
		updateInterval = 1 / 30,
	}),
	Low = table.freeze({
		gridCount = 0,
		halfExtent = 0,
		updateInterval = 0,
	}),
})

local BASE_OCEAN_COLOR = Color3.fromRGB(28, 128, 184)
local OPEN_WATER_MESH_TRANSPARENCY = 0.24
local UNDERWATER_MESH_TRANSPARENCY = 0.22
local HORIZON_SKIRT_TRANSPARENCY = 0.20
local UNDERWATER_CEILING_TINT = Color3.fromRGB(142, 236, 248)
local DEEP_ABYSS_TINT = Color3.fromRGB(24, 52, 108)
local TRANSITION_TAU_SECONDS = 1.2 -- ~3.5s to reach ~95% of target
local UV_TILE_STUDS = 48
local HORIZON_EXTENT_STUDS = 900
local HORIZON_SKIRT_Y = -0.02
local FALLBACK_PLANE_Y = -0.06
local FALLBACK_WATER_TRANSPARENCY = 0.18
local RAIN_RIPPLE_MAX_RADIUS = 45
local RAIN_RIPPLE_Y_OFFSET = 0.04
-- Visual-only open-water wave sets. The effect is deliberately absent from the
-- shared wave parameters so boats and other gameplay consumers keep their baseline.
local WAVE_SET_PERIOD_SECONDS = 86
local WAVE_SET_RISE_SECONDS = 14
local WAVE_SET_HOLD_END_SECONDS = 36
local WAVE_SET_FADE_END_SECONDS = 50
local WAVE_SET_MAX_EXTRA_AMPLITUDE = 1.0

-- Rolling dt LOD hysteresis thresholds
local LOD_DOWNGRADE_DT = 1 / 36 -- ~27.8ms avg frame time
local LOD_DOWNGRADE_HOLD_SECONDS = 2.0
local LOD_UPGRADE_DT = 1 / 56 -- ~17.9ms avg frame time
local LOD_UPGRADE_HOLD_SECONDS = 6.0

local OceanWaveVisualController = {}

local initialized = false
local editableMeshSupported = true
local activeTier: QualityTier = "High"
local renderConn: RBXScriptConnection? = nil

local visualFolder: Folder? = nil
local activeTile: EditableTileState? = nil
local horizonSkirtParts: { Part } = {}
local fallbackPlane: Part? = nil
local fallbackTiles: {Part} = {}
local rainRipplePart: Part? = nil
local rainRippleEmitter: ParticleEmitter? = nil
local underwaterColorCorrection: ColorCorrectionEffect? = nil
local underwaterBlur: BlurEffect? = nil
local isUnderwater = false
local underwaterSurfaceBlend = 0
local underwaterVfxPart: Part? = nil
local underwaterMotesEmitter: ParticleEmitter? = nil

-- Smoothly interpolated live wave parameters (shared read-only with BoatDriveController)
local liveAmplitude = OceanWaveMath.PROFILES.Clear.Amplitude
local liveSteepness = OceanWaveMath.PROFILES.Clear.Steepness
local liveUvScrollSpeed = OceanWaveMath.PROFILES.Clear.UvScrollSpeed
local liveEmissiveStrength = 0
local liveOceanColor = BASE_OCEAN_COLOR
local uvAccumU = 0
local uvAccumV = 0

-- Rolling 2-second frame-time monitor
local dtEma = 1 / 60
local slowDuration = 0
local fastDuration = 0

local function configureVisualOnlyPart(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
end

local function smoothstep01(value: number): number
	local t = math.clamp(value, 0, 1)
	return t * t * (3 - 2 * t)
end

local function getOpenWaterWaveSetStrength(serverTime: number): number
	local phase = serverTime % WAVE_SET_PERIOD_SECONDS
	if phase < WAVE_SET_RISE_SECONDS then
		return smoothstep01(phase / WAVE_SET_RISE_SECONDS)
	elseif phase < WAVE_SET_HOLD_END_SECONDS then
		return 1
	elseif phase < WAVE_SET_FADE_END_SECONDS then
		return 1 - smoothstep01((phase - WAVE_SET_HOLD_END_SECONDS)
			/ (WAVE_SET_FADE_END_SECONDS - WAVE_SET_HOLD_END_SECONDS))
	end
	return 0
end

local function ensureVisualFolder(): Folder
	if visualFolder and visualFolder.Parent then
		return visualFolder
	end
	local existing = workspace:FindFirstChild("ClientOceanVisuals")
	if existing and existing:IsA("Folder") then
		visualFolder = existing
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "ClientOceanVisuals"
	folder.Parent = workspace
	visualFolder = folder
	return folder
end

local function findTerrainBackdropWater(): BasePart?
	local sunny = workspace:FindFirstChild("SunnyIsland")
	local blockout = sunny and sunny:FindFirstChild("TerrainBlockout")
	local water = blockout and blockout:FindFirstChild("Water")
	if water and water:IsA("BasePart") then
		return water
	end
	return nil
end

local function syncBackdropAndOuterWaterVisibility(useEditableWaveMesh: boolean)
	WorldEnvironmentController.SetOuterWaterVisualsSuppressed(useEditableWaveMesh)
	local backdropWater = findTerrainBackdropWater()
	if backdropWater then
		-- Keep legacy 1200x1800 TerrainBlockout.Water invisible in all tiers; the full 3600x4400
		-- OceanWaterTiles grid restores cleanly on Low/Fallback with zero edge seam.
		backdropWater.Transparency = 1
	end
end


local function destroyEditableTile()
	local tile = activeTile
	activeTile = nil
	if not tile then
		return
	end
	pcall(function()
		if tile.meshPart then
			tile.meshPart:Destroy()
		end
	end)
	pcall(function()
		if tile.editableMesh then
			tile.editableMesh:Destroy()
		end
	end)
end

local function destroyHorizonSkirt()
	for i = 1, #horizonSkirtParts do
		local p = horizonSkirtParts[i]
		if p and p.Parent then
			p:Destroy()
		end
	end
	table.clear(horizonSkirtParts)
end

local function ensureHorizonSkirt(folder: Folder)
	if #horizonSkirtParts == 4 then
		local allAlive = true
		for i = 1, 4 do
			if not horizonSkirtParts[i].Parent then
				allAlive = false
				break
			end
		end
		if allAlive then
			return
		end
	end
	destroyHorizonSkirt()

	for i = 1, 4 do
		local skirt = Instance.new("Part")
		skirt.Name = "OceanHorizonSkirt_" .. tostring(i)
		skirt.Material = Enum.Material.SmoothPlastic
		skirt.Color = liveOceanColor
		skirt.Transparency = HORIZON_SKIRT_TRANSPARENCY
		skirt.TopSurface = Enum.SurfaceType.Smooth
		skirt.BottomSurface = Enum.SurfaceType.Smooth
		configureVisualOnlyPart(skirt)
		skirt.Parent = folder
		horizonSkirtParts[i] = skirt
	end
end

local function updateHorizonSkirt(originX: number, originZ: number, tileHalfExtent: number, color: Color3)
	if #horizonSkirtParts ~= 4 then
		return
	end
	local inner = math.max(10, tileHalfExtent - 2)
	local outer = math.max(inner + 100, HORIZON_EXTENT_STUDS)
	local stripDepth = outer - inner
	local fullSpan = outer * 2
	local thickness = 0.2
	local y = HORIZON_SKIRT_Y - thickness * 0.5

	-- North (-Z), South (+Z), East (+X), West (-X) strips surrounding the EditableMesh tile
	local north = horizonSkirtParts[1]
	north.Size = Vector3.new(fullSpan, thickness, stripDepth)
	north.CFrame = CFrame.new(originX, y, originZ - inner - stripDepth * 0.5)
	north.Color = color

	local south = horizonSkirtParts[2]
	south.Size = Vector3.new(fullSpan, thickness, stripDepth)
	south.CFrame = CFrame.new(originX, y, originZ + inner + stripDepth * 0.5)
	south.Color = color

	local east = horizonSkirtParts[3]
	east.Size = Vector3.new(stripDepth, thickness, inner * 2)
	east.CFrame = CFrame.new(originX + inner + stripDepth * 0.5, y, originZ)
	east.Color = color

	local west = horizonSkirtParts[4]
	west.Size = Vector3.new(stripDepth, thickness, inner * 2)
	west.CFrame = CFrame.new(originX - inner - stripDepth * 0.5, y, originZ)
	west.Color = color

end

local function destroyFallbackPlane()
 for _, tile in fallbackTiles do
  if tile.Parent then tile:Destroy() end
 end
 table.clear(fallbackTiles)
 fallbackPlane=nil
end

local function ensureFallbackPlane(folder: Folder)
 if fallbackPlane and fallbackPlane.Parent then return end
 destroyFallbackPlane()
 local minX,maxX=ZoneMapConfig.WORLD_MIN_X,ZoneMapConfig.WORLD_MAX_X
 local minZ,maxZ=ZoneMapConfig.WORLD_MIN_Z,ZoneMapConfig.WORLD_MAX_Z
 local width,depth=(maxX-minX)/4,(maxZ-minZ)/4
 for x=0,3 do
  for z=0,3 do
   local tile=Instance.new("Part")
   tile.Name=string.format("OceanFallback_%d_%d",x,z)
   tile.Size=Vector3.new(width,0.2,depth)
   tile.CFrame=CFrame.new(minX+(x+0.5)*width,FALLBACK_PLANE_Y-0.1,minZ+(z+0.5)*depth)
   tile.Material=Enum.Material.SmoothPlastic
   tile.Color=liveOceanColor
   tile.Transparency=FALLBACK_WATER_TRANSPARENCY
   tile.TopSurface=Enum.SurfaceType.Smooth
   tile.BottomSurface=Enum.SurfaceType.Smooth
   configureVisualOnlyPart(tile)
   tile.Parent=folder
   table.insert(fallbackTiles,tile)
  end
 end
 fallbackPlane=fallbackTiles[1]
end

local function ensureUnderwaterEffects()
	if not underwaterColorCorrection or underwaterColorCorrection.Parent ~= Lighting then
		local existing = Lighting:FindFirstChild("OceanUnderwaterColorCorrection")
		if existing and existing:IsA("ColorCorrectionEffect") then
			underwaterColorCorrection = existing
		else
			local cc = Instance.new("ColorCorrectionEffect")
			cc.Name = "OceanUnderwaterColorCorrection"
			cc.TintColor = Color3.fromRGB(115, 204, 224)
			cc.Brightness = -0.06
			cc.Contrast = 0.08
			cc.Saturation = 0.12
			cc.Enabled = false
			cc.Parent = Lighting
			underwaterColorCorrection = cc
		end
	end

	if not underwaterBlur or underwaterBlur.Parent ~= Lighting then
		local existing = Lighting:FindFirstChild("OceanUnderwaterBlur")
		if existing and existing:IsA("BlurEffect") then
			underwaterBlur = existing
		else
			local blur = Instance.new("BlurEffect")
			blur.Name = "OceanUnderwaterBlur"
			blur.Size = 8
			blur.Enabled = false
			blur.Parent = Lighting
			underwaterBlur = blur
		end
	end
end

local function ensureRainRippleVfx(folder: Folder)
	if rainRipplePart and rainRipplePart.Parent then
		return
	end
	local part = Instance.new("Part")
	part.Name = "OceanRainRipples"
	part.Size = Vector3.new(RAIN_RIPPLE_MAX_RADIUS * 2, 0.1, RAIN_RIPPLE_MAX_RADIUS * 2)
	part.Transparency = 1
	configureVisualOnlyPart(part)

	-- Exact VelocityPerpendicular workaround: upright CFrame.new(x, y, z), non-zero Speed,
	-- tiny horizontal Acceleration + high Drag, and LockedToPart = false.
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "RainRippleEmitter"
	emitter.Enabled = false
	emitter.LockedToPart = false
	emitter.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Speed = NumberRange.new(0.01, 0.01)
	emitter.Acceleration = Vector3.new(0, 0.3, 0.001)
	emitter.Drag = 6
	emitter.SpreadAngle = Vector2.new(0, 0)
	emitter.Lifetime = NumberRange.new(0.45, 0.70)
	emitter.Rate = 28
	emitter.LightEmission = 0.15
	emitter.Color = ColorSequence.new(Color3.fromRGB(215, 238, 255))
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.18),
		NumberSequenceKeypoint.new(0.55, 0.65),
		NumberSequenceKeypoint.new(1, 0.95),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(0.65, 0.72),
		NumberSequenceKeypoint.new(1, 1),
	})
	if OPTIONAL_ASSETS.RainRippleFlipbookId ~= "" then
		emitter.Texture = OPTIONAL_ASSETS.RainRippleFlipbookId
		emitter.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		emitter.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	end
	emitter.Parent = part

	part.Parent = folder
	rainRipplePart = part
	rainRippleEmitter = emitter
end

local function ensureUnderwaterAmbientVfx(folder: Folder)
	if underwaterVfxPart and underwaterVfxPart.Parent then
		return
	end

	local part = Instance.new("Part")
	part.Name = "OceanUnderwaterAmbientVfx"
	part.Size = Vector3.new(38, 22, 38)
	part.Transparency = 1
	configureVisualOnlyPart(part)

	local motes = Instance.new("ParticleEmitter")
	motes.Name = "PlanktonMotes"
	motes.Enabled = false
	motes.LockedToPart = false
	motes.Rate = 10
	motes.Lifetime = NumberRange.new(3.0, 5.2)
	motes.Speed = NumberRange.new(0.25, 0.75)
	motes.SpreadAngle = Vector2.new(180, 180)
	motes.Acceleration = Vector3.new(0, 0.14, 0)
	motes.Drag = 1.6
	motes.LightEmission = 0.28
	motes.LightInfluence = 0.75
	motes.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(190, 240, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(130, 208, 238)),
	})
	motes.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.05),
		NumberSequenceKeypoint.new(0.5, 0.11),
		NumberSequenceKeypoint.new(1, 0.04),
	})
	motes.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.52),
		NumberSequenceKeypoint.new(0.75, 0.58),
		NumberSequenceKeypoint.new(1, 1),
	})
	motes.Parent = part

	part.Parent = folder
	underwaterVfxPart = part
	underwaterMotesEmitter = motes
end

local function buildEditableTile(tier: QualityTier): EditableTileState?
	local spec = TIER_SPECS[tier]
	if not spec or spec.gridCount < 2 then
		return nil
	end

	local em: EditableMesh? = nil
	if OPTIONAL_ASSETS.TemplateGridAssetId ~= "" then
		local okTemplate, loaded = pcall(function()
			return (AssetService :: any):CreateEditableMeshAsync(
				Content.fromUri(OPTIONAL_ASSETS.TemplateGridAssetId),
				{ FixedSize = true }
			)
		end)
		if okTemplate and loaded then
			em = loaded :: EditableMesh
		end
	end

	if not em then
		local okProc, created = pcall(function()
			return AssetService:CreateEditableMesh()
		end)
		if not okProc or not created then
			editableMeshSupported = false
			return nil
		end
		em = created :: EditableMesh
	end

	local mesh = em :: EditableMesh
	local gridCount = spec.gridCount
	local halfExtent = spec.halfExtent
	local cellSize = (halfExtent * 2) / (gridCount - 1)
	local totalVerts = gridCount * gridCount

	local vertIds = table.create(totalVerts)
	local normIds = table.create(totalVerts)
	local uvIds = table.create(totalVerts)
	local baseLocalX = table.create(totalVerts)
	local baseLocalZ = table.create(totalVerts)
	local baseU = table.create(totalVerts)
	local baseV = table.create(totalVerts)

	local buildOk, buildErr = pcall(function()
		local idx = 0
		for iz = 0, gridCount - 1 do
			local lz = -halfExtent + iz * cellSize
			local v = lz / UV_TILE_STUDS
			for ix = 0, gridCount - 1 do
				idx += 1
				local lx = -halfExtent + ix * cellSize
				local u = lx / UV_TILE_STUDS
				-- Tiny non-zero Y epsilon prevents degenerate 0-thickness MeshSize on creation
				local epsY = if (ix + iz) % 2 == 0 then 0.01 else -0.01

				vertIds[idx] = mesh:AddVertex(Vector3.new(lx, epsY, lz))
				normIds[idx] = mesh:AddNormal(Vector3.yAxis)
				uvIds[idx] = mesh:AddUV(Vector2.new(u, v))
				baseLocalX[idx] = lx
				baseLocalZ[idx] = lz
				baseU[idx] = u
				baseV[idx] = v
			end
		end

		for iz = 0, gridCount - 2 do
			local row0 = iz * gridCount
			local row1 = (iz + 1) * gridCount
			for ix = 1, gridCount - 1 do
				local i00 = row0 + ix
				local i10 = row0 + ix + 1
				local i01 = row1 + ix
				local i11 = row1 + ix + 1

				-- Right-handed CCW winding viewed from +Y: (v01 - v00) x (v11 - v00) = +Y
				local f1 = mesh:AddTriangle(vertIds[i00], vertIds[i01], vertIds[i11])
				mesh:SetFaceNormals(f1, { normIds[i00], normIds[i01], normIds[i11] })
				mesh:SetFaceUVs(f1, { uvIds[i00], uvIds[i01], uvIds[i11] })

				local f2 = mesh:AddTriangle(vertIds[i00], vertIds[i11], vertIds[i10])
				mesh:SetFaceNormals(f2, { normIds[i00], normIds[i11], normIds[i10] })
				mesh:SetFaceUVs(f2, { uvIds[i00], uvIds[i11], uvIds[i10] })
			end
		end
	end)

	if not buildOk then
		warn("[OceanWaveVisualController] EditableMesh grid build failed; using Low/Fallback: " .. tostring(buildErr))
		pcall(function()
			mesh:Destroy()
		end)
		editableMeshSupported = false
		return nil
	end

	local mpOk, meshPartResult = pcall(function()
		return AssetService:CreateMeshPartAsync(Content.fromObject(mesh))
	end)
	if not mpOk or not meshPartResult or not meshPartResult:IsA("MeshPart") then
		warn("[OceanWaveVisualController] CreateMeshPartAsync failed; using Low/Fallback: " .. tostring(meshPartResult))
		pcall(function()
			mesh:Destroy()
		end)
		editableMeshSupported = false
		return nil
	end

	local meshPart = meshPartResult :: MeshPart
	meshPart.Name = "OceanWaveMesh_" .. tier
	meshPart.Material = Enum.Material.SmoothPlastic
	meshPart.Color = liveOceanColor
	meshPart.DoubleSided = true
	configureVisualOnlyPart(meshPart)
	-- Match MeshSize 1:1 so local EditableMesh displacements render in exact studs
	if meshPart.MeshSize.Magnitude > 1e-3 then
		meshPart.Size = meshPart.MeshSize
	end

	meshPart.Transparency = OPEN_WATER_MESH_TRANSPARENCY
	meshPart.Parent = ensureVisualFolder()

	return {
		tier = tier,
		gridCount = gridCount,
		halfExtent = halfExtent,
		cellSize = cellSize,
		updateInterval = spec.updateInterval,
		updateElapsed = 0,
		cacheOriginX = nil,
		cacheOriginZ = nil,
		editableMesh = mesh,
		meshPart = meshPart,
		vertIds = vertIds,
		normIds = normIds,
		uvIds = uvIds,
		baseLocalX = baseLocalX,
		baseLocalZ = baseLocalZ,
		baseU = baseU,
		baseV = baseV,
		spatialScales = table.create(totalVerts),
		depressions = table.create(totalVerts),
	}
end

local function refreshSpatialCache(tile: EditableTileState, originX: number, originZ: number)
	if tile.cacheOriginX == originX and tile.cacheOriginZ == originZ then
		return
	end

	-- Spatial factors depend on world XZ. Each new tile starts with an empty cache.
	for i = 1, #tile.vertIds do
		local wx = originX + tile.baseLocalX[i]
		local wz = originZ + tile.baseLocalZ[i]
		tile.spatialScales[i] = OceanWaveMath.GetSpatialScale(wx, wz)
		tile.depressions[i] = OceanWaveMath.GetCoveDepression(wx, wz)
	end
	tile.cacheOriginX = originX
	tile.cacheOriginZ = originZ
end

local function applyQualityTier(desiredTier: QualityTier)
	local targetTier = desiredTier
	if not editableMeshSupported then
		targetTier = "Low"
	end

	local folder = ensureVisualFolder()

	if targetTier == "Low" then
		destroyEditableTile()
		destroyHorizonSkirt()
		ensureFallbackPlane(folder)
		syncBackdropAndOuterWaterVisibility(false)
		activeTier = "Low"
		return
	end

	if activeTile and activeTile.tier == targetTier and activeTile.meshPart.Parent then
		activeTier = targetTier
		return
	end

	destroyEditableTile()
	local built = buildEditableTile(targetTier)
	if not built then
		destroyHorizonSkirt()
		ensureFallbackPlane(folder)
		syncBackdropAndOuterWaterVisibility(false)
		activeTier = "Low"
		return
	end

	destroyFallbackPlane()
	ensureHorizonSkirt(folder)
	syncBackdropAndOuterWaterVisibility(true)
	activeTile = built
	activeTier = targetTier
end

local function updateLodMonitor(dt: number)
	local clampedDt = math.clamp(dt, 1 / 240, 0.25)
	-- ~2s exponential moving average
	local emaAlpha = 1 - math.exp(-clampedDt / 1.0)
	dtEma = dtEma + (clampedDt - dtEma) * emaAlpha

	if dtEma > LOD_DOWNGRADE_DT then
		slowDuration += clampedDt
		fastDuration = 0
		if slowDuration >= LOD_DOWNGRADE_HOLD_SECONDS then
			slowDuration = 0
			if activeTier == "High" then
				applyQualityTier("Medium")
			elseif activeTier == "Medium" then
				applyQualityTier("Low")
			end
		end
	elseif dtEma < LOD_UPGRADE_DT then
		fastDuration += clampedDt
		slowDuration = 0
		if fastDuration >= LOD_UPGRADE_HOLD_SECONDS then
			fastDuration = 0
			local maxAllowed: QualityTier = if UserInputService.TouchEnabled then "Medium" else "High"
			if activeTier == "Low" and editableMeshSupported then
				applyQualityTier("Medium")
			elseif activeTier == "Medium" and maxAllowed == "High" and editableMeshSupported then
				applyQualityTier("High")
			end
		end
	else
		slowDuration = math.max(0, slowDuration - clampedDt * 0.5)
		fastDuration = math.max(0, fastDuration - clampedDt * 0.5)
	end
end

local nextRiftFrame = 0
local graphicsSettings = UserSettings():GetService("UserGameSettings")
local riftReduced = false
local lastRift: Instance? = nil
local lastDetail = ""
local lastVeil = -1
local riftHaze: { [BasePart]: number } = {}
local shelfBlend = 0
local function updateRiftHaze(waters: Instance?, fade: number)
	-- The horizontal ocean tint sheets cut through deep dives.
	-- Fade them locally while the underwater color correction is in effect.
	if fade <= 0 then
		for layer, original in pairs(riftHaze) do
			if layer.Parent then layer.LocalTransparencyModifier = original end
		end
		table.clear(riftHaze)
		return
	end
	local layers = waters and waters:FindFirstChild("OceanDepthHazeLayers")
	if not layers then return end
	for _, layer in layers:GetChildren() do
		if layer:IsA("BasePart") and layer.Name:match("^DepthHaze_") then
			local original = riftHaze[layer] or layer.LocalTransparencyModifier
			riftHaze[layer] = original
			layer.LocalTransparencyModifier = original + (1 - original) * fade
		end
	end
end
local cachedOuterWaters: Instance? = nil
local cachedDriftshoreRift: Instance? = nil
local function getOuterWaters(): Instance?
	if cachedOuterWaters and cachedOuterWaters.Parent then
		return cachedOuterWaters
	end
	cachedOuterWaters = workspace:FindFirstChild("OuterWaters")
	return cachedOuterWaters
end
local function getDriftshoreRift(): Instance?
	if cachedDriftshoreRift and cachedDriftshoreRift.Parent then
		return cachedDriftshoreRift
	end
	local waters = getOuterWaters()
	cachedDriftshoreRift = if waters then waters:FindFirstChild("DriftshoreRift") else nil
	return cachedDriftshoreRift
end

local function updateRiftVisuals(pos: Vector3, now: number, weather: string)
	if now < nextRiftFrame then return end
	nextRiftFrame = now + 0.15
	local waters = getOuterWaters()
	local reefs = waters and waters:FindFirstChild("WildReefs")
	shelfBlend = 0
	if reefs and pos.Y < 0 then
		for _, site in reefs:GetAttributes() do
			if typeof(site) == "Vector3" then
				local distance = Vector2.new(pos.X - site.X, pos.Z - site.Z).Magnitude
				shelfBlend = math.max(shelfBlend, math.clamp((136 - distance) / 44, 0, 1))
			end
		end
		shelfBlend *= math.clamp(-pos.Y / 10, 0, 1)
	end
	local model = getDriftshoreRift()
	local radius = Vector2.new(pos.X + 947, pos.Z + 1051).Magnitude
	local fade = if model then math.clamp((110 - radius) / 25, 0, 1) * math.clamp(-pos.Y / 10, 0, 1) else 0
	local globalSubmergedFade = if pos.Y < -0.25 then math.clamp(-pos.Y / 7.5, 0, 1) else 0
	updateRiftHaze(waters, math.max(fade, shelfBlend, globalSubmergedFade))
	if not model then
		lastRift = nil
		return
	end
	local near = (pos - Vector3.new(-947, -28, -1051)).Magnitude < 155
	if not near and lastRift == model and lastDetail == "Off" then return end
	-- Mesh access can be unavailable even on fast devices. Use the frame
	-- average with hysteresis and respect manually selected low graphics.
	if dtEma > 1 / 28 then
		riftReduced = true
	elseif dtEma < 1 / 38 then
		riftReduced = false
	end
	local quality = graphicsSettings.SavedQualityLevel.Value
	local detailed = near and not riftReduced and (quality == 0 or quality >= 4)
		and model:GetAttribute("ReducedEffects") ~= true
	local sunny = detailed and weather == "Clear" and Lighting.ClockTime > 7 and Lighting.ClockTime < 17.5
	local detail = if sunny then "Sun" elseif detailed then "Full" elseif near then "Low" else "Off"
	local pearl = model:FindFirstChild("TidePearl")
	-- A faint glow is visible from the gate. The shell and dial come
	-- into view as the swimmer rounds the bend below the ridge.
	if pearl and pearl:IsA("BasePart") then
		local veil = math.clamp(((pos - pearl.Position).Magnitude - 46) / 32, 0, 1)
		if model ~= lastRift or veil ~= lastVeil then
			lastVeil = veil
			pearl.LocalTransparencyModifier = veil * 0.9
			local shrine = model:FindFirstChild("PearlSanctuary")
			if shrine then
				for _, part in shrine:GetChildren() do
					if part:IsA("BasePart") then part.LocalTransparencyModifier = veil end
				end
			end
		end
	end
	if model ~= lastRift or lastDetail ~= detail then
		lastRift, lastDetail = model, detail
		for _, item in model:GetDescendants() do
			if item:IsA("ParticleEmitter") then
				item.Enabled = detailed
			elseif item:IsA("Beam") then
				item.Enabled = sunny
			elseif item:IsA("PointLight") then
				item.Enabled = detailed or (near and item.Parent == pearl)
			end
		end
	end
	local beams = model:FindFirstChild("Sunbeams")
	if beams and sunny then
		for i, beam in beams:GetChildren() do
			if beam:IsA("Beam") and beam.Name == "Shimmer" then
				beam.Width0 = 0.28 + 0.18 * math.sin(now * 1.7 + i)
				beam.Width1 = 0.36 + 0.21 * math.cos(now * 1.2 + i)
			end
		end
	end
	local marker = model:FindFirstChild("SchoolMarker")
	local sign = marker and marker:FindFirstChild("SurfaceCall")
	if pearl and sign and sign:IsA("BillboardGui") then
		local state = pearl:GetAttribute("SchoolState")
		sign.Enabled = near and pos.Y > -8 and (state == "Active" or state == "Pending")
		local text = sign:FindFirstChild("Hint")
		if sign.Enabled and text and text:IsA("TextLabel") then
			text.Text = if state == "Active" then "Shimmering School  •  Cast here" else "School gathering  •  Stay nearby"
		end
	end
end

local function updateOceanVisuals(dt: number)
	updateLodMonitor(dt)

	local env = WorldEnvironmentController.GetOceanSnapshot()
	local targetProfile = OceanWaveMath.ResolveTargetProfile(env.weather, env.eventId, env.eventPhase)
	local blendAlpha = math.clamp(1 - math.exp(-dt / TRANSITION_TAU_SECONDS), 0, 1)

	liveAmplitude += (targetProfile.Amplitude - liveAmplitude) * blendAlpha
	liveSteepness += (targetProfile.Steepness - liveSteepness) * blendAlpha
	liveUvScrollSpeed += (targetProfile.UvScrollSpeed - liveUvScrollSpeed) * blendAlpha
	liveEmissiveStrength += (targetProfile.EmissiveStrength - liveEmissiveStrength) * blendAlpha
	-- Integrate the blended speed to preserve UV phase through weather changes.
	local scrollDelta = liveUvScrollSpeed * dt
	uvAccumU = (uvAccumU + OceanWaveMath.PRIMARY_WIND_DIR_X * scrollDelta) % 1
	uvAccumV = (uvAccumV + OceanWaveMath.PRIMARY_WIND_DIR_Z * scrollDelta) % 1

	local cam = workspace.CurrentCamera
	local camPos = if cam then cam.CFrame.Position else Vector3.new(0, 12, -50)
	local serverTime = workspace:GetServerTimeNow()
	local zoneDepth = ZoneMapConfig.GetDepthProfileAtPosition(camPos.X, camPos.Z)
	updateRiftVisuals(camPos, serverTime, env.weather)

	local targetColor = zoneDepth.SurfaceTint:Lerp(env.tideWaterTint, 0.30)
	if env.surgeBlend > 0.001 and env.activeEventSpec then
		targetColor = targetColor:Lerp(env.activeEventSpec.WaterTint, math.clamp(0.45 * env.surgeBlend, 0, 0.58))
	end
	-- Keep the zone colors while giving the clear water a slightly deeper tone.
	targetColor = targetColor:Lerp(Color3.new(0, 0, 0), 0.07)
	liveOceanColor = liveOceanColor:Lerp(targetColor, blendAlpha)

	local camSpatial = OceanWaveMath.GetSpatialScale(camPos.X, camPos.Z)
	local surfaceY = OceanWaveMath.SampleHeight(camPos.X, camPos.Z, serverTime, liveAmplitude, camSpatial)
		+ OceanWaveMath.GetCoveDepression(camPos.X, camPos.Z)
	local nowUnderwater = camPos.Y < (surfaceY - 0.12)
	local uwSurfaceAlpha = math.clamp(1 - math.exp(-dt * 10), 0, 1)
	underwaterSurfaceBlend += ((if nowUnderwater then 1 else 0) - underwaterSurfaceBlend) * uwSurfaceAlpha
	-- Scale extra visual swell by the existing spatial exposure field. This keeps
	-- Sunny Island and harbor water quiet, blends continuously across shelter edges,
	-- and lets deterministic stronger sets emerge only in exposed open water.
	local openWaterExposure = math.clamp(
		(camSpatial - OceanWaveMath.OPEN_INNER_FLOOR) / (1 - OceanWaveMath.OPEN_INNER_FLOOR),
		0,
		1
	)
	local waveSetStrength = getOpenWaterWaveSetStrength(serverTime)
	local visualAmplitude = liveAmplitude * (1 + WAVE_SET_MAX_EXTRA_AMPLITUDE
		* waveSetStrength * openWaterExposure * (1 - underwaterSurfaceBlend))

	local clockHour = Lighting.ClockTime
	local daylightFactor = if clockHour >= 7.0 and clockHour <= 17.5
		then 1.0
		elseif clockHour >= 5.5 and clockHour < 7.0 then 0.25 + 0.75 * ((clockHour - 5.5) / 1.5)
		elseif clockHour > 17.5 and clockHour <= 19.5 then 1.0 - 0.75 * ((clockHour - 17.5) / 2.0)
		else 0.25
	local renderedOceanColor = liveOceanColor:Lerp(
		UNDERWATER_CEILING_TINT,
		0.46 * underwaterSurfaceBlend * daylightFactor
	)
	local renderedMeshTransparency = OPEN_WATER_MESH_TRANSPARENCY
		+ (UNDERWATER_MESH_TRANSPARENCY - OPEN_WATER_MESH_TRANSPARENCY) * underwaterSurfaceBlend

	-- 1. Animated clear mesh (High / Medium) or flat Low fallback
	local tile = activeTile
	if tile and tile.meshPart.Parent then
		tile.meshPart.Color = renderedOceanColor
		tile.meshPart.Transparency = renderedMeshTransparency

		tile.updateElapsed += dt
		if tile.cacheOriginX == nil or tile.updateInterval == 0 or tile.updateElapsed >= tile.updateInterval then
			tile.updateElapsed = if tile.updateInterval > 0 then tile.updateElapsed % tile.updateInterval else 0
			-- Snap tile origin to integer cell grid around camera XZ to eliminate distant FP jitter
			local cell = tile.cellSize
			local originX = math.floor(camPos.X / cell + 0.5) * cell
			local originZ = math.floor(camPos.Z / cell + 0.5) * cell
			tile.meshPart.CFrame = CFrame.new(originX, 0, originZ)
			refreshSpatialCache(tile, originX, originZ)

			local em = tile.editableMesh
			local vertIds = tile.vertIds
			local normIds = tile.normIds
			local uvIds = tile.uvIds
			local baseLocalX = tile.baseLocalX
			local baseLocalZ = tile.baseLocalZ
			local baseU, baseV = tile.baseU, tile.baseV
			local spatialScales, depressions = tile.spatialScales, tile.depressions
			local originU = (originX / UV_TILE_STUDS + uvAccumU) % 1
			local originV = (originZ / UV_TILE_STUDS + uvAccumV) % 1

			for i = 1, #vertIds do
				local lx = baseLocalX[i]
				local lz = baseLocalZ[i]
				local wx = originX + lx
				local wz = originZ + lz

				local spatialScale = spatialScales[i]
				local depression = depressions[i]
				local disp, normal = OceanWaveMath.EvaluateSurface(
					wx,
					wz,
					serverTime,
					visualAmplitude,
					liveSteepness,
					spatialScale
				)

				em:SetPosition(vertIds[i], Vector3.new(lx + disp.X, disp.Y + depression, lz + disp.Z))
				em:SetNormal(normIds[i], normal)
				em:SetUV(uvIds[i], Vector2.new(baseU[i] + originU, baseV[i] + originV))
			end

			updateHorizonSkirt(originX, originZ, tile.halfExtent, renderedOceanColor)
		end
	elseif fallbackPlane and fallbackPlane.Parent then
  for _, tilePart in fallbackTiles do
   tilePart.Color=renderedOceanColor
  end
	end

	-- 2. Distance-culled raindrop surface ripples (1 draw call, High/Medium only)
	if rainRipplePart and rainRipplePart.Parent and rainRippleEmitter then
		local isRaining = env.weather == "LightRain"
			or env.weather == "Squall"
			or (env.eventPhase == "Active" and env.eventId == "StormSurge")
		local nearSurface = camPos.Y < 90
		local enableRipples = isRaining and nearSurface and activeTier ~= "Low"
		rainRippleEmitter.Enabled = enableRipples
		if enableRipples then
			local rippleY = math.max(0, surfaceY) + RAIN_RIPPLE_Y_OFFSET
			-- Exact upright CFrame.new(x, y, z) required for VelocityPerpendicular stability
			rainRipplePart.CFrame = CFrame.new(camPos.X, rippleY, camPos.Z)
			rainRippleEmitter.Rate = if env.weather == "Squall" or env.eventId == "StormSurge" then 42 else 22
		end
	end

	-- 3. Depth- & zone-aware underwater camera ColorCorrection + restrained Blur + composable Atmosphere
	if nowUnderwater ~= isUnderwater then
		isUnderwater = nowUnderwater
		if underwaterColorCorrection then
			underwaterColorCorrection.Enabled = isUnderwater
		end
		if underwaterBlur then
			underwaterBlur.Enabled = isUnderwater
		end
		if not isUnderwater then
			WorldEnvironmentController.SetCameraUnderwaterState(false, 0, nil)
			if underwaterMotesEmitter then
				underwaterMotesEmitter.Enabled = false
			end
		end
	end
	if nowUnderwater then
		local depthBelow = math.max(0, surfaceY - camPos.Y)
		local depthAlpha = math.clamp(depthBelow / 70, 0, 1)
		WorldEnvironmentController.SetCameraUnderwaterState(true, depthBelow, zoneDepth)

		-- The rift sits inside Driftshore. Fade at its edges and at the waterline.
		local rift = shelfBlend
		local distance = math.max(math.abs(camPos.X + 947) / 83, math.abs(camPos.Z + 1051) / 100)
		if distance < 1 then
			if getDriftshoreRift() then
				rift = math.clamp((1 - distance) * 4, 0, 1) * math.clamp(depthBelow / 7, 0, 1)
			end
		end
		if underwaterColorCorrection then
			local isLowSun = Lighting.ClockTime < 6.5 or Lighting.ClockTime > 17.5
			local targetUwTint = zoneDepth.UnderwaterTint:Lerp(DEEP_ABYSS_TINT, depthAlpha * 0.38)
			local targetUwBright = zoneDepth.UnderwaterBrightness - depthAlpha * 0.06 + (if isLowSun then 0.045 else 0)
			if rift > 0 then
				local descent = math.clamp((depthBelow - 15) / 47, 0, 1)
				local tint = Color3.fromRGB(155, 231, 244):Lerp(Color3.fromRGB(96, 151, 232), descent)
				targetUwTint = targetUwTint:Lerp(tint, rift)
				local exposure = if Lighting.ClockTime < 6 or Lighting.ClockTime > 17.5 then 0.065 else 0.015
				targetUwBright += (exposure - 0.055 * descent - targetUwBright) * rift
			end
			underwaterColorCorrection.TintColor = underwaterColorCorrection.TintColor:Lerp(targetUwTint, blendAlpha)
			underwaterColorCorrection.Brightness += (targetUwBright - underwaterColorCorrection.Brightness) * blendAlpha
		end
		if underwaterBlur then
			local targetBlur = zoneDepth.UnderwaterBlurSize + depthAlpha * 1.5
			targetBlur += (0.8 + depthAlpha * 1.0 - targetBlur) * rift
			underwaterBlur.Size += (targetBlur - underwaterBlur.Size) * blendAlpha
		end

		-- Sparse plankton motes underwater (culled on Low quality tier)
		if underwaterVfxPart and underwaterVfxPart.Parent then
			local camLook = if cam then cam.CFrame.LookVector else Vector3.new(0, 0, -1)
			local flatForward = Vector3.new(camLook.X, 0, camLook.Z)
			if flatForward.Magnitude > 1e-3 then
				flatForward = flatForward.Unit
			else
				flatForward = Vector3.new(0, 0, -1)
			end
			underwaterVfxPart.CFrame = CFrame.lookAt(camPos, camPos + flatForward)

			local allowVfx = activeTier ~= "Low" and not riftReduced
			if underwaterMotesEmitter then
				underwaterMotesEmitter.Enabled = allowVfx
				if allowVfx then
					underwaterMotesEmitter.Rate = if activeTier == "High" then 11 else 6
				end
			end
		end
	end
end

function OceanWaveVisualController.SampleVisibleHeight(x: number, z: number, t: number): number
	local tile = activeTile
	if not tile or not tile.meshPart.Parent then return 0 end
	local center = tile.meshPart.Position
	if math.abs(x - center.X) > tile.halfExtent or math.abs(z - center.Z) > tile.halfExtent then return 0 end
	return OceanWaveMath.SampleHeight(x, z, t, liveAmplitude, OceanWaveMath.GetSpatialScale(x, z))
		+ OceanWaveMath.GetCoveDepression(x, z)
end

function OceanWaveVisualController.GetLiveWaveParams(): LiveWaveParams
	-- The original water tiles are the active surface when the renderer is off.
	if not initialized then
		return {
			amplitude = 0,
			steepness = 0,
			uvScrollSpeed = 0,
			emissiveStrength = 0,
			tier = "Low",
		}
	end
	return {
		amplitude = liveAmplitude,
		steepness = liveSteepness,
		uvScrollSpeed = liveUvScrollSpeed,
		emissiveStrength = liveEmissiveStrength,
		tier = activeTier,
	}
end

function OceanWaveVisualController.Init()
	if initialized then
		return
	end
	initialized = true

	local folder = ensureVisualFolder()
	ensureUnderwaterEffects()
	ensureRainRippleVfx(folder)
	ensureUnderwaterAmbientVfx(folder)

	local initialTier: QualityTier = if UserInputService.TouchEnabled then "Medium" else "High"
	applyQualityTier(initialTier)

	renderConn = RunService.RenderStepped:Connect(updateOceanVisuals)
end

function OceanWaveVisualController.Destroy()
	if renderConn then
		renderConn:Disconnect()
		renderConn = nil
	end
	destroyEditableTile()
	destroyHorizonSkirt()
	destroyFallbackPlane()
	syncBackdropAndOuterWaterVisibility(false)
	if rainRipplePart and rainRipplePart.Parent then
		rainRipplePart:Destroy()
	end
	rainRipplePart = nil
	rainRippleEmitter = nil
	if underwaterVfxPart and underwaterVfxPart.Parent then
		underwaterVfxPart:Destroy()
	end
	underwaterVfxPart = nil
	underwaterMotesEmitter = nil
	WorldEnvironmentController.SetCameraUnderwaterState(false, 0, nil)
	if underwaterColorCorrection then
		underwaterColorCorrection.Enabled = false
	end
	if underwaterBlur then
		underwaterBlur.Enabled = false
	end
	isUnderwater = false
	underwaterSurfaceBlend = 0
	initialized = false
end

return OceanWaveVisualController
