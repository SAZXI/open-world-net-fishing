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
local ZoneMapConfig = require(Shared:WaitForChild("ZoneMapConfig"))

local NauticalUi = require(script.Parent.Parent:WaitForChild("NauticalUi"))
local OceanWaveVisualController = require(script.Parent:WaitForChild("OceanWaveVisualController"))

local SURFACE_TREAD_FLOAT_OFFSET = -0.65
local SURFACE_SWIM_FLOAT_OFFSET = -0.38
local ENTER_WATER_OFFSET = -0.95
local EXIT_WATER_OFFSET = 0.65
local SUBMERGED_DEPTH_OFFSET = -1.65
local WADE_FLOOR_DEPTH = 2.6
local SHORE_EXIT_FLOOR_DEPTH = 2.0

local SWIM_SURFACE_SPEED = 16
local SWIM_UNDERWATER_SPEED = 17.5
local SWIM_DIVE_SPEED = 16
local SWIM_RISE_SPEED = 20
local SURFACE_SPRING_GAIN = 5.2
local VELOCITY_SMOOTH_RATE = 9.0
local ORIENTATION_SMOOTH_RATE = 10.0

local OPEN_WATER_HOP_VELOCITY = 28
local MIN_VAULT_UP_VELOCITY = 30
local MAX_VAULT_UP_VELOCITY = 50
local EXIT_JUMP_FORWARD_SPEED = 18
local VAULT_FORWARD_SPEED = 20
local EXIT_JUMP_SUPPRESS_SECONDS = 0.44
local EXIT_JUMP_COOLDOWN_SECONDS = 0.65
local SEAFLOOR_CLEARANCE_STUDS = 3.0
local LEDGE_MAX_HEIGHT = 5.0
local LEDGE_MIN_HEIGHT = 0.35
local WORLD_MARGIN_EXTRA = 0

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

local swimTrack: AnimationTrack? = nil
local swimIdleTrack: AnimationTrack? = nil
local activeAnimMode: "None" | "Idle" | "Swim" = "None"
local currentSwimVel = Vector3.zero
local currentYaw = 0
local currentPitch = 0
local touchDiveHeld = false
local touchRiseHeld = false
local activeDiveTouch: InputObject? = nil
local activeRiseTouch: InputObject? = nil

local cachedSolidParams: RaycastParams? = nil
local solidParamsExpireAt = 0

local touchGui: ScreenGui? = nil
local touchDiveBtn: TextButton? = nil
local touchDiveStroke: UIStroke? = nil
local touchRiseBtn: TextButton? = nil
local touchRiseStroke: UIStroke? = nil
local touchConnections: { RBXScriptConnection } = {}

local heartbeatConn: RBXScriptConnection? = nil
local jumpRequestConn: RBXScriptConnection? = nil
local charAddedConn: RBXScriptConnection? = nil
local charRemovingConn: RBXScriptConnection? = nil
local seatChangedConn: RBXScriptConnection? = nil

local updateTouchControlsVisual: () -> ()

local function setSwimmingState(swimming: boolean, diving: boolean)
	local changed = false
	if isSwimming ~= swimming then
		isSwimming = swimming
		localPlayer:SetAttribute("IsSwimming", swimming)
		changed = true
	end
	if isDiving ~= diving then
		isDiving = diving
		localPlayer:SetAttribute("IsDiving", diving)
		changed = true
	end
	if not swimming then
		touchDiveHeld = false
		touchRiseHeld = false
	end
	if changed and updateTouchControlsVisual then
		updateTouchControlsVisual()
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
	-- Always reconstruct horizontal facing from tracked swim yaw; when pitched near
	-- -90 deg or diving past -90 deg, LookVector points down or backward.
	local flatLook = Vector3.new(-math.sin(currentYaw), 0, -math.cos(currentYaw))
	if flatLook.Magnitude < 1e-3 then
		flatLook = Vector3.new(0, 0, -1)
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
	if seatChangedConn then
		seatChangedConn:Disconnect()
		seatChangedConn = nil
	end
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
	if swimAttachment then
		swimAttachment:Destroy()
		swimAttachment = nil
	end
	activeChar = nil
	activeHumanoid = nil
	activeHrp = nil
	solidParamsExpireAt = 0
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
	if swimAttachment then
		swimAttachment:Destroy()
		swimAttachment = nil
	end

	local att = Instance.new("Attachment")
	att.Name = "WaterSwimAttachment"
	att.Parent = hrp
	swimAttachment = att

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
	return OceanWaveVisualController.SampleSurfaceHeight(x, z)
end

