--!strict
--[[
	Client World Environment visual controller:
	- Smoothly advances Lighting.ClockTime from server anchor (zero 60Hz remote spam).
	- Interpolates Brightness, Ambient, OutdoorAmbient, and Atmosphere by TimePhase + Weather.
	- Scales SunnyIsland & LanternHarbor PointLights (plus Fish Book harbor light milestone VFX).
	- Applies subtle Tide color/transparency tint to Water parts without changing Y = 0.
	- Renders camera-tracked LightRain / Breezy ParticleEmitters.
]]

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CastingConstants = require(Shared:WaitForChild("CastingConstants"))
local OceanWaveMath = require(Shared:WaitForChild("OceanWaveMath"))
local WorldEnvironmentConfig = require(Shared:WaitForChild("WorldEnvironmentConfig"))
local WorldEventConfig = require(Shared:WaitForChild("WorldEventConfig"))
local ZoneMapConfig = require(Shared:WaitForChild("ZoneMapConfig"))
local AmbientQuality = require(script.Parent:WaitForChild("AmbientQuality"))
local WeatherLooks = require(script.Parent:WaitForChild("WeatherLooks"))
local WeatherRain = require(script.Parent:WaitForChild("WeatherRain"))
local approvedLooks = WorldEnvironmentConfig.USE_APPROVED_WEATHER_LOOKS
local lookBlend = WeatherLooks.New()

-- Apply the authored phase difference to the approved daytime reference.
local function phaseColor(base: Color3, phase: Color3, day: Color3): Color3
	return Color3.new(
		math.clamp(base.R + phase.R - day.R, 0, 1),
		math.clamp(base.G + phase.G - day.G, 0, 1),
		math.clamp(base.B + phase.B - day.B, 0, 1)
	)
end

local EconomyStateStore = require(
	script.Parent.Parent:WaitForChild("Economy"):WaitForChild("EconomyStateStore")
)

type ListenerFn = (WorldEnvironmentConfig.WorldStatePayload) -> ()
type EventListenerFn = (WorldEventConfig.WorldEventStatePayload) -> ()

export type OceanEnvironmentSnapshot = {
	weather: WorldEnvironmentConfig.WeatherId,
	hasMist: boolean,
	regionId: string,
	tide: WorldEnvironmentConfig.TideId,
	tideWaterTint: Color3,
	eventId: WorldEventConfig.WorldEventId?,
	eventPhase: WorldEventConfig.WorldEventPhase,
	surgeBlend: number,
	activeEventSpec: WorldEventConfig.WorldEventSpec?,
}

type TrackedLight = {
	light: PointLight,
	baseBrightness: number,
	baseRange: number,
	baseColor: Color3,
	isBeacon: boolean,
	isSunnyMainDock: boolean,
	shimmerEmitter: ParticleEmitter?,
}

type TrackedWater = {
	part: BasePart,
	baseColor: Color3,
	baseTransparency: number,
}

local SUNNY_WARMTH_CENTER_X = 375
local SUNNY_WARMTH_CENTER_Z = -405
local SUNNY_WARMTH_RADIUS = 240
local SUNNY_WARM_COLOR = Color3.fromRGB(132, 98, 66)
local SUNNY_ATMO_WARM_COLOR = Color3.fromRGB(244, 196, 134)
local SUNNY_DOCK_GOLD = Color3.fromRGB(255, 214, 118)
local HORIZON_BASE_DIR = Vector3.new(-0.18, -0.015, -1).Unit

local WorldEnvironmentController = {}

local localPlayer = Players.LocalPlayer

local currentState: WorldEnvironmentConfig.WorldStatePayload = {
	serverTime = workspace:GetServerTimeNow(),
	clockTime = WorldEnvironmentConfig.DEFAULT_START_CLOCK_TIME,
	dayLengthSeconds = WorldEnvironmentConfig.DAY_LENGTH_SECONDS,
	timePhase = WorldEnvironmentConfig.GetTimePhase(WorldEnvironmentConfig.DEFAULT_START_CLOCK_TIME),
	tide = WorldEnvironmentConfig.GetTideFromPhase(WorldEnvironmentConfig.DEFAULT_START_TIDE_PHASE),
	tidePhase = WorldEnvironmentConfig.DEFAULT_START_TIDE_PHASE,
	weather = "Clear",
	hasMist = false,
	weatherEndsAt = workspace:GetServerTimeNow() + WorldEnvironmentConfig.WEATHER_MAX_SECONDS,
}

local currentEventState: WorldEventConfig.WorldEventStatePayload = {
	serverTime = workspace:GetServerTimeNow(),
	phase = "Idle",
	eventId = nil,
	displayName = nil,
	phaseStartedAt = 0,
	phaseEndsAt = 0,
	nextEventAt = 0,
}

local listeners: { [number]: ListenerFn } = {}
local nextListenerId = 0
local eventListeners: { [number]: EventListenerFn } = {}
local nextEventListenerId = 0

local trackedLights: { [PointLight]: TrackedLight } = {}
local trackedWaters: { [BasePart]: TrackedWater } = {}
local connections: { RBXScriptConnection } = {}

local atmosphere: Atmosphere? = nil
local cloudsInstance: Clouds? = nil
local bloomEffect: BloomEffect? = nil
local baseBloomIntensity = 0.25
local capturedBaseBloom = false
local colorCorrection: ColorCorrectionEffect? = nil
local baseCCContrast = 0
local baseCCSaturation = 0
local baseCCTint = Color3.new(1, 1, 1)
local capturedBaseCC = false
local vfxPart: Part? = nil
local sparklePart: Part? = nil
local rainEmitter: ParticleEmitter? = nil
local rainVisualProfile: string = ""
local stormRainEmitter: ParticleEmitter? = nil
local stormSurgeRainProfile = false
local breezeEmitter: ParticleEmitter? = nil
local sunshowerSparkleEmitter: ParticleEmitter? = nil
local windRibbonFolder: Folder? = nil
type WindRibbonEntry = {
	part: Part,
	trail: Trail,
	active: boolean,
	age: number,
	duration: number,
	nextSpawnAt: number,
	anchorPosition: Vector3,
	travelDir: Vector3,
	sideDir: Vector3,
	travelDist: number,
	isLoop: boolean,
	loopRadius: number,
	loopCenterT: number,
	verticalAmp: number,
	verticalPhase: number,
	useAccentTint: boolean,
	softSkyWisp: boolean,
}
local windRibbons: { WindRibbonEntry } = {}
local windRng = Random.new()
local skyRigPart: Part? = nil
local stormCloudBeams: { Beam } = {}
local boltBeams: { Beam } = {}
local boltGlowBeams: { Beam } = {}
local boltAtts: { Attachment } = {}
local boltBranchAtt: Attachment? = nil
local boltBranchAtt2: Attachment? = nil
local surgeBoltBeams: { Beam } = {}
local surgeBoltGlowBeams: { Beam } = {}
local surgeBoltAtts: { Attachment } = {}
local surgeBoltBranchAtts: { Attachment } = {}
local surgeBoltStartedAt = -10
local surgeBoltDuration = 0.38
local nextSurgeBoltAt = 0
local surgeBlend = 0
local mistBlend = 0
local SURGE_OPENING_SECONDS = 1.8
local eventStateReceived = false
local surgeOpeningStartedAt: number? = nil
local lastVisualEventSpec = WorldEventConfig.EVENTS.GlowtideSurge
local outerWaterVisualsSuppressed = false
local cameraUnderwater = false
local cameraUnderwaterDepth = 0
local cameraUnderwaterZoneDepth: ZoneMapConfig.ZoneDepthProfile? = nil
local underwaterBlend = 0
local baseAtmoDecay = Color3.fromRGB(106, 112, 125)
local baseAtmoOffset = 0.25
local baseAtmoGlare = 0.0
local capturedBaseAtmo = false
local lightningRng = Random.new()
local lightningFlashAlpha = 0
local nextLightningAt = 0
local initialized = false

local initialRegionAtmo = ZoneMapConfig.ZONES.SunnyIsland.Atmosphere
local activeRegionId = "SunnyIsland"
local regionBlend = {
	colorTint = initialRegionAtmo.ColorTint,
	colorBlend = initialRegionAtmo.ColorBlend,
	decayTint = initialRegionAtmo.DecayTint,
	decayBlend = initialRegionAtmo.DecayBlend,
	ambientTint = initialRegionAtmo.AmbientTint,
	ambientBlend = initialRegionAtmo.AmbientBlend,
	outdoorAmbientTint = initialRegionAtmo.OutdoorAmbientTint,
	outdoorBlend = initialRegionAtmo.OutdoorBlend,
	densityDelta = initialRegionAtmo.DensityDelta,
	hazeDelta = initialRegionAtmo.HazeDelta,
	glare = initialRegionAtmo.Glare,
	offset = initialRegionAtmo.Offset,
	brightnessMult = initialRegionAtmo.BrightnessMult,
	saturationDelta = initialRegionAtmo.SaturationDelta,
	contrastDelta = initialRegionAtmo.ContrastDelta,
	ccTint = initialRegionAtmo.CcTint,
	ccTintBlend = initialRegionAtmo.CcTintBlend,
	windRibbonColor = initialRegionAtmo.WindRibbonColor,
	sparkleColor = initialRegionAtmo.SparkleColor,
	mistTint = initialRegionAtmo.MistTint,
}

-- Harbor light milestone state (driven by FishBook claimedMilestones)
local unlockedSunnyLantern = false
local unlockedHarborBeacon = false
local unlockedHorizonBeam = false
local initializedMilestones = false
local sunnyFlareUntil = 0
local harborFlareUntil = 0
local horizonFlareUntil = 0

local lanternVfxFolder: Folder? = nil
local beaconCorePart: BasePart? = nil
local beaconFlareEmitter: ParticleEmitter? = nil
local sweepPivotPart: Part? = nil
local sweepBeam: Beam? = nil
local sweepSpotLight: SpotLight? = nil
local horizonPivotPart: Part? = nil
local horizonBeam: Beam? = nil

local function isFinite(n: any): boolean
	return typeof(n) == "number" and n == n and math.abs(n) ~= math.huge
end

local function notifyListeners()
	local snapshot = table.clone(currentState)
	for _, fn in pairs(listeners) do
		task.spawn(fn, snapshot)
	end
end

local function notifyEventListeners()
	local snapshot = table.clone(currentEventState)
	for _, fn in pairs(eventListeners) do
		task.spawn(fn, snapshot)
	end
end

local function applyClaimedMilestones(claimed: { [string]: boolean }?)
	local nextSunny = claimed ~= nil and claimed.SunnyIsland == true
	local nextHarbor = claimed ~= nil and claimed.LanternHarbor == true
	local nextHorizon = claimed ~= nil and claimed.AllStarter == true

	if initializedMilestones then
		local nowClock = os.clock()
		if nextSunny and not unlockedSunnyLantern then
			sunnyFlareUntil = nowClock + 3.0
		end
		if nextHarbor and not unlockedHarborBeacon then
			harborFlareUntil = nowClock + 3.0
		end
		if nextHorizon and not unlockedHorizonBeam then
			horizonFlareUntil = nowClock + 3.0
		end
	end

	unlockedSunnyLantern = nextSunny
	unlockedHarborBeacon = nextHarbor
	unlockedHorizonBeam = nextHorizon
	initializedMilestones = true
end

local function ensureSunnyDockShimmer(parentPart: Instance): ParticleEmitter?
	if not parentPart:IsA("BasePart") then
		return nil
	end
	local existing = parentPart:FindFirstChild("SunnyLanternShimmer")
	if existing and existing:IsA("ParticleEmitter") then
		return existing
	end

	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "SunnyLanternShimmer"
	emitter.Enabled = false
	emitter.Rate = 4
	emitter.Lifetime = NumberRange.new(1.2, 2.0)
	emitter.Speed = NumberRange.new(1.2, 2.8)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.SpreadAngle = Vector2.new(35, 35)
	emitter.Acceleration = Vector3.new(0, 0.8, 0)
	emitter.LightEmission = 0.8
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.22),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Color = ColorSequence.new(Color3.fromRGB(255, 224, 128))
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Parent = parentPart
	return emitter
end

local function ensureBeaconFlareEmitter(corePart: BasePart): ParticleEmitter
	if beaconFlareEmitter and beaconFlareEmitter.Parent == corePart then
		return beaconFlareEmitter
	end
	local existing = corePart:FindFirstChild("LighthouseBeaconFlare")
	if existing and existing:IsA("ParticleEmitter") then
		beaconFlareEmitter = existing
		return existing
	end

	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "LighthouseBeaconFlare"
	emitter.Enabled = false
	emitter.Rate = 12
	emitter.Lifetime = NumberRange.new(1.0, 1.8)
	emitter.Speed = NumberRange.new(4, 9)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.LightEmission = 1
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(0.6, 0.35),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Color = ColorSequence.new(Color3.fromRGB(255, 224, 130))
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Parent = corePart
	beaconFlareEmitter = emitter
	return emitter
end

