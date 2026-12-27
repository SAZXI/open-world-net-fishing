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
local WorldEnvironmentConfig = require(Shared:WaitForChild("WorldEnvironmentConfig"))
local WorldEventConfig = require(Shared:WaitForChild("WorldEventConfig"))
local ZoneMapConfig = require(Shared:WaitForChild("ZoneMapConfig"))
local AmbientQuality = require(script.Parent:WaitForChild("AmbientQuality"))

local EconomyStateStore = require(
	script.Parent.Parent:WaitForChild("Economy"):WaitForChild("EconomyStateStore")
)

type ListenerFn = (WorldEnvironmentConfig.WorldStatePayload) -> ()
type EventListenerFn = (WorldEventConfig.WorldEventStatePayload) -> ()

export type OceanEnvironmentSnapshot = {
	weather: WorldEnvironmentConfig.WeatherId,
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
local bloomEffect: BloomEffect? = nil
local baseBloomIntensity = 0.25
local capturedBaseBloom = false
local vfxPart: Part? = nil
local rainEmitter: ParticleEmitter? = nil
local stormRainEmitter: ParticleEmitter? = nil
local breezeEmitter: ParticleEmitter? = nil
local surgeVfxPart: Part? = nil
local surgeMotesEmitter: ParticleEmitter? = nil
local surgeAccentEmitter: ParticleEmitter? = nil
local surgeBlend = 0
local outerWaterVisualsSuppressed = false
local cameraUnderwater = false
local cameraUnderwaterDepth = 0
local cameraUnderwaterZoneDepth: ZoneMapConfig.ZoneDepthProfile? = nil
local underwaterBlend = 0
local baseAtmoDecay = Color3.fromRGB(106, 112, 125)
local baseAtmoOffset = 0.25
local capturedBaseAtmo = false
local lastAppliedMoteEventId: string? = nil
local lightningRng = Random.new()
local lightningFlashAlpha = 0
local nextLightningAt = 0
local initialized = false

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

local function attachVfxToCamera()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	if vfxPart and vfxPart.Parent ~= cam then
		vfxPart.Parent = cam
	end
	if surgeVfxPart and surgeVfxPart.Parent ~= cam then
		surgeVfxPart.Parent = cam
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
	dayLift: number,
	nightLift: number,
	primaryRate: number,
	accentRate: number,
}

local SURGE_VISUAL_PROFILES: { [WorldEventConfig.WorldEventId]: SurgeVisualProfile } = table.freeze({
	GlowtideSurge = table.freeze({
		ambientLerp = 0.28,
		outdoorLerp = 0.34,
		atmoLerp = 0.48,
		densityAdd = 0.02,
		hazeAdd = 0.55,
		waterLerpMax = 0.66,
		bloomAdd = 0.18,
		dayLift = 0.12,
		nightLift = 0.26,
		primaryRate = 58,
		accentRate = 20,
	}),
	NightDrift = table.freeze({
		ambientLerp = 0.34,
		outdoorLerp = 0.38,
		atmoLerp = 0.50,
		densityAdd = 0.05,
		hazeAdd = 0.85,
		waterLerpMax = 0.64,
		bloomAdd = 0.06,
		dayLift = -0.10,
		nightLift = 0.14,
		primaryRate = 28,
		accentRate = 40,
	}),
	DeepFrenzy = table.freeze({
		ambientLerp = 0.28,
		outdoorLerp = 0.32,
		atmoLerp = 0.46,
		densityAdd = 0.03,
		hazeAdd = 0.45,
		waterLerpMax = 0.64,
		bloomAdd = 0.10,
		dayLift = 0.04,
		nightLift = 0.18,
		primaryRate = 64,
		accentRate = 26,
	}),
	StormSurge = table.freeze({
		ambientLerp = 0.34,
		outdoorLerp = 0.38,
		atmoLerp = 0.54,
		densityAdd = 0.09,
		hazeAdd = 1.45,
		waterLerpMax = 0.62,
		bloomAdd = 0.04,
		dayLift = -0.22,
		nightLift = 0.04,
		primaryRate = 56,
		accentRate = 18,
	}),
})