local function getSolidRaycastParams(): RaycastParams
	local now = os.clock()
	if cachedSolidParams and now < solidParamsExpireAt then
		return cachedSolidParams
	end

	local exclude: { Instance } = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character then
			table.insert(exclude, plr.Character)
		end
	end
	for _, waterPart in ipairs(CollectionService:GetTagged("Water")) do
		table.insert(exclude, waterPart)
	end
	for _, folderName in ipairs({
		"ClientOceanVisuals",
		"LocalBoatWaterVfx",
		"LocalOceanSurfaceAccents",
		"LocalBeachSwash",
		"LocalUnderwaterDetails",
		"NetCastingVisuals",
		"FishShadows",
		"VisibleFishPrototypeVisuals",
	}) do
		local folder = workspace:FindFirstChild(folderName)
		if folder then
			table.insert(exclude, folder)
		end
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

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude
	params.IgnoreWater = true
	params.RespectCanCollide = true
	cachedSolidParams = params
	solidParamsExpireAt = now + 0.5
	return params
end

local function raycastSolidGroundBelow(pos: Vector3, maxDist: number): RaycastResult?
	local params = getSolidRaycastParams()
	local hit = workspace:Raycast(pos + Vector3.new(0, 0.5, 0), Vector3.new(0, -(maxDist + 0.5), 0), params)
	if not hit then
		return nil
	end
	if hit.Material == Enum.Material.Water or hit.Instance.Name == "Water" then
		return nil
	end
	return hit
end

local function detectClimbableLedge(pos: Vector3, forwardDir: Vector3, surfaceY: number): (number?, Vector3?)
	if forwardDir.Magnitude < 1e-3 then
		return nil, nil
	end
	local dir = forwardDir.Unit
	local params = getSolidRaycastParams()
	local probeTopY = surfaceY + LEDGE_MAX_HEIGHT + 1.2
	local probeSpan = LEDGE_MAX_HEIGHT + 2.2

	for _, ahead in ipairs({ 2.2, 3.6 }) do
		local probeOrigin = Vector3.new(pos.X + dir.X * ahead, probeTopY, pos.Z + dir.Z * ahead)
		local hit = workspace:Raycast(probeOrigin, Vector3.new(0, -probeSpan, 0), params)
		if hit and hit.Normal.Y >= 0.65 and hit.Material ~= Enum.Material.Water then
			local ledgeHeight = hit.Position.Y - surfaceY
			if ledgeHeight >= LEDGE_MIN_HEIGHT and ledgeHeight <= LEDGE_MAX_HEIGHT then
				-- Confirm headspace above the landing spot so we do not launch into an overhang.
				local clearCheck = workspace:Raycast(hit.Position + Vector3.new(0, 0.35, 0), Vector3.new(0, 4.2, 0), params)
				if not clearCheck then
					return hit.Position.Y, dir
				end
			end
		end
	end

	return nil, nil
end

local function isDiveKeyHeld(): boolean
	if touchDiveHeld then
		return true
	end
	if UserInputService:GetFocusedTextBox() ~= nil then
		return false
	end
	return UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
		or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
		or UserInputService:IsKeyDown(Enum.KeyCode.C)
end

local function isRiseInputHeld(humanoid: Humanoid): boolean
	if touchRiseHeld or humanoid.Jump then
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
	local surfaceTargetY = surfaceY + SURFACE_TREAD_FLOAT_OFFSET

	-- Deep underwater Jump swims upward smoothly instead of triggering an exit hop.
	if pos.Y < surfaceTargetY - 1.8 then
		return
	end

	local moveDir = humanoid.MoveDirection
	local flatMove = Vector3.new(moveDir.X, 0, moveDir.Z)
	local yawDir = Vector3.new(-math.sin(currentYaw), 0, -math.cos(currentYaw))
	local probeDir = if flatMove.Magnitude > 1e-3
		then flatMove.Unit
		elseif yawDir.Magnitude > 1e-3 then yawDir.Unit
		else Vector3.new(0, 0, -1)

	local ledgeTopY, vaultDir = detectClimbableLedge(pos, probeDir, surfaceY)

	exitJumpCooldownUntil = now + EXIT_JUMP_COOLDOWN_SECONDS
	exitSuppressUntil = now + EXIT_JUMP_SUPPRESS_SECONDS
	disableSwimConstraint(true)

	local upVel = OPEN_WATER_HOP_VELOCITY
	local horizDir = if flatMove.Magnitude > 1e-3 then flatMove.Unit else Vector3.zero
	local horizSpeed = EXIT_JUMP_FORWARD_SPEED

	if ledgeTopY and vaultDir then
		local neededRise = math.max(1.2, (ledgeTopY + 1.55) - pos.Y)
		local g = math.max(workspace.Gravity, 100)
		upVel = math.clamp(math.sqrt(2 * g * neededRise), MIN_VAULT_UP_VELOCITY, MAX_VAULT_UP_VELOCITY)
		horizDir = vaultDir
		horizSpeed = VAULT_FORWARD_SPEED
	end

	humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	hrp.AssemblyLinearVelocity = Vector3.new(
		horizDir.X * horizSpeed,
		upVel,
		horizDir.Z * horizSpeed
	)
