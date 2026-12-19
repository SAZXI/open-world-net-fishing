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
local underwaterVfxPart: Part? = nil
local underwaterMotesEmitter: ParticleEmitter? = nil
local underwaterShaftBeams: { Beam } = {}
local underwaterShaftTopAtts: { Attachment } = {}
local underwaterShaftBotAtts: { Attachment } = {}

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

local SHAFT_OFFSETS: { Vector3 } = {
	Vector3.new(-9, 0, -14),
	Vector3.new(11, 0, -18),
	Vector3.new(-2, 0, -26),
}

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

	table.clear(underwaterShaftBeams)
	table.clear(underwaterShaftTopAtts)
	table.clear(underwaterShaftBotAtts)

	for i, offset in ipairs(SHAFT_OFFSETS) do
		local topAtt = Instance.new("Attachment")
		topAtt.Name = string.format("ShaftTop_%d", i)
		topAtt.Position = offset + Vector3.new(-2.2, 14, -1.0)
		topAtt.Parent = part

		local botAtt = Instance.new("Attachment")
		botAtt.Name = string.format("ShaftBot_%d", i)
		botAtt.Position = offset + Vector3.new(2.6, -15, 1.4)
		botAtt.Parent = part

		local beam = Instance.new("Beam")
		beam.Name = string.format("SunShaft_%d", i)
		beam.Attachment0 = topAtt
		beam.Attachment1 = botAtt
		beam.FaceCamera = true
		beam.Enabled = false
		beam.LightEmission = 0.45
		beam.LightInfluence = 0.35
		beam.Width0 = 3.6 + i * 0.7
		beam.Width1 = 6.8 + i * 1.1
		beam.Color = ColorSequence.new(Color3.fromRGB(186, 238, 255))
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.22, 0.86),
			NumberSequenceKeypoint.new(0.72, 0.91),
			NumberSequenceKeypoint.new(1, 1),
		})
		beam.Parent = part

		table.insert(underwaterShaftTopAtts, topAtt)
		table.insert(underwaterShaftBotAtts, botAtt)
		table.insert(underwaterShaftBeams, beam)
	end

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
	updateRiftVisuals(camPos, serverTime, env.weather)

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

	-- 3. Depth- & zone-aware underwater camera ColorCorrection + restrained Blur + composable Atmosphere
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
		if not isUnderwater then
			WorldEnvironmentController.SetCameraUnderwaterState(false, 0, nil)
			if underwaterMotesEmitter then
				underwaterMotesEmitter.Enabled = false
			end
			for _, beam in ipairs(underwaterShaftBeams) do
				beam.Enabled = false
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

		-- Sparse plankton motes & shallow daytime sun shafts (culled on Low quality tier)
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

			local isClearDay = (env.weather == "Clear" or env.weather == "Breezy")
				and Lighting.ClockTime >= 7.0
				and Lighting.ClockTime <= 17.5
			local shaftVis = if allowVfx and isClearDay and depthBelow < 32
				then math.clamp(1 - (depthBelow - 4) / 26, 0, 1) * math.clamp(depthBelow / 2.2, 0, 1)
				else 0
			for i, beam in ipairs(underwaterShaftBeams) do
				if shaftVis > 0.04 then
					beam.Enabled = true
					local pulse = 0.88 + 0.12 * math.sin(serverTime * 1.1 + i * 1.7)
					local peakAlpha = math.clamp(1 - (0.14 * shaftVis * pulse), 0.80, 0.99)
					beam.Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1),
						NumberSequenceKeypoint.new(0.24, peakAlpha),
						NumberSequenceKeypoint.new(0.74, math.min(0.995, peakAlpha + 0.04)),
						NumberSequenceKeypoint.new(1, 1),
					})
				else
					beam.Enabled = false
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
	table.clear(underwaterShaftBeams)
	table.clear(underwaterShaftTopAtts)
	table.clear(underwaterShaftBotAtts)
	WorldEnvironmentController.SetCameraUnderwaterState(false, 0, nil)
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