local function applySurgeEmitterProfile(eventSpec: WorldEventConfig.WorldEventSpec)
	local primary = surgeMotesEmitter
	local accent = surgeAccentEmitter
	if not primary or not accent then
		return
	end

	local id = eventSpec.Id
	if id == "GlowtideSurge" then
		-- Luminous rising bioluminescent orbs + tall vertical tide shimmer wisps
		primary.Lifetime = NumberRange.new(1.8, 2.8)
		primary.Speed = NumberRange.new(2.4, 5.2)
		primary.EmissionDirection = Enum.NormalId.Top
		primary.SpreadAngle = Vector2.new(22, 22)
		primary.Acceleration = Vector3.new(0, 1.4, 0)
		primary.Drag = 0.4
		primary.LightEmission = 1.0
		primary.Squash = NumberSequence.new(0)
		primary.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.42),
			NumberSequenceKeypoint.new(0.45, 0.82),
			NumberSequenceKeypoint.new(1, 0),
		})
		primary.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, eventSpec.MoteColorStart),
			ColorSequenceKeypoint.new(0.65, Color3.fromRGB(162, 250, 255)),
			ColorSequenceKeypoint.new(1, eventSpec.MoteColorEnd),
		})
		primary.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.55),
			NumberSequenceKeypoint.new(0.35, 0.08),
			NumberSequenceKeypoint.new(1, 1),
		})

		accent.Lifetime = NumberRange.new(1.2, 2.0)
		accent.Speed = NumberRange.new(1.8, 3.6)
		accent.EmissionDirection = Enum.NormalId.Top
		accent.SpreadAngle = Vector2.new(12, 12)
		accent.Acceleration = Vector3.new(0, 2.2, 0)
		accent.Drag = 0.2
		accent.LightEmission = 1.0
		accent.Squash = NumberSequence.new(-2.2)
		accent.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.45),
			NumberSequenceKeypoint.new(0.5, 0.90),
			NumberSequenceKeypoint.new(1, 0),
		})
		accent.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(110, 248, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 236, 152)),
		})
		accent.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.65),
			NumberSequenceKeypoint.new(0.4, 0.18),
			NumberSequenceKeypoint.new(1, 1),
		})
	elseif id == "NightDrift" then
		-- Horizontal skimming moon-mist ribbons + crisp drifting silver-blue fireflies
		primary.Lifetime = NumberRange.new(2.6, 3.8)
		primary.Speed = NumberRange.new(1.2, 2.4)
		primary.EmissionDirection = Enum.NormalId.Top
		primary.SpreadAngle = Vector2.new(35, 35)
		primary.Acceleration = Vector3.new(4.8, 0.12, 1.8)
		primary.Drag = 0.8
		primary.LightEmission = 0.35
		primary.Squash = NumberSequence.new(0.62)
		primary.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.8),
			NumberSequenceKeypoint.new(0.5, 3.4),
			NumberSequenceKeypoint.new(1, 2.6),
		})
		primary.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(142, 198, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(218, 238, 255)),
		})
		primary.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.94),
			NumberSequenceKeypoint.new(0.45, 0.72),
			NumberSequenceKeypoint.new(1, 1),
		})

		accent.Lifetime = NumberRange.new(2.0, 3.2)
		accent.Speed = NumberRange.new(1.6, 3.2)
		accent.EmissionDirection = Enum.NormalId.Top
		accent.SpreadAngle = Vector2.new(45, 45)
		accent.Acceleration = Vector3.new(6.2, 0.35, 2.4)
		accent.Drag = 0.5
		accent.LightEmission = 0.95
		accent.Squash = NumberSequence.new(0)
		accent.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.28),
			NumberSequenceKeypoint.new(0.45, 0.52),
			NumberSequenceKeypoint.new(1, 0),
		})
		accent.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, eventSpec.MoteColorStart),
			ColorSequenceKeypoint.new(1, eventSpec.MoteColorEnd),
		})
		accent.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.6),
			NumberSequenceKeypoint.new(0.35, 0.12),
			NumberSequenceKeypoint.new(1, 1),
		})
	elseif id == "DeepFrenzy" then
		-- Energetic arcing emerald upwelling spray + bright coral-amber churn glints
		primary.Lifetime = NumberRange.new(1.1, 1.8)
		primary.Speed = NumberRange.new(4.8, 8.6)
		primary.EmissionDirection = Enum.NormalId.Top
		primary.SpreadAngle = Vector2.new(38, 38)
		primary.Acceleration = Vector3.new(0, -4.2, 0)
		primary.Drag = 0.3
		primary.LightEmission = 0.75
		primary.Squash = NumberSequence.new(0)
		primary.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.36),
			NumberSequenceKeypoint.new(0.4, 0.72),
			NumberSequenceKeypoint.new(1, 0.12),
		})
		primary.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(84, 242, 192)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(168, 255, 224)),
		})
		primary.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.5),
			NumberSequenceKeypoint.new(0.35, 0.14),
			NumberSequenceKeypoint.new(1, 1),
		})

		accent.Lifetime = NumberRange.new(0.9, 1.5)
		accent.Speed = NumberRange.new(3.5, 6.8)
		accent.EmissionDirection = Enum.NormalId.Top
		accent.SpreadAngle = Vector2.new(42, 42)
		accent.Acceleration = Vector3.new(0, -2.6, 0)
		accent.Drag = 0.25
		accent.LightEmission = 0.95
		accent.Squash = NumberSequence.new(-0.8)
		accent.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.38),
			NumberSequenceKeypoint.new(0.45, 0.66),
			NumberSequenceKeypoint.new(1, 0),
		})
		accent.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 168, 140)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 218, 148)),
		})
		accent.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.5),
			NumberSequenceKeypoint.new(0.35, 0.12),
			NumberSequenceKeypoint.new(1, 1),
		})
	else
		-- StormSurge: wind-whipped sea spray streaks + electric sky-blue static sparks
		primary.Lifetime = NumberRange.new(0.85, 1.4)
		primary.Speed = NumberRange.new(5.5, 10.5)
		primary.EmissionDirection = Enum.NormalId.Top
		primary.SpreadAngle = Vector2.new(48, 48)
		primary.Acceleration = Vector3.new(16, 1.2, 7)
		primary.Drag = 0.4
		primary.LightEmission = 0.25
		primary.Squash = NumberSequence.new(1.15)
		primary.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.55),
			NumberSequenceKeypoint.new(0.4, 0.95),
			NumberSequenceKeypoint.new(1, 0.2),
		})
		primary.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(190, 224, 250)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(230, 244, 255)),
		})
		primary.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.72),
			NumberSequenceKeypoint.new(0.35, 0.35),
			NumberSequenceKeypoint.new(1, 1),
		})

		accent.Lifetime = NumberRange.new(0.28, 0.55)
		accent.Speed = NumberRange.new(3.0, 6.0)
		accent.EmissionDirection = Enum.NormalId.Top
		accent.SpreadAngle = Vector2.new(30, 30)
		accent.Acceleration = Vector3.new(10, 4.0, 4)
		accent.Drag = 0.1
		accent.LightEmission = 1.0
		accent.Squash = NumberSequence.new(-2.4)
		accent.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.24),
			NumberSequenceKeypoint.new(0.45, 0.56),
			NumberSequenceKeypoint.new(1, 0),
		})
		accent.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(154, 222, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(238, 248, 255)),
		})
		accent.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.4),
			NumberSequenceKeypoint.new(0.3, 0.06),
			NumberSequenceKeypoint.new(1, 1),
		})
	end