local function ensureLanternVfxFolder(): Folder
	if lanternVfxFolder and lanternVfxFolder.Parent then
		return lanternVfxFolder
	end
	local existing = workspace:FindFirstChild("ClientLanternVFX")
	if existing and existing:IsA("Folder") then
		lanternVfxFolder = existing
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "ClientLanternVFX"
	folder.Parent = workspace
	lanternVfxFolder = folder
	return folder
end

local function createBeamPivotPart(name: string, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(1, 1, 1)
	part.Parent = parent
	return part
end

local function ensureLighthouseBeams(beaconPos: Vector3)
	local folder = ensureLanternVfxFolder()

	if not sweepPivotPart or not sweepPivotPart.Parent then
		local existingPivot = folder:FindFirstChild("HarborLighthouseSweepPivot")
		if existingPivot and existingPivot:IsA("Part") then
			sweepPivotPart = existingPivot
			sweepBeam = existingPivot:FindFirstChild("LighthouseSweepBeam") :: Beam?
			sweepSpotLight = existingPivot:FindFirstChild("LighthouseSweepSpotLight") :: SpotLight?
		else
			local pivot = createBeamPivotPart("HarborLighthouseSweepPivot", folder)
			pivot.CFrame = CFrame.new(beaconPos)

			local originAtt = Instance.new("Attachment")
			originAtt.Name = "OriginAttachment"
			originAtt.Position = Vector3.zero
			originAtt.Parent = pivot

			local tipAtt = Instance.new("Attachment")
			tipAtt.Name = "TipAttachment"
			tipAtt.Position = Vector3.new(0, -24, -280)
			tipAtt.Parent = pivot

			local beam = Instance.new("Beam")
			beam.Name = "LighthouseSweepBeam"
			beam.Attachment0 = originAtt
			beam.Attachment1 = tipAtt
			beam.FaceCamera = true
			beam.LightEmission = 1
			beam.LightInfluence = 0
			beam.Width0 = 7
			beam.Width1 = 44
			beam.Segments = 1
			beam.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 224, 135)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 200, 105)),
			})
			beam.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.45),
				NumberSequenceKeypoint.new(1, 1),
			})
			beam.Enabled = false
			beam.Parent = pivot

			local spot = Instance.new("SpotLight")
			spot.Name = "LighthouseSweepSpotLight"
			spot.Face = Enum.NormalId.Front
			spot.Angle = 44
			spot.Range = 60
			spot.Brightness = 2.6
			spot.Color = Color3.fromRGB(255, 218, 128)
			spot.Enabled = false
			spot.Parent = pivot

			sweepPivotPart = pivot
			sweepBeam = beam
			sweepSpotLight = spot
		end
	end

	if not horizonPivotPart or not horizonPivotPart.Parent then
		local existingHorizon = folder:FindFirstChild("HarborLighthouseHorizonPivot")
		if existingHorizon and existingHorizon:IsA("Part") then
			horizonPivotPart = existingHorizon
			horizonBeam = existingHorizon:FindFirstChild("HarborLighthouseHorizonBeam") :: Beam?
		else
			local pivot = createBeamPivotPart("HarborLighthouseHorizonPivot", folder)
			pivot.CFrame = CFrame.lookAt(beaconPos, beaconPos + HORIZON_BASE_DIR)

			local originAtt = Instance.new("Attachment")
			originAtt.Name = "OriginAttachment"
			originAtt.Position = Vector3.zero
			originAtt.Parent = pivot

			local tipAtt = Instance.new("Attachment")
			tipAtt.Name = "TipAttachment"
			tipAtt.Position = Vector3.new(0, -10, -900)
			tipAtt.Parent = pivot

			local beam = Instance.new("Beam")
			beam.Name = "HarborLighthouseHorizonBeam"
			beam.Attachment0 = originAtt
			beam.Attachment1 = tipAtt
			beam.FaceCamera = true
			beam.LightEmission = 1
			beam.LightInfluence = 0
			beam.Width0 = 9
			beam.Width1 = 105
			beam.Segments = 1
			beam.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 228, 145)),
				ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 218, 160)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 232, 255)),
			})
			beam.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.50),
				NumberSequenceKeypoint.new(1, 1),
			})
			beam.Enabled = false
			beam.Parent = pivot

			horizonPivotPart = pivot
			horizonBeam = beam
		end
	end
end

local function registerLight(inst: Instance)
	if not inst:IsA("PointLight") or trackedLights[inst] then
		return
	end

	local existingAttr = inst:GetAttribute("BaseBrightness")
	local baseBrightness = if isFinite(existingAttr) then existingAttr :: number else inst.Brightness
	if existingAttr == nil then
		inst:SetAttribute("BaseBrightness", baseBrightness)
	end

	local existingRangeAttr = inst:GetAttribute("BaseRange")
	local baseRange = if isFinite(existingRangeAttr) then existingRangeAttr :: number else inst.Range
	if existingRangeAttr == nil then
		inst:SetAttribute("BaseRange", baseRange)
	end

	local existingColorAttr = inst:GetAttribute("BaseLightColor")
	local baseColor = if typeof(existingColorAttr) == "Color3" then existingColorAttr else inst.Color
	if existingColorAttr == nil then
		inst:SetAttribute("BaseLightColor", baseColor)
	end

	local parent = inst.Parent
	local parentName = if parent then parent.Name else ""
	local isBeacon = parentName == "BeaconCore" or inst:FindFirstAncestor("HarborLighthouse") ~= nil
	local isSunnyMainDock = inst:FindFirstAncestor("MainDock") ~= nil and inst:FindFirstAncestor("SunnyIsland") ~= nil

	local shimmerEmitter: ParticleEmitter? = nil
	if isSunnyMainDock and parent then
		shimmerEmitter = ensureSunnyDockShimmer(parent)
	end

	if isBeacon and parent and parent:IsA("BasePart") and (parentName == "BeaconCore" or beaconCorePart == nil) then
		beaconCorePart = parent
		ensureBeaconFlareEmitter(parent)
		ensureLighthouseBeams(parent.Position)
	end

	trackedLights[inst] = {
		light = inst,
		baseBrightness = baseBrightness,
		baseRange = baseRange,
		baseColor = baseColor,
		isBeacon = isBeacon,
		isSunnyMainDock = isSunnyMainDock,
		shimmerEmitter = shimmerEmitter,
	}
end

local function scanWorldLightsInFolder(folderName: string)
	local folder = workspace:FindFirstChild(folderName)
	if not folder then
		return
	end
	for _, desc in ipairs(folder:GetDescendants()) do
		if desc:IsA("PointLight") then
			registerLight(desc)
		end
	end
	table.insert(
		connections,
		folder.DescendantAdded:Connect(function(desc: Instance)
			if desc:IsA("PointLight") then
				registerLight(desc)
			end
		end)
	)
end

local function registerWater(inst: Instance)
	if not inst:IsA("BasePart") or trackedWaters[inst] then
		return
	end

	local baseColorAttr = inst:GetAttribute("BaseWaterColor")
	local baseColor = if typeof(baseColorAttr) == "Color3" then baseColorAttr else inst.Color
	if baseColorAttr == nil then
		inst:SetAttribute("BaseWaterColor", baseColor)
	end

	local baseTransAttr = inst:GetAttribute("BaseWaterTransparency")
	local baseTransparency = if isFinite(baseTransAttr) then baseTransAttr :: number else inst.Transparency
	if baseTransAttr == nil then
		inst:SetAttribute("BaseWaterTransparency", baseTransparency)
	end

	trackedWaters[inst] = {
		part = inst,
		baseColor = baseColor,
		baseTransparency = baseTransparency,
	}

	if outerWaterVisualsSuppressed  then
		inst.Transparency = 1
	end
end

local function unregisterWater(inst: Instance)
	if inst:IsA("BasePart") then
		trackedWaters[inst] = nil
	end
end

local function ensureAtmosphere(): Atmosphere
	if atmosphere and atmosphere.Parent == Lighting then
		return atmosphere
	end
	local existing = Lighting:FindFirstChildOfClass("Atmosphere")
	if existing then
		atmosphere = existing
		return existing
	end
	local created = Instance.new("Atmosphere")
	created.Parent = Lighting
	atmosphere = created
	return created
end

local function ensureClouds(): Clouds?
	if cloudsInstance and cloudsInstance.Parent == workspace.Terrain then
		return cloudsInstance
	end
	local terrain = workspace.Terrain
	if not terrain then
		return nil
	end
	local existing = terrain:FindFirstChildOfClass("Clouds")
	if existing then
		cloudsInstance = existing
		return existing
	end
	local created = Instance.new("Clouds")
	created.Cover = 0.28
	created.Density = 0.42
	created.Color = Color3.fromRGB(246, 248, 255)
	created.Enabled = true
	created.Parent = terrain
	cloudsInstance = created
	return created
end

local function attachVfxToCamera()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	if vfxPart and vfxPart.Parent ~= cam then
		vfxPart.Parent = cam
	end
	if sparklePart and sparklePart.Parent ~= cam then
		sparklePart.Parent = cam
	end
	if windRibbonFolder and windRibbonFolder.Parent ~= cam then
		windRibbonFolder.Parent = cam
	end
	if skyRigPart and skyRigPart.Parent ~= cam then
		skyRigPart.Parent = cam
	end
end

local function isReducedMotion(): boolean
	return GuiService.ReducedMotionEnabled or localPlayer:GetAttribute("NauticalReducedMotion") == true
end

local function getQualityRateScale(): number
	local level = AmbientQuality.GetLevel()
	if level == "Low" then
		return 0.35
	elseif level == "Medium" then
		return 0.65
	end
	return 1.0
end

type SurgeVisualProfile = {
	ambientLerp: number,
	outdoorLerp: number,
	atmoLerp: number,
	densityAdd: number,
	hazeAdd: number,
	waterLerpMax: number,
	bloomAdd: number,
	ccContrastAdd: number,
	ccSaturationAdd: number,
	ccTint: Color3,
	dayLift: number,
	nightLift: number,
	primaryRate: number,
	accentRate: number,
}

local SURGE_VISUAL_PROFILES: { [WorldEventConfig.WorldEventId]: SurgeVisualProfile } = table.freeze({
	GlowtideSurge = table.freeze({
		ambientLerp = 0,
		outdoorLerp = 0,
		atmoLerp = 0,
		densityAdd = 0,
		hazeAdd = 0,
		waterLerpMax = 0.16,
		bloomAdd = 0,
		ccContrastAdd = 0,
		ccSaturationAdd = 0,
		ccTint = Color3.new(1, 1, 1),
		dayLift = 0,
		nightLift = 0,
	}),
	NightDrift = table.freeze({
		ambientLerp = 0,
		outdoorLerp = 0,
		atmoLerp = 0,
		densityAdd = 0,
		hazeAdd = 0,
		waterLerpMax = 0.14,
		bloomAdd = 0,
		ccContrastAdd = 0,
		ccSaturationAdd = 0,
		ccTint = Color3.new(1, 1, 1),
		dayLift = 0,
		nightLift = 0,
	}),
	DeepFrenzy = table.freeze({
		ambientLerp = 0,
		outdoorLerp = 0,
		atmoLerp = 0,
		densityAdd = 0,
		hazeAdd = 0,
		waterLerpMax = 0.16,
		bloomAdd = 0,
		ccContrastAdd = 0,
		ccSaturationAdd = 0,
		ccTint = Color3.new(1, 1, 1),
		dayLift = 0,
		nightLift = 0,
	}),
	StormSurge = table.freeze({
		ambientLerp = 0.34,
		outdoorLerp = 0.38,
		atmoLerp = 0.54,
		densityAdd = 0.018,
		hazeAdd = 0.25,
		waterLerpMax = 0.34,
		bloomAdd = 0.04,
		ccContrastAdd = 0.04,
		ccSaturationAdd = -0.18,
		ccTint = Color3.fromRGB(232, 239, 251),
		dayLift = -0.06,
		nightLift = 0.12,
	}),
})

-- Real cloud volume and horizon haze carry the event colors. Storm Surge
-- keeps its existing rain/cloud treatment and is not part of this pass.
local MARINE_SKIES: { [string]: {
	cloud: Color3, haze: Color3, cover: number, density: number, amount: number, horizon: number,
} } = table.freeze({
	GlowtideSurge = { cloud = Color3.fromRGB(255, 225, 190), haze = Color3.fromRGB(157, 217, 209), cover = 0.50, density = 0.52, amount = 0.48, horizon = 0.27 },
	NightDrift = { cloud = Color3.fromRGB(156, 169, 211), haze = Color3.fromRGB(141, 158, 209), cover = 0.29, density = 0.40, amount = 0.47, horizon = 0.26 },
	DeepFrenzy = { cloud = Color3.fromRGB(132, 161, 170), haze = Color3.fromRGB(116, 181, 171), cover = 0.76, density = 0.67, amount = 0.57, horizon = 0.29 },
})

local TEX_SOFT_ORB = "rbxasset://textures/particles/smoke_main.dds"
local TEX_SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

