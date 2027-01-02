--!strict
-- Local, non-interactive celebration for the single featured fish in a confirmed haul.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local VRService = game:GetService("VRService")
local parent = script.Parent.Parent
local Motion = require(parent:WaitForChild("HudMotion"))
local Quality = require(parent:WaitForChild("World"):WaitForChild("AmbientQuality"))
local StormAudio = require(parent:WaitForChild("World"):WaitForChild("StormAudioController"))
local player = Players.LocalPlayer

type Tier = { color: Color3, flecks: number, rings: number, push: number, pitch: number, volume: number, title: string? }
local tiers: { Tier } = {
	{ color = Color3.fromRGB(157, 197, 191), flecks = 0, rings = 0, push = 0, pitch = 0.89, volume = 0.10 },
	{ color = Color3.fromRGB(151, 220, 164), flecks = 2, rings = 0, push = 0, pitch = 0.96, volume = 0.12 },
	{ color = Color3.fromRGB(99, 221, 227), flecks = 4, rings = 0, push = 0, pitch = 1.03, volume = 0.14 },
	{ color = Color3.fromRGB(161, 171, 246), flecks = 6, rings = 1, push = 0.09, pitch = 1.10, volume = 0.16 },
	{ color = Color3.fromRGB(250, 197, 112), flecks = 9, rings = 1, push = 0.17, pitch = 1.17, volume = 0.19 },
	{ color = Color3.fromRGB(130, 247, 224), flecks = 13, rings = 2, push = 0.29, pitch = 1.24, volume = 0.23, title = "GLOWTIDE CREST" },
	{ color = Color3.fromRGB(250, 221, 155), flecks = 16, rings = 2, push = 0.40, pitch = 1.32, volume = 0.26, title = "GLOWTIDE CREST" },
}

local Reveal = {}
type Ring = { frame: Frame, stroke: UIStroke }
local card: GuiObject? = nil
local layer: Frame? = nil
local signature: TextLabel? = nil
local scale: UIScale? = nil
local titleScale: UIScale? = nil
local shine: Frame? = nil
local shineGradient: UIGradient? = nil
local restingPosition: UDim2? = nil
local flecks: { Frame } = {}
local rings: { Ring } = {}
local tweens: { Tween } = {}
local chime: Sound? = nil
local wash: Sound? = nil
local lastSoundAt = -math.huge
local boundCamera: Camera? = nil
local writtenPose: CFrame? = nil
local originalPose: CFrame? = nil
local cameraBinding = "FishnettCatchRevealCamera"

local function stopCamera()
	if boundCamera then RunService:UnbindFromRenderStep(cameraBinding) end
	local camera, written, original = boundCamera, writtenPose, originalPose
	-- Don't clobber Photo Mode or another camera controller if it already took over.
	if camera and written and original and camera.CFrame == written then
		camera.CFrame = original
	end
	boundCamera, writtenPose, originalPose = nil, nil, nil
end

local function clearVisuals()
	for _, tween in tweens do tween:Cancel() end
	table.clear(tweens)
	for _, fleck in flecks do fleck.Visible = false end
	for _, ring in rings do ring.frame.Visible = false end
	if signature then signature.Visible = false end
	if scale then scale.Scale = 1 end
	if titleScale then titleScale.Scale = 1 end
	if shine then shine.Visible = false end
	local owner, position = card, restingPosition
	if owner and position then owner.Position = position end
	restingPosition = nil
	stopCamera()
end

function Reveal.Stop()
	clearVisuals()
	if chime then chime:Stop() end
	if wash then wash:Stop() end
end

local function makeSound(name: string, soundId: string): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = soundId
	sound.Volume = 0
	sound.Parent = SoundService
	return sound
end