end

local function ensureSurgeVfx()
	if surgeVfxPart and surgeVfxPart.Parent then
		return
	end

	local part = Instance.new("Part")
	part.Name = "GlowtideSurgeVFX"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(64, 0.2, 64)

	local motes = Instance.new("ParticleEmitter")
	motes.Name = "GlowtideMotesEmitter"
	motes.Enabled = false
	motes.Rate = 48
	motes.Parent = part

	local accent = Instance.new("ParticleEmitter")
	accent.Name = "SurgeAccentEmitter"
	accent.Enabled = false
	accent.Rate = 20
	accent.Parent = part

	surgeVfxPart = part
	surgeMotesEmitter = motes
	surgeAccentEmitter = accent
	lastAppliedMoteEventId = nil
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
	rain.Rate = 95
	rain.Lifetime = NumberRange.new(0.75, 1.05)
	rain.Speed = NumberRange.new(34, 42)
	rain.EmissionDirection = Enum.NormalId.Bottom
	rain.SpreadAngle = Vector2.new(4, 4)
	rain.Size = NumberSequence.new(0.08)
	rain.Squash = NumberSequence.new(-2.4)
	rain.Color = ColorSequence.new(Color3.fromRGB(205, 226, 250))
	rain.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.4),
		NumberSequenceKeypoint.new(1, 0.85),
	})
	rain.Parent = part

	local stormRain = Instance.new("ParticleEmitter")
	stormRain.Name = "StormRainEmitter"
	stormRain.Enabled = false
	stormRain.Rate = 280
	stormRain.Lifetime = NumberRange.new(0.55, 0.85)
	stormRain.Speed = NumberRange.new(54, 68)
	stormRain.EmissionDirection = Enum.NormalId.Bottom
	stormRain.SpreadAngle = Vector2.new(10, 10)
	stormRain.Acceleration = Vector3.new(18, -10, 8)
	stormRain.Size = NumberSequence.new(0.09)
	stormRain.Squash = NumberSequence.new(-3.2)
	stormRain.Color = ColorSequence.new(Color3.fromRGB(175, 204, 240))
	stormRain.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.30),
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

	vfxPart = part
	rainEmitter = rain
	stormRainEmitter = stormRain
	breezeEmitter = breeze
	attachVfxToCamera()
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

