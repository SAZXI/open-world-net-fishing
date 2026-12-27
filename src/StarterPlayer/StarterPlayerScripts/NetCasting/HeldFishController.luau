--!strict
--[[
	Interactive Fish Pull-Out Controller & 3D Hand Renderer.
	- Renders held fish in every player's hand (including late-joiners) from replicated Player Attributes.
	- Uses FishVisualRigUtil.CloneHeroFish so vertex colors, size scaling (Small..Colossal),
	  mutation highlights/particles, and gentle living tail/flop motion match the live world models.
	- Applies a subtle R15 right-arm display pose (cleaned before Animator via PreAnimation).
	- Provides a clean, touch-safe HUD quick-toggle pill (Hold Fish / Put Away) that auto-stows
	  when casting, boating, or when the held fish leaves your bag.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FishConfig = require(Shared:WaitForChild("FishConfig"))

local FishVisualRigUtil = require(script.Parent:WaitForChild("FishVisualRigUtil"))
local MutationVfx = require(script.Parent:WaitForChild("MutationVfx"))

local rootScripts = script.Parent.Parent
local EconomyState = require(rootScripts:WaitForChild("Economy"):WaitForChild("EconomyStateStore"))
local Harbor = require(rootScripts:WaitForChild("HarborSignal"))
local Ui = require(rootScripts:WaitForChild("NauticalUi"))
local Motion = require(rootScripts:WaitForChild("HudMotion"))

export type HoldableFish = {
	uid: string,
	fishId: string,
	weight: number,
	sizeTier: string?,
	mutations: { string }?,
}

type HeldRender = {
	player: Player,
	character: Model,
	rootPart: BasePart,
	handPart: BasePart,
	fishKey: string,
	handle: FishVisualRigUtil.RiggedFishHandle,
	halfSpan: number,
	phase: number,
	startedAt: number,
	isTwoHanded: boolean,
	rightShoulder: (Motor6D | AnimationConstraint)?,
	rightElbow: (Motor6D | AnimationConstraint)?,
	rightWrist: (Motor6D | AnimationConstraint)?,
	leftShoulder: (Motor6D | AnimationConstraint)?,
	leftElbow: (Motor6D | AnimationConstraint)?,
	prevRightShoulder: CFrame?,
	prevRightElbow: CFrame?,
	prevRightWrist: CFrame?,
	prevLeftShoulder: CFrame?,
	prevLeftElbow: CFrame?,
}

local HeldFishController = {}

local localPlayer = Players.LocalPlayer
local setHeldFishRemote: RemoteEvent? = nil
local initialized = false

local renders: { [number]: HeldRender } = {}
local playerConns: { [number]: { RBXScriptConnection } } = {}
local listeners: { (string?) -> () } = {}

local lastPreferredUid: string? = nil
local visualFolder: Folder? = nil

-- HUD references
local hudGui: ScreenGui? = nil
local pillBtn: TextButton? = nil
local pillDot: Frame? = nil
local pillTitle: TextLabel? = nil
local pillSub: TextLabel? = nil
local pillStroke: UIStroke? = nil

local function isTouchOnly(): boolean
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function ensureVisualFolder(): Folder
	if visualFolder and visualFolder.Parent then
		return visualFolder
	end
	local existing = workspace:FindFirstChild("HeldFishVisuals")
	if existing and existing:IsA("Folder") then
		visualFolder = existing
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "HeldFishVisuals"
	folder.Parent = workspace
	visualFolder = folder
	return folder
end

local function parseMutations(raw: any): { string }
	local out: { string } = {}
	if typeof(raw) ~= "string" or raw == "" then
		return out
	end
	for part in string.gmatch(raw, "[^,]+") do
		table.insert(out, part)
		if #out >= 2 then
			break
		end
	end
	return out
end

local function clearArmPose(render: HeldRender)
	if render.prevRightShoulder and render.rightShoulder and render.rightShoulder.Parent then
		render.rightShoulder.Transform = render.prevRightShoulder:Inverse() * render.rightShoulder.Transform
	end
	if render.prevRightElbow and render.rightElbow and render.rightElbow.Parent then
		render.rightElbow.Transform = render.prevRightElbow:Inverse() * render.rightElbow.Transform
	end
	if render.prevRightWrist and render.rightWrist and render.rightWrist.Parent then
		render.rightWrist.Transform = render.prevRightWrist:Inverse() * render.rightWrist.Transform
	end
	if render.prevLeftShoulder and render.leftShoulder and render.leftShoulder.Parent then
		render.leftShoulder.Transform = render.prevLeftShoulder:Inverse() * render.leftShoulder.Transform
	end
	if render.prevLeftElbow and render.leftElbow and render.leftElbow.Parent then
		render.leftElbow.Transform = render.prevLeftElbow:Inverse() * render.leftElbow.Transform
	end
	render.prevRightShoulder = nil
	render.prevRightElbow = nil
	render.prevRightWrist = nil
	render.prevLeftShoulder = nil
	render.prevLeftElbow = nil
end

local function destroyRender(userId: number)
	local existing = renders[userId]
	if not existing then
		return
	end
	clearArmPose(existing)
	FishVisualRigUtil.DestroyHandle(existing.handle)
	renders[userId] = nil
end

local function findJoint(character: Model, targetName: string): (Motor6D | AnimationConstraint)?
	for _, obj in ipairs(character:GetDescendants()) do
		if (obj:IsA("Motor6D") or obj:IsA("AnimationConstraint")) and string.gsub(obj.Name, "%s", "") == targetName then
			return obj
		end
	end
	return nil
end

local function computeHandScale(fishId: string, sizeTier: string): number
	local spec = FishConfig.Get(fishId)
	local tierSpec = FishConfig.ResolveSizeTier(sizeTier)
	local sizeClass = if spec then spec.SizeClass else "M"
	-- Keep Small/Medium fish comfortable in one hand and Large/Colossal fish dramatically huge!
	local classBase = if sizeClass == "S" then 0.56 elseif sizeClass == "L" then 0.88 else 0.72
	return math.clamp(classBase * tierSpec.VisualScale, 0.42, 1.55)
end

local function syncPlayerRender(player: Player)
	local userId = player.UserId
	local rawFishId = player:GetAttribute("HeldFishId")
	if typeof(rawFishId) ~= "string" or rawFishId == "" then
		destroyRender(userId)
		return
	end

	local character = player.Character
	if not character then
		destroyRender(userId)
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or humanoid.SeatPart ~= nil then
		destroyRender(userId)
		return
	end

	local rootInst = character:FindFirstChild("HumanoidRootPart")
	local handInst = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	if not rootInst or not rootInst:IsA("BasePart") or not handInst or not handInst:IsA("BasePart") then
		destroyRender(userId)
		return
	end

	local sizeTier = if typeof(player:GetAttribute("HeldFishSizeTier")) == "string"
		then player:GetAttribute("HeldFishSizeTier") :: string
		else FishConfig.DEFAULT_SIZE_TIER
	local rawMuts = player:GetAttribute("HeldFishMutations")
	local mutStr = if typeof(rawMuts) == "string" then rawMuts else ""
	local fishKey = rawFishId .. "|" .. sizeTier .. "|" .. mutStr

	local existing = renders[userId]
	if existing and existing.character == character and existing.fishKey == fishKey and existing.handle.model.Parent then
		return
	end

	destroyRender(userId)

	local scale = computeHandScale(rawFishId, sizeTier)
	local folder = ensureVisualFolder()
	local handle = FishVisualRigUtil.CloneHeroFish(rawFishId, scale, folder, "HeldFish_" .. tostring(userId), true)
	if not handle then
		return
	end

	-- Ensure all parts are massless, non-colliding, and anchored (driven cleanly in PreSimulation)
	for _, desc in ipairs(handle.model:GetDescendants()) do
		if desc:IsA("BasePart") then
			desc.Anchored = true
			desc.CanCollide = false
			desc.CanQuery = false
			desc.CanTouch = false
			desc.Massless = true
		end
	end

	local muts = parseMutations(mutStr)
	FishVisualRigUtil.ApplyMutationVisuals(handle, muts)
	FishVisualRigUtil.AttachSoftFillLight(handle, 0.40, 5.5)
	FishVisualRigUtil.CrossfadeMode(handle, "Swim", 0.15)
	FishVisualRigUtil.SetSwimSpeed(handle, 0.55)

	local extents = handle.rootPart.Size
	local halfSpan = math.clamp(math.max(extents.X, extents.Y, extents.Z) * 0.28, 0.18, 1.35)
	local isTwoHanded = sizeTier == "Huge" or sizeTier == "Colossal"

	renders[userId] = {
		player = player,
		character = character,
		rootPart = rootInst,
		handPart = handInst,
		fishKey = fishKey,
		handle = handle,
		halfSpan = halfSpan,
		phase = (userId % 97) * 0.13,
		startedAt = os.clock(),
		isTwoHanded = isTwoHanded,
		rightShoulder = findJoint(character, "RightShoulder"),
		rightElbow = findJoint(character, "RightElbow"),
		rightWrist = findJoint(character, "RightWrist"),
		leftShoulder = findJoint(character, "LeftShoulder"),
		leftElbow = findJoint(character, "LeftElbow"),
		prevRightShoulder = nil,
		prevRightElbow = nil,
		prevRightWrist = nil,
		prevLeftShoulder = nil,
		prevLeftElbow = nil,
	}
end

local function notifyListeners()
	local heldUid = HeldFishController.GetHeldUid()
	for _, fn in ipairs(listeners) do
		fn(heldUid)
	end
end

local function findFishInBagByUid(uid: string?): EconomyState.FishItem?
	if not uid then
		return nil
	end
	local state = EconomyState.GetState()
	for _, fish in ipairs(state.fish) do
		if fish.uid == uid then
			return fish
		end
	end
	return nil
end

local function refreshHudPill()
	if not pillBtn or not pillDot or not pillTitle or not pillSub or not pillStroke then
		return
	end
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	local photoActive = localPlayer:GetAttribute("PhotoModeActive") == true
	local modalOpen = playerGui ~= nil and playerGui:GetAttribute("NauticalModalOpen") == true

	local state = EconomyState.GetState()
	local hasFish = #state.fish > 0
	local heldFishId = localPlayer:GetAttribute("HeldFishId")
	local isHolding = typeof(heldFishId) == "string" and heldFishId ~= ""

	-- Hide when bag is empty, in Photo Mode, or while a full modal is open
	pillBtn.Visible = (hasFish or isHolding) and not photoActive and not modalOpen
	if not pillBtn.Visible then
		return
	end

	-- Keep bottom-left on Desktop, and cleanly below top-left shortcuts on Touch (clear of thumbstick)
	if isTouchOnly() then
		pillBtn.AnchorPoint = Vector2.new(0, 0)
		pillBtn.Position = UDim2.fromOffset(14, 108)
		pillBtn.Size = UDim2.fromOffset(164, 46)
	else
		pillBtn.AnchorPoint = Vector2.new(0, 1)
		pillBtn.Position = UDim2.new(0, 14, 1, -12)
		pillBtn.Size = UDim2.fromOffset(194, 48)
	end

	if isHolding then
		local spec = FishConfig.Get(heldFishId :: string)
		local sizeTier = if typeof(localPlayer:GetAttribute("HeldFishSizeTier")) == "string"
			then localPlayer:GetAttribute("HeldFishSizeTier") :: string
			else "Normal"
		local muts = parseMutations(localPlayer:GetAttribute("HeldFishMutations"))
		local accent = if muts[1] then (MutationVfx.Color(muts[1]) or Harbor.Colors.Gold) else Harbor.Colors.Gold
		local displayName = if spec then spec.DisplayName else (heldFishId :: string)
		pillTitle.Text = if sizeTier ~= "Normal" then (sizeTier .. " " .. displayName) else displayName
		pillTitle.TextColor3 = accent
		pillSub.Text = "Tap to put away"
		pillDot.BackgroundColor3 = accent
		pillStroke.Color = accent
		pillStroke.Transparency = 0.20
	else
		local previewFish = findFishInBagByUid(lastPreferredUid) or state.fish[#state.fish]
		local spec = if previewFish then FishConfig.Get(previewFish.fishId) else nil
		local previewName = if spec then spec.DisplayName else "Latest Catch"
		pillTitle.Text = "Hold Fish"
		pillTitle.TextColor3 = Ui.Colors.Cream
		pillSub.Text = previewName
		pillDot.BackgroundColor3 = Harbor.Colors.Sea
		pillStroke.Color = Harbor.Colors.Edge
		pillStroke.Transparency = 0.55
	end
end

local function buildHud()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("HeldFishHUD")
	if existing then
		existing:Destroy()
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "HeldFishHUD"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.DisplayOrder = 16
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui
	hudGui = gui

	local btn = Instance.new("TextButton")
	btn.Name = "HeldFishPill"
	btn.Text = ""
	btn.AutoButtonColor = true
	btn.BackgroundColor3 = Harbor.Colors.Panel
	btn.BackgroundTransparency = 0.05
	btn.BorderSizePixel = 0
	btn.Visible = false
	btn.Parent = gui
	pillBtn = btn

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = btn

	local stroke = Instance.new("UIStroke")
	stroke.Color = Harbor.Colors.Edge
	stroke.Transparency = 0.55
	stroke.Thickness = 1.2
	stroke.Parent = btn
	pillStroke = stroke

	local dot = Instance.new("Frame")
	dot.Name = "StatusDot"
	dot.AnchorPoint = Vector2.new(0, 0.5)
	dot.Position = UDim2.new(0, 12, 0.5, 0)
	dot.Size = UDim2.fromOffset(10, 10)
	dot.BackgroundColor3 = Harbor.Colors.Sea
	dot.BorderSizePixel = 0
	dot.Parent = btn
	local dotCorner = Instance.new("UICorner")
	dotCorner.CornerRadius = UDim.new(1, 0)
	dotCorner.Parent = dot
	pillDot = dot

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(30, 6)
	title.Size = UDim2.new(1, -38, 0, 18)
	title.FontFace = Ui.Fonts.Strong
	title.TextSize = 14
	title.TextColor3 = Ui.Colors.Cream
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.Text = "Hold Fish"
	title.Parent = btn
	pillTitle = title

	local sub = Instance.new("TextLabel")
	sub.Name = "Subtitle"
	sub.BackgroundTransparency = 1
	sub.Position = UDim2.fromOffset(30, 24)
	sub.Size = UDim2.new(1, -38, 0, 15)
	sub.Font = Enum.Font.GothamMedium
	sub.TextSize = 11
	sub.TextColor3 = Harbor.Colors.Muted
	sub.TextXAlignment = Enum.TextXAlignment.Left
	sub.TextTruncate = Enum.TextTruncate.AtEnd
	sub.Text = ""
	sub.Parent = btn
	pillSub = sub

	Motion.Button(btn)
	btn.Activated:Connect(function()
		HeldFishController.ToggleLatestOrActive()
	end)

	playerGui:GetAttributeChangedSignal("NauticalModalOpen"):Connect(refreshHudPill)
	localPlayer:GetAttributeChangedSignal("PhotoModeActive"):Connect(refreshHudPill)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refreshHudPill)
end

local function watchPlayer(player: Player)
	local userId = player.UserId
	if playerConns[userId] then
		for _, conn in ipairs(playerConns[userId]) do
			conn:Disconnect()
		end
	end
	local conns: { RBXScriptConnection } = {}
	playerConns[userId] = conns

	local function onAttrChanged()
		syncPlayerRender(player)
		if player == localPlayer then
			refreshHudPill()
			notifyListeners()
		end
	end

	for _, attr in ipairs({ "HeldFishId", "HeldFishUid", "HeldFishSizeTier", "HeldFishMutations" }) do
		table.insert(conns, player:GetAttributeChangedSignal(attr):Connect(onAttrChanged))
	end

	table.insert(
		conns,
		player.CharacterAdded:Connect(function()
			task.defer(function()
				syncPlayerRender(player)
			end)
		end)
	)
	table.insert(
		conns,
		player.CharacterRemoving:Connect(function()
			destroyRender(userId)
		end)
	)

	syncPlayerRender(player)
end

local function unwatchPlayer(player: Player)
	local userId = player.UserId
	destroyRender(userId)
	local conns = playerConns[userId]
	if conns then
		for _, conn in ipairs(conns) do
			conn:Disconnect()
		end
		playerConns[userId] = nil
	end
end

function HeldFishController.GetHeldUid(): string?
	local uid = localPlayer:GetAttribute("HeldFishUid")
	local fishId = localPlayer:GetAttribute("HeldFishId")
	if typeof(uid) == "string" and uid ~= "" and typeof(fishId) == "string" and fishId ~= "" then
		return uid
	end
	return nil
end

function HeldFishController.HoldFish(fish: HoldableFish)
	if not setHeldFishRemote then
		return
	end
	lastPreferredUid = fish.uid
	setHeldFishRemote:FireServer({
		uid = fish.uid,
		fishId = fish.fishId,
		weight = fish.weight,
		sizeTier = fish.sizeTier or FishConfig.DEFAULT_SIZE_TIER,
		mutations = fish.mutations or {},
	})
end

function HeldFishController.Stow()
	if not setHeldFishRemote then
		return
	end
	if HeldFishController.GetHeldUid() ~= nil or localPlayer:GetAttribute("HeldFishId") ~= nil then
		setHeldFishRemote:FireServer(nil)
	end
end

function HeldFishController.ToggleLatestOrActive()
	if HeldFishController.GetHeldUid() ~= nil then
		HeldFishController.Stow()
		return
	end
	local state = EconomyState.GetState()
	if #state.fish == 0 then
		return
	end
	local target = findFishInBagByUid(lastPreferredUid) or state.fish[#state.fish]
	if target then
		HeldFishController.HoldFish(target)
	end
end

function HeldFishController.Subscribe(fn: (string?) -> ()): () -> ()
	table.insert(listeners, fn)
	return function()
		local idx = table.find(listeners, fn)
		if idx then
			table.remove(listeners, idx)
		end
	end
end

function HeldFishController.Init(setHeldFish: RemoteEvent)
	if initialized then
		return
	end
	initialized = true
	setHeldFishRemote = setHeldFish

	buildHud()

	-- Auto-stow if the currently held fish is sold or moved out of the bag
	EconomyState.Subscribe(function(state)
		local heldUid = HeldFishController.GetHeldUid()
		if heldUid and not findFishInBagByUid(heldUid) then
			HeldFishController.Stow()
		end
		if lastPreferredUid and not findFishInBagByUid(lastPreferredUid) then
			lastPreferredUid = if #state.fish > 0 then state.fish[#state.fish].uid else nil
		end
		refreshHudPill()
	end)

	Players.PlayerAdded:Connect(watchPlayer)
	Players.PlayerRemoving:Connect(unwatchPlayer)
	for _, player in ipairs(Players:GetPlayers()) do
		watchPlayer(player)
	end

	-- Clean up our R15 arm pose contribution before the Animator evaluates
	RunService.PreAnimation:Connect(function()
		for _, render in pairs(renders) do
			clearArmPose(render)
		end
	end)

	-- Update fish hand attachment, smooth pull-out animation, upright broadside orientation, and mutation VFX
	RunService.PreSimulation:Connect(function()
		local now = os.clock()
		for userId, render in pairs(renders) do
			local character = render.character
			local root = render.rootPart
			local hand = render.handPart
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if
				not character.Parent
				or not root.Parent
				or not hand.Parent
				or not render.handle.model.Parent
				or not humanoid
				or humanoid.Health <= 0
				or humanoid.SeatPart ~= nil
			then
				destroyRender(userId)
				continue
			end

			-- Smooth 0.24s ease-out pull-out animation + subtle idle breathing
			local u = math.clamp((now - render.startedAt) / 0.24, 0, 1)
			local ease = u * u * (3 - 2 * u)
			local breath = math.sin(now * 2.2 + render.phase) * math.rad(2.5)

			-- R15 right-arm present pose (two-handed cradle for Huge/Colossal)
			if render.rightShoulder and render.rightShoulder.Parent then
				local lift = CFrame.Angles(
					(math.rad(56) + breath) * ease,
					math.rad(14) * ease,
					math.rad(if render.isTwoHanded then -18 else -6) * ease
				)
				render.rightShoulder.Transform = lift * render.rightShoulder.Transform
				render.prevRightShoulder = lift
			end
			if render.rightElbow and render.rightElbow.Parent then
				local bend = CFrame.Angles(math.rad(34) * ease, 0, 0)
				render.rightElbow.Transform = bend * render.rightElbow.Transform
				render.prevRightElbow = bend
			end
			if render.rightWrist and render.rightWrist.Parent then
				local wrist = CFrame.Angles(math.rad(-14) * ease, 0, 0)
				render.rightWrist.Transform = wrist * render.rightWrist.Transform
				render.prevRightWrist = wrist
			end
			if render.isTwoHanded then
				if render.leftShoulder and render.leftShoulder.Parent then
					local liftL = CFrame.Angles((math.rad(52) + breath) * ease, math.rad(-14) * ease, math.rad(18) * ease)
					render.leftShoulder.Transform = liftL * render.leftShoulder.Transform
					render.prevLeftShoulder = liftL
				end
				if render.leftElbow and render.leftElbow.Parent then
					local bendL = CFrame.Angles(math.rad(36) * ease, 0, 0)
					render.leftElbow.Transform = bendL * render.leftElbow.Transform
					render.prevLeftElbow = bendL
				end
			end

			-- Anchor cleanly in front of the hand using character-facing axes so the fish
			-- always stays upright (dorsal up), nose pointing outward-right, never clipping the chest.
			local rootRot = root.CFrame.Rotation
			local forward = rootRot.LookVector
			local right = rootRot.RightVector
			local up = rootRot.UpVector

			local sway = math.sin(now * 2.4 + render.phase) * math.rad(4)
			local bob = math.sin(now * 2.8 + render.phase) * 0.025
			local basePos = if render.isTwoHanded
				then root.Position + forward * (1.25 + render.halfSpan * 0.45) + up * (0.15 + bob)
				else hand.Position + forward * (0.28 + render.halfSpan * 0.35) + right * 0.10 + up * (0.12 + bob)

			local displayRot = rootRot * CFrame.Angles(math.rad(8), math.rad(-76) + sway, math.rad(0))
			render.handle.rootPart.CFrame = CFrame.new(basePos) * displayRot

			FishVisualRigUtil.SetTurnCurvature(render.handle, math.sin(now * 3.0 + render.phase) * 0.65)
			FishVisualRigUtil.UpdateMutationVisuals(render.handle, now, render.phase)
		end
	end)

	refreshHudPill()
end

return HeldFishController
