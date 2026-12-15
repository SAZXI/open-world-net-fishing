--!strict
--[[
	Client-side ocean buoyancy, surface swimming, and underwater diving controller:
	- Uses PlatformStand + smooth LinearVelocity + AlignOrientation instead of fighting
	  Humanoid:ChangeState(Swimming) every frame (zero Swimming<->Freefall flicker).
	- Plays the character's own Animate swim / swimidle tracks (R15/R6/custom bundles) at
	  Action priority with smooth crossfades, speed-scaled strokes, and natural body pitch
	  when treading water, swimming forward, diving down, or rising back to the surface.
	- Diving: hold LeftControl / RightControl / C on desktop, or swim forward with camera
	  pitched downward (works on both desktop and mobile touch).
	- Resurfacing & exit: hold Space / Jump while submerged to swim up; tap Jump near the
	  surface to vault cleanly upright onto docks, piers, and boats.
	- Cleans up constraints, tracks, and connections cleanly on exit, seating, or CharacterRemoving.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local OceanWaveMath = require(Shared:WaitForChild("OceanWaveMath"))
local ZoneMapConfig = require(Shared:WaitForChild("ZoneMapConfig"))

local OceanWaveVisualController = require(script.Parent:WaitForChild("OceanWaveVisualController"))

local SURFACE_FLOAT_OFFSET = -1.15
local ENTER_WATER_OFFSET = -1.05
local EXIT_WATER_OFFSET = 0.75
local SUBMERGED_DEPTH_OFFSET = -1.95

local SWIM_SURFACE_SPEED = 16
local SWIM_UNDERWATER_SPEED = 17.5
local SWIM_DIVE_SPEED = 16
local SWIM_RISE_SPEED = 20
local SURFACE_SPRING_GAIN = 5.2
local VELOCITY_SMOOTH_RATE = 9.0
local ORIENTATION_SMOOTH_RATE = 10.0

local EXIT_JUMP_UP_VELOCITY = 48
local EXIT_JUMP_FORWARD_SPEED = 18
local EXIT_JUMP_SUPPRESS_SECONDS = 0.42
local EXIT_JUMP_COOLDOWN_SECONDS = 0.65
local SEAFLOOR_CLEARANCE_STUDS = 3.0
local WORLD_MARGIN_EXTRA = -360

local MAX_SWIM_FORCE = Vector3.new(22000, 42000, 22000)
local MAX_SWIM_TORQUE = 32000

local FALLBACK_R15_SWIM_ID = "rbxassetid://913384386"
local FALLBACK_R15_SWIM_IDLE_ID = "rbxassetid://913389285"
local FALLBACK_R6_SWIM_ID = "rbxassetid://180426354"
local FALLBACK_R6_SWIM_IDLE_ID = "rbxassetid://180435571"

local WaterSwimController = {}

local localPlayer = Players.LocalPlayer
local initialized = false
local isSwimming = false
local isDiving = false
local exitSuppressUntil = 0
local exitJumpCooldownUntil = 0

local activeChar: Model? = nil
local activeHumanoid: Humanoid? = nil
local activeHrp: BasePart? = nil
local swimAttachment: Attachment? = nil
local swimVelocity: LinearVelocity? = nil
local swimOrientation: AlignOrientation? = nil
local swimBubblesEmitter: ParticleEmitter? = nil

local swimTrack: AnimationTrack? = nil
local swimIdleTrack: AnimationTrack? = nil
local activeAnimMode: "None" | "Idle" | "Swim" = "None"
local currentSwimVel = Vector3.zero
local currentYaw = 0
local currentPitch = 0

local heartbeatConn: RBXScriptConnection? = nil
local jumpRequestConn: RBXScriptConnection? = nil
local charAddedConn: RBXScriptConnection? = nil
local charRemovingConn: RBXScriptConnection? = nil

local function setSwimmingState(swimming: boolean, diving: boolean)
	if isSwimming ~= swimming then
		isSwimming = swimming
		localPlayer:SetAttribute("IsSwimming", swimming)
	end
	if isDiving ~= diving then
		isDiving = diving
		localPlayer:SetAttribute("IsDiving", diving)
	end
end

local function stopSwimAnimations(fadeTime: number)
	if swimTrack and swimTrack.IsPlaying then
		swimTrack:Stop(fadeTime)
	end
	if swimIdleTrack and swimIdleTrack.IsPlaying then
		swimIdleTrack:Stop(fadeTime)
	end
	activeAnimMode = "None"
end

local function destroySwimAnimations()
	stopSwimAnimations(0)
	if swimTrack then
		pcall(function()
			swimTrack:Destroy()
		end)
		swimTrack = nil
	end
	if swimIdleTrack then
		pcall(function()
			swimIdleTrack:Destroy()
		end)
		swimIdleTrack = nil
	end
end

local function findAnimateAnimationId(char: Model, folderName: string): string?
	local animate = char:FindFirstChild("Animate")
	if not animate then
		return nil
	end
	local container = animate:FindFirstChild(folderName)
	if not container then
		return nil
	end
	local anim = container:FindFirstChildWhichIsA("Animation")
	if anim and typeof(anim.AnimationId) == "string" and #anim.AnimationId > 0 then
		return anim.AnimationId
	end
	return nil
end

local function ensureSwimAnimations(char: Model, humanoid: Humanoid)
	if swimTrack and swimIdleTrack then
		return
	end

	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end

	local isR6 = humanoid.RigType == Enum.HumanoidRigType.R6
	local swimId = findAnimateAnimationId(char, "swim")
		or (if isR6 then FALLBACK_R6_SWIM_ID else FALLBACK_R15_SWIM_ID)
	local swimIdleId = findAnimateAnimationId(char, "swimidle")
		or (if isR6 then FALLBACK_R6_SWIM_IDLE_ID else FALLBACK_R15_SWIM_IDLE_ID)

	local function loadTrack(animId: string, name: string): AnimationTrack?
		local animObj = Instance.new("Animation")
		animObj.Name = name
		animObj.AnimationId = animId
		local ok, track = pcall(function()
			return (animator :: Animator):LoadAnimation(animObj)
		end)
		animObj:Destroy()
		if ok and track then
			track.Priority = Enum.AnimationPriority.Action
			track.Looped = true
			return track
		end
		return nil
	end

	if not swimTrack then
		swimTrack = loadTrack(swimId, "WaterSwimTrack")
	end
	if not swimIdleTrack then
		swimIdleTrack = loadTrack(swimIdleId, "WaterSwimIdleTrack")
	end
end

local function updateSwimAnimation(speed: number, isMovingActively: boolean)
	local char = activeChar
	local humanoid = activeHumanoid
	if not char or not humanoid then
		return
	end
	ensureSwimAnimations(char, humanoid)

	if isMovingActively then
		if activeAnimMode ~= "Swim" then
			if swimIdleTrack and swimIdleTrack.IsPlaying then
				swimIdleTrack:Stop(0.22)
			end
			if swimTrack and not swimTrack.IsPlaying then
				swimTrack:Play(0.22, 1.0, 1.0)
			end
			activeAnimMode = "Swim"
		end
		if swimTrack and swimTrack.IsPlaying then
			local targetRate = math.clamp(speed / 13.5, 0.85, 1.55)
			swimTrack:AdjustSpeed(targetRate)
		end
	else
		if activeAnimMode ~= "Idle" then
			if swimTrack and swimTrack.IsPlaying then
				swimTrack:Stop(0.24)
			end
			if swimIdleTrack and not swimIdleTrack.IsPlaying then
				swimIdleTrack:Play(0.24, 1.0, 0.95)
			end
			activeAnimMode = "Idle"
		end
	end
end

local function restoreUprightOrientation(hrp: BasePart)
	local look = hrp.CFrame.LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	if flatLook.Magnitude < 1e-3 then
		flatLook = Vector3.new(-math.sin(currentYaw), 0, -math.cos(currentYaw))
	else
		flatLook = flatLook.Unit
	end
	hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + flatLook * 10, Vector3.yAxis)
	hrp.AssemblyAngularVelocity = Vector3.zero
end

local function disableSwimConstraint(keepUprightReset: boolean)
	local wasSwimming = isSwimming
	if swimVelocity and swimVelocity.Parent then
		swimVelocity.Enabled = false
	end
	if swimOrientation and swimOrientation.Parent then
		swimOrientation.Enabled = false
	end
	if swimBubblesEmitter and swimBubblesEmitter.Parent then
		swimBubblesEmitter.Enabled = false
	end
	stopSwimAnimations(0.18)

	if wasSwimming and keepUprightReset and activeHrp and activeHrp.Parent then
		local seated = activeHumanoid ~= nil and activeHumanoid.SeatPart ~= nil
		if not seated then
			restoreUprightOrientation(activeHrp)
		end
	end

	if activeHumanoid and activeHumanoid.Parent then
		if activeHumanoid.PlatformStand then
			activeHumanoid.PlatformStand = false
		end
	end

	currentSwimVel = Vector3.zero
	currentPitch = 0
	setSwimmingState(false, false)
end

local function cleanupCharacterObjects()
	disableSwimConstraint(false)
	destroySwimAnimations()
	if swimVelocity then
		swimVelocity:Destroy()
		swimVelocity = nil
	end
	if swimOrientation then
		swimOrientation:Destroy()
		swimOrientation = nil
	end
	if swimBubblesEmitter then
		swimBubblesEmitter:Destroy()
		swimBubblesEmitter = nil
	end
	if swimAttachment then
		swimAttachment:Destroy()
		swimAttachment = nil
	end
	activeChar = nil
	activeHumanoid = nil
	activeHrp = nil
end

local function ensureSwimConstraints(hrp: BasePart): (LinearVelocity, AlignOrientation)
	if
		swimAttachment
		and swimAttachment.Parent == hrp
		and swimVelocity
		and swimVelocity.Parent == hrp
		and swimOrientation
		and swimOrientation.Parent == hrp
	then
		return swimVelocity, swimOrientation
	end

	if swimVelocity then
		swimVelocity:Destroy()
		swimVelocity = nil
	end
	if swimOrientation then
		swimOrientation:Destroy()
		swimOrientation = nil
	end
	if swimBubblesEmitter then
		swimBubblesEmitter:Destroy()
		swimBubblesEmitter = nil
	end
	if swimAttachment then
		swimAttachment:Destroy()
		swimAttachment = nil
	end

	local att = Instance.new("Attachment")
	att.Name = "WaterSwimAttachment"
	att.Parent = hrp
	swimAttachment = att

	local bubbles = Instance.new("ParticleEmitter")
	bubbles.Name = "SwimBubbles"
	bubbles.Enabled = false
	bubbles.LockedToPart = false
	bubbles.EmissionDirection = Enum.NormalId.Top
	bubbles.Speed = NumberRange.new(1.0, 2.4)
	bubbles.SpreadAngle = Vector2.new(35, 35)
	bubbles.Acceleration = Vector3.new(0, 3.2, 0)
	bubbles.Drag = 2.0
	bubbles.Lifetime = NumberRange.new(0.8, 1.5)
	bubbles.Rate = 10
	bubbles.LightEmission = 0.25
	bubbles.Color = ColorSequence.new(Color3.fromRGB(220, 248, 255))
	bubbles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.08),
		NumberSequenceKeypoint.new(0.5, 0.16),
		NumberSequenceKeypoint.new(1, 0.04),
	})
	bubbles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.30),
		NumberSequenceKeypoint.new(0.75, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	bubbles.Parent = att
	swimBubblesEmitter = bubbles

	local lv = Instance.new("LinearVelocity")
	lv.Name = "WaterSwimVelocity"
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	lv.MaxAxesForce = MAX_SWIM_FORCE
	lv.VectorVelocity = Vector3.zero
	lv.Enabled = false
	lv.Parent = hrp
	swimVelocity = lv

	local ao = Instance.new("AlignOrientation")
	ao.Name = "WaterSwimOrientation"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = att
	ao.MaxTorque = MAX_SWIM_TORQUE
	ao.Responsiveness = 16
	ao.RigidityEnabled = false
	ao.CFrame = hrp.CFrame
	ao.Enabled = false
	ao.Parent = hrp
	swimOrientation = ao

	return lv, ao
end

local function sampleSurfaceY(x: number, z: number): number
	local liveParams = OceanWaveVisualController.GetLiveWaveParams()
	local spatialScale = OceanWaveMath.GetSpatialScale(x, z)
	local waveY = OceanWaveMath.SampleHeight(x, z, workspace:GetServerTimeNow(), liveParams.amplitude, spatialScale)
	local depY = OceanWaveMath.GetCoveDepression(x, z)
	return ZoneMapConfig.WATER_SURFACE_Y + waveY + depY
end

local function raycastSolidGroundBelow(pos: Vector3, maxDist: number): RaycastResult?
	local exclude: { Instance } = {}
	if activeChar then
		table.insert(exclude, activeChar)
	end
	for _, waterPart in ipairs(CollectionService:GetTagged("Water")) do
		table.insert(exclude, waterPart)
	end
	local outerWaters = workspace:FindFirstChild("OuterWaters")
	local hazeFolder = outerWaters and outerWaters:FindFirstChild("OceanDepthHazeLayers")
	if hazeFolder then
		table.insert(exclude, hazeFolder)
	end
	local deepBackdrop = outerWaters and outerWaters:FindFirstChild("OceanDeepBackdropTiles")
	if deepBackdrop then
		table.insert(exclude, deepBackdrop)
	end

	local rayOrigin = pos + Vector3.new(0, 0.5, 0)
	local rayDir = Vector3.new(0, -(maxDist + 0.5), 0)

	for _ = 1, 5 do
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = exclude
		local hit = workspace:Raycast(rayOrigin, rayDir, params)
		if not hit then
			return nil
		end
		local part = hit.Instance
		if part and part:IsA("BasePart") and part.CanCollide and part.Name ~= "Water" then
			return hit
		end
		table.insert(exclude, part)
	end

	return nil
end

local function isDiveKeyHeld(): boolean
	if UserInputService:GetFocusedTextBox() ~= nil then
		return false
	end
	return UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
		or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
		or UserInputService:IsKeyDown(Enum.KeyCode.C)
end

local function isRiseInputHeld(humanoid: Humanoid): boolean
	if humanoid.Jump then
		return true
	end
	if UserInputService:GetFocusedTextBox() ~= nil then
		return false
	end
	return UserInputService:IsKeyDown(Enum.KeyCode.Space)
end

local function lerpAngle(a: number, b: number, alpha: number): number
	local diff = ((b - a + math.pi) % (math.pi * 2)) - math.pi
	return a + diff * alpha
end

local function trySurfaceExitJump()
	local humanoid = activeHumanoid
	local hrp = activeHrp
	if not isSwimming or not humanoid or not hrp or humanoid.Health <= 0 or humanoid.SeatPart ~= nil then
		return
	end

	local now = os.clock()
	if now < exitJumpCooldownUntil then
		return
	end

	local pos = hrp.Position
	local surfaceY = sampleSurfaceY(pos.X, pos.Z)
	local surfaceTargetY = surfaceY + SURFACE_FLOAT_OFFSET

	-- Only vault out of water when near the surface (deep underwater Jump swims upward instead)
	if pos.Y < surfaceTargetY - 2.3 then
		return
	end

	exitJumpCooldownUntil = now + EXIT_JUMP_COOLDOWN_SECONDS
	exitSuppressUntil = now + EXIT_JUMP_SUPPRESS_SECONDS
	disableSwimConstraint(true)

	local moveDir = humanoid.MoveDirection
	local flatMove = Vector3.new(moveDir.X, 0, moveDir.Z)
	if flatMove.Magnitude > 1e-3 then
		flatMove = flatMove.Unit
	end

	humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	hrp.AssemblyLinearVelocity = Vector3.new(
		flatMove.X * EXIT_JUMP_FORWARD_SPEED,
		EXIT_JUMP_UP_VELOCITY,
		flatMove.Z * EXIT_JUMP_FORWARD_SPEED
	)
end

local function bindCharacter(char: Model)
	cleanupCharacterObjects()
	activeChar = char

	local humanoid = char:WaitForChild("Humanoid", 5)
	local hrp = char:WaitForChild("HumanoidRootPart", 5)
	if activeChar ~= char then
		return
	end
	if humanoid and humanoid:IsA("Humanoid") and hrp and hrp:IsA("BasePart") then
		activeHumanoid = humanoid
		activeHrp = hrp
		-- Preload swim tracks cleanly once Animate initializes
		task.defer(function()
			if activeChar == char and activeHumanoid == humanoid then
				ensureSwimAnimations(char, humanoid)
			end
		end)
	end
end

local function onHeartbeat(dt: number)
	local char = activeChar
	local humanoid = activeHumanoid
	local hrp = activeHrp
	if not char or not char.Parent or not humanoid or not hrp or not hrp.Parent then
		if isSwimming then
			disableSwimConstraint(false)
		end
		return
	end

	if humanoid.Health <= 0 or humanoid.SeatPart ~= nil then
		if isSwimming then
			disableSwimConstraint(false)
		end
		return
	end

	local now = os.clock()
	if now < exitSuppressUntil then
		if isSwimming then
			disableSwimConstraint(true)
		end
		return
	end

	local pos = hrp.Position
	if not ZoneMapConfig.IsWithinWorldBounds(pos.X, pos.Z, WORLD_MARGIN_EXTRA) then
		if isSwimming then
			disableSwimConstraint(true)
		end
		return
	end

	local surfaceY = sampleSurfaceY(pos.X, pos.Z)
	local surfaceTargetY = surfaceY + SURFACE_FLOAT_OFFSET
	local diveKeyHeld = isDiveKeyHeld()
	local riseHeld = isRiseInputHeld(humanoid)

	local justEntered = false
	if not isSwimming then
		if pos.Y >= surfaceY + ENTER_WATER_OFFSET then
			return
		end
		-- Let players wade onto gently sloping beaches without buoyancy yanking them
		if pos.Y >= surfaceY - 1.8 and not diveKeyHeld then
			local groundHit = raycastSolidGroundBelow(pos, 3.6)
			if groundHit and groundHit.Position.Y >= surfaceY - 2.2 then
				return
			end
		end
		justEntered = true
	else
		-- Exit swimming if lifted onto land, pier, or teleported above water
		if pos.Y > surfaceY + EXIT_WATER_OFFSET then
			disableSwimConstraint(true)
			return
		end
		if pos.Y >= surfaceY - 1.45 and not diveKeyHeld then
			local shoreHit = raycastSolidGroundBelow(pos, 3.6)
			if shoreHit and shoreHit.Position.Y >= surfaceY - 1.5 then
				disableSwimConstraint(true)
				return
			end
		end
	end

	local lv, ao = ensureSwimConstraints(hrp)
	local clampedDt = math.clamp(dt, 1 / 240, 0.1)

	if justEntered then
		-- Initialize smoothed velocity & heading from entry momentum so transition feels seamless
		local entryVel = hrp.AssemblyLinearVelocity
		currentSwimVel = Vector3.new(entryVel.X * 0.6, math.clamp(entryVel.Y * 0.35, -14, 6), entryVel.Z * 0.6)
		local look = hrp.CFrame.LookVector
		currentYaw = math.atan2(-look.X, -look.Z)
		currentPitch = 0
		hrp.AssemblyAngularVelocity = Vector3.zero
	end

	if not humanoid.PlatformStand then
		humanoid.PlatformStand = true
	end

	local moveDir = humanoid.MoveDirection
	local flatMove = Vector3.new(moveDir.X, 0, moveDir.Z)
	local moveMag = math.min(1, flatMove.Magnitude)
	if moveMag > 1e-3 then
		flatMove = flatMove.Unit
	else
		flatMove = Vector3.zero
	end

	local cam = workspace.CurrentCamera
	local camLookY = if cam then cam.CFrame.LookVector.Y else 0
	local pitchDiving = moveMag > 0.15 and camLookY < -0.35
	local pitchRising = moveMag > 0.15 and camLookY > 0.35 and pos.Y < surfaceTargetY - 0.8
	local submerged = pos.Y < surfaceY + SUBMERGED_DEPTH_OFFSET

	local targetVy = 0
	if riseHeld and submerged then
		targetVy = SWIM_RISE_SPEED
	elseif diveKeyHeld then
		targetVy = -SWIM_DIVE_SPEED
	elseif pitchDiving then
		targetVy = camLookY * SWIM_UNDERWATER_SPEED
	elseif pitchRising then
		targetVy = math.min(SWIM_RISE_SPEED, camLookY * SWIM_UNDERWATER_SPEED)
	elseif submerged then
		-- Neutral buoyancy while hovering underwater so players can explore freely
		targetVy = 0
	else
		-- Gentle wave-following buoyancy at the surface
		targetVy = math.clamp((surfaceTargetY - pos.Y) * SURFACE_SPRING_GAIN, -8, 11)
	end

	-- Prevent driving into the seafloor while diving
	if targetVy < 0 then
		local floorHit = raycastSolidGroundBelow(pos, SEAFLOOR_CLEARANCE_STUDS)
		if floorHit then
			targetVy = 0
		end
	end

	-- Prevent swimming above the water surface without an explicit exit jump
	if pos.Y >= surfaceTargetY and targetVy > 0 and not riseHeld then
		targetVy = math.min(targetVy, math.max(0, (surfaceTargetY - pos.Y) * SURFACE_SPRING_GAIN))
	end

	local horizSpeed = if submerged or diveKeyHeld or pitchDiving then SWIM_UNDERWATER_SPEED else SWIM_SURFACE_SPEED
	local targetVel = Vector3.new(
		flatMove.X * moveMag * horizSpeed,
		targetVy,
		flatMove.Z * moveMag * horizSpeed
	)

	local velAlpha = 1 - math.exp(-clampedDt * VELOCITY_SMOOTH_RATE)
	currentSwimVel = currentSwimVel:Lerp(targetVel, velAlpha)
	lv.VectorVelocity = currentSwimVel
	lv.Enabled = true

	-- Smooth facing yaw + natural body pitch for treading, horizontal swimming, diving, and rising
	local orientAlpha = 1 - math.exp(-clampedDt * ORIENTATION_SMOOTH_RATE)
	if moveMag > 0.12 then
		local targetYaw = math.atan2(-flatMove.X, -flatMove.Z)
		currentYaw = lerpAngle(currentYaw, targetYaw, orientAlpha)
	end

	local horizVelMag = Vector3.new(currentSwimVel.X, 0, currentSwimVel.Z).Magnitude
	local verticalControlActive = diveKeyHeld or (riseHeld and submerged) or pitchDiving or pitchRising
	local isMovingActively = moveMag > 0.12 or verticalControlActive

	local targetPitch = 0
	if isMovingActively then
		if diveKeyHeld and moveMag <= 0.12 then
			targetPitch = math.rad(-62)
		elseif riseHeld and submerged and moveMag <= 0.12 then
			targetPitch = math.rad(-8)
		else
			-- Streamlined forward swim lean (-42 deg horizontal) blended with dive/rise angle
			local swimAngle = math.atan2(currentSwimVel.Y, math.max(horizVelMag, 6))
			targetPitch = math.clamp(math.rad(-42) + swimAngle * 0.65, math.rad(-76), math.rad(-4))
		end
	else
		-- Upright gentle tread-water posture when hovering/floating still
		targetPitch = math.rad(-4)
	end

	currentPitch = currentPitch + (targetPitch - currentPitch) * orientAlpha
	ao.CFrame = CFrame.fromOrientation(0, currentYaw, 0) * CFrame.Angles(currentPitch, 0, 0)
	ao.Enabled = true

	local animSpeed = math.max(horizVelMag, math.abs(currentSwimVel.Y))
	updateSwimAnimation(animSpeed, isMovingActively)

	local nowDiving = submerged or diveKeyHeld or pitchDiving
	if swimBubblesEmitter and swimBubblesEmitter.Parent then
		local showBubbles = isMovingActively or submerged
		swimBubblesEmitter.Enabled = showBubbles
		if showBubbles then
			swimBubblesEmitter.Rate = if isMovingActively then 14 else 5
		end
	end
	setSwimmingState(true, nowDiving)
end

function WaterSwimController.Init()
	if initialized then
		return
	end
	initialized = true
	localPlayer:SetAttribute("IsSwimming", false)
	localPlayer:SetAttribute("IsDiving", false)

	charAddedConn = localPlayer.CharacterAdded:Connect(bindCharacter)
	charRemovingConn = localPlayer.CharacterRemoving:Connect(cleanupCharacterObjects)
	if localPlayer.Character then
		task.spawn(bindCharacter, localPlayer.Character)
	end

	jumpRequestConn = UserInputService.JumpRequest:Connect(trySurfaceExitJump)
	heartbeatConn = RunService.Heartbeat:Connect(onHeartbeat)
end

function WaterSwimController.Destroy()
	if heartbeatConn then
		heartbeatConn:Disconnect()
		heartbeatConn = nil
	end
	if jumpRequestConn then
		jumpRequestConn:Disconnect()
		jumpRequestConn = nil
	end
	if charAddedConn then
		charAddedConn:Disconnect()
		charAddedConn = nil
	end
	if charRemovingConn then
		charRemovingConn:Disconnect()
		charRemovingConn = nil
	end
	cleanupCharacterObjects()
	initialized = false
end

return WaterSwimController
