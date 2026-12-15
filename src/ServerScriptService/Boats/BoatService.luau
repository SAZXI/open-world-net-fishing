--!strict
--[[
	Server-side Boat assembly, spawning/despawning at BoatSpawnMarker,
	non-flipping buoyancy & orientation constraints, network ownership handoff,
	and BuyBoat / EquipBoat / SpawnBoat / DespawnBoat validation.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BoatConfig = require(Shared:WaitForChild("BoatConfig"))
local CosmeticsConfig = require(Shared:WaitForChild("CosmeticsConfig"))
local ZoneMapConfig = require(Shared:WaitForChild("ZoneMapConfig"))
local PlayerInventoryService = require(
	ServerScriptService:WaitForChild("Economy"):WaitForChild("PlayerInventoryService")
)

export type BoatRemotes = {
	BuyBoat: RemoteEvent,
	EquipBoat: RemoteEvent,
	SpawnBoat: RemoteEvent,
	DespawnBoat: RemoteEvent,
	FastTravelDock: RemoteEvent,
	TeleportNearestShop: RemoteEvent,
	BoatActionResult: RemoteEvent,
}

export type BoatServiceHooks = {
	onBeforeFastTravel: ((Player) -> ())?,
	onBeforeBoatDespawn: ((Player) -> ())?,
}

local ACTIVE_BOATS_FOLDER = "ActiveBoats"
local BUY_DEBOUNCE_SECONDS = 0.3
local SPAWN_DEBOUNCE_SECONDS = 0.5
local FORWARD_CLEARANCE_STEPS = { 0, 6, 14 }
local LATERAL_CLEARANCE_MULTIPLIERS = { 0, 1, -1, 2, -2, 3 }
local BOAT_MOVEMENT_SAMPLE_SECONDS = 0.5
local BOAT_MOVEMENT_SPEED_MULTIPLIER = 1.8
local BOAT_MOVEMENT_SPEED_SLACK = 14
local BOAT_VERTICAL_SPEED_LIMIT = 36
-- Playable 3,600 x 4,400 open-world ocean bounds from ZoneMapConfig (X[-1100..2500], Z[-4320..80])
-- inside the 4,400 x 5,200 tiled OceanDeepBackdrop; keep boats within the playable sea and near water level.
local BOAT_WORLD_MIN_X = ZoneMapConfig.WORLD_MIN_X
local BOAT_WORLD_MAX_X = ZoneMapConfig.WORLD_MAX_X
local BOAT_WORLD_MIN_Z = ZoneMapConfig.WORLD_MIN_Z
local BOAT_WORLD_MAX_Z = ZoneMapConfig.WORLD_MAX_Z
local BOAT_WORLD_MIN_Y = -20
local BOAT_WORLD_MAX_Y = 30

local BoatService = {}

type BoatMovementSample = {
	position: Vector3,
	safePivot: CFrame,
	sampledAt: number,
}

local remotes: BoatRemotes
local beforeFastTravelHook: ((Player) -> ())? = nil
local beforeBoatDespawnHook: ((Player) -> ())? = nil
local activeBoatsFolder: Folder
local activeBoatsByPlayer: { [Player]: Model } = {}
local lastBuyAt: { [Player]: number } = {}
local lastSpawnAt: { [Player]: number } = {}
local lastFastTravelAt: { [Player]: number } = {}
local lastShopTeleportAt: { [Player]: number } = {}
local boatAttrConnections: { [Player]: { RBXScriptConnection } } = {}
local boatMovementSamples: { [Player]: BoatMovementSample } = {}
local movementMonitorConnection: RBXScriptConnection? = nil

local function getBoatSpeedLimit(boatModel: Model): number
	local boatId = boatModel:GetAttribute("BoatId")
	local spec = if typeof(boatId) == "string" then BoatConfig.Get(boatId) else nil
	if not spec then return BOAT_MOVEMENT_SPEED_SLACK end
	local speedAttr = boatModel:GetAttribute("EffectiveTopSpeed")
	local topSpeed = if typeof(speedAttr) == "number" and speedAttr > 0 then speedAttr else spec.TopSpeed
	return topSpeed * BOAT_MOVEMENT_SPEED_MULTIPLIER + BOAT_MOVEMENT_SPEED_SLACK
end

local function isOutOfWorldBounds(pos: Vector3): boolean
	return pos.X ~= pos.X
		or pos.Y ~= pos.Y
		or pos.Z ~= pos.Z
		or pos.X < BOAT_WORLD_MIN_X
		or pos.X > BOAT_WORLD_MAX_X
		or pos.Z < BOAT_WORLD_MIN_Z
		or pos.Z > BOAT_WORLD_MAX_Z
		or pos.Y < BOAT_WORLD_MIN_Y
		or pos.Y > BOAT_WORLD_MAX_Y
end

local function monitorBoatMovement()
	local now = os.clock()
	for player, boatModel in pairs(activeBoatsByPlayer) do
		local hull = boatModel.PrimaryPart
		if not boatModel.Parent or not hull then
			boatMovementSamples[player] = nil
			continue
		end

		local sample = boatMovementSamples[player]
		if not sample then
			boatMovementSamples[player] = {
				position = hull.Position,
				safePivot = boatModel:GetPivot(),
				sampledAt = now,
			}
			continue
		end
		if now - sample.sampledAt < BOAT_MOVEMENT_SAMPLE_SECONDS then continue end

		local elapsed = math.max(now - sample.sampledAt, 0.05)
		local displacement = hull.Position - sample.position
		local horizontalSpeed = Vector2.new(displacement.X, displacement.Z).Magnitude / elapsed
		local verticalSpeed = math.abs(displacement.Y) / elapsed
		local outOfBounds = isOutOfWorldBounds(hull.Position)
		local exceededMovementLimit = outOfBounds
			or horizontalSpeed > getBoatSpeedLimit(boatModel)
			or verticalSpeed > BOAT_VERTICAL_SPEED_LIMIT

		if exceededMovementLimit then
			local reason = if outOfBounds then "out-of-bounds position" else "implausible movement"
			warn(string.format("[BoatService] Corrected %s for %s", reason, player.Name))
			boatModel:PivotTo(sample.safePivot)
			local correctedHull = boatModel.PrimaryPart
			if correctedHull then
				correctedHull.AssemblyLinearVelocity = Vector3.zero
				correctedHull.AssemblyAngularVelocity = Vector3.zero
				pcall(function()
					correctedHull:SetNetworkOwner(nil)
				end)
				task.delay(0.5, function()
					if activeBoatsByPlayer[player] ~= boatModel or not boatModel.Parent then return end
					local driverSeat = boatModel:FindFirstChild("DriverSeat")
					local occupant = if driverSeat and driverSeat:IsA("VehicleSeat") then driverSeat.Occupant else nil
					local occupantPlayer = if occupant and occupant.Parent then Players:GetPlayerFromCharacter(occupant.Parent) else nil
					if occupantPlayer == player and boatModel.PrimaryPart then
						pcall(function()
							(boatModel.PrimaryPart :: BasePart):SetNetworkOwner(player)
						end)
					end
				end)
			end
			local correctedPosition = if boatModel.PrimaryPart then boatModel.PrimaryPart.Position else sample.position
			boatMovementSamples[player] = {
				position = correctedPosition,
				safePivot = sample.safePivot,
				sampledAt = now,
			}
		else
			boatMovementSamples[player] = {
				position = hull.Position,
				safePivot = boatModel:GetPivot(),
				sampledAt = now,
			}
		end
	end
end

local function applyBoatUpgradeAttributes(boatModel: Model, player: Player, spec: BoatConfig.BoatSpec)
	local speedMult, turnMult = PlayerInventoryService.GetBoatDriveMultipliers(player, spec.Id)
	local engineLv = PlayerInventoryService.GetBoatUpgradeLevel(player, spec.Id, "Engine")
	boatModel:SetAttribute("EffectiveTopSpeed", math.floor(spec.TopSpeed * speedMult * 1000 + 0.5) / 1000)
	boatModel:SetAttribute("EffectiveReverseSpeed", math.floor(spec.ReverseSpeed * speedMult * 1000 + 0.5) / 1000)
	boatModel:SetAttribute("EffectiveTurnRate", math.floor(spec.TurnRate * turnMult * 1000 + 0.5) / 1000)
	boatModel:SetAttribute("EngineUpgradeLevel", engineLv)
end

local function ensureActiveBoatsFolder(): Folder
	if activeBoatsFolder and activeBoatsFolder.Parent then
		return activeBoatsFolder
	end
	local existing = workspace:FindFirstChild(ACTIVE_BOATS_FOLDER)
	if existing and existing:IsA("Folder") then
		activeBoatsFolder = existing
		return activeBoatsFolder
	end
	local folder = Instance.new("Folder")
	folder.Name = ACTIVE_BOATS_FOLDER
	folder.Parent = workspace
	activeBoatsFolder = folder
	return folder
end

local function getAlivePlayerPos(player: Player): Vector3?
	local char = player.Character
	if not char then
		return nil
	end
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not hrp or not hrp:IsA("BasePart") then
		return nil
	end
	return hrp.Position
end

local function getRegisteredBoatDocks(): { Instance }
	local docks: { Instance } = {}
	local seen: { [Instance]: boolean } = {}

	local function register(inst: Instance?)
		if inst and (inst:IsA("Model") or inst:IsA("Folder")) and not seen[inst] then
			seen[inst] = true
			table.insert(docks, inst)
		end
	end

	local sunny = workspace:FindFirstChild("SunnyIsland")
	local reserved = sunny and sunny:FindFirstChild("ReservedPads")
	register(reserved and reserved:FindFirstChild("BoatDockPad"))

	local harbor = workspace:FindFirstChild("LanternHarbor")
	register(harbor and harbor:FindFirstChild("HarborBoatDock"))

	for _, tagged in ipairs(CollectionService:GetTagged("BoatDock")) do
		register(tagged)
	end

	return docks
end

local function getDockAnchor(dock: Instance): BasePart?
	local sign = dock:FindFirstChild("BoatDockSign")
	if sign then
		if sign:IsA("Model") then
			if sign.PrimaryPart then
				return sign.PrimaryPart
			end
			local signPart = sign:FindFirstChildWhichIsA("BasePart")
			if signPart then
				return signPart
			end
		elseif sign:IsA("BasePart") then
			return sign
		end
	end

	local pier = dock:FindFirstChild("BoatPier")
	if pier and pier:IsA("BasePart") then
		return pier
	end

	local pad = dock:FindFirstChild("BoatDockPad")
	if pad and pad:IsA("BasePart") then
		return pad
	end

	if dock:IsA("Model") and dock.PrimaryPart then
		return dock.PrimaryPart
	end

	return dock:FindFirstChildWhichIsA("BasePart")
end

local function ensureBoatDockPrompts()
	for _, dock in ipairs(getRegisteredBoatDocks()) do
		if not dock:FindFirstChild("BoatDockPrompt", true) then
			local anchor = getDockAnchor(dock)
			if anchor then
				local harbor = workspace:FindFirstChild("LanternHarbor")
				local isHarborDock = harbor ~= nil and dock:IsDescendantOf(harbor)
				local prompt = Instance.new("ProximityPrompt")
				prompt.Name = "BoatDockPrompt"
				prompt.ActionText = "Boat Dock"
				prompt.ObjectText = if isHarborDock then "Lantern Harbor Dock" else "Sunny Island Marina"
				prompt.HoldDuration = 0
				prompt.MaxActivationDistance = 10
				prompt.RequiresLineOfSight = false
				prompt.Parent = anchor
			end
		end
	end
end

local function weldChildToHull(hull: BasePart, part: BasePart)
	part.Anchored = false
	part.Massless = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = hull
	weld.Part1 = part
	weld.Parent = part
end

local function makeTrimPart(
	model: Model,
	hull: BasePart,
	name: string,
	size: Vector3,
	offsetCF: CFrame,
	color: Color3,
	material: Enum.Material?,
	canCollide: boolean?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = hull.CFrame * offsetCF
	p.Color = color
	p.Material = material or Enum.Material.Wood
	p.CanCollide = if canCollide ~= nil then canCollide else true
	p.Parent = model
	weldChildToHull(hull, p)
	return p
end

local function getDefaultBoatColors(boatId: string): (Color3, Color3, Color3, Enum.Material)
	if boatId == "Dinghy" then
		return Color3.fromRGB(236, 234, 224),
			Color3.fromRGB(48, 96, 154),
			Color3.fromRGB(196, 166, 128),
			Enum.Material.SmoothPlastic
	elseif boatId == "Sailboat" then
		return Color3.fromRGB(240, 244, 248),
			Color3.fromRGB(44, 132, 154),
			Color3.fromRGB(192, 156, 112),
			Enum.Material.SmoothPlastic
	elseif boatId == "FishingSkiff" then
		return Color3.fromRGB(66, 118, 112),
			Color3.fromRGB(156, 108, 66),
			Color3.fromRGB(172, 146, 114),
			Enum.Material.SmoothPlastic
	elseif boatId == "Trawler" then
		return Color3.fromRGB(186, 78, 62),
			Color3.fromRGB(54, 62, 74),
			Color3.fromRGB(162, 128, 92),
			Enum.Material.SmoothPlastic
	elseif boatId == "LanternGalleon" then
		return Color3.fromRGB(88, 52, 34),
			Color3.fromRGB(218, 172, 76),
			Color3.fromRGB(146, 102, 64),
			Enum.Material.WoodPlanks
	end
	return Color3.fromRGB(148, 98, 56),
		Color3.fromRGB(108, 68, 38),
		Color3.fromRGB(168, 120, 74),
		Enum.Material.WoodPlanks
end

local function buildBoatModel(owner: Player, spec: BoatConfig.BoatSpec, spawnCFrame: CFrame): Model
	local model = Instance.new("Model")
	model.Name = string.format("%s_%d", spec.Id, owner.UserId)
	model:SetAttribute("OwnerUserId", owner.UserId)
	model:SetAttribute("BoatId", spec.Id)

	local isDinghy = spec.Id == "Dinghy"
	local hullColor, trimColor, deckColor, hullMat = getDefaultBoatColors(spec.Id)

	local hull = Instance.new("Part")
	hull.Name = "Hull"
	hull.Size = Vector3.new(spec.HullWidth, spec.HullHeight, spec.HullLength)
	hull.CFrame = spawnCFrame
	hull.Anchored = false
	hull.CanCollide = true
	hull.Color = hullColor
	hull.Material = hullMat
	hull.CustomPhysicalProperties = PhysicalProperties.new(0.6, 0.25, 0, 1, 1)
	hull.TopSurface = Enum.SurfaceType.Smooth
	hull.BottomSurface = Enum.SurfaceType.Smooth
	hull.Parent = model
	model.PrimaryPart = hull

	-- Bow prow wedge (pointing -Z)
	local bow = Instance.new("WedgePart")
	bow.Name = "Bow"
	bow.Size = Vector3.new(spec.HullWidth * 0.88, spec.HullHeight, 2.4)
	bow.CFrame = hull.CFrame
		* CFrame.new(0, 0, -spec.HullLength * 0.5 - 1.1)
		* CFrame.Angles(0, 0, math.rad(180))
	bow.Color = hullColor
	bow.Material = hull.Material
	bow.CanCollide = true
	bow.Parent = model
	weldChildToHull(hull, bow)

	-- Gunwales (side rails) & transom
	local halfW = spec.HullWidth * 0.5 - 0.22
	makeTrimPart(model, hull, "PortRail", Vector3.new(0.45, 0.9, spec.HullLength), CFrame.new(-halfW, spec.HullHeight * 0.5 + 0.45, 0), trimColor)
	makeTrimPart(model, hull, "StarboardRail", Vector3.new(0.45, 0.9, spec.HullLength), CFrame.new(halfW, spec.HullHeight * 0.5 + 0.45, 0), trimColor)
	makeTrimPart(model, hull, "SternRail", Vector3.new(spec.HullWidth, 0.9, 0.45), CFrame.new(0, spec.HullHeight * 0.5 + 0.45, spec.HullLength * 0.5 - 0.22), trimColor)

	-- Floorboard deck insert
	makeTrimPart(model, hull, "FloorDeck", Vector3.new(spec.HullWidth - 0.9, 0.16, spec.HullLength - 0.9), CFrame.new(0, spec.HullHeight * 0.5 + 0.08, 0), deckColor, Enum.Material.WoodPlanks)

	-- Driver VehicleSeat (Wheel physics disabled; controlled via LinearVelocity / AngularVelocity)
	local driverZ = if spec.Id == "LanternGalleon"
		then 5.8
		elseif spec.Id == "Trawler" then 4.2
		elseif spec.Id == "Sailboat" or spec.Id == "FishingSkiff" then 3.2
		elseif isDinghy then 1.8
		else 1.2
	local driverSeat = Instance.new("VehicleSeat")
	driverSeat.Name = "DriverSeat"
	driverSeat.Size = Vector3.new(2.0, 0.55, 1.8)
	driverSeat.CFrame = hull.CFrame * CFrame.new(0, spec.HullHeight * 0.5 + 0.42, driverZ)
	driverSeat.Color = if spec.Id == "Rowboat" then Color3.fromRGB(122, 82, 48) else Color3.fromRGB(54, 72, 96)
	driverSeat.Material = Enum.Material.SmoothPlastic
	driverSeat.HeadsUpDisplay = false
	driverSeat.MaxSpeed = 0
	driverSeat.Torque = 0
	driverSeat.TurnSpeed = 0
	driverSeat.Parent = model
	weldChildToHull(hull, driverSeat)

	-- Passenger bench & seats
	if spec.Id == "Sailboat" then
		makeTrimPart(model, hull, "ForwardBench", Vector3.new(spec.HullWidth - 1.2, 0.35, 2.0), CFrame.new(0, spec.HullHeight * 0.5 + 0.35, -3.4), deckColor)
		local seatOffsets = {
			Vector3.new(-1.5, spec.HullHeight * 0.5 + 0.55, -3.4),
			Vector3.new(1.5, spec.HullHeight * 0.5 + 0.55, -3.4),
			Vector3.new(0, spec.HullHeight * 0.5 + 0.55, -0.4),
		}
		for idx, off in ipairs(seatOffsets) do
			local pSeat = Instance.new("Seat")
			pSeat.Name = "PassengerSeat_" .. tostring(idx)
			pSeat.Size = Vector3.new(1.8, 0.4, 1.6)
			pSeat.CFrame = hull.CFrame * CFrame.new(off)
			pSeat.Color = Color3.fromRGB(54, 72, 96)
			pSeat.Material = Enum.Material.SmoothPlastic
			pSeat.Parent = model
			weldChildToHull(hull, pSeat)
		end

		makeTrimPart(model, hull, "Mast", Vector3.new(0.4, 11.5, 0.4), CFrame.new(0, spec.HullHeight * 0.5 + 5.75, -1.5), Color3.fromRGB(168, 128, 86), Enum.Material.Wood, false)
		local sail = makeTrimPart(model, hull, "MainSail", Vector3.new(0.18, 8.2, 5.4), CFrame.new(0, spec.HullHeight * 0.5 + 6.8, 1.2), Color3.fromRGB(250, 245, 230), Enum.Material.Fabric, false)
		sail.Transparency = 0.05
	elseif spec.Id == "FishingSkiff" then
		makeTrimPart(model, hull, "ForwardDeck", Vector3.new(spec.HullWidth - 1.2, 0.35, 2.2), CFrame.new(0, spec.HullHeight * 0.5 + 0.35, -4.0), deckColor)
		local seatOffsets = {
			Vector3.new(-1.8, spec.HullHeight * 0.5 + 0.55, -4.0),
			Vector3.new(1.8, spec.HullHeight * 0.5 + 0.55, -4.0),
			Vector3.new(0, spec.HullHeight * 0.5 + 0.55, -1.0),
		}
		for idx, off in ipairs(seatOffsets) do
			local pSeat = Instance.new("Seat")
			pSeat.Name = "PassengerSeat_" .. tostring(idx)
			pSeat.Size = Vector3.new(1.8, 0.4, 1.6)
			pSeat.CFrame = hull.CFrame * CFrame.new(off)
			pSeat.Color = Color3.fromRGB(54, 72, 96)
			pSeat.Material = Enum.Material.SmoothPlastic
			pSeat.Parent = model
			weldChildToHull(hull, pSeat)
		end

		makeTrimPart(model, hull, "HelmConsole", Vector3.new(2.2, 2.2, 1.2), CFrame.new(0, spec.HullHeight * 0.5 + 1.25, 1.4), Color3.fromRGB(224, 232, 236), Enum.Material.SmoothPlastic, false)
		local consoleGlass = makeTrimPart(model, hull, "Windshield", Vector3.new(2.0, 1.0, 0.16), CFrame.new(0, spec.HullHeight * 0.5 + 2.6, 1.1) * CFrame.Angles(math.rad(15), 0, 0), Color3.fromRGB(180, 232, 255), Enum.Material.Glass, false)
		consoleGlass.Transparency = 0.45
		makeTrimPart(model, hull, "PortOutboard", Vector3.new(0.9, 1.5, 1.0), CFrame.new(-1.3, spec.HullHeight * 0.5 + 0.7, spec.HullLength * 0.5 + 0.45), Color3.fromRGB(48, 56, 68), Enum.Material.Metal, false)
		makeTrimPart(model, hull, "StarboardOutboard", Vector3.new(0.9, 1.5, 1.0), CFrame.new(1.3, spec.HullHeight * 0.5 + 0.7, spec.HullLength * 0.5 + 0.45), Color3.fromRGB(48, 56, 68), Enum.Material.Metal, false)
	elseif spec.Id == "Trawler" then
		makeTrimPart(model, hull, "ForwardDeck", Vector3.new(spec.HullWidth - 1.4, 0.35, 3.0), CFrame.new(0, spec.HullHeight * 0.5 + 0.35, -5.8), deckColor)
		local seatOffsets = {
			Vector3.new(-2.2, spec.HullHeight * 0.5 + 0.55, -5.8),
			Vector3.new(2.2, spec.HullHeight * 0.5 + 0.55, -5.8),
			Vector3.new(-2.2, spec.HullHeight * 0.5 + 0.55, -1.6),
			Vector3.new(2.2, spec.HullHeight * 0.5 + 0.55, -1.6),
		}
		for idx, off in ipairs(seatOffsets) do
			local pSeat = Instance.new("Seat")
			pSeat.Name = "PassengerSeat_" .. tostring(idx)
			pSeat.Size = Vector3.new(1.8, 0.4, 1.6)
			pSeat.CFrame = hull.CFrame * CFrame.new(off)
			pSeat.Color = Color3.fromRGB(54, 62, 74)
			pSeat.Material = Enum.Material.SmoothPlastic
			pSeat.Parent = model
			weldChildToHull(hull, pSeat)
		end

		makeTrimPart(model, hull, "Pilothouse", Vector3.new(4.2, 3.6, 3.8), CFrame.new(0, spec.HullHeight * 0.5 + 1.9, 1.6), Color3.fromRGB(236, 232, 224), Enum.Material.SmoothPlastic, false)
		local cabinGlass = makeTrimPart(model, hull, "PilothouseWindow", Vector3.new(4.3, 1.2, 2.2), CFrame.new(0, spec.HullHeight * 0.5 + 2.5, 1.4), Color3.fromRGB(168, 224, 248), Enum.Material.Glass, false)
		cabinGlass.Transparency = 0.45
		makeTrimPart(model, hull, "PortGantry", Vector3.new(0.45, 5.2, 0.45), CFrame.new(-3.2, spec.HullHeight * 0.5 + 2.6, spec.HullLength * 0.5 - 1.2), Color3.fromRGB(72, 80, 92), Enum.Material.Metal, false)
		makeTrimPart(model, hull, "StarboardGantry", Vector3.new(0.45, 5.2, 0.45), CFrame.new(3.2, spec.HullHeight * 0.5 + 2.6, spec.HullLength * 0.5 - 1.2), Color3.fromRGB(72, 80, 92), Enum.Material.Metal, false)
	elseif spec.Id == "LanternGalleon" then
		makeTrimPart(model, hull, "ForeDeck", Vector3.new(spec.HullWidth - 1.6, 0.35, 3.6), CFrame.new(0, spec.HullHeight * 0.5 + 0.35, -7.2), deckColor, Enum.Material.WoodPlanks)
		local seatOffsets = {
			Vector3.new(-2.6, spec.HullHeight * 0.5 + 0.55, -7.2),
			Vector3.new(2.6, spec.HullHeight * 0.5 + 0.55, -7.2),
			Vector3.new(-2.6, spec.HullHeight * 0.5 + 0.55, -2.5),
			Vector3.new(2.6, spec.HullHeight * 0.5 + 0.55, -2.5),
			Vector3.new(0, spec.HullHeight * 0.5 + 0.55, 1.4),
		}
		for idx, off in ipairs(seatOffsets) do
			local pSeat = Instance.new("Seat")
			pSeat.Name = "PassengerSeat_" .. tostring(idx)
			pSeat.Size = Vector3.new(1.8, 0.4, 1.6)
			pSeat.CFrame = hull.CFrame * CFrame.new(off)
			pSeat.Color = Color3.fromRGB(118, 72, 42)
			pSeat.Material = Enum.Material.SmoothPlastic
			pSeat.Parent = model
			weldChildToHull(hull, pSeat)
		end

		makeTrimPart(model, hull, "ForeMast", Vector3.new(0.5, 13.5, 0.5), CFrame.new(0, spec.HullHeight * 0.5 + 6.75, -4.6), Color3.fromRGB(132, 90, 56), Enum.Material.Wood, false)
		makeTrimPart(model, hull, "MainMast", Vector3.new(0.55, 16.0, 0.55), CFrame.new(0, spec.HullHeight * 0.5 + 8.0, 1.8), Color3.fromRGB(132, 90, 56), Enum.Material.Wood, false)
		local foreSail = makeTrimPart(model, hull, "ForeSail", Vector3.new(5.8, 8.5, 0.2), CFrame.new(0, spec.HullHeight * 0.5 + 7.8, -4.3), Color3.fromRGB(252, 244, 224), Enum.Material.Fabric, false)
		foreSail.Transparency = 0.05
		local mainSail = makeTrimPart(model, hull, "MainSail", Vector3.new(6.8, 10.2, 0.22), CFrame.new(0, spec.HullHeight * 0.5 + 9.0, 2.1), Color3.fromRGB(252, 244, 224), Enum.Material.Fabric, false)
		mainSail.Transparency = 0.05

		for _, lanternInfo in ipairs({
			{ name = "PortBowLantern", x = -spec.HullWidth * 0.36 },
			{ name = "StarboardBowLantern", x = spec.HullWidth * 0.36 },
		}) do
			local bowLantern = makeTrimPart(
				model,
				hull,
				lanternInfo.name,
				Vector3.new(0.85, 1.0, 0.85),
				CFrame.new(lanternInfo.x, spec.HullHeight * 0.5 + 1.45, -spec.HullLength * 0.5 - 0.15),
				Color3.fromRGB(255, 214, 122),
				Enum.Material.Neon,
				false
			)
			local lanternLight = Instance.new("PointLight")
			lanternLight.Color = Color3.fromRGB(255, 204, 118)
			lanternLight.Brightness = 2.2
			lanternLight.Range = 28
			lanternLight.Parent = bowLantern
		end
	elseif isDinghy then
		makeTrimPart(model, hull, "ForwardBench", Vector3.new(spec.HullWidth - 1.0, 0.35, 1.8), CFrame.new(0, spec.HullHeight * 0.5 + 0.35, -2.5), deckColor)
		for idx, sx in ipairs({ -1.3, 1.3 }) do
			local pSeat = Instance.new("Seat")
			pSeat.Name = "PassengerSeat_" .. tostring(idx)
			pSeat.Size = Vector3.new(1.8, 0.4, 1.6)
			pSeat.CFrame = hull.CFrame * CFrame.new(sx, spec.HullHeight * 0.5 + 0.55, -2.5)
			pSeat.Color = Color3.fromRGB(54, 72, 96)
			pSeat.Material = Enum.Material.SmoothPlastic
			pSeat.Parent = model
			weldChildToHull(hull, pSeat)
		end

		-- Bow windshield & compact outboard motor
		local windshield = makeTrimPart(model, hull, "Windshield", Vector3.new(spec.HullWidth - 1.2, 1.1, 0.2), CFrame.new(0, spec.HullHeight * 0.5 + 1.2, -0.8) * CFrame.Angles(math.rad(18), 0, 0), Color3.fromRGB(180, 232, 255), Enum.Material.Glass, false)
		windshield.Transparency = 0.45
		makeTrimPart(model, hull, "OutboardMotor", Vector3.new(1.1, 1.4, 1.0), CFrame.new(0, spec.HullHeight * 0.5 + 0.65, spec.HullLength * 0.5 + 0.45), Color3.fromRGB(48, 56, 68), Enum.Material.Metal)
	else
		makeTrimPart(model, hull, "BowBench", Vector3.new(spec.HullWidth - 1.0, 0.35, 1.8), CFrame.new(0, spec.HullHeight * 0.5 + 0.35, -2.2), deckColor)
		local pSeat = Instance.new("Seat")
		pSeat.Name = "PassengerSeat_1"
		pSeat.Size = Vector3.new(2.0, 0.4, 1.6)
		pSeat.CFrame = hull.CFrame * CFrame.new(0, spec.HullHeight * 0.5 + 0.55, -2.2)
		pSeat.Color = Color3.fromRGB(122, 82, 48)
		pSeat.Material = Enum.Material.SmoothPlastic
		pSeat.Parent = model
		weldChildToHull(hull, pSeat)

		-- Decorative side oars
		makeTrimPart(model, hull, "PortOar", Vector3.new(0.2, 0.2, 5.2), CFrame.new(-halfW - 0.15, spec.HullHeight * 0.5 + 0.95, 0.3) * CFrame.Angles(0, math.rad(10), 0), Color3.fromRGB(196, 152, 96), Enum.Material.Wood, false)
		makeTrimPart(model, hull, "StarboardOar", Vector3.new(0.2, 0.2, 5.2), CFrame.new(halfW + 0.15, spec.HullHeight * 0.5 + 0.95, 0.3) * CFrame.Angles(0, math.rad(-10), 0), Color3.fromRGB(196, 152, 96), Enum.Material.Wood, false)
	end

	-- Non-flipping constraint rig on Hull.RootAttachment
	local rootAtt = Instance.new("Attachment")
	rootAtt.Name = "RootAttachment"
	rootAtt.Axis = Vector3.yAxis
	rootAtt.SecondaryAxis = Vector3.xAxis
	rootAtt.Parent = hull

	local alignPos = Instance.new("AlignPosition")
	alignPos.Name = "WaterBuoyancy"
	alignPos.Mode = Enum.PositionAlignmentMode.OneAttachment
	alignPos.Attachment0 = rootAtt
	alignPos.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	alignPos.MaxAxesForce = Vector3.new(0, 1e6, 0)
	alignPos.Position = Vector3.new(0, BoatConfig.WATER_SURFACE_Y + spec.FloatHeight, 0)
	alignPos.Responsiveness = 20
	alignPos.Parent = hull

	local alignOrient = Instance.new("AlignOrientation")
	alignOrient.Name = "AntiFlipStabilizer"
	alignOrient.Mode = Enum.OrientationAlignmentMode.OneAttachment
	alignOrient.Attachment0 = rootAtt
	alignOrient.PrimaryAxisOnly = true
	alignOrient.CFrame = CFrame.fromMatrix(Vector3.zero, Vector3.yAxis, Vector3.zAxis)
	alignOrient.MaxTorque = 1e6
	alignOrient.Responsiveness = 40
	alignOrient.Parent = hull

	local boatMass = hull.AssemblyMass

	local linearVel = Instance.new("LinearVelocity")
	linearVel.Name = "BoatLinearVelocity"
	linearVel.Attachment0 = rootAtt
	linearVel.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	linearVel.RelativeTo = Enum.ActuatorRelativeTo.World
	linearVel.PrimaryTangentAxis = Vector3.new(1, 0, 0)
	linearVel.SecondaryTangentAxis = Vector3.new(0, 0, 1)
	linearVel.MaxForce = math.max(60000, boatMass * 140)
	linearVel.PlaneVelocity = Vector2.zero
	linearVel.Parent = hull

	local angularVel = Instance.new("AngularVelocity")
	angularVel.Name = "BoatAngularVelocity"
	angularVel.Attachment0 = rootAtt
	angularVel.RelativeTo = Enum.ActuatorRelativeTo.World
	angularVel.MaxTorque = math.max(40000, boatMass * 180)
	angularVel.AngularVelocity = Vector3.zero
	angularVel.Parent = hull

	-- Dynamic NetworkOwnership handoff & non-owner DriverSeat redirect
	local redirectingDriver = false
	driverSeat:GetPropertyChangedSignal("Occupant"):Connect(function()
		if not hull.Parent then
			return
		end
		local occupant = driverSeat.Occupant
		local occupantPlayer = if occupant and occupant.Parent
			then Players:GetPlayerFromCharacter(occupant.Parent)
			else nil

		if occupantPlayer == owner then
			pcall(function()
				hull:SetNetworkOwner(owner)
			end)
		else
			pcall(function()
				hull:SetNetworkOwner(nil)
			end)
			linearVel.PlaneVelocity = Vector2.zero
			angularVel.AngularVelocity = Vector3.zero
			local currentVel = hull.AssemblyLinearVelocity
			hull.AssemblyLinearVelocity = Vector3.new(0, currentVel.Y, 0)
			hull.AssemblyAngularVelocity = Vector3.zero

			if occupant ~= nil and occupantPlayer ~= nil and occupantPlayer ~= owner and not redirectingDriver then
				redirectingDriver = true
				task.defer(function()
					local okRedirect, errRedirect = pcall(function()
						if
							not model.Parent
							or not hull.Parent
							or not driverSeat.Parent
							or not occupant.Parent
							or occupant.Health <= 0
							or driverSeat.Occupant ~= occupant
						then
							return
						end

						occupant.Sit = false
						local seatWeld = driverSeat:FindFirstChild("SeatWeld")
						if seatWeld and seatWeld:IsA("Weld") then
							seatWeld:Destroy()
						end

						local openSeat: Seat? = nil
						for _, child in ipairs(model:GetChildren()) do
							if child:IsA("Seat") and not child:IsA("VehicleSeat") and child.Occupant == nil then
								openSeat = child
								break
							end
						end

						if openSeat then
							task.defer(function()
								if
									openSeat.Parent
									and openSeat.Occupant == nil
									and occupant.Parent
									and occupant.Health > 0
									and occupant.SeatPart == nil
								then
									openSeat:Sit(occupant)
								end
							end)
						end
					end)
					if not okRedirect then
						warn("[BoatService] DriverSeat redirect error: " .. tostring(errRedirect))
					end
					redirectingDriver = false
				end)
			end
		end
	end)

	return model
end

local function applyBoatTrimCosmetic(model: Model, owner: Player, spec: BoatConfig.BoatSpec)
	local hull = model.PrimaryPart
	if not hull then
		return
	end

	local hullColor, trimColor = getDefaultBoatColors(spec.Id)
	local hasLantern = false

	local trimAttr = owner:GetAttribute("EquippedBoatTrim")
	local trimSpec = if typeof(trimAttr) == "string" then CosmeticsConfig.Get(trimAttr) else nil
	if trimSpec and trimSpec.Slot == "boatTrim" then
		hullColor = trimSpec.PrimaryColor
		trimColor = trimSpec.AccentColor or trimColor
		hasLantern = trimSpec.HasBowLantern == true
	end

	for _, name in ipairs({ "Hull", "Bow" }) do
		local part = model:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			part.Color = hullColor
		end
	end
	for _, name in ipairs({ "PortRail", "StarboardRail", "SternRail" }) do
		local part = model:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			part.Color = trimColor
		end
	end

	local existingLantern = model:FindFirstChild("CosmeticBowLantern")
	if existingLantern then
		existingLantern:Destroy()
	end
	if hasLantern then
		local lanternPart = makeTrimPart(
			model,
			hull,
			"CosmeticBowLantern",
			Vector3.new(0.65, 0.75, 0.65),
			CFrame.new(0, spec.HullHeight * 0.5 + 0.6, -spec.HullLength * 0.5 - 0.5),
			Color3.fromRGB(255, 208, 122),
			Enum.Material.Neon,
			false
		)
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 198, 114)
		light.Brightness = 1.6
		light.Range = 22
		light.Parent = lanternPart
	end
end

local function hasSolidSpawnOverlap(candidateCF: CFrame, spec: BoatConfig.BoatSpec, marker: BasePart?): boolean
	local folder = ensureActiveBoatsFolder()
	local exclude: { Instance } = { folder }
	if marker then
		table.insert(exclude, marker)
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character then
			table.insert(exclude, plr.Character)
		end
	end

	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude

	local boxSize = Vector3.new(spec.HullWidth + 1.0, spec.HullHeight + 0.5, spec.HullLength + 3.0)
	local hits = workspace:GetPartBoundsInBox(candidateCF, boxSize, params)
	for _, part in ipairs(hits) do
		if part.CanCollide and not CollectionService:HasTag(part, "Water") then
			return true
		end
	end
	return false
end

local function computeSpawnCFrame(spec: BoatConfig.BoatSpec, dock: Instance?): CFrame
	local targetDock = dock or getRegisteredBoatDocks()[1]
	local marker = targetDock and targetDock:FindFirstChild("BoatSpawnMarker")
	local markerPart = if marker and marker:IsA("BasePart") then marker else nil
	local baseCF: CFrame
	if markerPart then
		local pos = markerPart.Position
		local look = markerPart.CFrame.LookVector
		local flatLook = Vector3.new(look.X, 0, look.Z)
		if flatLook.Magnitude < 1e-4 then
			flatLook = Vector3.new(0, 0, -1)
		else
			flatLook = flatLook.Unit
		end
		local spawnPos = Vector3.new(pos.X, BoatConfig.WATER_SURFACE_Y + spec.FloatHeight, pos.Z)
		baseCF = CFrame.lookAt(spawnPos, spawnPos + flatLook * 50)
	else
		baseCF = CFrame.lookAt(
			Vector3.new(46, BoatConfig.WATER_SURFACE_Y + spec.FloatHeight, -40),
			Vector3.new(46, BoatConfig.WATER_SURFACE_Y + spec.FloatHeight, -90)
		)
	end

	local folder = ensureActiveBoatsFolder()
	local extraForward = math.max(0, (spec.HullLength - 11) * 0.55)
	local spacing = math.max(14, spec.HullWidth + 4.5)

	for _, fwdStep in ipairs(FORWARD_CLEARANCE_STEPS) do
		local fwdOffset = extraForward + fwdStep
		for _, latMult in ipairs(LATERAL_CLEARANCE_MULTIPLIERS) do
			local candidateCF = baseCF * CFrame.new(latMult * spacing, 0, -fwdOffset)
			local blockedByBoat = false
			for _, otherBoat in ipairs(folder:GetChildren()) do
				if otherBoat:IsA("Model") and otherBoat.PrimaryPart then
					if (otherBoat.PrimaryPart.Position - candidateCF.Position).Magnitude < spacing then
						blockedByBoat = true
						break
					end
				end
			end
			if not blockedByBoat and not hasSolidSpawnOverlap(candidateCF, spec, markerPart) then
				return candidateCF
			end
		end
	end

	return baseCF * CFrame.new(0, 0, -(extraForward + 14))
end

local function despawnPlayerBoat(player: Player): boolean
	local existing = activeBoatsByPlayer[player]
	activeBoatsByPlayer[player] = nil
	boatMovementSamples[player] = nil
	if existing and existing.Parent then
		for _, desc in ipairs(existing:GetDescendants()) do
			if desc:IsA("Seat") or desc:IsA("VehicleSeat") then
				local occ = desc.Occupant
				if occ then
					local occChar = occ.Parent
					local occPlayer = if occChar then Players:GetPlayerFromCharacter(occChar) else nil
					if occPlayer and beforeBoatDespawnHook then
						pcall(beforeBoatDespawnHook, occPlayer)
					end
					occ.Sit = false
				end
				local seatWeld = desc:FindFirstChild("SeatWeld")
				if seatWeld and seatWeld:IsA("Weld") then
					seatWeld:Destroy()
				end
			end
		end
		existing:Destroy()
		return true
	end
	return false
end

local function hasActiveBoat(player: Player): boolean
	local boat = activeBoatsByPlayer[player]
	if boat and boat.Parent then
		return true
	end
	activeBoatsByPlayer[player] = nil
	return false
end

local function zeroBoatMotion(boatModel: Model)
	local hull = boatModel.PrimaryPart
	if not hull or not hull.Parent then
		return
	end
	local linearVel = hull:FindFirstChild("BoatLinearVelocity")
	if linearVel and linearVel:IsA("LinearVelocity") then
		linearVel.PlaneVelocity = Vector2.zero
	end
	local angularVel = hull:FindFirstChild("BoatAngularVelocity")
	if angularVel and angularVel:IsA("AngularVelocity") then
		angularVel.AngularVelocity = Vector3.zero
	end
	local currentVel = hull.AssemblyLinearVelocity
	hull.AssemblyLinearVelocity = Vector3.new(0, currentVel.Y, 0)
	hull.AssemblyAngularVelocity = Vector3.zero
end

local function getDockId(dock: Instance): string?
	local dockAttr = dock:GetAttribute("DockId")
	if typeof(dockAttr) == "string" and BoatConfig.GetFastTravelDock(dockAttr) then
		return dockAttr
	end
	local harbor = workspace:FindFirstChild("LanternHarbor")
	if harbor and dock:IsDescendantOf(harbor) then
		return "LanternHarbor"
	end
	local sunny = workspace:FindFirstChild("SunnyIsland")
	if sunny and dock:IsDescendantOf(sunny) then
		return "SunnyIsland"
	end
	return nil
end

local function findDockById(dockId: string): Instance?
	for _, dock in ipairs(getRegisteredBoatDocks()) do
		if getDockId(dock) == dockId then
			return dock
		end
	end
	return nil
end

local function getSignWorldPosition(sign: Instance): Vector3?
	if sign:IsA("BasePart") then
		return sign.Position
	elseif sign:IsA("Model") then
		if sign.PrimaryPart then
			return sign.PrimaryPart.Position
		end
		return sign:GetPivot().Position
	end
	return nil
end

local function computeDockArrivalCFrame(targetDockId: string): CFrame?
	local dockSpec = BoatConfig.GetFastTravelDock(targetDockId)
	if not dockSpec then
		return nil
	end

	local targetDock = findDockById(dockSpec.Id)
	if not targetDock then
		return CFrame.lookAt(dockSpec.ArrivalFallbackPos, dockSpec.ArrivalLookAt)
	end

	local deckPart: BasePart? = nil
	local pad = targetDock:FindFirstChild("BoatDockPad")
	if pad and pad:IsA("BasePart") then
		deckPart = pad
	else
		local pier = targetDock:FindFirstChild("BoatPier")
		if pier and pier:IsA("BasePart") then
			deckPart = pier
		else
			deckPart = getDockAnchor(targetDock)
		end
	end

	if not deckPart then
		return CFrame.lookAt(dockSpec.ArrivalFallbackPos, dockSpec.ArrivalLookAt)
	end

	local arrivalPos = Vector3.new(
		deckPart.Position.X,
		deckPart.Position.Y + deckPart.Size.Y * 0.5 + 3.5,
		deckPart.Position.Z
	)

	local sign = targetDock:FindFirstChild("BoatDockSign")
	local signPos = if sign then getSignWorldPosition(sign) else nil
	if signPos then
		local offsetXZ = Vector3.new(arrivalPos.X - signPos.X, 0, arrivalPos.Z - signPos.Z)
		if offsetXZ.Magnitude < 2.8 then
			local nudgeDir = if offsetXZ.Magnitude > 1e-3 then offsetXZ.Unit else Vector3.new(0, 0, 1)
			arrivalPos = arrivalPos + nudgeDir * 3.5
		end
	end

	local lookTarget = dockSpec.ArrivalLookAt
	local marker = targetDock:FindFirstChild("BoatSpawnMarker")
	if marker and marker:IsA("BasePart") then
		lookTarget = marker.Position
	end

	local flatLook = Vector3.new(lookTarget.X - arrivalPos.X, 0, lookTarget.Z - arrivalPos.Z)
	if flatLook.Magnitude < 1e-3 then
		flatLook = Vector3.new(0, 0, -1)
	else
		flatLook = flatLook.Unit
	end

	return CFrame.lookAt(arrivalPos, arrivalPos + flatLook * 20)
end

local function isFiniteVector3(v: Vector3): boolean
	return v.X == v.X
		and math.abs(v.X) < math.huge
		and v.Y == v.Y
		and math.abs(v.Y) < math.huge
		and v.Z == v.Z
		and math.abs(v.Z) < math.huge
end

local function isSupplyRaftInstance(inst: Instance): boolean
	local cur: Instance? = inst
	while cur and cur ~= workspace and cur ~= game do
		if cur:GetAttribute("IsSupplyRaft") == true then
			return true
		end
		if cur.Name == "OuterWaters" or string.find(cur.Name, "SupplyRaft", 1, true) ~= nil then
			return true
		end
		cur = cur.Parent
	end
	return false
end

local function resolveShopPadInstance(spec: BoatConfig.ShopTeleportSpec): Instance?
	local cur: Instance = workspace
	for _, seg in ipairs(spec.PadPath) do
		local child = cur:FindFirstChild(seg)
		if not child then
			return nil
		end
		cur = child
	end
	if isSupplyRaftInstance(cur) then
		return nil
	end
	return cur
end

local function resolveShopAnchorPart(inst: Instance?): BasePart?
	if not inst or isSupplyRaftInstance(inst) then
		return nil
	end
	if inst:IsA("BasePart") then
		local stallAnchor = inst:FindFirstChild("StallAnchor", true)
		if stallAnchor and stallAnchor:IsA("BasePart") then
			return stallAnchor
		end
		return inst
	end
	if inst:IsA("Model") or inst:IsA("Folder") then
		local sellingAnchor = inst:FindFirstChild("SellingNpcAnchor")
		if sellingAnchor and sellingAnchor:IsA("BasePart") then
			return sellingAnchor
		end
		local stallAnchor = inst:FindFirstChild("StallAnchor", true)
		if stallAnchor and stallAnchor:IsA("BasePart") then
			return stallAnchor
		end
		local npc = inst:FindFirstChild("FishmongerNPC")
		if npc and npc:IsA("Model") and npc.PrimaryPart then
			return npc.PrimaryPart
		end
		if inst:IsA("Model") and inst.PrimaryPart then
			return inst.PrimaryPart
		end
		local firstPart = inst:FindFirstChildWhichIsA("BasePart", true)
		if firstPart then
			return firstPart
		end
	end
	return nil
end

local function findNearestShopTarget(
	playerPos: Vector3,
	shopType: BoatConfig.ShopTeleportType
): (BoatConfig.ShopTeleportSpec?, BasePart?, number)
	local bestSpec: BoatConfig.ShopTeleportSpec? = nil
	local bestAnchor: BasePart? = nil
	local bestDist = math.huge

	for _, shopId in ipairs(BoatConfig.SHOP_TELEPORT_ORDER) do
		local spec = BoatConfig.GetShopTeleportTarget(shopId)
		if spec then
			local eligible = if shopType == "Sell" then spec.SupportsSell else spec.SupportsGear
			if eligible then
				local padInst = resolveShopPadInstance(spec)
				local anchorPart = resolveShopAnchorPart(padInst)
				local refPos = if anchorPart then anchorPart.Position else spec.ArrivalLookAt
				local dx = playerPos.X - refPos.X
				local dz = playerPos.Z - refPos.Z
				local dist = math.sqrt(dx * dx + dz * dz)
				if dist < bestDist then
					bestDist = dist
					bestSpec = spec
					bestAnchor = anchorPart
				end
			end
		end
	end

	return bestSpec, bestAnchor, bestDist
end

local function computeShopArrivalCFrame(spec: BoatConfig.ShopTeleportSpec, anchorPart: BasePart?): CFrame
	local basePos = if anchorPart then anchorPart.Position + spec.ArrivalOffset else spec.ArrivalFallbackPos
	local lookTarget = if anchorPart then anchorPart.Position else spec.ArrivalLookAt

	local exclude: { Instance } = { ensureActiveBoatsFolder() }
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character then
			table.insert(exclude, plr.Character)
		end
	end
	for _, waterPart in ipairs(CollectionService:GetTagged("Water")) do
		table.insert(exclude, waterPart)
	end

	local landingY = math.max(basePos.Y, spec.ArrivalFallbackPos.Y)
	local rayOrigin = Vector3.new(basePos.X, basePos.Y + 12, basePos.Z)
	local rayDir = Vector3.new(0, -32, 0)

	for _ = 1, 6 do
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = exclude
		local result = workspace:Raycast(rayOrigin, rayDir, params)
		if not result then
			break
		end
		local hitPart = result.Instance
		if hitPart and hitPart:IsA("BasePart") and hitPart.CanCollide and hitPart.Name ~= "Water" then
			landingY = result.Position.Y + 3.2
			break
		end
		table.insert(exclude, hitPart)
	end

	local arrivalPos = Vector3.new(basePos.X, landingY, basePos.Z)
	local flatLook = Vector3.new(lookTarget.X - arrivalPos.X, 0, lookTarget.Z - arrivalPos.Z)
	if flatLook.Magnitude < 1e-3 then
		flatLook = Vector3.new(0, 0, -1)
	else
		flatLook = flatLook.Unit
	end

	return CFrame.lookAt(arrivalPos, arrivalPos + flatLook * 20)
end

function BoatService.GetActiveBoat(player: Player): Model?
	local boat = activeBoatsByPlayer[player]
	if boat and boat.Parent then
		return boat
	end
	activeBoatsByPlayer[player] = nil
	return nil
end

function BoatService.StopPlayerBoat(player: Player)
	local boat = BoatService.GetActiveBoat(player)
	if boat then
		zeroBoatMotion(boat)
	end
end

local function checkDebounce(tbl: { [Player]: number }, player: Player, seconds: number): boolean
	local now = os.clock()
	local last = tbl[player]
	if last and now - last < seconds then
		return false
	end
	tbl[player] = now
	return true
end

local function findNearbyBoatDock(player: Player): Instance?
	local playerPos = getAlivePlayerPos(player)
	if not playerPos then
		return nil
	end

	local bestDock: Instance? = nil
	local bestDist = BoatConfig.BOAT_DOCK_PROXIMITY_STUDS
	for _, dock in ipairs(getRegisteredBoatDocks()) do
		local anchor = getDockAnchor(dock)
		if anchor then
			local dist = (playerPos - anchor.Position).Magnitude
			if dist <= bestDist then
				bestDist = dist
				bestDock = dock
			end
		end
	end

	return bestDock
end

local function onBuyBoat(player: Player, payload: any)
	if typeof(payload) ~= "table" or typeof(payload.boatId) ~= "string" then
		return
	end
	if #payload.boatId == 0 or #payload.boatId > 32 then
		return
	end
	if not checkDebounce(lastBuyAt, player, BUY_DEBOUNCE_SECONDS) then
		return
	end

	local hasActive = hasActiveBoat(player)
	if not findNearbyBoatDock(player) then
		remotes.BoatActionResult:FireClient(player, {
			action = "Buy",
			ok = false,
			boatId = payload.boatId,
			hasActiveBoat = hasActive,
			errorCode = "TOO_FAR",
		})
		return
	end

	local ok, errCode = PlayerInventoryService.BuyBoat(player, payload.boatId)
	remotes.BoatActionResult:FireClient(player, {
		action = "Buy",
		ok = ok,
		boatId = payload.boatId,
		hasActiveBoat = hasActiveBoat(player),
		errorCode = errCode,
	})
end

local function onEquipBoat(player: Player, payload: any)
	if typeof(payload) ~= "table" or typeof(payload.boatId) ~= "string" then
		return
	end
	if #payload.boatId == 0 or #payload.boatId > 32 then
		return
	end
	if not checkDebounce(lastBuyAt, player, BUY_DEBOUNCE_SECONDS) then
		return
	end
	if not getAlivePlayerPos(player) then
		return
	end

	local ok, errCode = PlayerInventoryService.EquipBoat(player, payload.boatId)
	remotes.BoatActionResult:FireClient(player, {
		action = "Equip",
		ok = ok,
		boatId = payload.boatId,
		hasActiveBoat = hasActiveBoat(player),
		errorCode = errCode,
	})
end

local function onSpawnBoat(player: Player, payload: any)
	if payload ~= nil and typeof(payload) ~= "table" then
		return
	end
	if not checkDebounce(lastSpawnAt, player, SPAWN_DEBOUNCE_SECONDS) then
		return
	end

	local requestedId = if typeof(payload) == "table" and typeof(payload.boatId) == "string"
		then payload.boatId
		else PlayerInventoryService.GetEquippedBoatId(player)

	if typeof(requestedId) ~= "string" or #requestedId == 0 or #requestedId > 32 then
		remotes.BoatActionResult:FireClient(player, {
			action = "Spawn",
			ok = false,
			hasActiveBoat = hasActiveBoat(player),
			errorCode = "NOT_OWNED",
		})
		return
	end

	local nearbyDock = findNearbyBoatDock(player)
	if not nearbyDock then
		remotes.BoatActionResult:FireClient(player, {
			action = "Spawn",
			ok = false,
			boatId = requestedId,
			hasActiveBoat = hasActiveBoat(player),
			errorCode = "TOO_FAR",
		})
		return
	end

	local spec = BoatConfig.Get(requestedId)
	if not spec then
		remotes.BoatActionResult:FireClient(player, {
			action = "Spawn",
			ok = false,
			boatId = requestedId,
			hasActiveBoat = hasActiveBoat(player),
			errorCode = "INVALID_BOAT",
		})
		return
	end

	if not PlayerInventoryService.HasBoat(player, requestedId) then
		remotes.BoatActionResult:FireClient(player, {
			action = "Spawn",
			ok = false,
			boatId = requestedId,
			hasActiveBoat = hasActiveBoat(player),
			errorCode = "NOT_OWNED",
		})
		return
	end

	despawnPlayerBoat(player)

	local spawnCF = computeSpawnCFrame(spec, nearbyDock)
	local boatModel = buildBoatModel(player, spec, spawnCF)
	applyBoatTrimCosmetic(boatModel, player, spec)
	applyBoatUpgradeAttributes(boatModel, player, spec)
	boatModel.Parent = ensureActiveBoatsFolder()
	if boatModel.PrimaryPart then
		pcall(function()
			(boatModel.PrimaryPart :: BasePart):SetNetworkOwner(nil)
		end)
	end
	activeBoatsByPlayer[player] = boatModel
	boatMovementSamples[player] = {
		position = (boatModel.PrimaryPart :: BasePart).Position,
		safePivot = boatModel:GetPivot(),
		sampledAt = os.clock(),
	}

	remotes.BoatActionResult:FireClient(player, {
		action = "Spawn",
		ok = true,
		boatId = spec.Id,
		hasActiveBoat = true,
	})
end

local function onDespawnBoat(player: Player)
	if not checkDebounce(lastSpawnAt, player, SPAWN_DEBOUNCE_SECONDS) then
		return
	end

	local removed = despawnPlayerBoat(player)
	remotes.BoatActionResult:FireClient(player, {
		action = "Despawn",
		ok = removed,
		hasActiveBoat = false,
		errorCode = if removed then nil else "NO_ACTIVE_BOAT",
	})
end

local function onFastTravelDock(player: Player, payload: any)
	if typeof(payload) ~= "table" or typeof(payload.dockId) ~= "string" then
		return
	end
	if #payload.dockId == 0 or #payload.dockId > 32 then
		return
	end
	if not checkDebounce(lastFastTravelAt, player, BoatConfig.FAST_TRAVEL_DEBOUNCE_SECONDS) then
		return
	end

	local char = player.Character
	local humanoid = if char then char:FindFirstChildOfClass("Humanoid") else nil
	local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if not char or not humanoid or humanoid.Health <= 0 or not hrp or not hrp:IsA("BasePart") then
		return
	end

	local dockSpec = BoatConfig.GetFastTravelDock(payload.dockId)
	if not dockSpec then
		remotes.BoatActionResult:FireClient(player, {
			action = "FastTravel",
			ok = false,
			dockId = payload.dockId,
			hasActiveBoat = hasActiveBoat(player),
			errorCode = "INVALID_DOCK",
		})
		return
	end

	local nearbyDock = findNearbyBoatDock(player)
	if not nearbyDock then
		remotes.BoatActionResult:FireClient(player, {
			action = "FastTravel",
			ok = false,
			dockId = dockSpec.Id,
			hasActiveBoat = hasActiveBoat(player),
			errorCode = "TOO_FAR",
		})
		return
	end

	if getDockId(nearbyDock) == dockSpec.Id then
		remotes.BoatActionResult:FireClient(player, {
			action = "FastTravel",
			ok = false,
			dockId = dockSpec.Id,
			hasActiveBoat = hasActiveBoat(player),
			errorCode = "ALREADY_AT_DOCK",
		})
		return
	end

	local arrivalCF = computeDockArrivalCFrame(dockSpec.Id)
	if not arrivalCF then
		remotes.BoatActionResult:FireClient(player, {
			action = "FastTravel",
			ok = false,
			dockId = dockSpec.Id,
			hasActiveBoat = hasActiveBoat(player),
			errorCode = "INVALID_DOCK",
		})
		return
	end

	if beforeFastTravelHook then
		beforeFastTravelHook(player)
	end

	local seatPart = humanoid.SeatPart
	if seatPart then
		humanoid.Sit = false
		local seatWeld = seatPart:FindFirstChild("SeatWeld")
		if seatWeld and seatWeld:IsA("Weld") then
			seatWeld:Destroy()
		end
	end
	despawnPlayerBoat(player)
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	char:PivotTo(arrivalCF)

	remotes.BoatActionResult:FireClient(player, {
		action = "FastTravel",
		ok = true,
		dockId = dockSpec.Id,
		hasActiveBoat = false,
	})
end

local function onTeleportNearestShop(player: Player, payload: any)
	if typeof(payload) ~= "table" or not BoatConfig.IsValidShopTeleportType(payload.shopType) then
		remotes.BoatActionResult:FireClient(player, {
			action = "TeleportShop",
			ok = false,
			hasActiveBoat = hasActiveBoat(player),
			errorCode = "INVALID_SHOP_TYPE",
		})
		return
	end

	local shopType: BoatConfig.ShopTeleportType = payload.shopType
	local char = player.Character
	local humanoid = if char then char:FindFirstChildOfClass("Humanoid") else nil
	local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if not char or not humanoid or humanoid.Health <= 0 or not hrp or not hrp:IsA("BasePart") then
		return
	end
	if not isFiniteVector3(hrp.Position) then
		return
	end

	local now = os.clock()
	local lastAt = lastShopTeleportAt[player]
	if lastAt and now - lastAt < BoatConfig.SHOP_TELEPORT_COOLDOWN_SECONDS then
		local remaining = math.max(0.1, BoatConfig.SHOP_TELEPORT_COOLDOWN_SECONDS - (now - lastAt))
		remotes.BoatActionResult:FireClient(player, {
			action = "TeleportShop",
			ok = false,
			shopType = shopType,
			cooldownRemaining = math.round(remaining * 10) / 10,
			hasActiveBoat = hasActiveBoat(player),
			errorCode = "ON_COOLDOWN",
		})
		return
	end

	local targetSpec, anchorPart, dist = findNearestShopTarget(hrp.Position, shopType)
	if not targetSpec then
		remotes.BoatActionResult:FireClient(player, {
			action = "TeleportShop",
			ok = false,
			shopType = shopType,
			hasActiveBoat = hasActiveBoat(player),
			errorCode = "NO_SHOP_AVAILABLE",
		})
		return
	end

	if dist <= BoatConfig.SHOP_TELEPORT_ALREADY_NEAR_STUDS then
		remotes.BoatActionResult:FireClient(player, {
			action = "TeleportShop",
			ok = false,
			shopType = shopType,
			shopId = targetSpec.Id,
			shopName = targetSpec.DisplayName,
			hasActiveBoat = hasActiveBoat(player),
			errorCode = "ALREADY_AT_SHOP",
		})
		return
	end

	lastShopTeleportAt[player] = now

	if beforeFastTravelHook then
		beforeFastTravelHook(player)
	end

	local seatPart = humanoid.SeatPart
	if seatPart then
		humanoid.Sit = false
		local seatWeld = seatPart:FindFirstChild("SeatWeld")
		if seatWeld and seatWeld:IsA("Weld") then
			seatWeld:Destroy()
		end
	end
	despawnPlayerBoat(player)

	local arrivalCF = computeShopArrivalCFrame(targetSpec, anchorPart)
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	char:PivotTo(arrivalCF)

	remotes.BoatActionResult:FireClient(player, {
		action = "TeleportShop",
		ok = true,
		shopType = shopType,
		shopId = targetSpec.Id,
		shopName = targetSpec.DisplayName,
		hasActiveBoat = false,
	})
end

function BoatService.Init(boatRemotes: BoatRemotes, hooks: BoatServiceHooks?)
	if movementMonitorConnection then
		movementMonitorConnection:Disconnect()
		movementMonitorConnection = nil
	end
	remotes = boatRemotes
	beforeFastTravelHook = if hooks then hooks.onBeforeFastTravel else nil
	beforeBoatDespawnHook = if hooks then hooks.onBeforeBoatDespawn else nil
	ensureActiveBoatsFolder()
	ensureBoatDockPrompts()

	remotes.BuyBoat.OnServerEvent:Connect(onBuyBoat)
	remotes.EquipBoat.OnServerEvent:Connect(onEquipBoat)
	remotes.SpawnBoat.OnServerEvent:Connect(onSpawnBoat)
	remotes.DespawnBoat.OnServerEvent:Connect(onDespawnBoat)
	remotes.FastTravelDock.OnServerEvent:Connect(onFastTravelDock)
	remotes.TeleportNearestShop.OnServerEvent:Connect(onTeleportNearestShop)

	local movementSampleElapsed = 0
	movementMonitorConnection = RunService.Heartbeat:Connect(function(deltaTime: number)
		movementSampleElapsed += deltaTime
		if movementSampleElapsed >= BOAT_MOVEMENT_SAMPLE_SECONDS then
			movementSampleElapsed %= BOAT_MOVEMENT_SAMPLE_SECONDS
			monitorBoatMovement()
		end
	end)

	local function disconnectAttrWatchers(player: Player)
		local conns = boatAttrConnections[player]
		if conns then
			for _, conn in ipairs(conns) do
				conn:Disconnect()
			end
			boatAttrConnections[player] = nil
		end
	end

	local function refreshActiveBoat(player: Player, refreshTrim: boolean, refreshUpgrades: boolean)
		local boatModel = activeBoatsByPlayer[player]
		if boatModel and boatModel.Parent then
			local boatId = boatModel:GetAttribute("BoatId")
			local spec = if typeof(boatId) == "string" then BoatConfig.Get(boatId) else nil
			if spec then
				if refreshTrim then
					applyBoatTrimCosmetic(boatModel, player, spec)
				end
				if refreshUpgrades then
					applyBoatUpgradeAttributes(boatModel, player, spec)
				end
			end
		end
	end

	local function watchPlayerAttributes(player: Player)
		disconnectAttrWatchers(player)
		boatAttrConnections[player] = {
			player:GetAttributeChangedSignal("EquippedBoatTrim"):Connect(function()
				refreshActiveBoat(player, true, false)
			end),
			player:GetAttributeChangedSignal("BoatUpgradesVersion"):Connect(function()
				refreshActiveBoat(player, false, true)
			end),
		}
	end

	Players.PlayerAdded:Connect(watchPlayerAttributes)
	for _, player in ipairs(Players:GetPlayers()) do
		watchPlayerAttributes(player)
	end

	Players.PlayerRemoving:Connect(function(player: Player)
		despawnPlayerBoat(player)
		lastBuyAt[player] = nil
		lastSpawnAt[player] = nil
		lastFastTravelAt[player] = nil
		lastShopTeleportAt[player] = nil
		boatMovementSamples[player] = nil
		disconnectAttrWatchers(player)
	end)
end

return BoatService
