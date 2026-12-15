--!strict
--[[
	Client Hybrid Ocean Wave visual controller:
	- Renders a camera-snapped, local-space EditableMesh Gerstner wave tile driven by OceanWaveMath.
	- Smoothly transitions ONLY Amplitude, Steepness, UvScrollSpeed, and EmissiveStrength (~3.5s)
	  with wavelengths/frequencies locked permanently (zero phase snapping).
	- Shelters SunnyIsland and LanternHarbor coves cleanly below Y = 0 (-0.35 * shelterFactor,
	  0.04 wave floor -> max StormSurge crest <= -0.23 studs under cove Water slabs).
	- Uses AssetService:CreateMeshPartAsync(Content.fromObject(em)) and AssetService:CreateSurfaceAppearanceAsync
	  when owned PBR textures are configured (never assigning restricted texture properties directly at runtime).
	- 3-Tier Mobile LOD (High 40x40@60Hz / Medium 24x24@30Hz / Low static dual-scrolling Texture plane)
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
	updateStride: number,
}

type EditableTileState = {
	tier: QualityTier,
	gridCount: number,
	halfExtent: number,
	cellSize: number,
	updateStride: number,
	editableMesh: EditableMesh,
	meshPart: MeshPart,
	surfaceAppearance: SurfaceAppearance?,
	vertIds: { number },
	normIds: { number },
	uvIds: { number },
	baseLocalX: { number },
	baseLocalZ: { number },
	baseU: { number },
	baseV: { number },
}

-- Placeholder-safe owned asset slots (leave "" until verified owned assets are published)
local PBR_ASSETS = table.freeze({
	TemplateGridAssetId = "",
	ColorMap = "",
	NormalMap = "",
	RoughnessMap = "",
	EmissiveMask = "",
	FallbackWaveTextureId = "",
	RainRippleFlipbookId = "",
})

local TIER_SPECS: { [QualityTier]: TierSpec } = table.freeze({
	High = table.freeze({
		gridCount = 40,
		halfExtent = 280,
		updateStride = 1,
	}),
	Medium = table.freeze({
		gridCount = 24,
		halfExtent = 180,
		updateStride = 2,
	}),
	Low = table.freeze({
		gridCount = 0,
		halfExtent = 0,
		updateStride = 1,
	}),
})

local BASE_OCEAN_COLOR = Color3.fromRGB(28, 128, 184)
local OPEN_WATER_MESH_TRANSPARENCY = 0.24
local HORIZON_SKIRT_TRANSPARENCY = 0.20
local DEEP_ABYSS_TINT = Color3.fromRGB(24, 52, 108)
local TRANSITION_TAU_SECONDS = 1.2 -- ~3.5s to reach ~95% of target
local UV_TILE_STUDS = 48
local HORIZON_EXTENT_STUDS = 900
local HORIZON_SKIRT_Y = -0.35
local FALLBACK_PLANE_Y = -0.20
local FALLBACK_WATER_TRANSPARENCY = 0.20
local RAIN_RIPPLE_MAX_RADIUS = 45
local RAIN_RIPPLE_Y_OFFSET = 0.04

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
local frameCounter = 0

local visualFolder: Folder? = nil
local activeTile: EditableTileState? = nil
local horizonSkirtParts: { Part } = {}
local fallbackPlane: Part? = nil
local fallbackTexA: Texture? = nil
local fallbackTexB: Texture? = nil
local rainRipplePart: Part? = nil
local rainRippleEmitter: ParticleEmitter? = nil
local underwaterColorCorrection: ColorCorrectionEffect? = nil
local underwaterBlur: BlurEffect? = nil
local isUnderwater = false

-- Smoothly interpolated live wave parameters (shared read-only with BoatDriveController)
local liveAmplitude = OceanWaveMath.PROFILES.Clear.Amplitude
local liveSteepness = OceanWaveMath.PROFILES.Clear.Steepness
local liveUvScrollSpeed = OceanWaveMath.PROFILES.Clear.UvScrollSpeed
local liveEmissiveStrength = 0
local liveEmissiveTint = Color3.fromRGB(92, 238, 255)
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

local function trySetSurfaceEmissive(sa: SurfaceAppearance, strength: number, tint: Color3)
	pcall(function()
		(sa :: any).EmissiveStrength = strength
	end)
	pcall(function()
		(sa :: any).EmissiveTint = tint
	end)
end

local function createOceanSurfaceAppearance(parentMesh: MeshPart): SurfaceAppearance?
	local hasCustomPbr = PBR_ASSETS.ColorMap ~= ""
		or PBR_ASSETS.NormalMap ~= ""
		or PBR_ASSETS.RoughnessMap ~= ""
		or PBR_ASSETS.EmissiveMask ~= ""

	if hasCustomPbr then
		local opts: { [string]: any } = {
			AlphaMode = Enum.AlphaMode.Opaque,
		}
		if PBR_ASSETS.ColorMap ~= "" then
			opts.ColorMap = Content.fromUri(PBR_ASSETS.ColorMap)
		end
		if PBR_ASSETS.NormalMap ~= "" then
			opts.NormalMap = Content.fromUri(PBR_ASSETS.NormalMap)
		end
		if PBR_ASSETS.RoughnessMap ~= "" then
			opts.RoughnessMap = Content.fromUri(PBR_ASSETS.RoughnessMap)
		end
		if PBR_ASSETS.EmissiveMask ~= "" then
			opts.EmissiveMask = Content.fromUri(PBR_ASSETS.EmissiveMask)
		end

		local ok, created = pcall(function()
			return (AssetService :: any):CreateSurfaceAppearanceAsync(opts)
		end)
		if ok and typeof(created) == "Instance" and created:IsA("SurfaceAppearance") then
			created.Color = liveOceanColor
			trySetSurfaceEmissive(created, liveEmissiveStrength, liveEmissiveTint)
			created.Parent = parentMesh
			return created
		end
	end

	-- When no custom PBR maps are assigned yet, omit opaque SurfaceAppearance so MeshPart.Transparency
	-- lets players see the deepened seafloor shelves, island cliffs, and depth-haze layers below.
	return nil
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
	if fallbackPlane and fallbackPlane.Parent then
		fallbackPlane:Destroy()
	end
	fallbackPlane = nil
	fallbackTexA = nil
	fallbackTexB = nil
end

local function ensureFallbackPlane(folder: Folder)
	if fallbackPlane and fallbackPlane.Parent then
		return
	end
	local part = Instance.new("Part")
	part.Name = "OceanFallbackPlane"
	part.Size = Vector3.new(1200, 0.2, 1800)
	part.CFrame = CFrame.new(0, FALLBACK_PLANE_Y - 0.1, -600)
	part.Material = Enum.Material.SmoothPlastic
	part.Color = liveOceanColor
	part.Transparency = if PBR_ASSETS.FallbackWaveTextureId ~= "" then 0.85 else 1
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	configureVisualOnlyPart(part)

	if PBR_ASSETS.FallbackWaveTextureId ~= "" then
		local texA = Instance.new("Texture")
		texA.Name = "WaveScrollPrimary"
		texA.Face = Enum.NormalId.Top
		texA.Texture = PBR_ASSETS.FallbackWaveTextureId
		texA.StudsPerTileU = 48
		texA.StudsPerTileV = 48
		texA.Transparency = 0.72
		texA.Parent = part
		fallbackTexA = texA

		local texB = Instance.new("Texture")
		texB.Name = "WaveScrollCross"
		texB.Face = Enum.NormalId.Top
		texB.Texture = PBR_ASSETS.FallbackWaveTextureId
		texB.StudsPerTileU = 30
		texB.StudsPerTileV = 30
		texB.Transparency = 0.82
		texB.Parent = part
		fallbackTexB = texB
	end

	part.Parent = folder
	fallbackPlane = part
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
	if PBR_ASSETS.RainRippleFlipbookId ~= "" then
		emitter.Texture = PBR_ASSETS.RainRippleFlipbookId
		emitter.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		emitter.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	end
	emitter.Parent = part

	part.Parent = folder
	rainRipplePart = part
	rainRippleEmitter = emitter
end

local function buildEditableTile(tier: QualityTier): EditableTileState?
	local spec = TIER_SPECS[tier]
	if not spec or spec.gridCount < 2 then
		return nil
	end

	local em: EditableMesh? = nil
	if PBR_ASSETS.TemplateGridAssetId ~= "" then
		local okTemplate, loaded = pcall(function()
			return (AssetService :: any):CreateEditableMeshAsync(
				Content.fromUri(PBR_ASSETS.TemplateGridAssetId),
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
			local vCoord = lz / UV_TILE_STUDS
			for ix = 0, gridCount - 1 do
				idx += 1
				local lx = -halfExtent + ix * cellSize
				local uCoord = lx / UV_TILE_STUDS
				-- Tiny non-zero Y epsilon prevents degenerate 0-thickness MeshSize on creation
				local epsY = if (ix + iz) % 2 == 0 then 0.01 else -0.01

				vertIds[idx] = mesh:AddVertex(Vector3.new(lx, epsY, lz))
				normIds[idx] = mesh:AddNormal(Vector3.yAxis)
				uvIds[idx] = mesh:AddUV(Vector2.new(uCoord, vCoord))
				baseLocalX[idx] = lx
				baseLocalZ[idx] = lz
				baseU[idx] = uCoord
				baseV[idx] = vCoord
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
	configureVisualOnlyPart(meshPart)
	-- Match MeshSize 1:1 so local EditableMesh displacements render in exact studs
	if meshPart.MeshSize.Magnitude > 1e-3 then
		meshPart.Size = meshPart.MeshSize
	end

	local sa = createOceanSurfaceAppearance(meshPart)
	meshPart.Transparency = if sa then 0 else OPEN_WATER_MESH_TRANSPARENCY
	meshPart.Parent = ensureVisualFolder()

	return {
		tier = tier,
		gridCount = gridCount,
		halfExtent = halfExtent,
		cellSize = cellSize,
		updateStride = spec.updateStride,
		editableMesh = mesh,
		meshPart = meshPart,
		surfaceAppearance = sa,
		vertIds = vertIds,
		normIds = normIds,
		uvIds = uvIds,
		baseLocalX = baseLocalX,
		baseLocalZ = baseLocalZ,
		baseU = baseU,
		baseV = baseV,
	}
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

local function updateOceanVisuals(dt: number)
	frameCounter += 1
	updateLodMonitor(dt)

	local env = WorldEnvironmentController.GetOceanSnapshot()
	local targetProfile = OceanWaveMath.ResolveTargetProfile(env.weather, env.eventId, env.eventPhase)
	local blendAlpha = math.clamp(1 - math.exp(-dt / TRANSITION_TAU_SECONDS), 0, 1)

	liveAmplitude += (targetProfile.Amplitude - liveAmplitude) * blendAlpha
	liveSteepness += (targetProfile.Steepness - liveSteepness) * blendAlpha
	liveUvScrollSpeed += (targetProfile.UvScrollSpeed - liveUvScrollSpeed) * blendAlpha
	liveEmissiveStrength += (targetProfile.EmissiveStrength - liveEmissiveStrength) * blendAlpha
	if targetProfile.EmissiveTint then
		liveEmissiveTint = liveEmissiveTint:Lerp(targetProfile.EmissiveTint, blendAlpha)
	end

	local cam = workspace.CurrentCamera
	local camPos = if cam then cam.CFrame.Position else Vector3.new(0, 12, -50)
	local serverTime = workspace:GetServerTimeNow()
	local zoneDepth = ZoneMapConfig.GetDepthProfileAtPosition(camPos.X, camPos.Z)

	local targetColor = zoneDepth.SurfaceTint:Lerp(env.tideWaterTint, 0.30)
	if env.surgeBlend > 0.001 and env.activeEventSpec then
		targetColor = targetColor:Lerp(env.activeEventSpec.WaterTint, math.clamp(0.45 * env.surgeBlend, 0, 0.58))
	end
	liveOceanColor = liveOceanColor:Lerp(targetColor, blendAlpha)

	-- Advance UV scroll offsets along dominant swell direction (modulo 1 for precision)
	local scrollDelta = liveUvScrollSpeed * dt
	uvAccumU = (uvAccumU + OceanWaveMath.PRIMARY_WIND_DIR_X * scrollDelta) % 1
	uvAccumV = (uvAccumV + OceanWaveMath.PRIMARY_WIND_DIR_Z * scrollDelta) % 1

	-- 1. Active EditableMesh (High / Medium LOD) or Low/Fallback scrolling plane
	local tile = activeTile
	if tile and tile.meshPart.Parent then
		tile.meshPart.Color = liveOceanColor
		if tile.surfaceAppearance then
			tile.surfaceAppearance.Color = liveOceanColor
			trySetSurfaceEmissive(tile.surfaceAppearance, liveEmissiveStrength, liveEmissiveTint)
		end

		if frameCounter % tile.updateStride == 0 then
			-- Snap tile origin to integer cell grid around camera XZ to eliminate distant FP jitter
			local cell = tile.cellSize
			local originX = math.floor(camPos.X / cell + 0.5) * cell
			local originZ = math.floor(camPos.Z / cell + 0.5) * cell
			tile.meshPart.CFrame = CFrame.new(originX, 0, originZ)

			local em = tile.editableMesh
			local vertIds = tile.vertIds
			local normIds = tile.normIds
			local uvIds = tile.uvIds
			local baseLocalX = tile.baseLocalX
			local baseLocalZ = tile.baseLocalZ
			local baseU = tile.baseU
			local baseV = tile.baseV

			local originU = (originX / UV_TILE_STUDS + uvAccumU) % 1
			local originV = (originZ / UV_TILE_STUDS + uvAccumV) % 1

			for i = 1, #vertIds do
				local lx = baseLocalX[i]
				local lz = baseLocalZ[i]
				local wx = originX + lx
				local wz = originZ + lz

				local spatialScale = OceanWaveMath.GetSpatialScale(wx, wz)
				local depression = OceanWaveMath.GetCoveDepression(wx, wz)
				local disp, normal = OceanWaveMath.EvaluateSurface(
					wx,
					wz,
					serverTime,
					liveAmplitude,
					liveSteepness,
					spatialScale
				)

				em:SetPosition(vertIds[i], Vector3.new(lx + disp.X, disp.Y + depression, lz + disp.Z))
				em:SetNormal(normIds[i], normal)
				em:SetUV(uvIds[i], Vector2.new(baseU[i] + originU, baseV[i] + originV))
			end

			updateHorizonSkirt(originX, originZ, tile.halfExtent, liveOceanColor)
		end
	elseif fallbackPlane and fallbackPlane.Parent then
		fallbackPlane.Color = liveOceanColor
		if fallbackTexA then
			fallbackTexA.OffsetStudsU = (fallbackTexA.OffsetStudsU + OceanWaveMath.PRIMARY_WIND_DIR_X * liveUvScrollSpeed * UV_TILE_STUDS * dt) % 48
			fallbackTexA.OffsetStudsV = (fallbackTexA.OffsetStudsV + OceanWaveMath.PRIMARY_WIND_DIR_Z * liveUvScrollSpeed * UV_TILE_STUDS * dt) % 48
		end
		if fallbackTexB then
			fallbackTexB.OffsetStudsU = (fallbackTexB.OffsetStudsU - OceanWaveMath.PRIMARY_WIND_DIR_Z * liveUvScrollSpeed * 24 * dt) % 30
			fallbackTexB.OffsetStudsV = (fallbackTexB.OffsetStudsV + OceanWaveMath.PRIMARY_WIND_DIR_X * liveUvScrollSpeed * 24 * dt) % 30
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
			local camSpatial = OceanWaveMath.GetSpatialScale(camPos.X, camPos.Z)
			local camWaveY = OceanWaveMath.SampleHeight(camPos.X, camPos.Z, serverTime, liveAmplitude, camSpatial)
			local camDep = OceanWaveMath.GetCoveDepression(camPos.X, camPos.Z)
			local rippleY = math.max(0, camWaveY + camDep) + RAIN_RIPPLE_Y_OFFSET
			-- Exact upright CFrame.new(x, y, z) required for VelocityPerpendicular stability
			rainRipplePart.CFrame = CFrame.new(camPos.X, rippleY, camPos.Z)
			rainRippleEmitter.Rate = if env.weather == "Squall" or env.eventId == "StormSurge" then 42 else 22
		end
	end

	-- 3. Depth- & zone-aware underwater camera ColorCorrection + Blur
	local camSpatial = OceanWaveMath.GetSpatialScale(camPos.X, camPos.Z)
	local surfaceY = OceanWaveMath.SampleHeight(camPos.X, camPos.Z, serverTime, liveAmplitude, camSpatial)
		+ OceanWaveMath.GetCoveDepression(camPos.X, camPos.Z)
	local nowUnderwater = camPos.Y < (surfaceY - 0.12)
	if nowUnderwater ~= isUnderwater then
		isUnderwater = nowUnderwater
		if underwaterColorCorrection then
			underwaterColorCorrection.Enabled = isUnderwater
		end
		if underwaterBlur then
			underwaterBlur.Enabled = isUnderwater
		end
	end
	if nowUnderwater then
		local depthBelow = math.max(0, surfaceY - camPos.Y)
		local depthAlpha = math.clamp(depthBelow / 70, 0, 1)
		if underwaterColorCorrection then
			local targetUwTint = zoneDepth.UnderwaterTint:Lerp(DEEP_ABYSS_TINT, depthAlpha * 0.65)
			local targetUwBright = zoneDepth.UnderwaterBrightness - depthAlpha * 0.14
			underwaterColorCorrection.TintColor = underwaterColorCorrection.TintColor:Lerp(targetUwTint, blendAlpha)
			underwaterColorCorrection.Brightness += (targetUwBright - underwaterColorCorrection.Brightness) * blendAlpha
		end
		if underwaterBlur then
			local targetBlur = zoneDepth.UnderwaterBlurSize + depthAlpha * 6
			underwaterBlur.Size += (targetBlur - underwaterBlur.Size) * blendAlpha
		end
	end
end

function OceanWaveVisualController.GetLiveWaveParams(): LiveWaveParams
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
	if underwaterColorCorrection then
		underwaterColorCorrection.Enabled = false
	end
	if underwaterBlur then
		underwaterBlur.Enabled = false
	end
	isUnderwater = false
	initialized = false
end

return OceanWaveVisualController