end

local function makeTouchSwimButton(parent: ScreenGui, name: string, labelText: string, posYOffset: number): (TextButton, UIStroke)
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.AnchorPoint = Vector2.new(1, 1)
	btn.Position = UDim2.new(1, -16, 1, posYOffset)
	btn.Size = UDim2.fromOffset(88, 44)
	btn.AutoButtonColor = false
	btn.BackgroundColor3 = NauticalUi.Colors.Deep
	btn.BackgroundTransparency = 0.08
	btn.BorderSizePixel = 0
	btn.FontFace = NauticalUi.Fonts.Strong
	btn.Text = labelText
	btn.TextSize = 15
	btn.TextColor3 = NauticalUi.Colors.Cream
	btn.Visible = false
	btn.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = btn

	local stroke = Instance.new("UIStroke")
	stroke.Color = NauticalUi.Colors.Brass
	stroke.Thickness = 1.6
	stroke.Transparency = 0.15
	stroke.Parent = btn

	return btn, stroke
end

updateTouchControlsVisual = function()
	local diveBtn, diveStroke = touchDiveBtn, touchDiveStroke
	local riseBtn, riseStroke = touchRiseBtn, touchRiseStroke
	if not diveBtn or not diveStroke or not riseBtn or not riseStroke then
		return
	end

	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	local modalOpen = playerGui ~= nil and playerGui:GetAttribute("NauticalModalOpen") == true
	local photoMode = localPlayer:GetAttribute("PhotoModeActive") == true
	local seated = activeHumanoid ~= nil and activeHumanoid.SeatPart ~= nil
	local isTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
	local show = isTouch and isSwimming and not modalOpen and not photoMode and not seated

	local gui = touchGui
	local camera = workspace.CurrentCamera
	local safeH = if gui and gui.AbsoluteSize.Y > 0
		then gui.AbsoluteSize.Y
		elseif camera then camera.ViewportSize.Y
		else 768
	local shortLandscape = safeH < 460
	diveBtn.Size = UDim2.fromOffset(if shortLandscape then 72 else 88, if shortLandscape then 36 else 44)
	riseBtn.Size = UDim2.fromOffset(if shortLandscape then 72 else 88, if shortLandscape then 36 else 44)
	diveBtn.TextSize = if shortLandscape then 13 else 15
	riseBtn.TextSize = if shortLandscape then 13 else 15
	diveBtn.Position = UDim2.new(1, -16, 1, if shortLandscape then -114 else -172)
	riseBtn.Position = UDim2.new(1, -16, 1, if shortLandscape then -160 else -224)

	diveBtn.Visible = show
	riseBtn.Visible = show
	if not show then
		touchDiveHeld = false
		touchRiseHeld = false
		activeDiveTouch = nil
		activeRiseTouch = nil
	end

	if touchDiveHeld then
		diveBtn.BackgroundColor3 = NauticalUi.Colors.Panel:Lerp(NauticalUi.Colors.Sea, 0.28)
		diveStroke.Color = NauticalUi.Colors.Sea
	else
		diveBtn.BackgroundColor3 = NauticalUi.Colors.Deep
		diveStroke.Color = NauticalUi.Colors.Brass
	end

	if touchRiseHeld then
		riseBtn.BackgroundColor3 = NauticalUi.Colors.Panel:Lerp(NauticalUi.Colors.Sea, 0.28)
		riseStroke.Color = NauticalUi.Colors.Sea
	else
		riseBtn.BackgroundColor3 = NauticalUi.Colors.Deep
		riseStroke.Color = NauticalUi.Colors.Brass
	end
end

local function ensureTouchControls()
	if touchGui and touchGui.Parent then
		return
	end
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui") or localPlayer:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "WaterSwimTouchHUD"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.DisplayOrder = 15
	gui.Parent = playerGui

	local riseBtn, riseStroke = makeTouchSwimButton(gui, "SwimUpButton", "Up", -224)
	local diveBtn, diveStroke = makeTouchSwimButton(gui, "SwimDiveButton", "Dive", -172)

	table.insert(touchConnections, diveBtn.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			activeDiveTouch = input
			touchDiveHeld = true
			updateTouchControlsVisual()
		end
	end))
	table.insert(touchConnections, riseBtn.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			activeRiseTouch = input
			touchRiseHeld = true
			updateTouchControlsVisual()
			trySurfaceExitJump()
		end
	end))
	table.insert(touchConnections, UserInputService.InputEnded:Connect(function(input: InputObject)
		if input == activeDiveTouch then
			activeDiveTouch = nil
			touchDiveHeld = false
			updateTouchControlsVisual()
		end
		if input == activeRiseTouch then
			activeRiseTouch = nil
			touchRiseHeld = false
			updateTouchControlsVisual()
		end
	end))

	table.insert(touchConnections, playerGui:GetAttributeChangedSignal("NauticalModalOpen"):Connect(updateTouchControlsVisual))
	table.insert(touchConnections, UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateTouchControlsVisual))
	table.insert(touchConnections, localPlayer:GetAttributeChangedSignal("PhotoModeActive"):Connect(updateTouchControlsVisual))
	table.insert(touchConnections, gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateTouchControlsVisual))

	touchGui = gui
	touchDiveBtn = diveBtn
	touchDiveStroke = diveStroke
	touchRiseBtn = riseBtn
	touchRiseStroke = riseStroke
	updateTouchControlsVisual()