function WorldEnvironmentController.GetOceanSnapshot(): OceanEnvironmentSnapshot
	local tideSpec = WorldEnvironmentConfig.TIDES[currentState.tide] or WorldEnvironmentConfig.TIDES.Mid
	local eventSpec = if currentEventState.eventId
		then WorldEventConfig.GetSpec(currentEventState.eventId)
		else nil
	return {
		weather = currentState.weather,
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

	currentEventState = {
		serverTime = payload.serverTime,
		phase = payload.phase,
		eventId = validEventId,
		displayName = if typeof(payload.displayName) == "string" then payload.displayName else nil,
		phaseStartedAt = if isFinite(payload.phaseStartedAt) then payload.phaseStartedAt else payload.serverTime,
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
	local weatherSpec = WorldEnvironmentConfig.WEATHERS[currentState.weather] or WorldEnvironmentConfig.WEATHERS.Clear
	local tideSpec = WorldEnvironmentConfig.TIDES[currentState.tide] or WorldEnvironmentConfig.TIDES.Mid

	local refPos: Vector3? = nil
	local char = localPlayer.Character
	local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if hrp and hrp:IsA("BasePart") then
		refPos = hrp.Position
	elseif workspace.CurrentCamera then
		refPos = workspace.CurrentCamera.CFrame.Position
	end

	local activeEventSpec = WorldEventConfig.GetSpec(currentEventState.eventId) or WorldEventConfig.EVENTS.GlowtideSurge
	local isStormSurgeActive = currentEventState.phase == "Active" and activeEventSpec.ForceSquallVisuals == true
	local isSquall = currentState.weather == "Squall" or isStormSurgeActive
	local outerStorm = if isSquall and refPos
		then WorldEnvironmentConfig.GetOuterStormFactor(refPos.Z)
		else 0
	-- Keep Sunny Island wave safety cozy, while giving StormSurge visible rain/haze/horizon lightning everywhere
	local visualStorm = if isStormSurgeActive then math.max(outerStorm, 0.48) else outerStorm
	local reducedMotion = isReducedMotion()

	local alpha = math.clamp(1 - math.exp(-dt * 2.5), 0, 1)

	local effectiveBrightnessMult = weatherSpec.BrightnessMult
	local effectiveDensityAdd = weatherSpec.DensityAdd
	local effectiveHazeAdd = weatherSpec.HazeAdd
	local effectiveAtmoTint = weatherSpec.AtmosphereTint
	if isSquall then
		local cozySpec = WorldEnvironmentConfig.WEATHERS.LightRain
		effectiveBrightnessMult = cozySpec.BrightnessMult + (weatherSpec.BrightnessMult - cozySpec.BrightnessMult) * visualStorm
		effectiveDensityAdd = cozySpec.DensityAdd + (weatherSpec.DensityAdd - cozySpec.DensityAdd) * visualStorm
		effectiveHazeAdd = cozySpec.HazeAdd + (weatherSpec.HazeAdd - cozySpec.HazeAdd) * visualStorm
		if cozySpec.AtmosphereTint and weatherSpec.AtmosphereTint then
			effectiveAtmoTint = cozySpec.AtmosphereTint:Lerp(weatherSpec.AtmosphereTint, visualStorm)
		end
	end

	if isSquall and visualStorm > 0.25 and not reducedMotion then
		if nextLightningAt == 0 then
			nextLightningAt = nowClock + lightningRng:NextNumber(4, 9)
		elseif nowClock >= nextLightningAt then
			lightningFlashAlpha = visualStorm
			nextLightningAt = nowClock + lightningRng:NextNumber(7, 14)
		end
	else
		nextLightningAt = 0
	end
	lightningFlashAlpha = math.max(0, lightningFlashAlpha - dt / 0.22)

	local targetBrightness = phaseSpec.Brightness * effectiveBrightnessMult + lightningFlashAlpha * 1.8
	local targetAmbient = phaseSpec.Ambient
	local targetOutdoorAmbient = phaseSpec.OutdoorAmbient
	local targetAtmoColor = phaseSpec.AtmosphereColor
	if effectiveAtmoTint then
		targetAtmoColor = targetAtmoColor:Lerp(effectiveAtmoTint, 0.55)
	end
	if lightningFlashAlpha > 0 then
		targetAtmoColor = targetAtmoColor:Lerp(Color3.fromRGB(210, 226, 255), math.clamp(lightningFlashAlpha * 0.45, 0, 0.45))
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
	local surgeProfile = SURGE_VISUAL_PROFILES[activeEventSpec.Id] or SURGE_VISUAL_PROFILES.GlowtideSurge
	local targetSurgeBlend = if currentEventState.phase == "Active"
		then 1.0
		elseif currentEventState.phase == "Warning" then 0.35
		else 0.0
	local surgeAlpha = math.clamp(1 - math.exp(-dt * 1.1), 0, 1)
	surgeBlend = surgeBlend + (targetSurgeBlend - surgeBlend) * surgeAlpha
	if surgeBlend > 0.001 then
		local lift = if livePhase == "Night" or livePhase == "Dusk"
			then surgeProfile.nightLift
			else surgeProfile.dayLift
		targetBrightness = math.max(0.45, targetBrightness + lift * surgeBlend)
		targetAmbient = targetAmbient:Lerp(activeEventSpec.AmbientTint, surgeProfile.ambientLerp * surgeBlend)
		targetOutdoorAmbient = targetOutdoorAmbient:Lerp(activeEventSpec.AmbientTint, surgeProfile.outdoorLerp * surgeBlend)
		targetAtmoColor = targetAtmoColor:Lerp(activeEventSpec.AtmosphereTint, surgeProfile.atmoLerp * surgeBlend)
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
		local targetBloom = baseBloomIntensity + surgeProfile.bloomAdd * surgeBlend
		bloomEffect.Intensity = bloomEffect.Intensity + (targetBloom - bloomEffect.Intensity) * alpha
	end

	local atmo = ensureAtmosphere()
	if not capturedBaseAtmo then
		capturedBaseAtmo = true
		baseAtmoDecay = atmo.Decay
		baseAtmoOffset = atmo.Offset
	end

	local targetDensity = math.clamp(phaseSpec.AtmosphereDensity + effectiveDensityAdd, 0, 1)
	local targetHaze = math.clamp(phaseSpec.AtmosphereHaze + effectiveHazeAdd, 0, 10)
	local targetAtmoDecay = baseAtmoDecay
	local targetAtmoOffset = baseAtmoOffset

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
		else alpha

	Lighting.Brightness = Lighting.Brightness + (targetBrightness - Lighting.Brightness) * envAlpha
	Lighting.Ambient = Lighting.Ambient:Lerp(targetAmbient, envAlpha)
	Lighting.OutdoorAmbient = Lighting.OutdoorAmbient:Lerp(targetOutdoorAmbient, envAlpha)

	atmo.Color = atmo.Color:Lerp(targetAtmoColor, envAlpha)
	atmo.Decay = atmo.Decay:Lerp(targetAtmoDecay, envAlpha)
	atmo.Density = atmo.Density + (targetDensity - atmo.Density) * envAlpha
	atmo.Haze = atmo.Haze + (targetHaze - atmo.Haze) * envAlpha
	atmo.Offset = atmo.Offset + (targetAtmoOffset - atmo.Offset) * envAlpha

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
			if surgeBlend > 0.001 then
				targetColor = targetColor:Lerp(activeEventSpec.WaterTint, math.clamp(surgeWave * surgeBlend, 0, surgeProfile.waterLerpMax))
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

	-- Track camera with weather & Ocean Surge surface emitters (offset forward along look vector)
	ensureWeatherVfx()
	ensureSurgeVfx()
	local cam = workspace.CurrentCamera
	if cam then
		attachVfxToCamera()
		local camPos = cam.CFrame.Position
		if vfxPart then
			vfxPart.CFrame = CFrame.new(camPos + Vector3.new(0, 26, 0))
		end
		if surgeVfxPart then
			local look = cam.CFrame.LookVector
			local flatLook = Vector3.new(look.X, 0, look.Z)
			local forward = if flatLook.Magnitude > 0.01 then flatLook.Unit * 26 else Vector3.zero
			surgeVfxPart.CFrame = CFrame.new(Vector3.new(camPos.X + forward.X, 0.45, camPos.Z + forward.Z))
		end
	end
	if surgeMotesEmitter and surgeAccentEmitter then
		if (currentEventState.phase == "Active" or currentEventState.phase == "Warning") and not cameraUnderwater then
			if lastAppliedMoteEventId ~= activeEventSpec.Id then
				lastAppliedMoteEventId = activeEventSpec.Id
				applySurgeEmitterProfile(activeEventSpec)
			end
			local qualityScale = getQualityRateScale() * (if reducedMotion then 0.45 else 1.0)
			local phaseScale = if currentEventState.phase == "Active" then 1.0 else 0.35
			local totalScale = qualityScale * phaseScale
			surgeMotesEmitter.Enabled = true
			surgeAccentEmitter.Enabled = not reducedMotion
			surgeMotesEmitter.Rate = math.max(6, math.floor(surgeProfile.primaryRate * totalScale + 0.5))
			surgeAccentEmitter.Rate = math.max(4, math.floor(surgeProfile.accentRate * totalScale + 0.5))
		else
			surgeMotesEmitter.Enabled = false
			surgeAccentEmitter.Enabled = false
		end
	end
	if rainEmitter then
		rainEmitter.Enabled = (currentState.weather == "LightRain") or (isSquall and visualStorm < 0.35)
		if rainEmitter.Enabled then
			rainEmitter.Rate = if isSquall then 120 else 95
		end
	end
	if stormRainEmitter then
		stormRainEmitter.Enabled = isSquall and visualStorm >= 0.35
		if stormRainEmitter.Enabled then
			local rainScale = getQualityRateScale() * (if reducedMotion then 0.55 else 1.0)
			stormRainEmitter.Rate = math.max(60, math.floor((145 + 145 * visualStorm) * rainScale))
		end
	end
	if breezeEmitter then
		breezeEmitter.Enabled = (currentState.weather == "Breezy")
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
	ensureWeatherVfx()
	ensureSurgeVfx()

	table.insert(connections, RunService.RenderStepped:Connect(onRenderStepped))
end

return WorldEnvironmentController
