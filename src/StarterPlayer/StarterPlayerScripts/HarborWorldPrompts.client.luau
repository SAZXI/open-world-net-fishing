--!strict
-- Harbor Signal styling for Fishnett's existing zero-hold world prompts.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local Glyphs = require(script.Parent:WaitForChild("HudGlyphs"))
local Harbor = require(script.Parent:WaitForChild("HarborSignal")).Colors
local glyph: {[string]: Glyphs.Kind} = {
	IslandMarketPrompt = "Shop", SellFishPrompt = "Shop", GearStallPrompt = "HarborNets",
	BoatDockPrompt = "Boat", ShowcaseSlotPrompt = "HarborBook", NetBenchPrompt = "Gear",
	AquariumManagePrompt = "HarborBook", PlotCareerPrompt = "HarborBook",
}
local cards: {[ProximityPrompt]: BillboardGui} = {}
local function getPilotPromptPlot(prompt: ProximityPrompt): Instance?
	if prompt.Name ~= "AquariumManagePrompt" and prompt.Name ~= "PlotCareerPrompt" then return nil end
	local a = prompt.Parent
	while a do
		local parent = a.Parent
		if parent and parent.Name == "Plots" and string.match(a.Name, "^Plot_%d%d$") then return a end
		a = parent
	end
	return nil
end

local function style(item: Instance)
	if item:IsA("ProximityPrompt") and glyph[item.Name] and item.HoldDuration == 0 then
		item.Style = Enum.ProximityPromptStyle.Custom
	end
end

local function remove(prompt: ProximityPrompt)
	local card = cards[prompt]
	cards[prompt] = nil
	if card then card:Destroy() end
end

local function round(item: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = item
end

local function show(prompt: ProximityPrompt, input: Enum.ProximityPromptInputType)
	local icon = glyph[prompt.Name]
	if not icon or prompt.Style ~= Enum.ProximityPromptStyle.Custom or prompt.HoldDuration ~= 0 then return end
	local anchor = prompt.Parent
	local adornee: Instance? = anchor
	if anchor and anchor:IsA("Model") then adornee = anchor.PrimaryPart end
	if not adornee or not (adornee:IsA("BasePart") or adornee:IsA("Attachment")) then return end
	remove(prompt)
	local card = Instance.new("BillboardGui")
	card.Name = "HarborWorldPrompt"
	card.Adornee = adornee
	card.Size = UDim2.fromOffset(242, 46)
	card.StudsOffsetWorldSpace = Vector3.new(0, 2.35, 0)
	card.AlwaysOnTop = true
	card.Active = true
	card.Parent = playerGui
	cards[prompt] = card

	local shell = Instance.new("Frame")
	shell.Size = UDim2.fromScale(1, 1)
	shell.BackgroundColor3 = Harbor.Panel
	shell.BorderSizePixel = 0
	shell.Parent = card
	round(shell, 9)
	Glyphs.Tile(shell, icon, UDim2.fromOffset(8, 9), 28)
	local title = Instance.new("TextLabel")
	title.Position = UDim2.fromOffset(44, 0)
	title.Size = UDim2.new(1, -136, 1, 0)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.BuilderSansBold
	title.TextSize = 14
	title.TextColor3 = Harbor.Shell
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.Parent = shell

	local action = Instance.new("TextButton")
	action.Name = "PromptInput"
	action.AnchorPoint = Vector2.new(1, 0.5)
	action.Position = UDim2.new(1, -5, 0.5, 0)
	action.Size = UDim2.fromOffset(82, 44)
	action.BackgroundTransparency = 1
	action.Text = ""
	action.Active = true
	action.Parent = shell
	local face = Instance.new("TextLabel")
	face.Position = UDim2.fromOffset(0, 8)
	face.Size = UDim2.fromOffset(82, 28)
	face.BackgroundColor3 = Harbor.Sea
	face.BorderSizePixel = 0
	face.Font = Enum.Font.BuilderSansBold
	face.TextColor3 = Harbor.Panel
	face.TextSize = 11
	face.TextTruncate = Enum.TextTruncate.AtEnd
	face.Parent = action
	round(face, 6)

	local function refresh()
		local ownerPlot = getPilotPromptPlot(prompt)
		card.Enabled = (not ownerPlot or ownerPlot:GetAttribute("OwnerUserId") == Players.LocalPlayer.UserId)
			and prompt.Enabled and playerGui:GetAttribute("NauticalModalOpen") ~= true
			and Players.LocalPlayer:GetAttribute("PhotoModeActive") ~= true
		title.Text = if prompt.ObjectText ~= "" then prompt.ObjectText else prompt.ActionText
		local mode = UserInputService.PreferredInput
		local key = if mode == Enum.PreferredInput.Gamepad then UserInputService:GetStringForKeyCode(prompt.GamepadKeyCode)
			elseif mode == Enum.PreferredInput.Touch then "" else UserInputService:GetStringForKeyCode(prompt.KeyboardKeyCode)
		if key == "" and mode ~= Enum.PreferredInput.Touch then
			key = if input == Enum.ProximityPromptInputType.Gamepad then prompt.GamepadKeyCode.Name else prompt.KeyboardKeyCode.Name
		end
		local verb = if prompt.Name == "ShowcaseSlotPrompt" or prompt.Name == "AquariumManagePrompt" or prompt.Name == "PlotCareerPrompt" then prompt.ActionText else "Open"
		face.Text = if key == "" then verb else key .. " · " .. verb
	end
	local connections = {
		prompt:GetPropertyChangedSignal("ObjectText"):Connect(refresh),
		prompt:GetPropertyChangedSignal("ActionText"):Connect(refresh),
		prompt:GetPropertyChangedSignal("Enabled"):Connect(refresh),
		UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh),
		playerGui:GetAttributeChangedSignal("NauticalModalOpen"):Connect(refresh),
		Players.LocalPlayer:GetAttributeChangedSignal("PhotoModeActive"):Connect(refresh),
		prompt.Destroying:Connect(function() remove(prompt) end),
	}
	local ownerPlot = getPilotPromptPlot(prompt)
	if ownerPlot then table.insert(connections, ownerPlot:GetAttributeChangedSignal("OwnerUserId"):Connect(refresh)) end
	card.Destroying:Connect(function()
		for _, connection in ipairs(connections) do connection:Disconnect() end
	end)
	action.Activated:Connect(function()
		if card.Enabled and prompt.Enabled then
			prompt:InputHoldBegin()
			prompt:InputHoldEnd()
		end
	end)
	refresh()
end

ProximityPromptService.PromptShown:Connect(show)
ProximityPromptService.PromptHidden:Connect(remove)
workspace.DescendantAdded:Connect(style)
for _, item in ipairs(workspace:GetDescendants()) do
	if item:IsA("ProximityPrompt") then style(item) end
end

