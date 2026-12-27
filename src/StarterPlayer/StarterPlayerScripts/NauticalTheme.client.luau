--!strict
-- Apply the shared nautical art direction to the existing, independently owned screens.
local Players = game:GetService("Players")
local Ui = require(script.Parent:WaitForChild("NauticalUi"))
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local screens: { [string]: boolean } = {
	NetCastingHUD = true, EconomyHUD = true, FishBookHUD = true, LicenseHUD = true,
	DailyTasksHUD = true, NpcQuestHUD = true, CosmeticShopHUD = true,
	RecordBoardHUD = true, PhotoModeHUD = true, BoatHUD = true, WorldStatusHUD = true, StoryHUD = true,
}
local panels: { [string]: boolean } = {
	MarketModal = true, ShowcaseModal = true, FishBookModal = true, DailyTasksModal = true,
	QuestDialogModal = true, CosmeticShopModal = true, RecordBoardModal = true,
	SeasonResetRecapModal = true, BoatDockModal = true, StoryDialogueModal = true,
	LicensePopover = true, WorldStatusPopover = true, SetCoursePanel = true,
}
local plaques: { [string]: boolean } = {
	CoinPill = true, NetBadge = true, LicensePill = true, WorldStatusPill = true,
	ShopPill = true, FishBookPill = true, DailyTasksPill = true,
}
local icons: { [string]: Ui.Icon } = {
	CoinPill = "Coin", WorldStatusPill = "Sun",
}
-- A restrained accent identifies each kind of panel while keeping the same base.
local panelAccents: { [string]: Color3 } = {
	FishBookModal = Ui.Colors.Brass,
	MarketModal = Ui.Colors.Brass,
	BoatDockModal = Ui.Colors.Sea,
	SetCoursePanel = Ui.Colors.Sea,
	DailyTasksModal = Color3.fromRGB(116, 195, 151),
	QuestDialogModal = Color3.fromRGB(116, 195, 151),
	StoryDialogueModal = Ui.Colors.LightBrass,
	CosmeticShopModal = Ui.Colors.Coral,
	LicensePopover = Ui.Colors.Brass,
	WorldStatusPopover = Ui.Colors.Sea,
}
local function inGameScreen(item: Instance): boolean
	local screen = item:FindFirstAncestorOfClass("ScreenGui")
	return screen ~= nil and screens[screen.Name] == true
end

local function decorate(item: Instance)
	if not item.Parent or not item:IsA("GuiObject") or not inGameScreen(item) then
		return
	end
	if item:GetAttribute("HarborSignalStyled") == true then return end
	if panels[item.Name] then
		Ui.Surface(item, true)
		local accent = panelAccents[item.Name]
		local edge = item:FindFirstChildOfClass("UIStroke")
		if accent and edge then
			edge.Color = accent
			edge.Transparency = 0.42
		end
		for _, child in ipairs(item:GetChildren()) do
			if child:IsA("TextLabel") and child.TextSize >= 15 then
				child.Font = Enum.Font.Garamond
				child.TextColor3 = Ui.Colors.Cream
			end
		end
	elseif plaques[item.Name] then
		Ui.Surface(item, false)
		local icon = icons[item.Name]
		if icon and not item:FindFirstChild("NauticalIcon_" .. icon) then
			Ui.Icon(item, icon, UDim2.new(0, 2, 0.5, -14), 28)
			local dot = item:FindFirstChild(if item.Name == "WorldStatusPill" then "PhaseDot" else "AccentDot")
			if dot and dot:IsA("GuiObject") then
				dot.Visible = false
			end
			if item.Name == "CoinPill" then
				item.Size = UDim2.fromOffset(194, 36)
				for _, child in ipairs(item:GetChildren()) do
					if child:IsA("Frame") and child.Position.X.Offset == 12 then
						child.Visible = false
					elseif child:IsA("Frame") and child.Position.X.Offset == 105 then
						child.Position = UDim2.new(0, 126, child.Position.Y.Scale, child.Position.Y.Offset)
					elseif child:IsA("TextLabel") and child.Position.X.Scale == 0 and child.Position.X.Offset == 28 then
						child.Size = UDim2.fromOffset(88, 22)
					end
				end
			end
		if not icon then return end
			for _, child in ipairs(item:GetChildren()) do
				if child:IsA("TextLabel") and child.Position.X.Offset > 0 and child.Position.X.Scale == 0 then
					local x = child.Position.X.Offset
					if x < 32 then
						local inset = if item.Name == "NetBadge" then 32 else 34
						child.Position = UDim2.new(0, inset, child.Position.Y.Scale, child.Position.Y.Offset)
						if item.Name == "WorldStatusPill" then
							child.Size = UDim2.new(1, -44, child.Size.Y.Scale, child.Size.Y.Offset)
						end
					end
				end
			end
		end
	elseif item:IsA("GuiButton") and item.Name ~= "TextButton" and not item:FindFirstAncestorOfClass("ScrollingFrame") then
		-- Keep state-dependent colors in the owning controller.
		Ui.Button(item)
	end
end

local function consider(item: Instance)
	if item:IsA("GuiObject") and (panels[item.Name] or plaques[item.Name] or
		(item:IsA("GuiButton") and item.Name ~= "TextButton")) then
		task.defer(decorate, item)
	end
end

for _, item in ipairs(playerGui:GetDescendants()) do
	consider(item)
end
playerGui.DescendantAdded:Connect(consider)