function Reveal.Init(revealCard: GuiObject)
	if card == revealCard then return end
	Reveal.Stop()
	if layer then layer:Destroy() end
	if scale then scale:Destroy() end
	table.clear(flecks)
	table.clear(rings)
	card = revealCard
	local effectLayer = Instance.new("Frame")
	effectLayer.Name = "CatchRarityEffects"
	effectLayer.BackgroundTransparency = 1
	effectLayer.Size = UDim2.fromScale(1, 1)
	effectLayer.Active = false
	effectLayer.Interactable = false
	effectLayer.Parent = revealCard
	layer = effectLayer
	local size = Instance.new("UIScale")
	size.Name = "CatchRarityScale"
	size.Parent = revealCard
	scale = size
	local label = Instance.new("TextLabel")
	label.Name = "GlowtideCrest"
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = UDim2.new(0.5, 0, 0, -3)
	label.Size = UDim2.fromOffset(144, 17)
	label.BackgroundColor3 = Color3.fromRGB(18, 42, 47)
	label.BackgroundTransparency = 0.12
	label.BorderSizePixel = 0
	label.Font = Enum.Font.GothamBold
	label.TextSize = 10
	label.Visible = false
	label.Parent = effectLayer
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label
	signature = label
	local badgeScale = Instance.new("UIScale")
	badgeScale.Name = "CrestEntranceScale"
	badgeScale.Parent = label
	titleScale = badgeScale
	local glint = Instance.new("Frame")
	glint.Name = "RarityShine"
	glint.BackgroundTransparency = 0.20
	glint.BorderSizePixel = 0
	glint.Position = UDim2.fromOffset(8, 4)
	glint.Size = UDim2.new(1, -16, 0, 3)
	glint.Visible = false
	glint.Active = false
	glint.Interactable = false
	glint.Parent = effectLayer
	local lineCorner = Instance.new("UICorner")
	lineCorner.CornerRadius = UDim.new(1, 0)
	lineCorner.Parent = glint
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.34, 1),
		NumberSequenceKeypoint.new(0.5, 0.18),
		NumberSequenceKeypoint.new(0.66, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	gradient.Parent = glint
	shine = glint
	shineGradient = gradient
	-- Stock, non-musical Roblox client sounds; no uploaded or unverified catalog IDs.
	if not chime then chime = makeSound("FishnettCatchConfirm", "rbxasset://sounds/volume_slider.ogg") end
	revealCard:GetPropertyChangedSignal("Visible"):Connect(function()
		if card == revealCard and not revealCard.Visible then Reveal.Stop() end
	end)
end

local function playTween(target: Instance, time: number, props: { [string]: any })
	local tween = TweenService:Create(target, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	table.insert(tweens, tween)
	tween:Play()
end

local function getFleck(index: number, surface: Frame): Frame
	local existing = flecks[index]
	if existing then return existing end
	local fleck = Instance.new("Frame")
	fleck.Name = "CatchFleck"
	fleck.AnchorPoint = Vector2.new(0.5, 0.5)
	fleck.BorderSizePixel = 0
	fleck.Active = false
	fleck.Interactable = false
	fleck.Rotation = 45
	fleck.Parent = surface
	flecks[index] = fleck
	return fleck
end

local function getRing(index: number, surface: Frame): Ring
	local existing = rings[index]
	if existing then return existing end
	local frame = Instance.new("Frame")
	frame.Name = "CatchTideRing"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.BackgroundTransparency = 1
	frame.Active = false
	frame.Interactable = false
	frame.Parent = surface
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Parent = frame
	local result = { frame = frame, stroke = stroke }
	rings[index] = result
	return result
end

local function cameraAllowed(camera: Camera, gui: PlayerGui): boolean
	return camera == workspace.CurrentCamera and camera.CameraType == Enum.CameraType.Custom
		and not VRService.VREnabled and not Motion.IsReduced()
		and player:GetAttribute("PhotoModeActive") ~= true
		and player:GetAttribute("FishnettPerformanceMode") ~= true
		and player:GetAttribute("IsSwimming") ~= true
		and gui:GetAttribute("NauticalModalOpen") ~= true
end

local function playCamera(push: number, gui: PlayerGui)
	local camera = workspace.CurrentCamera
	if push <= 0 or not camera or not cameraAllowed(camera, gui) then return end
	boundCamera = camera
	local elapsed = 0
	RunService:BindToRenderStep(cameraBinding, Enum.RenderPriority.Camera.Value + 1, function(dt)
		elapsed += dt
		if elapsed >= 0.46 or not cameraAllowed(camera, gui) then
			stopCamera()
			return
		end
		local current = camera.CFrame
		local base = if writtenPose and originalPose and current == writtenPose then originalPose else current
		-- A short eased dolly only. No roll, shake, FOV, input, or CameraType changes.
		local phase = elapsed / 0.46
		local travel = math.sin(math.pi * phase)^2 * push
		originalPose = base
		camera.CFrame = base * CFrame.new(0, 0, -travel)
		writtenPose = camera.CFrame
	end)
end

function Reveal.GetColor(rank: number): Color3
	return tiers[math.clamp(math.floor(rank), 1, #tiers)].color
end

function Reveal.Play(rank: number, gui: PlayerGui, position: UDim2)
	local surface, owner = layer, card
	if not surface or not owner or gui:GetAttribute("NauticalModalOpen") == true
		or player:GetAttribute("PhotoModeActive") == true then return end
	clearVisuals()
	local tierIndex = math.clamp(math.floor(rank), 1, #tiers)
	local tier = tiers[tierIndex]
	owner.Position = position
	restingPosition = position
	local accent = owner:FindFirstChild("CatchAccent")
	if accent and accent:IsA("Frame") then accent.BackgroundColor3 = tier.color end
	local figure = owner:FindFirstChild("CatchFishIcon")
	if figure and figure:IsA("Frame") then
		for _, part in figure:GetChildren() do
			if part:IsA("Frame") and part:GetAttribute("CatchInk") == true then
				part.BackgroundColor3 = tier.color
			end
		end
	end
	local touch = UserInputService.TouchEnabled
	local quality = Quality.GetLevel()
	local low = quality == "Low"
	local reduced = Motion.IsReduced()
	local currentCamera = workspace.CurrentCamera
	local compact = currentCamera ~= nil and currentCamera.ViewportSize.Y < 440
	local mobile = touch or compact or quality == "Medium"
	local title = signature
	if title and tier.title then
		title.Text = tier.title
		title.TextColor3 = tier.color
		title.Visible = true
	end

	-- One private cue (two voices only for the signature). Never queue repeated hauls.
	local now = os.clock()
	if now - lastSoundAt >= 0.75 then
		lastSoundAt = now
		StormAudio.DuckForCatch()
		local confirmation = chime
		if confirmation then
			confirmation:Stop()
			confirmation.PlaybackSpeed = tier.pitch
			confirmation.Volume = if reduced then tier.volume * 0.7 else tier.volume
			confirmation:Play()
		end
		if tier.title and not reduced and not low then
			if not wash then wash = makeSound("FishnettCatchGlowtideWash", "rbxasset://sounds/impact_water.mp3") end
			local accentSound = wash
			if accentSound then
				accentSound:Stop()
				accentSound.PlaybackSpeed = if rank >= 7 then 0.94 else 1.08
				accentSound.Volume = if mobile then 0.075 else 0.11
				accentSound:Play()
			end
		end
	end
	if reduced then return end
	local activeScale = scale
	if not low then
		-- Ease the card in along a fixed vertical axis. No extra layout or camera work on Low FX.
		local rise = if tierIndex >= 6 then 11 elseif tierIndex >= 4 then 7 elseif tierIndex >= 2 then 3 else 0
		if mobile then rise = math.floor(rise * 0.55) end
		local duration = if tier.title then 0.30 else 0.23
		if rise > 0 then
			owner.Position = position + UDim2.fromOffset(0, rise)
			playTween(owner, duration, { Position = position })
		end
		if activeScale and tierIndex >= 2 then
			activeScale.Scale = if tier.title then 0.94 else 0.978
			playTween(activeScale, duration, { Scale = 1 })
		end
		local crestScale = titleScale
		if title and tier.title and crestScale then
			crestScale.Scale = if mobile then 0.94 else 0.84
			playTween(crestScale, 0.34, { Scale = 1 })
		end
		-- A single soft highlight, not a flash. No extra gradient animation on touch.
		local streak, sweep = shine, shineGradient
		if tier.title and not mobile and streak and sweep then
			streak.BackgroundColor3 = tier.color
			streak.BackgroundTransparency = 0.25
			streak.Visible = true
			sweep.Offset = Vector2.new(-0.6, 0)
			playTween(sweep, 0.49, { Offset = Vector2.new(0.64, 0) })
			playTween(streak, 0.51, { BackgroundTransparency = 1 })
		end
	end
	local budget = if low then 4 elseif mobile then 8 else 16
	local count = math.min(tier.flecks, budget)
	for i = 1, count do
		local fleck = getFleck(i, surface)
		local angle = (i - 0.4) * math.pi * 2 / count
		local x, y = math.cos(angle), math.sin(angle)
		local size = if tier.title and i % 3 == 0 then 6 else 3 + i % 3
		fleck.Size = UDim2.fromOffset(size, size)
		fleck.Position = UDim2.new(0.5 + x * 0.46, 0, 0.5 + y * 0.4, 0)
		fleck.BackgroundColor3 = if i % 3 == 0 then tier.color:Lerp(Color3.new(1, 1, 1), 0.50) else tier.color
		fleck.BackgroundTransparency = 0.14
		fleck.Visible = true
		local spread = if low then 8 elseif mobile then 13 else 17
		playTween(fleck, if low then 0.34 else 0.48 + i % 3 * 0.05, {
			Position = UDim2.new(0.5 + x * 0.48, x * spread, 0.5 + y * 0.43, y * spread - 3),
			Size = UDim2.fromOffset(1, 1),
			BackgroundTransparency = 1,
		})
	end
	for i = 1, math.min(tier.rings, if low then 1 else 2) do
		local ring = getRing(i, surface)
		ring.frame.Size = UDim2.new(1, (i - 1) * 9, 1, (i - 1) * 7)
		ring.stroke.Color = if i == 1 then tier.color else tier.color:Lerp(Color3.new(1, 1, 1), 0.45)
		ring.stroke.Thickness = if i == 1 then 1.8 else 1
		ring.stroke.Transparency = if i == 1 then 0.36 else 0.57
		ring.frame.Visible = true
		local lifetime = 0.32 + i * 0.13
		playTween(ring.frame, lifetime, { Size = UDim2.new(1, i * 11, 1, i * 8) })
		playTween(ring.stroke, lifetime, { Transparency = 1 })
	end
	if not low then playCamera(tier.push * (if mobile then 0.32 else 1), gui) end
end

return Reveal