local function randomizeHorizonBolt()
	if #boltAtts < 5 then
		return
	end
	local cam = workspace.CurrentCamera
	local flatLook = if cam then Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z) else Vector3.new(0, 0, -1)
	if flatLook.Magnitude < 1e-3 then
		flatLook = Vector3.new(0, 0, -1)
	else
		flatLook = flatLook.Unit
	end
	local baseYaw = math.atan2(flatLook.Z, flatLook.X) + lightningRng:NextNumber(-math.rad(50), math.rad(50))
	local dist = lightningRng:NextNumber(255, 360)
	local dirX, dirZ = math.cos(baseYaw), math.sin(baseYaw)
	local rightX, rightZ = -dirZ, dirX

	local heights = { 185, 140, 96, 50, 6 }
	local lateral = 0
	local depthJitter = 0
	for i = 1, 5 do
		if i > 1 then
			lateral += lightningRng:NextNumber(-18, 18)
			depthJitter += lightningRng:NextNumber(-10, 10)
		end
		local px = dirX * (dist + depthJitter) + rightX * lateral
		local pz = dirZ * (dist + depthJitter) + rightZ * lateral
		boltAtts[i].Position = Vector3.new(px, heights[i], pz)
	end
	local sideA = if lightningRng:NextNumber() < 0.5 then -1 else 1
	if boltBranchAtt then
		local mid = boltAtts[2].Position
		boltBranchAtt.Position = mid
			+ Vector3.new(rightX * sideA * lightningRng:NextNumber(24, 44), -lightningRng:NextNumber(32, 46), rightZ * sideA * lightningRng:NextNumber(24, 44))
	end
	if boltBranchAtt2 then
		local mid2 = boltAtts[3].Position
		local sideB = -sideA
		boltBranchAtt2.Position = mid2
			+ Vector3.new(rightX * sideB * lightningRng:NextNumber(20, 38), -lightningRng:NextNumber(26, 40), rightZ * sideB * lightningRng:NextNumber(20, 38))
	end
end

local function randomizeStormSurgeBolt()
	if #surgeBoltAtts < 6 then
		return
	end
	local cam = workspace.CurrentCamera
	local flatLook = if cam then Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z) else Vector3.new(0, 0, -1)
	if flatLook.Magnitude < 1e-3 then
		flatLook = Vector3.new(0, 0, -1)
	else
		flatLook = flatLook.Unit
	end
	local baseYaw = math.atan2(flatLook.Z, flatLook.X) + lightningRng:NextNumber(-math.rad(46), math.rad(46))
	local dist = lightningRng:NextNumber(310, 440)
	local dirX, dirZ = math.cos(baseYaw), math.sin(baseYaw)
	local rightX, rightZ = -dirZ, dirX

	local heights = { 188, 150, 112, 74, 36, 0 }
	local lateral = 0
	local depthJitter = 0
	for i = 1, 6 do
		if i > 1 then
			lateral += lightningRng:NextNumber(-20, 20)
			depthJitter += lightningRng:NextNumber(-10, 10)
		end
		local px = dirX * (dist + depthJitter) + rightX * lateral
		local pz = dirZ * (dist + depthJitter) + rightZ * lateral
		surgeBoltAtts[i].Position = Vector3.new(px, heights[i], pz)
	end

	if #surgeBoltBranchAtts >= 2 then
		local midA = surgeBoltAtts[3].Position
		local sideA = if lightningRng:NextNumber() < 0.5 then -1 else 1
		surgeBoltBranchAtts[1].Position = midA
			+ Vector3.new(rightX * sideA * lightningRng:NextNumber(26, 48), -lightningRng:NextNumber(34, 48), rightZ * sideA * lightningRng:NextNumber(26, 48))

		local midB = surgeBoltAtts[4].Position
		local sideB = -sideA
		surgeBoltBranchAtts[2].Position = midB
			+ Vector3.new(rightX * sideB * lightningRng:NextNumber(18, 36), -lightningRng:NextNumber(28, 40), rightZ * sideB * lightningRng:NextNumber(18, 36))
	end
end

local function ensureSkyRig()
	if skyRigPart and skyRigPart.Parent then
		return
	end

	local part = Instance.new("Part")
	part.Name = "WorldEventSkyRig"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(1, 1, 1)

	table.clear(stormCloudBeams)
	table.clear(boltBeams)
	table.clear(boltGlowBeams)
	table.clear(boltAtts)
	table.clear(surgeBoltBeams)
	table.clear(surgeBoltGlowBeams)
	table.clear(surgeBoltAtts)
	table.clear(surgeBoltBranchAtts)

	-- A low dark cloud bank gives the rain a source while leaving the dock clear.
	for i = 1, 2 do
		local startPoint = Instance.new("Attachment")
		local endPoint = Instance.new("Attachment")
		startPoint.Position = Vector3.new(-220, 66 + i * 17, -290 - i * 45)
		endPoint.Position = Vector3.new(245, 77 + i * 15, -290 - i * 45)
		startPoint.Parent, endPoint.Parent = part, part
		local cloud = Instance.new("Beam")
		cloud.Name = "StormCloudBank_" .. tostring(i)
		cloud.Attachment0, cloud.Attachment1 = startPoint, endPoint
		cloud.FaceCamera = true
		cloud.Segments = 10
		cloud.Width0, cloud.Width1 = 48, 32
		cloud.Texture = TEX_SOFT_ORB
		cloud.TextureMode = Enum.TextureMode.Wrap
		cloud.TextureLength = 110
		cloud.TextureSpeed = 0
		cloud.LightEmission, cloud.LightInfluence = 0, 0
		cloud.Color = ColorSequence.new(Color3.fromRGB(53, 68, 87), Color3.fromRGB(85, 99, 120))
		cloud.Enabled = false
		cloud.Parent = part
		table.insert(stormCloudBeams, cloud)
	end

	-- C. Jagged branching upper-sky lightning for ordinary squalls.
	for i = 1, 5 do
		local att = Instance.new("Attachment")
		att.Name = "BoltNode_" .. tostring(i)
		att.Parent = part
		table.insert(boltAtts, att)
	end
	local branchAtt = Instance.new("Attachment")
	branchAtt.Name = "BoltBranch"
	branchAtt.Parent = part
	boltBranchAtt = branchAtt

	local branchAtt2 = Instance.new("Attachment")
	branchAtt2.Name = "BoltBranch2"
	branchAtt2.Parent = part
	boltBranchAtt2 = branchAtt2

	local boltColor = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(246, 252, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(162, 220, 255)),
	})
	local boltGlowColor = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(145, 214, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(88, 174, 240)),
	})
	local function addHorizonBoltSegment(a0: Attachment, a1: Attachment, w0: number, w1: number, name: string)
		local seg = Instance.new("Beam")
		seg.Name = name
		seg.Attachment0 = a0
		seg.Attachment1 = a1
		seg.FaceCamera = true
		seg.LightEmission = 1
		seg.LightInfluence = 0
		seg.Segments = 1
		seg.Width0 = w0
		seg.Width1 = w1
		seg.Color = boltColor
		seg.Enabled = false
		seg.Parent = part
		table.insert(boltBeams, seg)

		local glow = Instance.new("Beam")
		glow.Name = name .. "_Glow"
		glow.Attachment0 = a0
		glow.Attachment1 = a1
		glow.FaceCamera = true
		glow.LightEmission = 1
		glow.LightInfluence = 0
		glow.Segments = 1
		glow.Width0 = w0 * 2.8
		glow.Width1 = w1 * 2.8
		glow.Color = boltGlowColor
		glow.Enabled = false
		glow.Parent = part
		table.insert(boltGlowBeams, glow)
	end
	for i = 1, 4 do
		addHorizonBoltSegment(boltAtts[i], boltAtts[i + 1], 4.6 - i * 0.6, 4.0 - i * 0.6, "BoltSeg_" .. tostring(i))
	end
	addHorizonBoltSegment(boltAtts[2], branchAtt, 2.3, 0.5, "BoltBranchSeg1")
	addHorizonBoltSegment(boltAtts[3], branchAtt2, 1.9, 0.4, "BoltBranchSeg2")

	-- D. Dedicated distant background lightning for StormSurge (purely additive).
	for i = 1, 6 do
		local att = Instance.new("Attachment")
		att.Name = "SurgeBoltNode_" .. tostring(i)
		att.Parent = part
		table.insert(surgeBoltAtts, att)
	end
	for i = 1, 2 do
		local bAtt = Instance.new("Attachment")
		bAtt.Name = "SurgeBoltBranch_" .. tostring(i)
		bAtt.Parent = part
		table.insert(surgeBoltBranchAtts, bAtt)
	end

	local surgeCoreColor = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(246, 252, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(185, 228, 255)),
	})
	local surgeGlowColor = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(145, 212, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(96, 174, 248)),
	})
	local function addSurgeBoltSegment(a0: Attachment, a1: Attachment, w0: number, w1: number, name: string)
		local core = Instance.new("Beam")
		core.Name = name .. "_Core"
		core.Attachment0 = a0
		core.Attachment1 = a1
		core.FaceCamera = true
		core.LightEmission = 1
		core.LightInfluence = 0
		core.Segments = 1
		core.Width0 = w0
		core.Width1 = w1
		core.Color = surgeCoreColor
		core.Enabled = false
		core.Parent = part
		table.insert(surgeBoltBeams, core)

		local glow = Instance.new("Beam")
		glow.Name = name .. "_Glow"
		glow.Attachment0 = a0
		glow.Attachment1 = a1
		glow.FaceCamera = true
		glow.LightEmission = 1
		glow.LightInfluence = 0
		glow.Segments = 1
		glow.Width0 = w0 * 3.0
		glow.Width1 = w1 * 3.0
		glow.Color = surgeGlowColor
		glow.Enabled = false
		glow.Parent = part
		table.insert(surgeBoltGlowBeams, glow)
	end
	for i = 1, 5 do
		local w0 = 4.2 - (i - 1) * 0.55
		local w1 = math.max(0.9, w0 - 0.55)
		addSurgeBoltSegment(surgeBoltAtts[i], surgeBoltAtts[i + 1], w0, w1, "SurgeBoltSeg_" .. tostring(i))
	end
	addSurgeBoltSegment(surgeBoltAtts[3], surgeBoltBranchAtts[1], 2.2, 0.5, "SurgeBoltFork_1")
	addSurgeBoltSegment(surgeBoltAtts[4], surgeBoltBranchAtts[2], 1.7, 0.4, "SurgeBoltFork_2")

	randomizeHorizonBolt()
	randomizeStormSurgeBolt()
	skyRigPart = part
	attachVfxToCamera()
end

