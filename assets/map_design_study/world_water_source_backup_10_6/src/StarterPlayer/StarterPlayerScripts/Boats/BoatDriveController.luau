--!strict
--[[
	Client-side responsive boat driving controller:
	Smoothly lerps BoatLinearVelocity & BoatAngularVelocity from VehicleSeat inputs
	while the local player is seated in their boat's DriverSeat.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BoatConfig = require(Shared:WaitForChild("BoatConfig"))
local OceanWaveMath = require(Shared:WaitForChild("OceanWaveMath"))

local WorldFolder = script.Parent.Parent:WaitForChild("World")
local WorldEnvironmentController = require(WorldFolder:WaitForChild("WorldEnvironmentController"))
local OceanWaveVisualController = require(WorldFolder:WaitForChild("OceanWaveVisualController"))

export type AutopilotReason =
	"Started"
	| "Arrived"
	| "ManualOverride"
	| "Cancelled"
	| "SeatExited"
	| "DrivingChanged"

export type DriveState = {
	isDriving: boolean,
	activeWaypointId: string?,
	distanceRemaining: number?,
}

type IslandObstacle = {
	id: string,
	minX: number,
	maxX: number,
	minZ: number,
	maxZ: number,
	bypassEastX: number,
	bypassWestX: number,
	southZ: number,
	northZ: number,
}

-- Padded hull-clearance boxes around Lantern Harbor & outer greybox islands (+ adjacent Supply Rafts)
local ISLAND_OBSTACLES: { IslandObstacle } = {
	{
		id = "SunnyWestPlots",
		minX = -422,
		maxX = -68,
		minZ = -26,
		maxZ = 82,
		bypassEastX = -56,
		bypassWestX = -445,
		southZ = 82,
		northZ = -42,
	},
	{
		id = "SunnyEastPlots",
		minX = 68,
		maxX = 422,
		minZ = -26,
		maxZ = 82,
		bypassEastX = 445,
		bypassWestX = 56,
		southZ = 82,
		northZ = -42,
	},
	{
		id = "LanternHarbor",
		minX = -92,
		maxX = 96,
		minZ = -635,
		maxZ = -442,
		bypassEastX = 126,
		bypassWestX = -118,
		southZ = -408,
		northZ = -655,
	},
	{
		id = "DriftIsland",
		minX = -88,
		maxX = 126,
		minZ = -1205,
		maxZ = -1035,
		bypassEastX = 158,
		bypassWestX = -118,
		southZ = -1005,
		northZ = -1235,
	},
	{
		id = "RiftRingIsland",
		minX = -635,
		maxX = -360,
		minZ = -2815,
		maxZ = -2585,
		bypassEastX = -325,
		bypassWestX = -665,
		southZ = -2555,
		northZ = -2845,
	},
	{
		id = "SunkenIsland",
		minX = 1290,
		maxX = 1560,
		minZ = -3650,
		maxZ = -3450,
		bypassEastX = 1595,
		bypassWestX = 1255,
		southZ = -3420,
		northZ = -3680,
	},
}

local UPRIGHT_STABILIZER_CF = CFrame.fromMatrix(Vector3.zero, Vector3.yAxis, Vector3.zAxis)
local MAX_PITCH_RAD = math.rad(5.0)
local MAX_ROLL_RAD = math.rad(7.5)
local BOAT_SWAY_SCALE: { [string]: number } = {
	Rowboat = 1.00,
	Dinghy = 0.88,
	Sailboat = 0.74,
	FishingSkiff = 0.62,
	Trawler = 0.48,
	LanternGalleon = 0.36,
}

local BoatDriveController = {}

local localPlayer = Players.LocalPlayer
local driveConn: RBXScriptConnection? = nil
local activeSeat: VehicleSeat? = nil
local activeHull: BasePart? = nil
local activeLinearVel: LinearVelocity? = nil
local activeAngularVel: AngularVelocity? = nil
local activeStabilizer: AlignOrientation? = nil
local activeBuoyancy: AlignPosition? = nil
local activeBaseFloatY = BoatConfig.WATER_SURFACE_Y
local activeWaypointId: string? = nil
local routeLegs: { Vector3 } = {}
local routeLegIndex = 1
local stateListeners: { (DriveState, AutopilotReason) -> () } = {}
local characterConnections: { RBXScriptConnection } = {}

local function flatDistanceXZ(a: Vector3, b: Vector3): number
	local dx = b.X - a.X
	local dz = b.Z - a.Z
	return math.sqrt(dx * dx + dz * dz)
end

local function segmentIntersectsBoxXZ(
	ax: number,
	az: number,
	bx: number,
	bz: number,
	minX: number,
	maxX: number,
	minZ: number,
	maxZ: number
): boolean
	local tMin = 0
	local tMax = 1

	local dx = bx - ax
	if math.abs(dx) < 1e-6 then
		if ax < minX or ax > maxX then
			return false
		end
	else
		local tx1 = (minX - ax) / dx
		local tx2 = (maxX - ax) / dx
		tMin = math.max(tMin, math.min(tx1, tx2))
		tMax = math.min(tMax, math.max(tx1, tx2))
	end

	local dz = bz - az
	if math.abs(dz) < 1e-6 then
		if az < minZ or az > maxZ then
			return false
		end
	else
		local tz1 = (minZ - az) / dz
		local tz2 = (maxZ - az) / dz
		tMin = math.max(tMin, math.min(tz1, tz2))
		tMax = math.min(tMax, math.max(tz1, tz2))
	end

	return tMax >= tMin and tMax >= 0 and tMin <= 1
end

local function buildAutopilotRoute(startPos: Vector3, targetPos: Vector3): { Vector3 }
	local legs: { Vector3 } = {}
	local curPos = Vector3.new(startPos.X, 0, startPos.Z)
	local goalPos = Vector3.new(targetPos.X, 0, targetPos.Z)
	local visited: { [string]: boolean } = {}

	for _ = 1, #ISLAND_OBSTACLES do
		local hitObs: IslandObstacle? = nil
		local bestDist = math.huge

		for _, obs in ipairs(ISLAND_OBSTACLES) do
			if
				not visited[obs.id]
				and segmentIntersectsBoxXZ(curPos.X, curPos.Z, goalPos.X, goalPos.Z, obs.minX, obs.maxX, obs.minZ, obs.maxZ)
			then
				local cx = (obs.minX + obs.maxX) * 0.5
				local cz = (obs.minZ + obs.maxZ) * 0.5
				local d = flatDistanceXZ(curPos, Vector3.new(cx, 0, cz))
				if d < bestDist then
					bestDist = d
					hitObs = obs
				end
			end
		end

		if not hitObs then
			break
		end

		visited[hitObs.id] = true
		local eastCost = math.abs(curPos.X - hitObs.bypassEastX) + math.abs(goalPos.X - hitObs.bypassEastX)
		local westCost = math.abs(curPos.X - hitObs.bypassWestX) + math.abs(goalPos.X - hitObs.bypassWestX)
		local bypassX = if eastCost <= westCost then hitObs.bypassEastX else hitObs.bypassWestX

		if curPos.Z > goalPos.Z then
			-- Heading north (-Z): if starting inside Lantern Harbor cove, clear south of the breakwaters first
			if hitObs.id == "LanternHarbor" and curPos.Z < -412 and curPos.X > -80 and curPos.X < 80 then
				local exitLeg = Vector3.new(math.clamp(curPos.X, -36, 36), 0, hitObs.southZ)
				table.insert(legs, exitLeg)
				curPos = exitLeg
			end
			local leg1 = Vector3.new(bypassX, 0, hitObs.southZ)
			local leg2 = Vector3.new(bypassX, 0, hitObs.northZ)
			table.insert(legs, leg1)
			table.insert(legs, leg2)
			curPos = leg2
		else
			-- Heading south (+Z)
			local leg1 = Vector3.new(bypassX, 0, hitObs.northZ)
			local leg2 = Vector3.new(bypassX, 0, hitObs.southZ)
			table.insert(legs, leg1)
			table.insert(legs, leg2)
			curPos = leg2
		end
	end

	table.insert(legs, targetPos)
	return legs
end

local function getCurrentDriveState(): DriveState
	local dist: number? = nil
	if activeHull and activeHull.Parent and #routeLegs > 0 then
		dist = flatDistanceXZ(activeHull.Position, routeLegs[#routeLegs])
	end
	return {
		isDriving = activeSeat ~= nil,
		activeWaypointId = activeWaypointId,
		distanceRemaining = dist,
	}
end

local function notifyStateChanged(reason: AutopilotReason)
	local snapshot = getCurrentDriveState()
	for _, cb in ipairs(table.clone(stateListeners)) do
		cb(snapshot, reason)
	end
end

local function clearAutopilot(reason: AutopilotReason?)
	local hadCourse = activeWaypointId ~= nil
	activeWaypointId = nil
	table.clear(routeLegs)
	routeLegIndex = 1
	if hadCourse and reason then
		notifyStateChanged(reason)
	end
end

local function disconnectCharacterConnections()
	for _, conn in ipairs(characterConnections) do
		conn:Disconnect()
	end
	table.clear(characterConnections)
end

local function stopDriving()
	local wasDriving = activeSeat ~= nil
	if driveConn then
		driveConn:Disconnect()
		driveConn = nil
	end
	if activeLinearVel and activeLinearVel.Parent then
		activeLinearVel.PlaneVelocity = Vector2.zero
	end
	if activeAngularVel and activeAngularVel.Parent then
		activeAngularVel.AngularVelocity = Vector3.zero
	end
	if activeStabilizer and activeStabilizer.Parent then
		activeStabilizer.CFrame = UPRIGHT_STABILIZER_CF
	end
	if activeBuoyancy and activeBuoyancy.Parent then
		activeBuoyancy.Position = Vector3.new(0, activeBaseFloatY, 0)
	end
	activeSeat = nil
	activeHull = nil
	activeLinearVel = nil
	activeAngularVel = nil
	activeStabilizer = nil
	activeBuoyancy = nil
	activeBaseFloatY = BoatConfig.WATER_SURFACE_Y
	clearAutopilot("SeatExited")
	if wasDriving then
		notifyStateChanged("DrivingChanged")
	end
end

function BoatDriveController.IsDriving(): boolean
	return activeSeat ~= nil and activeSeat.Parent ~= nil
end

function BoatDriveController.GetActiveWaypointId(): string?
	return activeWaypointId
end

function BoatDriveController.GetDistanceToWaypoint(): number?
	if not activeHull or not activeHull.Parent or not activeWaypointId or #routeLegs == 0 then
		return nil
	end
	return flatDistanceXZ(activeHull.Position, routeLegs[#routeLegs])
end

function BoatDriveController.SetCourse(waypointId: string): boolean
	if not activeSeat or not activeSeat.Parent or not activeHull or not activeHull.Parent then
		return false
	end
	local wp = BoatConfig.GetWaypoint(waypointId)
	if not wp then
		return false
	end
	activeWaypointId = wp.Id
	routeLegs = buildAutopilotRoute(activeHull.Position, wp.Position)
	routeLegIndex = 1
	notifyStateChanged("Started")
	return true
end

function BoatDriveController.CancelCourse(reason: AutopilotReason?)
	clearAutopilot(reason or "Cancelled")
end

function BoatDriveController.OnStateChanged(cb: (DriveState, AutopilotReason) -> ()): () -> ()
	table.insert(stateListeners, cb)
	cb(getCurrentDriveState(), "DrivingChanged")
	return function()
		local idx = table.find(stateListeners, cb)
		if idx then
			table.remove(stateListeners, idx)
		end
	end
end

local function onSeatChanged(humanoid: Humanoid)
	stopDriving()

	local seat = humanoid.SeatPart
	if not seat or not seat:IsA("VehicleSeat") or seat.Name ~= "DriverSeat" then
		return
	end

	local boatModel = seat.Parent
	if not boatModel or not boatModel:IsA("Model") then
		return
	end

	local activeBoats = workspace:FindFirstChild("ActiveBoats")
	if not activeBoats or boatModel.Parent ~= activeBoats then
		return
	end

	local ownerId = boatModel:GetAttribute("OwnerUserId")
	if ownerId ~= localPlayer.UserId then
		return
	end

	local hull = boatModel.PrimaryPart
	if not hull then
		return
	end

	local linearVel = hull:FindFirstChild("BoatLinearVelocity")
	local angularVel = hull:FindFirstChild("BoatAngularVelocity")
	local stabilizer = hull:FindFirstChild("AntiFlipStabilizer")
	local buoyancy = hull:FindFirstChild("WaterBuoyancy")
	if not linearVel or not linearVel:IsA("LinearVelocity") or not angularVel or not angularVel:IsA("AngularVelocity") then
		return
	end

	local boatId = boatModel:GetAttribute("BoatId")
	local spec = BoatConfig.Get(if typeof(boatId) == "string" then boatId else nil)
	if not spec then
		return
	end

	activeSeat = seat
	activeHull = hull
	activeLinearVel = linearVel
	activeAngularVel = angularVel
	activeStabilizer = if stabilizer and stabilizer:IsA("AlignOrientation") then stabilizer else nil
	activeBuoyancy = if buoyancy and buoyancy:IsA("AlignPosition") then buoyancy else nil
	activeBaseFloatY = BoatConfig.WATER_SURFACE_Y + spec.FloatHeight
	notifyStateChanged("DrivingChanged")

	local currentPlaneVel = linearVel.PlaneVelocity
	local currentYawVel = 0
	local currentHeave = 0
	local halfL = math.max(2.0, spec.HullLength * 0.5)
	local halfW = math.max(1.5, spec.HullWidth * 0.5)

	driveConn = RunService.PreSimulation:Connect(function(dt: number)
		if not activeSeat or not activeSeat.Parent or humanoid.SeatPart ~= activeSeat or humanoid.Health <= 0 then
			stopDriving()
			return
		end
		if not hull.Parent or not activeLinearVel or not activeAngularVel then
			stopDriving()
			return
		end

		local throttle = activeSeat.ThrottleFloat
		local steer = activeSeat.SteerFloat
		local hasManualInput = math.abs(throttle) > 0.05 or math.abs(steer) > 0.05
		if activeWaypointId ~= nil and hasManualInput then
			clearAutopilot("ManualOverride")
		end

		local currentModel = hull.Parent
		local topSpeedAttr = if currentModel then currentModel:GetAttribute("EffectiveTopSpeed") else nil
		local revSpeedAttr = if currentModel then currentModel:GetAttribute("EffectiveReverseSpeed") else nil
		local turnRateAttr = if currentModel then currentModel:GetAttribute("EffectiveTurnRate") else nil
		local effectiveTopSpeed = if typeof(topSpeedAttr) == "number" and topSpeedAttr > 0 then topSpeedAttr else spec.TopSpeed
		local effectiveReverseSpeed = if typeof(revSpeedAttr) == "number" and revSpeedAttr > 0 then revSpeedAttr else spec.ReverseSpeed
		local effectiveTurnRate = if typeof(turnRateAttr) == "number" and turnRateAttr > 0 then turnRateAttr else spec.TurnRate

		local look = hull.CFrame.LookVector
		local flatForward = Vector2.new(look.X, look.Z)
		if flatForward.Magnitude > 1e-4 then
			flatForward = flatForward.Unit
		else
			flatForward = Vector2.new(0, -1)
		end

		local targetSpeed = 0
		local targetYawVel = -steer * effectiveTurnRate
		local isBraking = false
		local isApproachingAutopilot = false

		if activeWaypointId ~= nil and #routeLegs > 0 then
			local legPos = routeLegs[routeLegIndex]
			local isFinalLeg = routeLegIndex >= #routeLegs
			local dx = legPos.X - hull.Position.X
			local dz = legPos.Z - hull.Position.Z
			local legDist = math.sqrt(dx * dx + dz * dz)

			if not isFinalLeg and legDist <= BoatConfig.AUTOPILOT_LEG_RADIUS then
				routeLegIndex += 1
				legPos = routeLegs[routeLegIndex]
				isFinalLeg = routeLegIndex >= #routeLegs
				dx = legPos.X - hull.Position.X
				dz = legPos.Z - hull.Position.Z
				legDist = math.sqrt(dx * dx + dz * dz)
			end

			if isFinalLeg and legDist <= BoatConfig.AUTOPILOT_ARRIVAL_RADIUS then
				currentPlaneVel = Vector2.zero
				currentYawVel = 0
				activeLinearVel.PlaneVelocity = Vector2.zero
				activeAngularVel.AngularVelocity = Vector3.zero
				if activeStabilizer and activeStabilizer.Parent then
					activeStabilizer.CFrame = UPRIGHT_STABILIZER_CF
				end
				if activeBuoyancy and activeBuoyancy.Parent then
					activeBuoyancy.Position = Vector3.new(0, activeBaseFloatY, 0)
				end
				currentHeave = 0
				hull.AssemblyLinearVelocity = Vector3.new(0, hull.AssemblyLinearVelocity.Y, 0)
				hull.AssemblyAngularVelocity = Vector3.zero
				clearAutopilot("Arrived")
				return
			end

			local toTargetUnit = if legDist > 1e-4
				then Vector2.new(dx / legDist, dz / legDist)
				else flatForward
			local crossY = flatForward.Y * toTargetUnit.X - flatForward.X * toTargetUnit.Y
			local dot = flatForward.X * toTargetUnit.X + flatForward.Y * toTargetUnit.Y
			local angleError = math.atan2(crossY, dot)
			targetYawVel = math.clamp(angleError * 2.2, -effectiveTurnRate, effectiveTurnRate)

			local turnScale = math.clamp(math.cos(math.min(math.abs(angleError), math.pi * 0.5)), 0.18, 1.0)
			local cruiseSpeed = effectiveTopSpeed
			if isFinalLeg and legDist < BoatConfig.AUTOPILOT_SLOWDOWN_RADIUS then
				isApproachingAutopilot = true
				local span = BoatConfig.AUTOPILOT_SLOWDOWN_RADIUS - BoatConfig.AUTOPILOT_ARRIVAL_RADIUS
				local t = if span > 0
					then math.clamp((legDist - BoatConfig.AUTOPILOT_ARRIVAL_RADIUS) / span, 0, 1)
					else 0
				cruiseSpeed = 3.5 + (effectiveTopSpeed - 3.5) * (t * t)
			end
			targetSpeed = cruiseSpeed * turnScale
			isBraking = targetSpeed < currentPlaneVel.Magnitude
		else
			if throttle > 0.05 then
				targetSpeed = throttle * effectiveTopSpeed
			elseif throttle < -0.05 then
				targetSpeed = throttle * effectiveReverseSpeed
			end
		end

		local envSnap = WorldEnvironmentController.GetOceanSnapshot()
		local liveWave = OceanWaveVisualController.GetLiveWaveParams()
		local isStormCondition = envSnap.weather == "Squall"
			or (envSnap.eventPhase == "Active" and envSnap.activeEventSpec ~= nil and envSnap.activeEventSpec.ForceSquallVisuals == true)

		local hullPos = hull.Position
		local smoothOuter = OceanWaveMath.GetSmoothOuterFactor(hullPos.Z)
		local shelterFactor = OceanWaveMath.GetShelterFactor(hullPos.X, hullPos.Z)
		local outerWaveFactor = smoothOuter * (1 - shelterFactor)
		local outerStorm = if isStormCondition then outerWaveFactor else 0

		local engineAttr = currentModel:GetAttribute("EngineUpgradeLevel")
		local engineLv = if typeof(engineAttr) == "number" and engineAttr >= 0 then engineAttr else 0
		local stabilityFactor = (BOAT_SWAY_SCALE[spec.Id] or 0.75) * math.max(0.55, 1 - 0.05 * engineLv)
		local serverTime = workspace:GetServerTimeNow()

		local speedRamp = if isApproachingAutopilot
			then 0
			else math.clamp((math.abs(targetSpeed) - 8) / 6, 0, 1)

		local targetHeave = 0
		if outerWaveFactor > 0.1 and liveWave.amplitude > 0.05 then
			local fwd = Vector3.new(flatForward.X, 0, flatForward.Y)
			local right = Vector3.new(-fwd.Z, 0, fwd.X)

			local bowX = hullPos.X + fwd.X * halfL
			local bowZ = hullPos.Z + fwd.Z * halfL
			local sternX = hullPos.X - fwd.X * halfL
			local sternZ = hullPos.Z - fwd.Z * halfL
			local stbdX = hullPos.X + right.X * halfW
			local stbdZ = hullPos.Z + right.Z * halfW
			local portX = hullPos.X - right.X * halfW
			local portZ = hullPos.Z - right.Z * halfW

			local hBow = OceanWaveMath.SampleHeight(bowX, bowZ, serverTime, liveWave.amplitude, OceanWaveMath.GetSpatialScale(bowX, bowZ))
			local hStern = OceanWaveMath.SampleHeight(sternX, sternZ, serverTime, liveWave.amplitude, OceanWaveMath.GetSpatialScale(sternX, sternZ))
			local hStbd = OceanWaveMath.SampleHeight(stbdX, stbdZ, serverTime, liveWave.amplitude, OceanWaveMath.GetSpatialScale(stbdX, stbdZ))
			local hPort = OceanWaveMath.SampleHeight(portX, portZ, serverTime, liveWave.amplitude, OceanWaveMath.GetSpatialScale(portX, portZ))

			-- Right-handed hull rotations: +pitch around local +X lifts -Z bow; +roll around local +Z lifts +X starboard
			local rawPitch = math.atan2(hBow - hStern, 2 * halfL)
			local rawRoll = math.atan2(hStbd - hPort, 2 * halfW)
			local waveBlend = math.clamp((outerWaveFactor - 0.1) / 0.25, 0, 1)
			local pitch = math.clamp(rawPitch * stabilityFactor * waveBlend, -MAX_PITCH_RAD, MAX_PITCH_RAD)
			local roll = math.clamp(rawRoll * stabilityFactor * waveBlend, -MAX_ROLL_RAD, MAX_ROLL_RAD)

			if activeStabilizer and activeStabilizer.Parent then
				local yawBasis = CFrame.fromMatrix(Vector3.zero, right, Vector3.yAxis, -fwd)
				local tiltedUp = (yawBasis * CFrame.Angles(pitch, 0, roll)).UpVector
				local orthoZ = Vector3.zAxis - tiltedUp * Vector3.zAxis:Dot(tiltedUp)
				if orthoZ.Magnitude > 1e-4 then
					activeStabilizer.CFrame = CFrame.fromMatrix(Vector3.zero, tiltedUp, orthoZ.Unit)
				else
					activeStabilizer.CFrame = UPRIGHT_STABILIZER_CF
				end
			end

			local avgHeave = 0.25 * (hBow + hStern + hStbd + hPort)
			targetHeave = avgHeave * stabilityFactor * waveBlend * speedRamp
		else
			if activeStabilizer and activeStabilizer.Parent then
				activeStabilizer.CFrame = UPRIGHT_STABILIZER_CF
			end
		end

		if activeBuoyancy and activeBuoyancy.Parent then
			local heaveAlpha = math.clamp(1 - math.exp(-dt * 6.0), 0, 1)
			currentHeave = currentHeave + (targetHeave - currentHeave) * heaveAlpha
			if math.abs(currentHeave) < 1e-4 and targetHeave == 0 then
				currentHeave = 0
			end
			activeBuoyancy.Position = Vector3.new(0, activeBaseFloatY + currentHeave, 0)
		end

		local swayScale = outerStorm * stabilityFactor
		local lateralPerp = Vector2.new(-flatForward.Y, flatForward.X)
		local waveDrift = lateralPerp * (math.sin(serverTime * 1.3 + 0.4) * 1.4 * swayScale * speedRamp)

		local targetPlaneVel = flatForward * targetSpeed + waveDrift
		local velRate = if isBraking then 8.5 else 5.5
		local velAlpha = 1 - math.exp(-velRate * dt)
		currentPlaneVel = currentPlaneVel:Lerp(targetPlaneVel, velAlpha)
		activeLinearVel.PlaneVelocity = currentPlaneVel

		local turnAlpha = 1 - math.exp(-7.0 * dt)
		currentYawVel = currentYawVel + (targetYawVel - currentYawVel) * turnAlpha
		activeAngularVel.AngularVelocity = Vector3.new(0, currentYawVel, 0)
	end)
end

local function bindCharacter(character: Model)
	stopDriving()
	disconnectCharacterConnections()
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") then
		return
	end
	if localPlayer.Character ~= character then
		return
	end

	table.insert(
		characterConnections,
		humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
			onSeatChanged(humanoid)
		end)
	)
	table.insert(characterConnections, humanoid.Died:Connect(stopDriving))
	onSeatChanged(humanoid)
end

function BoatDriveController.Init()
	localPlayer.CharacterAdded:Connect(bindCharacter)
	localPlayer.CharacterRemoving:Connect(function()
		stopDriving()
		disconnectCharacterConnections()
	end)
	if localPlayer.Character then
		bindCharacter(localPlayer.Character)
	end
end

return BoatDriveController