end

local function destroyTouchControls()
	for _, conn in ipairs(touchConnections) do
		conn:Disconnect()
	end
	table.clear(touchConnections)
	touchDiveHeld = false
	touchRiseHeld = false
	activeDiveTouch = nil
	activeRiseTouch = nil
	if touchGui and touchGui.Parent then
		touchGui:Destroy()
	end
	touchGui = nil
	touchDiveBtn = nil
	touchDiveStroke = nil
	touchRiseBtn = nil
	touchRiseStroke = nil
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
		solidParamsExpireAt = 0
		seatChangedConn = humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
			if humanoid.SeatPart ~= nil and isSwimming then
				disableSwimConstraint(false)
			end
			updateTouchControlsVisual()
		end)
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
	local diveKeyHeld = isDiveKeyHeld()
	local riseHeld = isRiseInputHeld(humanoid)

	local justEntered = false
	if not isSwimming then
		if pos.Y >= surfaceY + ENTER_WATER_OFFSET then
			return
		end
		-- Let players wade onto gently sloping beaches without PlatformStand flicker.
		if not diveKeyHeld then
			local groundHit = raycastSolidGroundBelow(pos, 4.2)
			if groundHit and groundHit.Position.Y >= surfaceY - WADE_FLOOR_DEPTH then
				return
			end
		end
		justEntered = true
	else
		-- Exit swimming if lifted onto land, pier, or teleported above water.
		if pos.Y > surfaceY + EXIT_WATER_OFFSET then
			disableSwimConstraint(true)
			return
		end
		-- Clean 0.6-stud hysteresis band (enter floor < -2.6, exit floor >= -2.0).
		if pos.Y >= surfaceY - 1.35 and not diveKeyHeld then
			local shoreHit = raycastSolidGroundBelow(pos, 4.0)
			if shoreHit and shoreHit.Position.Y >= surfaceY - SHORE_EXIT_FLOOR_DEPTH then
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

	local floatOffset = SURFACE_TREAD_FLOAT_OFFSET + (SURFACE_SWIM_FLOAT_OFFSET - SURFACE_TREAD_FLOAT_OFFSET) * moveMag
	local surfaceTargetY = surfaceY + floatOffset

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

	-- Smooth facing yaw + natural body pitch for treading, horizontal swimming, diving, and rising.
	-- In Roblox R15, the swim animation is authored upright along +Y, so -90 deg around local +X
	-- places the avatar horizontally face-down, and < -90 deg pitches head-first downward.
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
			targetPitch = math.rad(-140)
		elseif riseHeld and submerged and moveMag <= 0.12 then
			targetPitch = math.rad(-18)
		elseif not submerged and not diveKeyHeld and not pitchDiving then
			-- Horizontal surface swim with head slightly lifted above the waterline
			targetPitch = math.rad(-76)
		else
			-- Streamlined horizontal underwater glide (-86 deg) tilted smoothly into dives and ascents
			local swimAngle = math.atan2(currentSwimVel.Y, math.max(horizVelMag, 4))
			targetPitch = math.clamp(math.rad(-86) + swimAngle * 0.85, math.rad(-148), math.rad(-18))
		end
	else
		-- Upright gentle tread-water posture when hovering/floating still
		targetPitch = math.rad(-8)
	end

	currentPitch = currentPitch + (targetPitch - currentPitch) * orientAlpha
	ao.CFrame = CFrame.fromOrientation(0, currentYaw, 0) * CFrame.Angles(currentPitch, 0, 0)
	ao.Enabled = true

	local animSpeed = math.max(horizVelMag, math.abs(currentSwimVel.Y))
	updateSwimAnimation(animSpeed, isMovingActively)

	local nowDiving = submerged or diveKeyHeld or pitchDiving
	setSwimmingState(true, nowDiving)
end

function WaterSwimController.Init()
	if initialized then
		return
	end
	initialized = true
	localPlayer:SetAttribute("IsSwimming", false)
	localPlayer:SetAttribute("IsDiving", false)

	ensureTouchControls()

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
	destroyTouchControls()
	cleanupCharacterObjects()
	initialized = false
end

return WaterSwimController