local function ensureWeatherVfx()
	if vfxPart and vfxPart.Parent then
		return
	end

	local part = Instance.new("Part")
	part.Name = "WorldWeatherVFX"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(72, 1, 72)

	local rain = Instance.new("ParticleEmitter")
	rain.Name = "RainEmitter"
	rain.Enabled = false
	rain.Orientation = Enum.ParticleOrientation.VelocityParallel
	rain.Rate = 75
	rain.Lifetime = NumberRange.new(0.70, 1.00)
	rain.Speed = NumberRange.new(36, 44)
	rain.EmissionDirection = Enum.NormalId.Bottom
	rain.SpreadAngle = Vector2.new(3, 3)
	rain.Acceleration = Vector3.new(2, -6, 1)
	rain.Size = NumberSequence.new(0.10)
	rain.Squash = NumberSequence.new(-2.8)
	rain.LightEmission = 0.25
	rain.LightInfluence = 0.25
	rain.Color = ColorSequence.new(Color3.fromRGB(232, 246, 255))
	rain.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(1, 0.88),
	})
	rain.Parent = part

	local stormRain = Instance.new("ParticleEmitter")
	stormRain.Name = "StormRainEmitter"
	stormRain.Enabled = false
	stormRain.Orientation = Enum.ParticleOrientation.VelocityParallel
	stormRain.Rate = 280
	stormRain.Lifetime = NumberRange.new(0.55, 0.85)
	stormRain.Speed = NumberRange.new(54, 68)
	stormRain.EmissionDirection = Enum.NormalId.Bottom
	stormRain.SpreadAngle = Vector2.new(8, 8)
	stormRain.Acceleration = Vector3.new(26, -12, 14)
	stormRain.Size = NumberSequence.new(0.11)
	stormRain.Squash = NumberSequence.new(-3.2)
	stormRain.LightEmission = 0.12
	stormRain.LightInfluence = 0.25
	stormRain.Color = ColorSequence.new(Color3.fromRGB(184, 214, 242))
	stormRain.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.28),
		NumberSequenceKeypoint.new(1, 0.82),
	})
	stormRain.Parent = part

	local breezeAttach = Instance.new("Attachment")
	breezeAttach.Name = "BreezeAttachment"
	breezeAttach.Position = Vector3.new(0, -18, 0)
	breezeAttach.Parent = part

	local breeze = Instance.new("ParticleEmitter")
	breeze.Name = "BreezeEmitter"
	breeze.Enabled = false
	breeze.Rate = 14
	breeze.Lifetime = NumberRange.new(2.0, 3.0)
	breeze.Speed = NumberRange.new(7, 12)
	breeze.EmissionDirection = Enum.NormalId.Right
	breeze.SpreadAngle = Vector2.new(20, 12)
	breeze.Acceleration = Vector3.new(2, -1.2, 1)
	breeze.Size = NumberSequence.new(0.2)
	breeze.Color = ColorSequence.new(Color3.fromRGB(220, 245, 232))
	breeze.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.92),
		NumberSequenceKeypoint.new(0.5, 0.58),
		NumberSequenceKeypoint.new(1, 1),
	})
	breeze.Parent = breezeAttach

	local spPart = Instance.new("Part")
	spPart.Name = "WorldSunshowerSparkles"
	spPart.Anchored = true
	spPart.CanCollide = false
	spPart.CanQuery = false
	spPart.CanTouch = false
	spPart.CastShadow = false
	spPart.Transparency = 1
	spPart.Size = Vector3.new(54, 10, 54)

	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Name = "SunshowerSparklesEmitter"
	sparkles.Enabled = false
	sparkles.Texture = TEX_SPARKLE
	sparkles.Orientation = Enum.ParticleOrientation.FacingCamera
	sparkles.Rate = 24
	sparkles.Lifetime = NumberRange.new(1.4, 2.4)
	sparkles.Speed = NumberRange.new(1.2, 2.8)
	sparkles.EmissionDirection = Enum.NormalId.Top
	sparkles.SpreadAngle = Vector2.new(45, 45)
	sparkles.Acceleration = Vector3.new(0, 1.1, 0)
	sparkles.Drag = 0.6
	sparkles.LightEmission = 1.0
	sparkles.LightInfluence = 0
	sparkles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.08),
		NumberSequenceKeypoint.new(0.45, 0.34),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparkles.Color = ColorSequence.new(Color3.fromRGB(255, 232, 146))
	sparkles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.85),
		NumberSequenceKeypoint.new(0.35, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	sparkles.Parent = spPart

	vfxPart = part
	sparklePart = spPart
	rainEmitter = rain
	rainVisualProfile = ""
	stormRainEmitter = stormRain
	stormSurgeRainProfile = false
	breezeEmitter = breeze
	sunshowerSparkleEmitter = sparkles
	attachVfxToCamera()
end

local function ensureWindRibbons()
	if windRibbonFolder and windRibbonFolder.Parent then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "WorldWindRibbons"
	table.clear(windRibbons)

	local widthCurve = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.12),
		NumberSequenceKeypoint.new(0.32, 1.0),
		NumberSequenceKeypoint.new(0.75, 0.62),
		NumberSequenceKeypoint.new(1, 0),
	})
	local transCurve = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.14, 0.34),
		NumberSequenceKeypoint.new(0.74, 0.58),
		NumberSequenceKeypoint.new(1, 1),
	})

	for i = 1, 4 do
		local p = Instance.new("Part")
		p.Name = "WindRibbon_" .. tostring(i)
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Transparency = 1
		p.Size = Vector3.new(0.2, 0.2, 0.2)
		p.Parent = folder

		local topAtt = Instance.new("Attachment")
		topAtt.Name = "RibbonTop"
		topAtt.Position = Vector3.new(0, 0.26, 0)
		topAtt.Parent = p

		local botAtt = Instance.new("Attachment")
		botAtt.Name = "RibbonBottom"
		botAtt.Position = Vector3.new(0, -0.26, 0)
		botAtt.Parent = p

		local trail = Instance.new("Trail")
		trail.Name = "WindTrail"
		trail.Attachment0 = topAtt
		trail.Attachment1 = botAtt
		trail.FaceCamera = true
		trail.LightEmission = 1
		trail.LightInfluence = 0
		trail.Lifetime = 1.35
		trail.MinLength = 0.25
		trail.WidthScale = widthCurve
		trail.Transparency = transCurve
		trail.Color = ColorSequence.new(Color3.fromRGB(244, 248, 255))
		trail.Enabled = false
		trail.Parent = p

		table.insert(windRibbons, {
			part = p,
			trail = trail,
			active = false,
			age = 0,
			duration = 2.4,
			nextSpawnAt = os.clock() + i * 0.75,
			anchorPosition = Vector3.zero,
			travelDir = Vector3.new(OceanWaveMath.PRIMARY_WIND_DIR_X, 0, OceanWaveMath.PRIMARY_WIND_DIR_Z),
			sideDir = Vector3.new(-OceanWaveMath.PRIMARY_WIND_DIR_Z, 0, OceanWaveMath.PRIMARY_WIND_DIR_X),
			travelDist = 42,
			isLoop = false,
			loopRadius = 3.5,
			loopCenterT = 0.5,
			verticalAmp = 1.8,
			verticalPhase = 0,
			useAccentTint = i % 2 == 0,
			softSkyWisp = false,
		})
	end

	windRibbonFolder = folder
	attachVfxToCamera()
end

local function updateWindRibbons(
	dt: number,
	nowClock: number,
	camPos: Vector3,
	camLook: Vector3,
	weather: WorldEnvironmentConfig.WeatherId,
	livePhase: WorldEnvironmentConfig.TimePhaseId,
	visualStorm: number,
	suppressed: boolean
)
	ensureWindRibbons()
	local quality = AmbientQuality.GetLevel()
	local allowedCount = 0
	local isBreezy = weather == "Breezy"
	local isStorm = weather == "Squall"
	local isSubtleSky = not isBreezy and not isStorm and (weather == "Clear" or weather == "LightRain" or livePhase == "Night")

	if not suppressed and quality ~= "Low" then
		if isBreezy then
			allowedCount = if quality == "High" then 4 else 2
		elseif isStorm then
			allowedCount = if quality == "High" then 3 else 1
		elseif isSubtleSky then
			allowedCount = 1
		end
	end

	local windVec = workspace.GlobalWind
	local flatWind = Vector3.new(windVec.X, 0, windVec.Z)
	local baseDir = if flatWind.Magnitude > 0.5
		then flatWind.Unit
		else Vector3.new(OceanWaveMath.PRIMARY_WIND_DIR_X, 0, OceanWaveMath.PRIMARY_WIND_DIR_Z)
	local flatLook = Vector3.new(camLook.X, 0, camLook.Z)
	if flatLook.Magnitude < 0.05 then
		flatLook = Vector3.new(0, 0, -1)
	else
		flatLook = flatLook.Unit
	end
	local camRight = Vector3.new(-flatLook.Z, 0, flatLook.X)

	for i, entry in ipairs(windRibbons) do
		if i > allowedCount then
			if entry.active or entry.trail.Enabled then
				entry.active = false
				entry.trail.Enabled = false
				entry.trail:Clear()
			end
			continue
		end

		if not entry.active then
			if nowClock < entry.nextSpawnAt then
				continue
			end
			local softWisp = isSubtleSky
			entry.softSkyWisp = softWisp
			local yawJitter = windRng:NextNumber(-0.32, 0.32)
			local cs, sn = math.cos(yawJitter), math.sin(yawJitter)
			local dir = Vector3.new(baseDir.X * cs - baseDir.Z * sn, 0, baseDir.X * sn + baseDir.Z * cs).Unit
			entry.travelDir = dir
			entry.sideDir = Vector3.new(-dir.Z, 0, dir.X)

			local ahead = if softWisp then windRng:NextNumber(52, 92) else windRng:NextNumber(22, 54)
			local lateral = if softWisp then windRng:NextNumber(-55, 55) else windRng:NextNumber(-36, 36)
			local height = if softWisp then windRng:NextNumber(22, 42) else windRng:NextNumber(5, 22)
			local travelDist = if isStorm
				then windRng:NextNumber(52, 74)
				elseif softWisp then windRng:NextNumber(46, 68)
				else windRng:NextNumber(34, 54)
			local startOffset = flatLook * ahead + camRight * lateral - dir * (travelDist * 0.5)
			-- Seed in front of the camera, then keep the ribbon fixed in world space.
			entry.anchorPosition = camPos + Vector3.new(startOffset.X, height, startOffset.Z)
			entry.travelDist = travelDist
			entry.duration = if isStorm
				then windRng:NextNumber(1.05, 1.55)
				elseif softWisp then windRng:NextNumber(3.4, 4.8)
				else windRng:NextNumber(2.0, 3.1)
			entry.isLoop = isBreezy and windRng:NextNumber() < 0.48
			entry.loopRadius = windRng:NextNumber(2.6, 4.4)
			entry.loopCenterT = windRng:NextNumber(0.38, 0.62)
			entry.verticalAmp = if isStorm then 0.8 else windRng:NextNumber(1.2, 2.8)
			entry.verticalPhase = windRng:NextNumber(0, math.pi * 2)
			entry.age = 0
			entry.active = true

			-- Harmonize ribbon color with current region and time of day (white + accent mix)
			local whiteTint = Color3.fromRGB(246, 250, 255)
			local ribbonColor = if livePhase == "Night"
				then whiteTint:Lerp(regionBlend.windRibbonColor, 0.25)
				elseif entry.useAccentTint then regionBlend.windRibbonColor:Lerp(whiteTint, 0.22)
				else whiteTint:Lerp(regionBlend.windRibbonColor, 0.28)
			entry.trail.Color = ColorSequence.new(ribbonColor)
			entry.trail.Lifetime = if isStorm then 0.72 elseif softWisp then 1.95 else 1.35
			local peakTrans = if softWisp then 0.64 elseif isStorm then (0.46 - visualStorm * 0.10) else 0.34
			entry.trail.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.14, peakTrans),
				NumberSequenceKeypoint.new(0.74, math.min(0.92, peakTrans + 0.24)),
				NumberSequenceKeypoint.new(1, 1),
			})

			entry.trail.Enabled = false
			entry.trail:Clear()
			entry.part.CFrame = CFrame.new(entry.anchorPosition.X, math.max(2.2, entry.anchorPosition.Y), entry.anchorPosition.Z)
			entry.trail.Enabled = true
		else
			entry.age += dt
			local t = entry.age / math.max(0.1, entry.duration)
			if t >= 1 then
				entry.active = false
				entry.trail.Enabled = false
				local cooldown = if isBreezy
					then windRng:NextNumber(0.6, 2.2)
					elseif isStorm then windRng:NextNumber(0.5, 1.8)
					else windRng:NextNumber(5.0, 9.5)
				entry.nextSpawnAt = nowClock + cooldown
				continue
			end

			local pos = entry.anchorPosition
				+ entry.travelDir * (entry.travelDist * t)
				+ entry.sideDir * (math.sin(t * math.pi * 2 + entry.verticalPhase) * 2.4)
				+ Vector3.new(0, math.sin(t * math.pi * 2 + entry.verticalPhase) * entry.verticalAmp, 0)

			if entry.isLoop then
				local loopSpan = 0.38
				local localT = (t - (entry.loopCenterT - loopSpan * 0.5)) / loopSpan
				if localT > 0 and localT < 1 then
					local angle = localT * math.pi * 2
					local env = math.sin(localT * math.pi)
					pos += entry.travelDir * (-math.sin(angle) * entry.loopRadius * env)
						+ Vector3.new(0, (1 - math.cos(angle)) * entry.loopRadius * 0.72 * env, 0)
				end
			end

			if isStorm then
				pos += Vector3.new(0, -t * 4.5, 0)
			end
			pos = Vector3.new(pos.X, math.max(2.2, pos.Y), pos.Z)
			entry.part.CFrame = CFrame.new(pos)
		end
	end
end

local function setRainVisualProfile(emitter: ParticleEmitter, profileName: string)
	if rainVisualProfile == profileName then
		return
	end
	rainVisualProfile = profileName
	if profileName == "Sunshower" then
		emitter.Lifetime = NumberRange.new(0.70, 1.00)
		emitter.Speed = NumberRange.new(36, 44)
		emitter.SpreadAngle = Vector2.new(3, 3)
		emitter.Acceleration = Vector3.new(2, -6, 1)
		emitter.Size = NumberSequence.new(0.09)
		emitter.Squash = NumberSequence.new(-2.8)
		emitter.LightEmission = 0.28
		emitter.LightInfluence = 0.25
		emitter.Color = ColorSequence.new(Color3.fromRGB(236, 248, 255))
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.34),
			NumberSequenceKeypoint.new(1, 0.88),
		})
	else
		-- Overcast Rain & sheltered Squall rain
		emitter.Lifetime = NumberRange.new(0.62, 0.92)
		emitter.Speed = NumberRange.new(44, 54)
		emitter.SpreadAngle = Vector2.new(5, 5)
		emitter.Acceleration = Vector3.new(6, -9, 3)
		emitter.Size = NumberSequence.new(0.10)
		emitter.Squash = NumberSequence.new(-3.0)
		emitter.LightEmission = 0.06
		emitter.LightInfluence = 0.30
		emitter.Color = ColorSequence.new(Color3.fromRGB(188, 212, 236))
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.30),
			NumberSequenceKeypoint.new(1, 0.82),
		})
	end
end

local function setStormRainProfile(emitter: ParticleEmitter, eventRain: boolean)
	if stormSurgeRainProfile == eventRain then return end
	stormSurgeRainProfile = eventRain
	emitter:Clear()
	emitter.Orientation = Enum.ParticleOrientation.VelocityParallel
	emitter.Lifetime = if eventRain then NumberRange.new(0.30, 0.52) else NumberRange.new(0.55, 0.85)
	emitter.Speed = if eventRain then NumberRange.new(37, 49) else NumberRange.new(54, 68)
	emitter.SpreadAngle = if eventRain then Vector2.new(4, 4) else Vector2.new(8, 8)
	emitter.Acceleration = if eventRain then Vector3.new(0, -9, 0) else Vector3.new(26, -12, 14)
	emitter.Size = NumberSequence.new(if eventRain then 0.31 else 0.11)
	emitter.Squash = NumberSequence.new(if eventRain then -3.1 else -3.2)
	emitter.LightInfluence = if eventRain then 0.28 else 0.25
	emitter.LightEmission = if eventRain then 0.18 else 0.12
	emitter.Color = ColorSequence.new(if eventRain then Color3.fromRGB(212, 232, 248) else Color3.fromRGB(184, 214, 242))
	emitter.Transparency = if eventRain then NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.29),
		NumberSequenceKeypoint.new(0.18, 0.10),
		NumberSequenceKeypoint.new(0.75, 0.30),
		NumberSequenceKeypoint.new(1, 1),
	}) else NumberSequence.new(0.28, 0.82)
end

function WorldEnvironmentController.GetState(): WorldEnvironmentConfig.WorldStatePayload
	return table.clone(currentState)
end

function WorldEnvironmentController.GetCurrentClockTime(): number
	local now = workspace:GetServerTimeNow()
	local elapsed = math.max(0, now - currentState.serverTime)
	local dayLen = math.max(60, currentState.dayLengthSeconds)
	return (currentState.clockTime + elapsed * (24 / dayLen)) % 24
end

function WorldEnvironmentController.Subscribe(fn: ListenerFn): () -> ()
	nextListenerId += 1
	local id = nextListenerId
	listeners[id] = fn
	return function()
		listeners[id] = nil
	end
end

function WorldEnvironmentController.GetEventState(): WorldEventConfig.WorldEventStatePayload
	return table.clone(currentEventState)
end

function WorldEnvironmentController.GetSurgeOpeningProgress(serverTime: number): number?
	local startedAt = surgeOpeningStartedAt
	if not startedAt then return nil end
	local age = serverTime - startedAt
	if age < 0 or age >= SURGE_OPENING_SECONDS then return nil end
	return age / SURGE_OPENING_SECONDS
end

function WorldEnvironmentController.GetOceanSnapshot(): OceanEnvironmentSnapshot
	local tideSpec = WorldEnvironmentConfig.TIDES[currentState.tide] or WorldEnvironmentConfig.TIDES.Mid
	local eventSpec = if currentEventState.eventId
		then WorldEventConfig.GetSpec(currentEventState.eventId)
		else nil
	return {
		weather = currentState.weather,
		hasMist = currentState.hasMist == true or currentState.weather == "Misty",
		regionId = activeRegionId,
		tide = currentState.tide,
		tideWaterTint = tideSpec.WaterTint,
		eventId = currentEventState.eventId,
		eventPhase = currentEventState.phase,
		surgeBlend = surgeBlend,
		activeEventSpec = eventSpec,
	}
end

function WorldEnvironmentController.SetOuterWaterVisualsSuppressed(suppressed: boolean)
	if outerWaterVisualsSuppressed == suppressed then
		return
	end
	outerWaterVisualsSuppressed = suppressed
	for part, entry in pairs(trackedWaters) do
		if part.Parent  then
			if suppressed then
				part.Transparency = 1
			else
				part.Transparency = entry.baseTransparency
			end
		end
	end
end

function WorldEnvironmentController.SetCameraUnderwaterState(
	isUnderwater: boolean,
	depthBelow: number,
	zoneDepth: ZoneMapConfig.ZoneDepthProfile?
)
	cameraUnderwater = isUnderwater == true
	cameraUnderwaterDepth = if isFinite(depthBelow) then math.max(0, depthBelow) else 0
	cameraUnderwaterZoneDepth = zoneDepth
end

function WorldEnvironmentController.SubscribeEvent(fn: EventListenerFn): () -> ()
	nextEventListenerId += 1
	local id = nextEventListenerId
	eventListeners[id] = fn
	return function()
		eventListeners[id] = nil
	end
end

function WorldEnvironmentController.ApplyWorldEventState(payload: any)
	if typeof(payload) ~= "table" then
		return
	end
	if payload.phase ~= "Idle" and payload.phase ~= "Warning" and payload.phase ~= "Active" then
		return
	end
	if not isFinite(payload.serverTime) then
		return
	end

	local validEventId: WorldEventConfig.WorldEventId? = if typeof(payload.eventId) == "string"
			and WorldEventConfig.GetSpec(payload.eventId) ~= nil
		then payload.eventId :: WorldEventConfig.WorldEventId
		else nil

	local startedAt = if isFinite(payload.phaseStartedAt) then payload.phaseStartedAt else payload.serverTime
	local samePhase = currentEventState.phase == payload.phase
		and currentEventState.eventId == validEventId and currentEventState.phaseStartedAt == startedAt
	if not samePhase then
		local age = workspace:GetServerTimeNow() - startedAt
		-- A first snapshot or delayed sync restores the steady look without an opening.
		surgeOpeningStartedAt = if eventStateReceived and validEventId and payload.phase == "Active"
			and age >= -0.25 and age < 0.9 then startedAt else nil
	end
	eventStateReceived = true
	currentEventState = {
		serverTime = payload.serverTime,
		phase = payload.phase,
		eventId = validEventId,
		displayName = if typeof(payload.displayName) == "string" then payload.displayName else nil,
		phaseStartedAt = startedAt,
		phaseEndsAt = if isFinite(payload.phaseEndsAt) then payload.phaseEndsAt else 0,
		nextEventAt = if isFinite(payload.nextEventAt) then payload.nextEventAt else 0,
	}
	notifyEventListeners()
end

function WorldEnvironmentController.ApplyWorldState(payload: any)
	if typeof(payload) ~= "table" then
		return
	end
	if not isFinite(payload.serverTime) or not isFinite(payload.clockTime) or not isFinite(payload.dayLengthSeconds) then
		return
	end
	if not WorldEnvironmentConfig.TIME_PHASES[payload.timePhase] then
		return
	end
	if not WorldEnvironmentConfig.TIDES[payload.tide] then
		return
	end
	if not WorldEnvironmentConfig.WEATHERS[payload.weather] then
		return
	end

	currentState = {
		serverTime = payload.serverTime,
		clockTime = payload.clockTime,
		dayLengthSeconds = math.max(60, payload.dayLengthSeconds),
		timePhase = payload.timePhase,
		tide = payload.tide,
		tidePhase = if isFinite(payload.tidePhase) then payload.tidePhase else currentState.tidePhase,
		weather = payload.weather,
		hasMist = payload.hasMist == true or payload.weather == "Misty",
		weatherEndsAt = if isFinite(payload.weatherEndsAt) then payload.weatherEndsAt else currentState.weatherEndsAt,
	}
	notifyListeners()
end

local function resolveBeaconCore(): BasePart?
	if beaconCorePart and beaconCorePart.Parent then
		return beaconCorePart
	end
	local harbor = workspace:FindFirstChild("LanternHarbor")
	local lighthouse = harbor and harbor:FindFirstChild("HarborLighthouse", true)
	local core = lighthouse and lighthouse:FindFirstChild("BeaconCore", true)
	if core and core:IsA("BasePart") then
		beaconCorePart = core
		ensureBeaconFlareEmitter(core)
		ensureLighthouseBeams(core.Position)
		return core
	end
	return nil
end

local function onRenderStepped(dt: number)
	local now = workspace:GetServerTimeNow()
	local nowClock = os.clock()
	local clockTime = WorldEnvironmentController.GetCurrentClockTime()
	Lighting.ClockTime = clockTime

	local livePhase = WorldEnvironmentConfig.GetTimePhase(clockTime)
	if livePhase ~= currentState.timePhase then
		currentState.timePhase = livePhase
		notifyListeners()
	end

	local phaseSpec = WorldEnvironmentConfig.TIME_PHASES[livePhase]

	local tideSpec = WorldEnvironmentConfig.TIDES[currentState.tide] or WorldEnvironmentConfig.TIDES.Mid

	local refPos: Vector3? = nil
	local char = localPlayer.Character
	local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if hrp and hrp:IsA("BasePart") then
		refPos = hrp.Position
	elseif workspace.CurrentCamera then
		refPos = workspace.CurrentCamera.CFrame.Position
	end

	local currentEventSpec = WorldEventConfig.GetSpec(currentEventState.eventId)
	if currentEventState.phase ~= "Idle" and currentEventSpec then
		if currentEventSpec.Id ~= lastVisualEventSpec.Id then
			-- Start a new ramp when an event replaces another event.
			surgeBlend = 0
		end
		lastVisualEventSpec = currentEventSpec
	end
	local visualEventSpec = lastVisualEventSpec
	local isStormSurgeActive = currentEventState.phase == "Active"
		and currentEventSpec ~= nil and currentEventSpec.ForceSquallVisuals
	local weatherSpec = WorldEnvironmentConfig.ResolveVisualWeather(currentState.weather, isStormSurgeActive)
	local isSquall = weatherSpec.Id == "Squall"
	lookBlend.Select(WorldEnvironmentConfig.ResolveWeatherLook(currentState.weather, currentState.hasMist, isStormSurgeActive), nowClock)
	local look = lookBlend.Step(nowClock)
	local outerStorm = if isSquall and refPos
		then WorldEnvironmentConfig.GetOuterStormFactor(refPos.Z)
		else 0
	-- Keep Sunny Island wave safety cozy, while giving StormSurge visible rain/haze/horizon lightning everywhere
	local visualStorm = if isStormSurgeActive then math.max(outerStorm, 0.48) else outerStorm
	local reducedMotion = isReducedMotion()

	local alpha = math.clamp(1 - math.exp(-dt * 2.5), 0, 1)
	local regionAlpha = math.clamp(1 - math.exp(-dt * 0.85), 0, 1)

	-- Smoothly crossfade per-region atmosphere identity across Horizon's 6 regions
	if refPos then
		local zoneId, targetRegion = ZoneMapConfig.GetAtmosphereProfileAtPosition(refPos.X, refPos.Z)
		activeRegionId = zoneId
		regionBlend.colorTint = regionBlend.colorTint:Lerp(targetRegion.ColorTint, regionAlpha)
		regionBlend.colorBlend += (targetRegion.ColorBlend - regionBlend.colorBlend) * regionAlpha
		regionBlend.decayTint = regionBlend.decayTint:Lerp(targetRegion.DecayTint, regionAlpha)
		regionBlend.decayBlend += (targetRegion.DecayBlend - regionBlend.decayBlend) * regionAlpha
		regionBlend.ambientTint = regionBlend.ambientTint:Lerp(targetRegion.AmbientTint, regionAlpha)
		regionBlend.ambientBlend += (targetRegion.AmbientBlend - regionBlend.ambientBlend) * regionAlpha
		regionBlend.outdoorAmbientTint = regionBlend.outdoorAmbientTint:Lerp(targetRegion.OutdoorAmbientTint, regionAlpha)
		regionBlend.outdoorBlend += (targetRegion.OutdoorBlend - regionBlend.outdoorBlend) * regionAlpha
		regionBlend.densityDelta += (targetRegion.DensityDelta - regionBlend.densityDelta) * regionAlpha
		regionBlend.hazeDelta += (targetRegion.HazeDelta - regionBlend.hazeDelta) * regionAlpha
		regionBlend.glare += (targetRegion.Glare - regionBlend.glare) * regionAlpha
		regionBlend.offset += (targetRegion.Offset - regionBlend.offset) * regionAlpha
		regionBlend.brightnessMult += (targetRegion.BrightnessMult - regionBlend.brightnessMult) * regionAlpha
		regionBlend.saturationDelta += (targetRegion.SaturationDelta - regionBlend.saturationDelta) * regionAlpha
		regionBlend.contrastDelta += (targetRegion.ContrastDelta - regionBlend.contrastDelta) * regionAlpha
		regionBlend.ccTint = regionBlend.ccTint:Lerp(targetRegion.CcTint, regionAlpha)
		regionBlend.ccTintBlend += (targetRegion.CcTintBlend - regionBlend.ccTintBlend) * regionAlpha
		regionBlend.windRibbonColor = regionBlend.windRibbonColor:Lerp(targetRegion.WindRibbonColor, regionAlpha)
		regionBlend.sparkleColor = regionBlend.sparkleColor:Lerp(targetRegion.SparkleColor, regionAlpha)
		regionBlend.mistTint = regionBlend.mistTint:Lerp(targetRegion.MistTint, regionAlpha)
	end

	local effectiveBrightnessMult = weatherSpec.BrightnessMult
	local effectiveDensityAdd = weatherSpec.DensityAdd
	local effectiveHazeAdd = weatherSpec.HazeAdd
	local effectiveAtmoTint = weatherSpec.AtmosphereTint
	local effectiveAtmoTintBlend = weatherSpec.AtmosphereTintBlend
	local effectiveAmbientTint = weatherSpec.AmbientTint
	local effectiveAmbientBlend = weatherSpec.AmbientBlend
	local effectiveSatDelta = weatherSpec.SaturationDelta
	local effectiveContrastDelta = weatherSpec.ContrastDelta
	local effectiveWindSpeed = weatherSpec.WindSpeed
	local effectiveCloudCover = weatherSpec.CloudCover
	local effectiveCloudDensity = weatherSpec.CloudDensity
	local effectiveCloudColor = weatherSpec.CloudColor
	if isSquall and not approvedLooks then
		-- Sheltered coves blend from cozy overcast Rain into full outer-sea Squall
		local cozySpec = WorldEnvironmentConfig.WEATHERS.Rain
		effectiveBrightnessMult = cozySpec.BrightnessMult + (weatherSpec.BrightnessMult - cozySpec.BrightnessMult) * visualStorm
		effectiveDensityAdd = cozySpec.DensityAdd + (weatherSpec.DensityAdd - cozySpec.DensityAdd) * visualStorm
		effectiveHazeAdd = cozySpec.HazeAdd + (weatherSpec.HazeAdd - cozySpec.HazeAdd) * visualStorm
		effectiveAtmoTintBlend = cozySpec.AtmosphereTintBlend + (weatherSpec.AtmosphereTintBlend - cozySpec.AtmosphereTintBlend) * visualStorm
		if cozySpec.AtmosphereTint and weatherSpec.AtmosphereTint then
			effectiveAtmoTint = cozySpec.AtmosphereTint:Lerp(weatherSpec.AtmosphereTint, visualStorm)
		end
		effectiveAmbientBlend = cozySpec.AmbientBlend + (weatherSpec.AmbientBlend - cozySpec.AmbientBlend) * visualStorm
		if cozySpec.AmbientTint and weatherSpec.AmbientTint then
			effectiveAmbientTint = cozySpec.AmbientTint:Lerp(weatherSpec.AmbientTint, visualStorm)
		end
		effectiveSatDelta = cozySpec.SaturationDelta + (weatherSpec.SaturationDelta - cozySpec.SaturationDelta) * visualStorm
		effectiveContrastDelta = cozySpec.ContrastDelta + (weatherSpec.ContrastDelta - cozySpec.ContrastDelta) * visualStorm
		effectiveWindSpeed = cozySpec.WindSpeed + (weatherSpec.WindSpeed - cozySpec.WindSpeed) * visualStorm
		effectiveCloudCover = cozySpec.CloudCover + (weatherSpec.CloudCover - cozySpec.CloudCover) * visualStorm
		effectiveCloudDensity = cozySpec.CloudDensity + (weatherSpec.CloudDensity - cozySpec.CloudDensity) * visualStorm
		effectiveCloudColor = cozySpec.CloudColor:Lerp(weatherSpec.CloudColor, visualStorm)
	end

	if approvedLooks then
		-- Weather gameplay remains in WEATHERS. The approved visual values are
		-- composed below with the existing phase, region and event layers.
		effectiveBrightnessMult = 1
		effectiveDensityAdd = 0
		effectiveHazeAdd = 0
		effectiveAtmoTint = nil
		effectiveAtmoTintBlend = 0
		effectiveAmbientTint = nil
		effectiveAmbientBlend = 0
		effectiveSatDelta = 0
		effectiveContrastDelta = 0
		effectiveCloudCover = look.cover
		effectiveCloudDensity = look.cloudDensity
		effectiveCloudColor = look.cloudColor
	end

	-- Stackable Fog/Mist layer (independently blends over any base weather)
	local isMistActive = not approvedLooks and (currentState.hasMist == true or currentState.weather == "Misty")
	local mistStepAlpha = math.clamp(1 - math.exp(-dt * 1.4), 0, 1)
	mistBlend += ((if isMistActive then 1 else 0) - mistBlend) * mistStepAlpha
	local mistSpec = WorldEnvironmentConfig.MIST_MODIFIER

	local allowStormFlash = not reducedMotion and not cameraUnderwater
	if allowStormFlash and not approvedLooks and isSquall and not isStormSurgeActive and visualStorm > 0.25 then
		if nextLightningAt == 0 then
			nextLightningAt = nowClock + lightningRng:NextNumber(2.5, 5.5)
		elseif nowClock >= nextLightningAt then
			lightningFlashAlpha = visualStorm
			randomizeHorizonBolt()
			nextLightningAt = nowClock + lightningRng:NextNumber(4.5, 9.5)
		end
	else
		nextLightningAt = 0
		lightningFlashAlpha = 0
	end
	lightningFlashAlpha = math.max(0, lightningFlashAlpha - dt / 0.24)

	-- 1. TimePhase Base -> 2. Region Atmosphere (attenuated gracefully at Night so night stays dark & crisp)
	local regionNightScale = if livePhase == "Night" then 0.45 elseif livePhase == "Dusk" or livePhase == "Dawn" then 0.78 else 1.0
	local regionBrightnessMult = 1 + (regionBlend.brightnessMult - 1) * regionNightScale
	local mistBrightnessMult = 1 + (mistSpec.BrightnessMult - 1) * mistBlend
	local baseBrightness = if approvedLooks then math.max(0, look.brightness + phaseSpec.Brightness - 3) else phaseSpec.Brightness
	local targetBrightness = baseBrightness * regionBrightnessMult * effectiveBrightnessMult * mistBrightnessMult
		+ lightningFlashAlpha * 1.85

	local phaseAmbient = if approvedLooks then phaseColor(look.ambient, phaseSpec.Ambient, Color3.fromRGB(70,70,70)) else phaseSpec.Ambient
	local phaseOutdoor = if approvedLooks then phaseColor(look.outdoor, phaseSpec.OutdoorAmbient, Color3.fromRGB(70,70,70)) else phaseSpec.OutdoorAmbient
	local phaseAir = if approvedLooks then phaseColor(look.air, phaseSpec.AtmosphereColor, Color3.fromRGB(199,199,199)) else phaseSpec.AtmosphereColor
	local targetAmbient = phaseAmbient:Lerp(regionBlend.ambientTint, regionBlend.ambientBlend * regionNightScale)
	local targetOutdoorAmbient = phaseOutdoor:Lerp(regionBlend.outdoorAmbientTint, regionBlend.outdoorBlend * regionNightScale)
	local targetAtmoColor = phaseAir:Lerp(regionBlend.colorTint, regionBlend.colorBlend * regionNightScale)

	-- 3. Weather mood shift (e.g. Sunshower stays bright; Rain/Squall shift cool slate/teal-gray)
	if effectiveAmbientTint and effectiveAmbientBlend > 0 then
		targetAmbient = targetAmbient:Lerp(effectiveAmbientTint, effectiveAmbientBlend)
		targetOutdoorAmbient = targetOutdoorAmbient:Lerp(effectiveAmbientTint, effectiveAmbientBlend * 1.05)
	end
	if effectiveAtmoTint and effectiveAtmoTintBlend > 0 then
		targetAtmoColor = targetAtmoColor:Lerp(effectiveAtmoTint, effectiveAtmoTintBlend)
	end

	-- 4. Stackable Fog/Mist luminous veil (harmonized to current region & darkened naturally at Night)
	if mistBlend > 0.001 then
		local mistColor = if livePhase == "Night"
			then regionBlend.mistTint:Lerp(Color3.fromRGB(78, 102, 146), 0.72)
			elseif livePhase == "Dusk" then regionBlend.mistTint:Lerp(Color3.fromRGB(228, 178, 152), 0.32)
			elseif livePhase == "Dawn" then regionBlend.mistTint:Lerp(Color3.fromRGB(236, 206, 188), 0.28)
			else regionBlend.mistTint
		targetAtmoColor = targetAtmoColor:Lerp(mistColor, mistSpec.ColorBlend * mistBlend)
		effectiveDensityAdd += mistSpec.DensityAdd * mistBlend
		effectiveHazeAdd += mistSpec.HazeAdd * mistBlend
	end

	if lightningFlashAlpha > 0 then
		targetAtmoColor = targetAtmoColor:Lerp(Color3.fromRGB(214, 232, 255), math.clamp(lightningFlashAlpha * 0.48, 0, 0.48))
	end

	-- Milestone 1 (SunnyIsland): Dusk & Night ambient warmth on Sunny Island
	if unlockedSunnyLantern and (livePhase == "Dusk" or livePhase == "Night") and refPos then
		local dx = refPos.X - SUNNY_WARMTH_CENTER_X
		local dz = refPos.Z - SUNNY_WARMTH_CENTER_Z
		local distXZ = math.sqrt(dx * dx + dz * dz)
		local prox = math.clamp(1 - (distXZ / SUNNY_WARMTH_RADIUS), 0, 1)
		if prox > 0 then
			targetAmbient = targetAmbient:Lerp(SUNNY_WARM_COLOR, 0.22 * prox)
			targetOutdoorAmbient = targetOutdoorAmbient:Lerp(SUNNY_WARM_COLOR, 0.22 * prox)
			targetAtmoColor = targetAtmoColor:Lerp(SUNNY_ATMO_WARM_COLOR, 0.15 * prox)
		end
	end

	-- M4: Composable Ocean Surge atmosphere/ambient/bloom tint (~3s smooth blend) without breaking Day/Night/Squall
	local surgeProfile = SURGE_VISUAL_PROFILES[visualEventSpec.Id]
	local targetSurgeBlend = 0
	if currentEventSpec then
		if currentEventState.phase == "Active" then
			targetSurgeBlend = 1
		elseif currentEventState.phase == "Warning" then
			local warningDuration = math.max(1, currentEventState.phaseEndsAt - currentEventState.phaseStartedAt)
			local progress = math.clamp((workspace:GetServerTimeNow() - currentEventState.phaseStartedAt) / warningDuration, 0, 1)
			targetSurgeBlend = 0.12 + 0.23 * progress
		end
	end
	local surgeAlpha = math.clamp(1 - math.exp(-dt * 1.1), 0, 1)
	surgeBlend = surgeBlend + (targetSurgeBlend - surgeBlend) * surgeAlpha
	local marineSky = MARINE_SKIES[visualEventSpec.Id]
	local skyInfluence = if marineSky and not cameraUnderwater
		then surgeBlend * (if isSquall then 0.27 else 1)
		else 0
	if marineSky and skyInfluence > 0.001 then
		local nightTint = Color3.fromRGB(91, 117, 162)
		local horizonTint = if livePhase == "Night" then marineSky.haze:Lerp(nightTint, 0.61) else marineSky.haze
		targetAtmoColor = targetAtmoColor:Lerp(horizonTint, marineSky.horizon * skyInfluence)
		effectiveHazeAdd += (if visualEventSpec.Id == "DeepFrenzy" then 0.36 else 0.16) * skyInfluence
	end
	if surgeBlend > 0.001 then
		local lift = if livePhase == "Night" or livePhase == "Dusk"
			then surgeProfile.nightLift
			else surgeProfile.dayLift
		targetBrightness = math.max(0.45, targetBrightness + lift * surgeBlend)
		targetAmbient = targetAmbient:Lerp(visualEventSpec.AmbientTint, surgeProfile.ambientLerp * surgeBlend)
		targetOutdoorAmbient = targetOutdoorAmbient:Lerp(visualEventSpec.AmbientTint, surgeProfile.outdoorLerp * surgeBlend)
		targetAtmoColor = targetAtmoColor:Lerp(visualEventSpec.AtmosphereTint, surgeProfile.atmoLerp * surgeBlend)
		effectiveDensityAdd += surgeProfile.densityAdd * surgeBlend
		effectiveHazeAdd += surgeProfile.hazeAdd * surgeBlend
	end

	if not bloomEffect or not bloomEffect.Parent then
		bloomEffect = Lighting:FindFirstChildOfClass("BloomEffect")
		if bloomEffect and not capturedBaseBloom then
			capturedBaseBloom = true
			baseBloomIntensity = bloomEffect.Intensity
		end
	end
	if bloomEffect then
		local sunshowerBloom = if weatherSpec.Id == "LightRain" and livePhase ~= "Night" and not cameraUnderwater then 0.08 else 0
		local targetBloom = baseBloomIntensity + surgeProfile.bloomAdd * surgeBlend + sunshowerBloom + lightningFlashAlpha * 0.28
		bloomEffect.Intensity = bloomEffect.Intensity + (targetBloom - bloomEffect.Intensity) * alpha
	end

	if not colorCorrection or not colorCorrection.Parent then
		local existingCC = Lighting:FindFirstChild("WorldEventColorCorrection")
		if existingCC and existingCC:IsA("ColorCorrectionEffect") then
			colorCorrection = existingCC
		else
			local createdCC = Instance.new("ColorCorrectionEffect")
			createdCC.Name = "WorldEventColorCorrection"
			createdCC.Parent = Lighting
			colorCorrection = createdCC
		end
		if colorCorrection and not capturedBaseCC then
			capturedBaseCC = true
			baseCCContrast = colorCorrection.Contrast
			baseCCSaturation = colorCorrection.Saturation
			baseCCTint = colorCorrection.TintColor
		end
	end
	if colorCorrection then
		local targetContrast = baseCCContrast
			+ regionBlend.contrastDelta * regionNightScale
			+ effectiveContrastDelta
			+ surgeProfile.ccContrastAdd * surgeBlend
		local targetSaturation = baseCCSaturation
			+ regionBlend.saturationDelta * regionNightScale
			+ effectiveSatDelta
			+ surgeProfile.ccSaturationAdd * surgeBlend
		local targetTint = (if approvedLooks then look.tint else baseCCTint):Lerp(regionBlend.ccTint, regionBlend.ccTintBlend * regionNightScale)
		if surgeBlend > 0.001 and visualEventSpec.Id == "StormSurge" then
			targetTint = targetTint:Lerp(surgeProfile.ccTint, surgeBlend)
		end
		if approvedLooks then
			targetContrast += look.contrast
			targetSaturation += look.saturation
		end
		local gradeAlpha = if approvedLooks then 1 else alpha
		colorCorrection.Contrast = colorCorrection.Contrast + (targetContrast - colorCorrection.Contrast) * gradeAlpha
		colorCorrection.Saturation = colorCorrection.Saturation + (targetSaturation - colorCorrection.Saturation) * gradeAlpha
		colorCorrection.TintColor = colorCorrection.TintColor:Lerp(targetTint, gradeAlpha)
	end

	local atmo = ensureAtmosphere()
	if not capturedBaseAtmo then
		capturedBaseAtmo = true
		baseAtmoDecay = atmo.Decay
		baseAtmoOffset = atmo.Offset
		baseAtmoGlare = atmo.Glare
	end

	local phaseDensity = if approvedLooks then look.density + phaseSpec.AtmosphereDensity - 0.30 else phaseSpec.AtmosphereDensity
	local phaseHaze = if approvedLooks then look.haze + phaseSpec.AtmosphereHaze else phaseSpec.AtmosphereHaze
	local targetDensity = math.clamp(phaseDensity + regionBlend.densityDelta + effectiveDensityAdd, 0.12, 0.88)
	local targetHaze = math.clamp(phaseHaze + regionBlend.hazeDelta + effectiveHazeAdd, 0, 10)
	local targetAtmoDecay = (if approvedLooks then look.decay else baseAtmoDecay):Lerp(regionBlend.decayTint, regionBlend.decayBlend * regionNightScale)
	if effectiveAtmoTint and effectiveAtmoTintBlend > 0 then
		targetAtmoDecay = targetAtmoDecay:Lerp(effectiveAtmoTint, effectiveAtmoTintBlend * 0.45)
	end
	local targetAtmoOffset = math.clamp(if approvedLooks then look.offset else regionBlend.offset, 0, 1)
	local targetAtmoGlare = math.clamp(
		((if approvedLooks then look.glare else baseAtmoGlare) + regionBlend.glare * regionNightScale + mistSpec.GlareAdd * mistBlend)
			* (if currentState.weather == "Rain" or isSquall then 0.35 else 1.0),
		0,
		2.0
	)

	-- Composable depth-aware underwater Atmosphere & Lighting blend (with Dusk/Night readability floor)
	local uwTarget = if cameraUnderwater then 1.0 else 0.0
	local uwStepAlpha = math.clamp(1 - math.exp(-dt * 8.5), 0, 1)
	underwaterBlend += (uwTarget - underwaterBlend) * uwStepAlpha

	if underwaterBlend > 0.001 then
		local zDepth = cameraUnderwaterZoneDepth or ZoneMapConfig.ZONES.SunnyIsland.Depth
		local depthAlpha = math.clamp(cameraUnderwaterDepth / 75, 0, 1)
		local uwColor = zDepth.UnderwaterAtmoColor:Lerp(Color3.fromRGB(14, 42, 86), depthAlpha * 0.45)
		local uwDecay = zDepth.UnderwaterAtmoDecay:Lerp(Color3.fromRGB(6, 20, 48), depthAlpha * 0.50)
		local uwDensity = math.clamp(zDepth.UnderwaterAtmoDensity + depthAlpha * 0.06, 0, 0.80)
		local uwHaze = math.clamp(zDepth.UnderwaterAtmoHaze + depthAlpha * 1.5, 0, 10)
		-- Balanced water-column scatter fill so both Day and Dusk/Night keep terrain facets & fish legible
		local isLowSun = (livePhase == "Dusk" or livePhase == "Night")
		local minUwBrightness = (if isLowSun then 1.15 else 1.0) - depthAlpha * 0.28
		local uwBrightness = math.max(minUwBrightness, targetBrightness * (0.96 - depthAlpha * 0.30))
		local ambientFill = Color3.fromRGB(78, 142, 172):Lerp(Color3.fromRGB(48, 94, 132), depthAlpha)
		local outdoorFill = Color3.fromRGB(104, 172, 200):Lerp(Color3.fromRGB(66, 118, 158), depthAlpha)
		if isLowSun then
			ambientFill = ambientFill:Lerp(Color3.fromRGB(92, 154, 186), 0.28 * (1 - depthAlpha * 0.5))
			outdoorFill = outdoorFill:Lerp(Color3.fromRGB(116, 182, 212), 0.28 * (1 - depthAlpha * 0.5))
		end
		local uwAmbient = uwColor:Lerp(ambientFill, 0.72)
		local uwOutdoorAmbient = uwColor:Lerp(outdoorFill, 0.74)

		targetBrightness += (uwBrightness - targetBrightness) * underwaterBlend
		targetAmbient = targetAmbient:Lerp(uwAmbient, underwaterBlend)
		targetOutdoorAmbient = targetOutdoorAmbient:Lerp(uwOutdoorAmbient, underwaterBlend)
		targetAtmoColor = targetAtmoColor:Lerp(uwColor, underwaterBlend)
		targetAtmoDecay = targetAtmoDecay:Lerp(uwDecay, underwaterBlend)
		targetDensity += (uwDensity - targetDensity) * underwaterBlend
		targetHaze += (uwHaze - targetHaze) * underwaterBlend
		targetAtmoOffset += (0 - targetAtmoOffset) * underwaterBlend
	end

	local envAlpha = if cameraUnderwater or underwaterBlend > 0.001
		then math.max(alpha, uwStepAlpha)
		else if approvedLooks then 1 else alpha

	Lighting.Brightness = Lighting.Brightness + (targetBrightness - Lighting.Brightness) * envAlpha
	Lighting.Ambient = Lighting.Ambient:Lerp(targetAmbient, envAlpha)
	Lighting.OutdoorAmbient = Lighting.OutdoorAmbient:Lerp(targetOutdoorAmbient, envAlpha)

	atmo.Color = atmo.Color:Lerp(targetAtmoColor, envAlpha)
	atmo.Decay = atmo.Decay:Lerp(targetAtmoDecay, envAlpha)
	atmo.Density = atmo.Density + (targetDensity - atmo.Density) * envAlpha
	atmo.Haze = atmo.Haze + (targetHaze - atmo.Haze) * envAlpha
	atmo.Offset = atmo.Offset + (targetAtmoOffset - atmo.Offset) * envAlpha
	atmo.Glare = atmo.Glare + (targetAtmoGlare * (1 - underwaterBlend) - atmo.Glare) * envAlpha

	-- Smoothly blend Workspace.GlobalWind & Terrain.Clouds to match weather + time + region
	local shelterScale = if refPos then (1 - 0.55 * OceanWaveMath.GetShelterFactor(refPos.X, refPos.Z)) else 1.0
	local targetWindVec = Vector3.new(OceanWaveMath.PRIMARY_WIND_DIR_X, 0, OceanWaveMath.PRIMARY_WIND_DIR_Z)
		* (effectiveWindSpeed * shelterScale)
	workspace.GlobalWind = if approvedLooks then look.wind else workspace.GlobalWind:Lerp(targetWindVec, alpha)
	if approvedLooks then Lighting.ColorShift_Top = look.shift end

	local clouds = ensureClouds()
	if clouds then
		local targetCover = math.clamp(effectiveCloudCover + mistBlend * 0.08
			+ (if isStormSurgeActive and not approvedLooks then 0.15 else 0), 0.15, 0.96)
		local targetCloudDensity = math.clamp(effectiveCloudDensity + mistBlend * 0.10, 0.20, 0.95)
		if marineSky and skyInfluence > 0.001 and not (approvedLooks and isStormSurgeActive) then
			local amount = marineSky.amount * skyInfluence
			targetCover += (marineSky.cover - targetCover) * amount
			targetCloudDensity += (marineSky.density - targetCloudDensity) * amount
		end
		local phaseCloudTint = if livePhase == "Night"
			then Color3.fromRGB(72, 92, 134)
			elseif livePhase == "Dawn" then Color3.fromRGB(252, 206, 186)
			elseif livePhase == "Dusk" then Color3.fromRGB(246, 178, 148)
			else Color3.fromRGB(255, 255, 255)
		local targetCloudColor = effectiveCloudColor
			:Lerp(regionBlend.colorTint, 0.24 * regionNightScale)
			:Lerp(phaseCloudTint, if livePhase == "Day" then (if approvedLooks then 0 else 0.10) else 0.52)
		if marineSky and skyInfluence > 0.001 and not (approvedLooks and isStormSurgeActive) then
			local cloudTint = if livePhase == "Night"
				then marineSky.cloud:Lerp(phaseCloudTint, 0.63)
				else marineSky.cloud
			targetCloudColor = targetCloudColor:Lerp(cloudTint, marineSky.amount * skyInfluence)
		end
		if lightningFlashAlpha > 0 then
			targetCloudColor = targetCloudColor:Lerp(Color3.fromRGB(230, 244, 255), math.clamp(lightningFlashAlpha * 0.55, 0, 0.55))
		end
		local cloudAlpha = if approvedLooks then 1 else alpha
		clouds.Cover = clouds.Cover + (targetCover - clouds.Cover) * cloudAlpha
		clouds.Density = clouds.Density + (targetCloudDensity - clouds.Density) * cloudAlpha
		clouds.Color = clouds.Color:Lerp(targetCloudColor, cloudAlpha)
	end

	local harborStormWarmth = if isSquall then (1 + 0.25 * (1 - outerStorm)) else 1.0

	-- Smoothly scale dock & harbor lanterns (plus Lantern milestone boosts)
	for light, entry in pairs(trackedLights) do
		if not light.Parent then
			trackedLights[light] = nil
		else
			local scale = (if entry.isBeacon then phaseSpec.BeaconScale else phaseSpec.LanternScale) * harborStormWarmth
			local targetRange = entry.baseRange
			local targetColor = entry.baseColor

			if entry.isBeacon then
				if livePhase == "Night" or livePhase == "Dusk" then
					scale += 0.16 * math.sin(now * 2.4)
				end
				if unlockedHarborBeacon then
					scale = scale * 1.75 + (if livePhase == "Night" or livePhase == "Dusk" then 0.22 * math.sin(now * 2.6) else 0)
					if nowClock < harborFlareUntil then
						scale += 0.9
					end
					targetRange = math.min(60, entry.baseRange * 1.35)
				end
			elseif entry.isSunnyMainDock then
				if unlockedSunnyLantern then
					scale = scale * 1.85 + 0.18 * math.sin(now * 3.1)
					if nowClock < sunnyFlareUntil then
						scale += 0.8
					end
					targetRange = math.min(60, entry.baseRange * 1.55)
					targetColor = entry.baseColor:Lerp(SUNNY_DOCK_GOLD, 0.65)
				end
				if entry.shimmerEmitter then
					entry.shimmerEmitter.Enabled = unlockedSunnyLantern
					if unlockedSunnyLantern then
						entry.shimmerEmitter.Rate = if livePhase == "Day" then 2 else 7
					end
				end
			end

			local targetLightBrightness = entry.baseBrightness * math.max(0.05, scale)
			light.Brightness = light.Brightness + (targetLightBrightness - light.Brightness) * alpha
			light.Range = light.Range + (targetRange - light.Range) * alpha
			light.Color = light.Color:Lerp(targetColor, alpha)
		end
	end

	-- Milestone 2 & 3 (LanternHarbor + AllStarter): HarborLighthouse beacon flare, sweeping beam & far-horizon beam
	local core = resolveBeaconCore()
	if core then
		ensureBeaconFlareEmitter(core)
		ensureLighthouseBeams(core.Position)
		local beaconPos = core.Position
		local isBrightTime = livePhase == "Night" or livePhase == "Dusk" or livePhase == "Dawn"

		if beaconFlareEmitter then
			beaconFlareEmitter.Enabled = unlockedHarborBeacon
			if unlockedHarborBeacon then
				beaconFlareEmitter.Rate = if nowClock < harborFlareUntil
					then 28
					elseif isBrightTime then 14
					else 5
			end
		end

		if sweepPivotPart then
			local sweepAngle = (now * 0.45) % (math.pi * 2)
			sweepPivotPart.CFrame = CFrame.new(beaconPos) * CFrame.Angles(0, sweepAngle, 0)
		end
		if sweepBeam then
			sweepBeam.Enabled = unlockedHarborBeacon
			if unlockedHarborBeacon then
				local baseAlpha = if nowClock < harborFlareUntil
					then 0.22
					elseif isBrightTime then 0.36
					else 0.78
				sweepBeam.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, baseAlpha),
					NumberSequenceKeypoint.new(1, 1),
				})
			end
		end
		if sweepSpotLight then
			sweepSpotLight.Enabled = unlockedHarborBeacon
			if unlockedHarborBeacon then
				sweepSpotLight.Brightness = if nowClock < harborFlareUntil
					then 4.2
					elseif isBrightTime then 2.8
					else 0.9
			end
		end

		if horizonPivotPart then
			local swayRad = math.rad(10 * math.sin(now * 0.25))
			local cs = math.cos(swayRad)
			local sn = math.sin(swayRad)
			local swayedDir = Vector3.new(
				HORIZON_BASE_DIR.X * cs - HORIZON_BASE_DIR.Z * sn,
				HORIZON_BASE_DIR.Y,
				HORIZON_BASE_DIR.X * sn + HORIZON_BASE_DIR.Z * cs
			).Unit
			horizonPivotPart.CFrame = CFrame.lookAt(beaconPos, beaconPos + swayedDir)
		end
		if horizonBeam then
			horizonBeam.Enabled = unlockedHorizonBeam
			if unlockedHorizonBeam then
				local baseAlpha = if nowClock < horizonFlareUntil
					then 0.25
					elseif isBrightTime then 0.42
					else 0.76
				horizonBeam.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, baseAlpha),
					NumberSequenceKeypoint.new(1, 1),
				})
			end
		end
	end

	-- Subtle Tide + composable Ocean Surge visual cue on Water-tagged parts (never move Y = 0!)
	local shimmer = 0.04 * math.sin(now * 0.9)
	local surgeWave = (surgeProfile.waterLerpMax - 0.06) + 0.06 * math.sin(now * 1.8)
	for part, entry in pairs(trackedWaters) do
		if not part.Parent then
			trackedWaters[part] = nil
		else
			local isSuppressedOuter = outerWaterVisualsSuppressed
				

			local targetColor = entry.baseColor:Lerp(tideSpec.WaterTint, math.clamp(0.35 + shimmer, 0, 1))
			if approvedLooks then
				targetColor = look.waterColor:Lerp(tideSpec.WaterTint,
					math.clamp(shimmer + (if currentState.tide == "Mid" then 0 else 0.12), 0, 1))
			end
			if surgeBlend > 0.001 then
				targetColor = targetColor:Lerp(visualEventSpec.WaterTint, math.clamp(surgeWave * surgeBlend, 0, surgeProfile.waterLerpMax))
			end
			part.Color = part.Color:Lerp(targetColor, alpha)

			if isSuppressedOuter then
				part.Transparency = 1
			else
				local targetTrans = math.clamp(entry.baseTransparency + tideSpec.WaterTransparencyDelta, 0.12, 0.55)
				part.Transparency = part.Transparency + (targetTrans - part.Transparency) * alpha
			end
		end
	end

	-- Track camera with weather, sky landmarks & Ocean Surge surface emitters
	if not approvedLooks then ensureWeatherVfx() end
	if approvedLooks then
		local quality = AmbientQuality.GetLevel()
		WeatherRain.SetQualityScale((if quality == "Low" then 0.25 elseif quality == "Medium" then 0.55 else 1)
			* (if reducedMotion then 0.60 else 1))
		WeatherRain.SetIntensity(if cameraUnderwater then 0 else look.rainIntensity)
	end
	ensureSkyRig()
	local cam = workspace.CurrentCamera
	if cam then
		attachVfxToCamera()
		local camPos = cam.CFrame.Position
		if vfxPart then
			if isStormSurgeActive then
				local wind = workspace.GlobalWind
				local horizontal = Vector3.new(wind.X, 0, wind.Z)
				local drift = if horizontal.Magnitude > 0.5 then horizontal.Unit else Vector3.new(0.85, 0, 0.53)
				local up = (Vector3.yAxis - drift * (if reducedMotion then 0.14 else 0.32)).Unit
				local right = up:Cross(Vector3.zAxis).Unit
				local look = cam.CFrame.LookVector
				local ahead = Vector3.new(look.X, 0, look.Z) * 9
				vfxPart.Size = Vector3.new(34, 0.5, 34)
				vfxPart.CFrame = CFrame.fromMatrix(camPos + ahead - drift * 4 + Vector3.yAxis * 10, right, up)
			else
				vfxPart.Size = Vector3.new(72, 1, 72)
				vfxPart.CFrame = CFrame.new(camPos + Vector3.new(0, 26, 0))
			end
		end
		if sparklePart then
			local sparkleY = if refPos then math.max(4, refPos.Y + 4) else math.max(4, camPos.Y)
			sparklePart.CFrame = CFrame.new(camPos.X, sparkleY, camPos.Z)
		end
		if skyRigPart then
			skyRigPart.CFrame = CFrame.new(Vector3.new(camPos.X, 0, camPos.Z))
		end

		local suppressRibbons = cameraUnderwater or reducedMotion or isStormSurgeActive or surgeBlend > 0.45
		if not approvedLooks then
			updateWindRibbons(dt, nowClock, camPos, cam.CFrame.LookVector, currentState.weather, livePhase, visualStorm, suppressRibbons)
		end
	end

	-- Storm-only cloud bank and horizon lightning; other events stay on the sea surface.
	local showSky = surgeBlend > 0.02 and not cameraUnderwater
	local showBolt = isSquall and lightningFlashAlpha > 0.04 and not reducedMotion and not cameraUnderwater
	local openingProgress = if reducedMotion then nil else WorldEnvironmentController.GetSurgeOpeningProgress(now)
	local openingLift = if openingProgress then math.sin(math.pi * openingProgress) else 0
	local eventQuality = AmbientQuality.GetLevel()
	local lowFx = eventQuality == "Low"
	for i, cloud in ipairs(stormCloudBeams) do
		cloud.Enabled = showSky and visualEventSpec.Id == "StormSurge" and (not lowFx or i == 1)
		if cloud.Enabled then
			local opacity = surgeBlend * (if i == 1 then 0.38 else 0.28)
			cloud.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.25, 1 - opacity),
				NumberSequenceKeypoint.new(0.75, 1 - opacity),
				NumberSequenceKeypoint.new(1, 1),
			})
		end
	end

	for _, seg in ipairs(boltBeams) do
		seg.Enabled = showBolt
		if showBolt then
			local boltTrans = math.clamp(1 - lightningFlashAlpha * 1.9, 0, 0.95)
			seg.Transparency = NumberSequence.new(boltTrans)
		end
	end
	for _, glow in ipairs(boltGlowBeams) do
		glow.Enabled = showBolt
		if showBolt then
			local glowTrans = math.clamp(1 - lightningFlashAlpha * 0.65, 0.42, 0.98)
			glow.Transparency = NumberSequence.new(glowTrans)
		end
	end

	-- StormSurge distant background lightning (double-flicker horizon bolts, purely additive).
	local surgeBoltIntensity = 0
	if isStormSurgeActive and allowStormFlash then
		if nextSurgeBoltAt == 0 then
			nextSurgeBoltAt = nowClock + lightningRng:NextNumber(0.8, 2.0)
		elseif nowClock >= nextSurgeBoltAt then
			surgeBoltStartedAt = nowClock
			surgeBoltDuration = lightningRng:NextNumber(0.32, 0.44)
			randomizeStormSurgeBolt()
			nextSurgeBoltAt = nowClock + lightningRng:NextNumber(2.6, 5.8)
		end
		local age = (nowClock - surgeBoltStartedAt) / math.max(0.05, surgeBoltDuration)
		if age >= 0 and age < 1 then
			-- Two quick return-stroke peaks followed by a clean decay.
			if age < 0.16 then
				surgeBoltIntensity = 1.0
			elseif age < 0.28 then
				surgeBoltIntensity = 0.28
			elseif age < 0.46 then
				surgeBoltIntensity = 0.92
			else
				local tail = (age - 0.46) / 0.54
				surgeBoltIntensity = (1 - tail) * (1 - tail) * 0.92
			end
		end
	else
		nextSurgeBoltAt = 0
		surgeBoltStartedAt = -10
	end
	local showSurgeBolt = surgeBoltIntensity > 0.03
	for _, seg in ipairs(surgeBoltBeams) do
		seg.Enabled = showSurgeBolt
		if showSurgeBolt then
			seg.Transparency = NumberSequence.new(math.clamp(1 - surgeBoltIntensity, 0, 0.98))
		end
	end
	for _, glow in ipairs(surgeBoltGlowBeams) do
		glow.Enabled = showSurgeBolt
		if showSurgeBolt then
			glow.Transparency = NumberSequence.new(math.clamp(1 - surgeBoltIntensity * 0.45, 0.52, 0.99))
		end
	end
	local exposedRain = if isSquall then WorldEnvironmentConfig.GetSquallRainBlend(visualStorm) else 0
	if rainEmitter then
		if (isStormSurgeActive or cameraUnderwater) and rainEmitter.Enabled then rainEmitter:Clear() end
		local isSunshower = weatherSpec.Id == "LightRain"
		local isOvercastRain = weatherSpec.Id == "Rain"
		local baseRate = if isSunshower then 78 elseif isOvercastRain then 165 elseif isSquall then 130 * (1 - exposedRain) else 0
		local rainScale = getQualityRateScale() * (if reducedMotion then 0.60 else 1.0)
		local rate = math.floor(baseRate * rainScale + 0.5)
		rainEmitter.Enabled = not isStormSurgeActive and not cameraUnderwater and rate > 0
		if rainEmitter.Enabled then
			setRainVisualProfile(rainEmitter, if isSunshower then "Sunshower" else "Rain")
			rainEmitter.Rate = rate
		end
	end
	if sunshowerSparkleEmitter then
		local enableSparkles = currentState.weather == "LightRain"
			and livePhase ~= "Night"
			and not cameraUnderwater
			and not isStormSurgeActive
			and not lowFx
		sunshowerSparkleEmitter.Enabled = enableSparkles
		if enableSparkles then
			local sparkleScale = getQualityRateScale() * (if reducedMotion then 0.45 else 1.0)
			sunshowerSparkleEmitter.Rate = math.max(6, math.floor(26 * sparkleScale + 0.5))
			sunshowerSparkleEmitter.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, regionBlend.sparkleColor),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 250, 224)),
			})
		end
	end
	if stormRainEmitter then
		setStormRainProfile(stormRainEmitter, isStormSurgeActive)
		if cameraUnderwater and stormRainEmitter.Enabled then stormRainEmitter:Clear() end
		local rainScale = getQualityRateScale() * (if reducedMotion then 0.55 else 1.0)
		local squallRate = math.floor((160 + 150 * visualStorm) * rainScale * exposedRain + 0.5)
		stormRainEmitter.Enabled = not cameraUnderwater and (isStormSurgeActive or squallRate > 0)
		if stormRainEmitter.Enabled then
			if isStormSurgeActive then
				local reducedFx = lowFx or reducedMotion
				local baseRate = if reducedFx then 62 elseif AmbientQuality.GetLevel() == "Medium" then 100 else 220
				stormRainEmitter.Rate = baseRate + (if reducedFx then 0 else math.floor(openingLift * 32))
			else
				stormRainEmitter.Rate = squallRate
				local wDir = Vector3.new(OceanWaveMath.PRIMARY_WIND_DIR_X, 0, OceanWaveMath.PRIMARY_WIND_DIR_Z)
				local slant = if reducedMotion then 14 else (24 + 14 * visualStorm)
				stormRainEmitter.Acceleration = Vector3.new(wDir.X * slant, -12, wDir.Z * slant)
			end
		end
	end
	if breezeEmitter then
		breezeEmitter.Enabled = not isStormSurgeActive and not cameraUnderwater and currentState.weather == "Breezy"
		if breezeEmitter.Enabled then
			breezeEmitter.Color = ColorSequence.new(regionBlend.windRibbonColor)
		end
	end
end

function WorldEnvironmentController.Init()
	if initialized then
		return
	end
	initialized = true

	scanWorldLightsInFolder("SunnyIsland")
	scanWorldLightsInFolder("LanternHarbor")
	resolveBeaconCore()

	for _, inst in ipairs(CollectionService:GetTagged(CastingConstants.WATER_TAG)) do
		registerWater(inst)
	end
	table.insert(connections, CollectionService:GetInstanceAddedSignal(CastingConstants.WATER_TAG):Connect(registerWater))
	table.insert(connections, CollectionService:GetInstanceRemovedSignal(CastingConstants.WATER_TAG):Connect(unregisterWater))

	EconomyStateStore.Subscribe(function(econState)
		applyClaimedMilestones(econState.fishBook.claimedMilestones)
	end)

	table.insert(connections, workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(attachVfxToCamera))
	ensureAtmosphere()
	ensureClouds()
	if approvedLooks then
		WeatherRain.Start()
	else
		ensureWeatherVfx()
		ensureWindRibbons()
	end

	table.insert(connections, RunService.RenderStepped:Connect(onRenderStepped))
end

return WorldEnvironmentController
