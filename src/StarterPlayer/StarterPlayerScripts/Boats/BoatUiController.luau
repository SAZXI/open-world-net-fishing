--!strict
--[[
	Client UI for multi-dock BoatDockModal + BoatToast
	(Sunny Island Marina & Lantern Harbor Dock).
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BoatConfig = require(Shared:WaitForChild("BoatConfig"))
local EconomyConstants = require(Shared:WaitForChild("EconomyConstants"))
local UpgradesConfig = require(Shared:WaitForChild("UpgradesConfig"))

local EconomyStateStore = require(
	script.Parent.Parent:WaitForChild("Economy"):WaitForChild("EconomyStateStore")
)
local BoatDriveController = require(script.Parent:WaitForChild("BoatDriveController"))
local Art = require(script.Parent.Parent:WaitForChild("HarborIllustration"))
local Glyphs = require(script.Parent.Parent:WaitForChild("HudGlyphs"))
local Harbor = require(script.Parent.Parent:WaitForChild("HarborSignal")).Colors
local Motion = require(script.Parent.Parent:WaitForChild("HudMotion"))
local ModalInput = require(script.Parent.Parent:WaitForChild("NauticalModalInput"))

export type BoatUiRemotes = {
	BuyBoat: RemoteEvent,
	EquipBoat: RemoteEvent,
	SpawnBoat: RemoteEvent,
	DespawnBoat: RemoteEvent,
	FastTravelDock: RemoteEvent,
	TeleportNearestShop: RemoteEvent,
	BuyBoatUpgrade: RemoteEvent,
}

export type BoatActionResultPayload = {
	action: string,
	ok: boolean,
	boatId: string?,
	dockId: string?,
	shopType: string?,
	shopId: string?,
	shopName: string?,
	cooldownRemaining: number?,
	hasActiveBoat: boolean,
	errorCode: string?,
}

local ERROR_MESSAGES: { [string]: string } = {
	INSUFFICIENT_COINS = "Not enough Coins",
	TOO_FAR = "Move closer to the Boat Dock",
	ALREADY_OWNED = "Already owned",
	NOT_OWNED = "Boat not owned yet",
	INVALID_BOAT = "Invalid boat",
	NO_ACTIVE_BOAT = "No active boat to despawn",
	INVALID_DOCK = "Unknown destination dock",
	ALREADY_AT_DOCK = "Already at this dock",
	INVALID_SHOP_TYPE = "Invalid shop destination",
	ALREADY_AT_SHOP = "Already at the nearest shop",
	ON_COOLDOWN = "Shop teleport recharging",
	NO_SHOP_AVAILABLE = "No island shop available",
	INVALID_UPGRADE = "Invalid upgrade",
	TIER_CAPPED = "Tier cap reached — buy next boat!",
	MAX_LEVEL = "Upgrade already maxed",
	NO_BOAT_OWNED = "Buy a boat first to unlock upgrades",
}

local BoatUiController = {}

local localPlayer = Players.LocalPlayer
local remotes: BoatUiRemotes

local modalFrame: Frame
local modalTitleLabel: TextLabel
local boatsTabButton: TextButton
local upgradesTabButton: TextButton
local listFrame: ScrollingFrame
local upgradesListFrame: ScrollingFrame
local activeBoatTab: "Boats" | "Upgrades" = "Boats"
local selectedUpgradeBoatId: string? = nil
local currentDockId = "SunnyIsland"
local fastTravelFooterBtn: TextButton
local despawnFooterBtn: TextButton
local courseFrame: Frame
local helmReadout: Frame
local helmButtons: Frame
local helmBoat: TextLabel
local helmSpeed: TextLabel
local helmFill: Frame
local toggleCourse: TextButton
local courseOpen = false
local lastHelmUpdate = 0
local courseStatusLabel: TextLabel
local cancelCourseBtn: TextButton
local waypointButtons: { [string]: TextButton } = {}
local toastFrame: Frame
local toastLabel: TextLabel
local toastExpiry = 0
local dockAnchorPos: Vector3? = nil
local sellTpBtn: TextButton
local sellTpSubLabel: TextLabel
local sellTpDot: Frame
local gearTpBtn: TextButton
local gearTpSubLabel: TextLabel
local gearTpDot: Frame
local shopTeleportCooldownUntil = 0
local lastShopPreviewRefresh = 0

local SELL_DOT_READY_COLOR = Color3.fromRGB(245, 200, 96)
local GEAR_DOT_READY_COLOR = Color3.fromRGB(92, 214, 186)
local TELEPORT_DOT_COOLDOWN_COLOR = Color3.fromRGB(168, 134, 84)

local function formatNumber(n: number): string
	local s = tostring(math.floor(n + 0.5))
	while true do
		local nextS, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
		s = nextS
		if k == 0 then
			break
		end
	end
	return s
end

local function createCorner(parent: Instance, radius: UDim)
	local c = Instance.new("UICorner")
	c.CornerRadius = radius
	c.Parent = parent
	return c
end

local function createStroke(parent: Instance, color: Color3?, transparency: number?)
	local s = Instance.new("UIStroke")
	s.Color = color or Color3.fromRGB(130, 175, 210)
	s.Transparency = transparency or 0.72
	s.Thickness = 1
	s.Parent = parent
	return s
end

local function showToast(msg: string, bgColor: Color3)
	if not toastFrame or not toastLabel then
		return
	end
	toastLabel.Text = msg
	toastFrame.BackgroundColor3 = bgColor
	toastFrame.Visible = true
	toastExpiry = os.clock() + 3.0
end

local function closeModal()
	if modalFrame then
		modalFrame.Visible = false
	end
	dockAnchorPos = nil
end

local function resolveSelectedUpgradeBoatId(state: EconomyStateStore.EconomyClientState): string?
	if selectedUpgradeBoatId and state.ownedBoats[selectedUpgradeBoatId] then
		return selectedUpgradeBoatId
	end
	if state.equippedBoatId and state.ownedBoats[state.equippedBoatId] then
		selectedUpgradeBoatId = state.equippedBoatId
		return selectedUpgradeBoatId
	end
	for _, boatId in ipairs(BoatConfig.Order) do
		if state.ownedBoats[boatId] then
			selectedUpgradeBoatId = boatId
			return boatId
		end
	end
	return nil
end

local function refreshUpgradesTab(state: EconomyStateStore.EconomyClientState)
	for _, child in ipairs(upgradesListFrame:GetChildren()) do
		if child:IsA("Frame") or child:IsA("TextLabel") then
			child:Destroy()
		end
	end

	local selectedBoatId = resolveSelectedUpgradeBoatId(state)
	local ownedBoatIds: { string } = {}
	for _, id in ipairs(BoatConfig.Order) do
		if state.ownedBoats[id] then
			table.insert(ownedBoatIds, id)
		end
	end

	local extraLevels = EconomyConstants.ComputeRebirthExtraUpgradeLevels(state.rebirths)
	local displayBoatId = selectedBoatId or BoatConfig.Order[1]
	local displayBoatSpec = BoatConfig.Get(displayBoatId)
	local tierCap = UpgradesConfig.GetBoatTierCap(displayBoatId, extraLevels)
	local nextBoatId = UpgradesConfig.GetNextBoatId(displayBoatId)
	local nextBoatSpec = if nextBoatId then BoatConfig.Get(nextBoatId) else nil

	if not selectedBoatId then
		local notice = Instance.new("TextLabel")
		notice.LayoutOrder = 0
		notice.Size = UDim2.new(1, -4, 0, 22)
		notice.BackgroundTransparency = 1
		notice.Font = Enum.Font.GothamMedium
		notice.TextSize = 11
		notice.TextColor3 = Color3.fromRGB(245, 200, 108)
		notice.Text = "Buy any boat in the Boats tab to unlock its upgrades."
		notice.Parent = upgradesListFrame
	else
		local banner = Instance.new("Frame")
		banner.Name = "SelectedBoatBanner"
		banner.LayoutOrder = 0
		banner.Size = UDim2.new(1, -4, 0, if #ownedBoatIds > 1 then 58 else 38)
		banner.BackgroundColor3 = Color3.fromRGB(22, 34, 48)
		banner.BackgroundTransparency = 0.08
		banner.Parent = upgradesListFrame
		createCorner(banner, UDim.new(0, 10))
		createStroke(banner, Color3.fromRGB(95, 175, 225), 0.55)

		local bannerTitle = Instance.new("TextLabel")
		bannerTitle.Position = UDim2.fromOffset(12, 4)
		bannerTitle.Size = UDim2.new(1, -24, 0, 16)
		bannerTitle.BackgroundTransparency = 1
		bannerTitle.Font = Enum.Font.GothamBold
		bannerTitle.TextSize = 12
		bannerTitle.TextXAlignment = Enum.TextXAlignment.Left
		bannerTitle.TextColor3 = Color3.fromRGB(238, 246, 255)
		bannerTitle.Text = string.format(
			"%s  •  Cap Lv. %d",
			if displayBoatSpec then displayBoatSpec.DisplayName else displayBoatId,
			tierCap
		)
		bannerTitle.Parent = banner

		local bannerSub = Instance.new("TextLabel")
		bannerSub.Position = UDim2.fromOffset(12, 20)
		bannerSub.Size = UDim2.new(1, -24, 0, 14)
		bannerSub.BackgroundTransparency = 1
		bannerSub.Font = Enum.Font.Gotham
		bannerSub.TextSize = 10
		bannerSub.TextXAlignment = Enum.TextXAlignment.Left
		bannerSub.TextColor3 = Color3.fromRGB(165, 204, 232)
		if nextBoatSpec then
			bannerSub.Text = string.format(
				"Next tier: %s (Cap Lv. %d) in Boats tab",
				nextBoatSpec.DisplayName,
				UpgradesConfig.GetBoatTierCap(nextBoatSpec.Id, extraLevels)
			)
		else
			bannerSub.Text = "Top starter boat tier unlocked • Up to Lv. " .. tostring(tierCap)
		end
		bannerSub.Parent = banner

		if #ownedBoatIds > 1 then
			local pillRow = Instance.new("Frame")
			pillRow.Position = UDim2.fromOffset(12, 36)
			pillRow.Size = UDim2.new(1, -24, 0, 18)
			pillRow.BackgroundTransparency = 1
			pillRow.Parent = banner

			local pillLayout = Instance.new("UIListLayout")
			pillLayout.FillDirection = Enum.FillDirection.Horizontal
			pillLayout.SortOrder = Enum.SortOrder.LayoutOrder
			pillLayout.Padding = UDim.new(0, 6)
			pillLayout.Parent = pillRow

			for idx, bId in ipairs(ownedBoatIds) do
				local bSpec = BoatConfig.Get(bId)
				local isSel = bId == selectedBoatId
				local pill = Instance.new("TextButton")
				pill.Name = "SelectBoat_" .. bId
				pill.LayoutOrder = idx
				pill.Size = UDim2.fromOffset(102, 18)
				pill.BackgroundColor3 = if isSel then Color3.fromRGB(46, 114, 168) else Color3.fromRGB(32, 42, 56)
				pill.Font = Enum.Font.GothamBold
				pill.TextSize = 10
				pill.TextColor3 = Color3.new(1, 1, 1)
				pill.Text = if bSpec then bSpec.DisplayName else bId
				pill.Parent = pillRow
				createCorner(pill, UDim.new(1, 0))
				pill.MouseButton1Click:Connect(function()
					selectedUpgradeBoatId = bId
					refreshModal()
				end)
			end
		end
	end

	local boatMap = if selectedBoatId then state.boatUpgrades[selectedBoatId] else nil

	for i, spec in ipairs(UpgradesConfig.GetOrderedBoatUpgrades()) do
		local lv = if selectedBoatId
			then UpgradesConfig.ClampBoatUpgradeLevel(selectedBoatId, if boatMap then boatMap[spec.Id] else 0, extraLevels)
			else 0
		local nextPrice = UpgradesConfig.GetNextBoatUpgradePrice(displayBoatId, spec.Id, lv, extraLevels)
		local isCapped = selectedBoatId ~= nil and (nextPrice == nil or lv >= tierCap)
		local canAfford = selectedBoatId ~= nil and not isCapped and nextPrice ~= nil and state.coins >= nextPrice

		local card = Instance.new("Frame")
		card.Name = "BoatUpgradeCard_" .. spec.Id
		card.LayoutOrder = i
		card.Size = UDim2.new(1, -4, 0, 82)
		card.BackgroundColor3 = Color3.fromRGB(24, 32, 44)
		card.BackgroundTransparency = 0.1
		card.Parent = upgradesListFrame
		createCorner(card, UDim.new(0, 12))
		createStroke(
			card,
			if isCapped then Harbor.Sea else Harbor.Edge,
			if isCapped then 0.35 else 0.78
		)

		local titleLbl = Instance.new("TextLabel")
		titleLbl.Position = UDim2.fromOffset(14, 8)
		titleLbl.Size = UDim2.fromOffset(220, 18)
		titleLbl.BackgroundTransparency = 1
		titleLbl.Font = Enum.Font.GothamBold
		titleLbl.TextSize = 13
		titleLbl.TextXAlignment = Enum.TextXAlignment.Left
		titleLbl.TextColor3 = Color3.fromRGB(240, 245, 255)
		titleLbl.Text = string.format("%s  •  Lv. %d/%d", spec.DisplayName, lv, tierCap)
		titleLbl.Parent = card

		local bonusText = UpgradesConfig.FormatBoatUpgradeBonus(spec.Id, lv)
		if not isCapped then
			bonusText = string.format("%s  →  %s", bonusText, UpgradesConfig.FormatBoatUpgradeBonus(spec.Id, lv + 1))
		elseif nextBoatSpec then
			bonusText = string.format("%s (Cap • Unlock %s)", bonusText, nextBoatSpec.DisplayName)
		else
			bonusText = bonusText .. " (Maxed)"
		end

		local statsLbl = Instance.new("TextLabel")
		statsLbl.Position = UDim2.fromOffset(14, 29)
		statsLbl.Size = UDim2.new(1, -148, 0, 15)
		statsLbl.BackgroundTransparency = 1
		statsLbl.Font = Enum.Font.GothamMedium
		statsLbl.TextSize = 11
		statsLbl.TextXAlignment = Enum.TextXAlignment.Left
		statsLbl.TextColor3 = Color3.fromRGB(145, 218, 255)
		statsLbl.Text = bonusText
		statsLbl.TextTruncate = Enum.TextTruncate.AtEnd
		statsLbl.Parent = card

		local descLbl = Instance.new("TextLabel")
		descLbl.Position = UDim2.fromOffset(14, 48)
		descLbl.Size = UDim2.new(1, -148, 0, 15)
		descLbl.BackgroundTransparency = 1
		descLbl.Font = Enum.Font.Gotham
		descLbl.TextSize = 11
		descLbl.TextXAlignment = Enum.TextXAlignment.Left
		descLbl.TextColor3 = Color3.fromRGB(142, 158, 178)
		descLbl.Text = spec.Description
		descLbl.TextTruncate = Enum.TextTruncate.AtEnd
		descLbl.Parent = card

		local actionBtn = Instance.new("TextButton")
		actionBtn.Name = "BuyBoatUpgrade_" .. spec.Id
		actionBtn.AnchorPoint = Vector2.new(1, 0.5)
		actionBtn.Position = UDim2.new(1, -12, 0.5, 0)
		actionBtn.Size = UDim2.fromOffset(122, 34)
		actionBtn.Font = Enum.Font.GothamBold
		actionBtn.TextSize = 11
		actionBtn.TextColor3 = Color3.new(1, 1, 1)
		actionBtn.Parent = card
		createCorner(actionBtn, UDim.new(0, 10))

		if isCapped then
			actionBtn.Text = if nextBoatSpec then string.format("Cap Lv. %d", tierCap) else "MAX"
			actionBtn.BackgroundColor3 = Color3.fromRGB(36, 98, 72)
			actionBtn.AutoButtonColor = false
			actionBtn.Active = false
		elseif not selectedBoatId then
			actionBtn.Text = "Own a Boat"
			actionBtn.BackgroundColor3 = Color3.fromRGB(48, 56, 68)
			actionBtn.TextColor3 = Color3.fromRGB(155, 166, 182)
			actionBtn.AutoButtonColor = false
			actionBtn.Active = false
		else
			actionBtn.Text = string.format("Upgrade • %s C", formatNumber(nextPrice :: number))
			actionBtn.BackgroundColor3 = if canAfford
				then Color3.fromRGB(214, 154, 48)
				else Color3.fromRGB(52, 60, 74)
			actionBtn.TextColor3 = if canAfford
				then Color3.new(1, 1, 1)
				else Color3.fromRGB(165, 175, 190)
			local targetId = selectedBoatId :: string
			actionBtn.MouseButton1Click:Connect(function()
				remotes.BuyBoatUpgrade:FireServer({ boatId = targetId, upgradeId = spec.Id })
			end)
		end
	end
end

local function resolveFastTravelTargetDockId(): string
	return if currentDockId == "SunnyIsland" then "LanternHarbor" else "SunnyIsland"
end

local function refreshHelm()
	if not helmButtons then return end
	local visible = BoatDriveController.IsDriving()
		and not ModalInput.GetOwner() and localPlayer:GetAttribute("PhotoModeActive") ~= true
	if not visible then
		courseOpen = false
		local selected = GuiService.SelectedObject
		if selected and (selected:IsDescendantOf(courseFrame) or selected:IsDescendantOf(helmButtons)) then
			GuiService.SelectedObject = nil
		end
	end
	helmButtons.Visible = visible and not courseOpen
	helmReadout.Visible = visible
	courseFrame.Visible = visible and courseOpen
	toggleCourse.Text = if courseOpen then "Close Course" else "Set Course"
	if not visible then return end

	local camera = workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(1024, 768)
	local isTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
	local compact = size.X < 800 or size.Y < 500 or isTouch
	local landscapePhone = compact and size.Y < 460
	helmReadout.AnchorPoint = if compact then Vector2.new(0.5, 0) else Vector2.new(0, 1)
	helmReadout.Position = if landscapePhone
		then UDim2.new(0.5, 0, 0, 48)
		elseif compact then UDim2.new(0.5, 0, 0, 10)
		else UDim2.new(0, 14, 1, -68)
	helmButtons.AnchorPoint = if compact then Vector2.new(1, 0) else Vector2.new(1, 1)
	helmButtons.Position = if landscapePhone
		then UDim2.new(1, -10, 0, 90)
		elseif compact then UDim2.new(1, -14, 0, 114)
		else UDim2.new(1, -14, 1, -152)
	local character = localPlayer.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local seat = if humanoid then humanoid.SeatPart else nil
	local boat = if seat then seat.Parent else nil
	local id = if boat then boat:GetAttribute("BoatId") else nil
	local spec = BoatConfig.Get(if typeof(id) == "string" then id else nil)
	local hull = if boat and boat:IsA("Model") then boat.PrimaryPart else nil
	local velocity = if hull then hull.AssemblyLinearVelocity else Vector3.zero
	local speed = Vector2.new(velocity.X, velocity.Z).Magnitude
	helmBoat.Text = if spec then spec.DisplayName else "Helm"
	helmSpeed.Text = string.format("%.1f studs / s", speed)
	local upgrades = if typeof(id) == "string" then EconomyStateStore.GetState().boatUpgrades[id] else nil
	local topSpeed = if spec then spec.TopSpeed * UpgradesConfig.GetBoatSpeedMultiplier(if upgrades then upgrades.Engine or 0 else 0) else 1
	helmFill.Size = UDim2.fromScale(math.clamp(speed / math.max(1, topSpeed), 0, 1), 1)
end

local function closeHelmCourse()
	courseOpen = false
	refreshHelm()
	if helmButtons.Visible and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = toggleCourse
	end
end

local function refreshCoursePanel(driveState: BoatDriveController.DriveState)
	if not courseFrame then
		return
	end
	refreshHelm()
	if not driveState.isDriving then
		return
	end

	local activeId = driveState.activeWaypointId
	local activeWp = if activeId then BoatConfig.GetWaypoint(activeId) else nil
	if activeWp and driveState.distanceRemaining then
		courseStatusLabel.Text = string.format("%s • %dm", activeWp.DisplayName, math.max(0, math.floor(driveState.distanceRemaining + 0.5)))
		courseStatusLabel.TextColor3 = Color3.fromRGB(130, 224, 186)
		cancelCourseBtn.Visible = true
	else
		courseStatusLabel.Text = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		then "Manual Helm"
		else "Manual Helm (WASD)"
		courseStatusLabel.TextColor3 = Color3.fromRGB(165, 192, 218)
		cancelCourseBtn.Visible = false
	end

	for wpId, btn in pairs(waypointButtons) do
		local isSelected = activeId == wpId
		btn.BackgroundColor3 = if isSelected
			then Color3.fromRGB(46, 114, 168)
			else Color3.fromRGB(26, 35, 48)
	end
end

local function refreshModal()
	if not modalFrame or not modalFrame.Visible then
		return
	end

	local state = EconomyStateStore.GetState()
	local targetDockId = resolveFastTravelTargetDockId()
	local destDockSpec = BoatConfig.GetFastTravelDock(targetDockId)
	fastTravelFooterBtn.Text = if destDockSpec
		then string.format("Fast Travel → %s", destDockSpec.ShortLabel)
		else "Fast Travel"
	fastTravelFooterBtn.Visible = true

	-- Size is safe-inset constrained; the two scrollers resize with the panel.
	if state.hasActiveBoat then
		despawnFooterBtn.Visible = true
		despawnFooterBtn.AnchorPoint = Vector2.new(1, 1)
		despawnFooterBtn.Position = UDim2.new(1, -16, 1, -14)
		despawnFooterBtn.Size = UDim2.new(0.5, -20, 0, 44)

		fastTravelFooterBtn.AnchorPoint = Vector2.new(0, 1)
		fastTravelFooterBtn.Position = UDim2.new(0, 16, 1, -14)
		fastTravelFooterBtn.Size = UDim2.new(0.5, -20, 0, 44)
	else
		despawnFooterBtn.Visible = false
		fastTravelFooterBtn.AnchorPoint = Vector2.new(0.5, 1)
		fastTravelFooterBtn.Position = UDim2.new(0.5, 0, 1, -14)
		fastTravelFooterBtn.Size = UDim2.new(1, -32, 0, 44)
	end

	listFrame.Visible = activeBoatTab == "Boats"
	upgradesListFrame.Visible = activeBoatTab == "Upgrades"

	boatsTabButton.BackgroundColor3 = if activeBoatTab == "Boats" then Harbor.Sea else Harbor.Raised
	upgradesTabButton.BackgroundColor3 = if activeBoatTab == "Upgrades" then Harbor.Sea else Harbor.Raised
	boatsTabButton.TextColor3 = if activeBoatTab == "Boats" then Harbor.Panel else Harbor.Shell
	upgradesTabButton.TextColor3 = if activeBoatTab == "Upgrades" then Harbor.Panel else Harbor.Shell

	if activeBoatTab == "Upgrades" then
		refreshUpgradesTab(state)
		return
	end

	for _, child in ipairs(listFrame:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	local equippedSpec = BoatConfig.Get(state.equippedBoatId)
	local equippedMap = if state.equippedBoatId then state.boatUpgrades[state.equippedBoatId] else nil
	local equippedEngine = if equippedMap then (equippedMap.Engine or 0) else 0
	local equippedSpeed = if equippedSpec then equippedSpec.TopSpeed * UpgradesConfig.GetBoatSpeedMultiplier(equippedEngine) else nil
	for i, boatId in ipairs(BoatConfig.Order) do
		local spec = BoatConfig.Get(boatId)
		if spec then
			local isOwned = state.ownedBoats[boatId] == true
			local isEquipped = state.equippedBoatId == boatId
			local canAfford = state.coins >= spec.Price
			local boatMap = state.boatUpgrades[boatId]
			local engineLv = if isOwned and boatMap then (boatMap.Engine or 0) else 0
			local speedMult = UpgradesConfig.GetBoatSpeedMultiplier(engineLv)
			local turnMult = UpgradesConfig.GetBoatTurnMultiplier(engineLv)

			local perk = spec.PassivePerk
			local card = Instance.new("Frame")
			card.Name = "BoatCard_" .. boatId
			card.LayoutOrder = i
			card.Size = UDim2.new(1, -4, 0, if perk then 112 else 96)
			card.BackgroundColor3 = Harbor.Raised
			card.BackgroundTransparency = 0
			card.Parent = listFrame
			createCorner(card, UDim.new(0, 7))
			createStroke(
				card,
				if isEquipped then Color3.fromRGB(95, 225, 165) else Color3.fromRGB(120, 155, 190),
				if isEquipped then 0.3 else 0.78
			)

			local artTile = Instance.new("Frame")
			artTile.Name = "BoatIconWell"
			artTile.Position = UDim2.new(0, 7, 0.5, -23)
			artTile.Size = UDim2.fromOffset(46, 46)
			artTile.BorderSizePixel = 0
			artTile.BackgroundColor3 = Harbor.Panel
			artTile.Parent = card
			createCorner(artTile, UDim.new(0, 7))
			Art.Draw(artTile, "Boat", UDim2.fromOffset(2, 2), Vector2.new(42, 42), boatId, spec.AccentColor)

			local titleLbl = Instance.new("TextLabel")
			titleLbl.Position = UDim2.fromOffset(60, 9)
			titleLbl.Size = UDim2.new(1, -186, 0, 20)
			titleLbl.BackgroundTransparency = 1
			titleLbl.Font = Enum.Font.GothamBold
			titleLbl.TextSize = 14
			titleLbl.TextXAlignment = Enum.TextXAlignment.Left
			titleLbl.TextColor3 = Color3.fromRGB(240, 245, 255)
			titleLbl.Text = spec.DisplayName
			titleLbl.Parent = card

			local effTopSpeed = spec.TopSpeed * speedMult
			local effTurnRate = spec.TurnRate * turnMult
			local speedStr = if speedMult > 1 then string.format("%.1f", effTopSpeed) else tostring(spec.TopSpeed)
			local turnStr = if turnMult > 1 then string.format("%.2f", effTurnRate) else string.format("%.1f", spec.TurnRate)

			local statsLbl = Instance.new("TextLabel")
			statsLbl.Position = UDim2.fromOffset(60, 33)
			statsLbl.Size = UDim2.new(1, -186, 0, 16)
			statsLbl.BackgroundTransparency = 1
			statsLbl.Font = Enum.Font.GothamMedium
			statsLbl.TextSize = 11
			statsLbl.TextXAlignment = Enum.TextXAlignment.Left
			statsLbl.TextColor3 = Color3.fromRGB(178, 198, 222)
			statsLbl.Text = string.format("Speed %s  •  Turn %s  •  %d Seats", speedStr, turnStr, spec.SeatCount)
			statsLbl.Parent = card

			local descLbl = Instance.new("TextLabel")
			descLbl.Position = UDim2.fromOffset(60, 52)
			descLbl.Size = UDim2.new(1, -186, 0, 15)
			descLbl.BackgroundTransparency = 1
			descLbl.Font = Enum.Font.Gotham
			descLbl.TextSize = 11
			descLbl.TextXAlignment = Enum.TextXAlignment.Left
			descLbl.TextColor3 = Color3.fromRGB(142, 158, 178)
			descLbl.Text = spec.Description
			descLbl.TextTruncate = Enum.TextTruncate.AtEnd
			descLbl.Parent = card

			if equippedSpeed and not isEquipped then
				local delta = Instance.new("TextLabel")
				delta.Position = UDim2.fromOffset(60, 69)
				delta.Size = UDim2.new(1, -186, 0, 17)
				delta.BackgroundTransparency = 1
				delta.Font = Enum.Font.GothamMedium
				delta.TextSize = 11
				delta.TextXAlignment = Enum.TextXAlignment.Left
				delta.TextTruncate = Enum.TextTruncate.AtEnd
				delta.TextColor3 = if effTopSpeed >= equippedSpeed then Color3.fromRGB(116, 195, 151) else Color3.fromRGB(255, 158, 137)
				delta.Text = string.format("%+.1f speed vs equipped", effTopSpeed - equippedSpeed)
				delta.Parent = card
			end

			if perk then
				local perkLbl = Instance.new("TextLabel")
				perkLbl.Position = UDim2.fromOffset(60, 88)
				perkLbl.Size = UDim2.new(1, -186, 0, 15)
				perkLbl.BackgroundTransparency = 1
				perkLbl.Font = Enum.Font.GothamMedium
				perkLbl.TextSize = 10
				perkLbl.TextXAlignment = Enum.TextXAlignment.Left
				perkLbl.TextColor3 = Color3.fromRGB(255, 214, 120)
				perkLbl.Text = perk.Label
				perkLbl.TextTruncate = Enum.TextTruncate.AtEnd
				perkLbl.Parent = card
			end

			local actionBtn = Instance.new("TextButton")
			actionBtn.AnchorPoint = Vector2.new(1, 0.5)
			actionBtn.Position = UDim2.new(1, -12, 0.5, 0)
			actionBtn.Size = UDim2.fromOffset(114, 44)
			actionBtn.Font = Enum.Font.GothamBold
			actionBtn.TextSize = 12
			actionBtn.TextColor3 = Color3.new(1, 1, 1)
			actionBtn.Parent = card
			createCorner(actionBtn, UDim.new(0, 10))

			if isEquipped then
				actionBtn.Text = "Spawn Boat"
				actionBtn.BackgroundColor3 = Color3.fromRGB(38, 168, 114)
				actionBtn.MouseButton1Click:Connect(function()
					remotes.SpawnBoat:FireServer({ boatId = boatId })
					closeModal()
				end)
			elseif isOwned then
				actionBtn.Text = "Equip"
				actionBtn.BackgroundColor3 = Color3.fromRGB(48, 114, 172)
				actionBtn.MouseButton1Click:Connect(function()
					remotes.EquipBoat:FireServer({ boatId = boatId })
				end)
			else
				actionBtn.Text = string.format("Buy • %s C", formatNumber(spec.Price))
				actionBtn.BackgroundColor3 = if canAfford
					then Color3.fromRGB(214, 154, 48)
					else Color3.fromRGB(52, 60, 74)
				actionBtn.TextColor3 = if canAfford
					then Color3.new(1, 1, 1)
					else Color3.fromRGB(165, 175, 190)
				actionBtn.MouseButton1Click:Connect(function()
					remotes.BuyBoat:FireServer({ boatId = boatId })
				end)
			end
		end
	end
end

local function buildGui()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("BoatHUD")
	if existing then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "BoatHUD"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 25
	screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	toastFrame = Instance.new("Frame")
	toastFrame.Name = "BoatToast"
	toastFrame.AnchorPoint = Vector2.new(0.5, 0)
	toastFrame.Position = UDim2.new(0.5, 0, 0, 56)
	toastFrame.Size = UDim2.fromOffset(0, 32)
	toastFrame.AutomaticSize = Enum.AutomaticSize.X
	toastFrame.BackgroundColor3 = Color3.fromRGB(32, 92, 68)
	toastFrame.BackgroundTransparency = 0.1
	toastFrame.Visible = false
	toastFrame.Parent = screenGui
	createCorner(toastFrame, UDim.new(1, 0))
	createStroke(toastFrame, Color3.new(1, 1, 1), 0.78)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 16)
	pad.PaddingRight = UDim.new(0, 16)
	pad.Parent = toastFrame

	toastLabel = Instance.new("TextLabel")
	toastLabel.Size = UDim2.fromOffset(0, 32)
	toastLabel.AutomaticSize = Enum.AutomaticSize.X
	toastLabel.BackgroundTransparency = 1
	toastLabel.Font = Enum.Font.GothamBold
	toastLabel.TextSize = 13
	toastLabel.TextColor3 = Color3.fromRGB(245, 250, 255)
	toastLabel.Text = ""
	toastLabel.Parent = toastFrame

	modalFrame = Instance.new("Frame")
	modalFrame.Name = "BoatDockModal"
	modalFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	modalFrame.Position = UDim2.fromScale(0.5, 0.5)
	modalFrame.Size = UDim2.new(1, -24, 1, -20)
	modalFrame.BackgroundColor3 = Harbor.Panel
	modalFrame.BackgroundTransparency = 0
	modalFrame.BorderSizePixel = 0
	modalFrame.Visible = false
	modalFrame.Parent = screenGui
	createCorner(modalFrame, UDim.new(0, 14))
	local bounds = Instance.new("UISizeConstraint")
	bounds.MaxSize = Vector2.new(444, 380)
	bounds.Parent = modalFrame
	Glyphs.Tile(modalFrame, "Boat", UDim2.fromOffset(13, 14), 29)

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Position = UDim2.fromOffset(54, 13)
	titleLbl.Size = UDim2.new(1, -138, 0, 24)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Font = Enum.Font.GothamBold
	titleLbl.TextSize = 15
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
	titleLbl.TextColor3 = Color3.fromRGB(242, 247, 255)
	titleLbl.Text = "Dock & Fleet"
	titleLbl.TextSize = 18
	titleLbl.TextColor3 = Harbor.Shell
	titleLbl.Parent = modalFrame
	local dockCaption = Instance.new("TextLabel")
	dockCaption.Name = "DockCaption"
	dockCaption.BackgroundTransparency = 1
	dockCaption.Position = UDim2.fromOffset(54, 37)
	dockCaption.Size = UDim2.new(1, -138, 0, 16)
	dockCaption.Font = Enum.Font.GothamMedium
	dockCaption.TextSize = 11
	dockCaption.TextColor3 = Harbor.Muted
	dockCaption.TextTruncate = Enum.TextTruncate.AtEnd
	dockCaption.TextXAlignment = Enum.TextXAlignment.Left
	dockCaption.Text = "Choose a boat or upgrade your fleet"
	dockCaption.Parent = modalFrame
	modalTitleLabel = dockCaption

	local tabsFrame = Instance.new("Frame")
	tabsFrame.Name = "BoatTabs"
	tabsFrame.AnchorPoint = Vector2.zero
	tabsFrame.Position = UDim2.fromOffset(13, 62)
	tabsFrame.Size = UDim2.new(1, -26, 0, 44)
	tabsFrame.BackgroundTransparency = 1
	tabsFrame.Parent = modalFrame

	local tabsLayout = Instance.new("UIListLayout")
	tabsLayout.FillDirection = Enum.FillDirection.Horizontal
	tabsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabsLayout.Padding = UDim.new(0, 6)
	tabsLayout.Parent = tabsFrame

	boatsTabButton = Instance.new("TextButton")
	boatsTabButton.Name = "BoatsTab"
	boatsTabButton.LayoutOrder = 1
	boatsTabButton.Size = UDim2.new(0.5, -3, 1, 0)
	boatsTabButton.BackgroundColor3 = Color3.fromRGB(46, 114, 168)
	boatsTabButton.Font = Enum.Font.GothamBold
	boatsTabButton.TextSize = 12
	boatsTabButton.TextColor3 = Color3.new(1, 1, 1)
	boatsTabButton.Text = "Boats"
	boatsTabButton.Parent = tabsFrame
	createCorner(boatsTabButton, UDim.new(0, 7))
	Motion.Button(boatsTabButton)

	upgradesTabButton = Instance.new("TextButton")
	upgradesTabButton.Name = "UpgradesTab"
	upgradesTabButton.LayoutOrder = 2
	upgradesTabButton.Size = UDim2.new(0.5, -3, 1, 0)
	upgradesTabButton.BackgroundColor3 = Color3.fromRGB(32, 42, 56)
	upgradesTabButton.Font = Enum.Font.GothamBold
	upgradesTabButton.TextSize = 12
	upgradesTabButton.TextColor3 = Color3.new(1, 1, 1)
	upgradesTabButton.Text = "Upgrades"
	upgradesTabButton.Parent = tabsFrame
	createCorner(upgradesTabButton, UDim.new(0, 7))
	Motion.Button(upgradesTabButton)

	boatsTabButton.Activated:Connect(function()
		activeBoatTab = "Boats"
		refreshModal()
	end)
	upgradesTabButton.Activated:Connect(function()
		activeBoatTab = "Upgrades"
		refreshModal()
	end)

	local closeBtn = Instance.new("TextButton")
	closeBtn.AnchorPoint = Vector2.new(1, 0)
	closeBtn.Name = "Close"
	closeBtn.Position = UDim2.new(1, -13, 0, 9)
	closeBtn.Size = UDim2.fromOffset(63, 44)
	closeBtn.BackgroundColor3 = Harbor.Raised
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextSize = 14
	closeBtn.TextColor3 = Color3.fromRGB(220, 230, 242)
	closeBtn.Text = "Close"
	closeBtn.TextSize = 12
	closeBtn.Parent = modalFrame
	createCorner(closeBtn, UDim.new(0, 8))
	Motion.Button(closeBtn)
	closeBtn.Activated:Connect(closeModal)
	ModalInput.Register(modalFrame, closeModal, closeBtn, true)

	listFrame = Instance.new("ScrollingFrame")
	listFrame.Position = UDim2.fromOffset(13, 114)
	listFrame.Size = UDim2.new(1, -26, 1, -176)
	listFrame.BackgroundTransparency = 1
	listFrame.BorderSizePixel = 0
	listFrame.ScrollBarThickness = 3
	listFrame.ScrollBarImageColor3 = Harbor.Edge
	listFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	listFrame.CanvasSize = UDim2.fromOffset(0, 0)
	listFrame.Parent = modalFrame

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = listFrame

	upgradesListFrame = Instance.new("ScrollingFrame")
	upgradesListFrame.Position = UDim2.fromOffset(13, 114)
	upgradesListFrame.Size = UDim2.new(1, -26, 1, -176)
	upgradesListFrame.BackgroundTransparency = 1
	upgradesListFrame.BorderSizePixel = 0
	upgradesListFrame.ScrollBarThickness = 4
	upgradesListFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	upgradesListFrame.CanvasSize = UDim2.fromOffset(0, 0)
	upgradesListFrame.Visible = false
	upgradesListFrame.Parent = modalFrame

	local upgradesLayout = Instance.new("UIListLayout")
	upgradesLayout.Padding = UDim.new(0, 10)
	upgradesLayout.SortOrder = Enum.SortOrder.LayoutOrder
	upgradesLayout.Parent = upgradesListFrame

	fastTravelFooterBtn = Instance.new("TextButton")
	fastTravelFooterBtn.Name = "FastTravelButton"
	fastTravelFooterBtn.AnchorPoint = Vector2.new(0.5, 1)
	fastTravelFooterBtn.Position = UDim2.new(0.5, 0, 1, -14)
	fastTravelFooterBtn.Size = UDim2.new(1, -32, 0, 44)
	fastTravelFooterBtn.BackgroundColor3 = Color3.fromRGB(44, 118, 166)
	fastTravelFooterBtn.Font = Enum.Font.GothamBold
	fastTravelFooterBtn.TextSize = 12
	fastTravelFooterBtn.TextColor3 = Color3.new(1, 1, 1)
	fastTravelFooterBtn.Text = "Fast Travel"
	fastTravelFooterBtn.Parent = modalFrame
	createCorner(fastTravelFooterBtn, UDim.new(0, 10))

	fastTravelFooterBtn.MouseButton1Click:Connect(function()
		local targetDockId = resolveFastTravelTargetDockId()
		remotes.FastTravelDock:FireServer({ dockId = targetDockId })
		closeModal()
	end)

	despawnFooterBtn = Instance.new("TextButton")
	despawnFooterBtn.Name = "DespawnButton"
	despawnFooterBtn.AnchorPoint = Vector2.new(1, 1)
	despawnFooterBtn.Position = UDim2.new(1, -16, 1, -14)
	despawnFooterBtn.Size = UDim2.new(0.5, -20, 0, 44)
	despawnFooterBtn.BackgroundColor3 = Color3.fromRGB(168, 62, 62)
	despawnFooterBtn.Font = Enum.Font.GothamBold
	despawnFooterBtn.TextSize = 12
	despawnFooterBtn.TextColor3 = Color3.new(1, 1, 1)
	despawnFooterBtn.Text = "Despawn Active Boat"
	despawnFooterBtn.Visible = false
	despawnFooterBtn.Parent = modalFrame
	createCorner(despawnFooterBtn, UDim.new(0, 10))

	despawnFooterBtn.MouseButton1Click:Connect(function()
		remotes.DespawnBoat:FireServer()
	end)

	-- Compact Set-Course panel (visible only while driving a boat)
	table.clear(waypointButtons)
	courseFrame = Instance.new("Frame")
	courseFrame.Name = "SetCoursePanel"
	courseFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	courseFrame.Position = UDim2.fromScale(0.5, 0.5)
	courseFrame.Size = UDim2.new(0, 196, 0.8, 0)
	local courseBounds = Instance.new("UISizeConstraint")
	courseBounds.MaxSize = Vector2.new(196, 325)
	courseBounds.Parent = courseFrame
	courseFrame.BackgroundColor3 = Color3.fromRGB(20, 43, 52)
	courseFrame.BackgroundTransparency = 0.1
	courseFrame.Visible = false
	courseFrame.Parent = screenGui
	createCorner(courseFrame, UDim.new(0, 12))
	createStroke(courseFrame, Color3.fromRGB(69, 98, 107), 0.3)

	local courseHeader = Instance.new("TextLabel")
	courseHeader.Position = UDim2.fromOffset(12, 8)
	courseHeader.Size = UDim2.fromOffset(110, 16)
	courseHeader.BackgroundTransparency = 1
	courseHeader.Font = Enum.Font.GothamBold
	courseHeader.TextSize = 13
	courseHeader.TextXAlignment = Enum.TextXAlignment.Left
	courseHeader.TextColor3 = Color3.fromRGB(255, 243, 220)
	courseHeader.Text = "Set Course"
	courseHeader.Parent = courseFrame
	local closeCourse = Instance.new("TextButton")
	closeCourse.Name = "CloseCourse"
	closeCourse.AnchorPoint = Vector2.new(1, 0)
	closeCourse.Position = UDim2.new(1, -6, 0, 4)
	closeCourse.Size = UDim2.fromOffset(58, 44)
	closeCourse.BackgroundColor3 = Harbor.Raised
	closeCourse.Font = Enum.Font.GothamBold
	closeCourse.TextSize = 11
	closeCourse.TextColor3 = Harbor.Shell
	closeCourse.Text = "Close"
	closeCourse.Parent = courseFrame
	createCorner(closeCourse, UDim.new(0, 7))
	closeCourse.Activated:Connect(closeHelmCourse)

	courseStatusLabel = Instance.new("TextLabel")
	courseStatusLabel.Name = "CourseStatus"
	courseStatusLabel.Position = UDim2.fromOffset(12, 26)
	courseStatusLabel.Size = UDim2.fromOffset(118, 14)
	courseStatusLabel.BackgroundTransparency = 1
	courseStatusLabel.Font = Enum.Font.GothamMedium
	courseStatusLabel.TextSize = 10
	courseStatusLabel.TextXAlignment = Enum.TextXAlignment.Left
	courseStatusLabel.TextTruncate = Enum.TextTruncate.AtEnd
	courseStatusLabel.TextColor3 = Color3.fromRGB(165, 192, 218)
	courseStatusLabel.Text = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		then "Manual Helm"
		else "Manual Helm (WASD)"
	courseStatusLabel.Parent = courseFrame

	local wpContainer = Instance.new("ScrollingFrame")
	wpContainer.AutomaticCanvasSize = Enum.AutomaticSize.Y
	wpContainer.CanvasSize = UDim2.fromOffset(0, 0)
	wpContainer.ScrollBarThickness = 3
	wpContainer.BorderSizePixel = 0
	wpContainer.Name = "WaypointList"
	wpContainer.Position = UDim2.fromOffset(10, 53)
	wpContainer.Size = UDim2.new(1, -20, 1, -108)
	wpContainer.BackgroundTransparency = 1
	wpContainer.Parent = courseFrame

	local wpLayout = Instance.new("UIListLayout")
	wpLayout.SortOrder = Enum.SortOrder.LayoutOrder
	wpLayout.Padding = UDim.new(0, 3)
	wpLayout.Parent = wpContainer

	for idx, wpId in ipairs(BoatConfig.WAYPOINT_ORDER) do
		if wpId == "RiftGate" and workspace:GetAttribute("DriftshoreRiftEnabled") ~= true then
			continue
		end
		local wp = BoatConfig.GetWaypoint(wpId)
		if wp then
			local wpBtn = Instance.new("TextButton")
			wpBtn.Name = "Waypoint_" .. wp.Id
			wpBtn.LayoutOrder = idx
			wpBtn.Size = UDim2.new(1, -4, 0, 44)
			wpBtn.BackgroundColor3 = Color3.fromRGB(26, 35, 48)
			wpBtn.Text = ""
			wpBtn.Parent = wpContainer
			createCorner(wpBtn, UDim.new(0, 7))
			createStroke(wpBtn, Color3.fromRGB(95, 138, 178), 0.8)

			local nameLbl = Instance.new("TextLabel")
			nameLbl.Position = UDim2.fromOffset(8, 0)
			nameLbl.Size = UDim2.new(0.56, -8, 1, 0)
			nameLbl.BackgroundTransparency = 1
			nameLbl.Font = Enum.Font.GothamBold
			nameLbl.TextSize = 11
			nameLbl.TextXAlignment = Enum.TextXAlignment.Left
			nameLbl.TextColor3 = Color3.fromRGB(236, 244, 255)
			nameLbl.Text = wp.DisplayName
			nameLbl.Parent = wpBtn

			local zoneLbl = Instance.new("TextLabel")
			zoneLbl.AnchorPoint = Vector2.new(1, 0)
			zoneLbl.Position = UDim2.new(1, -8, 0, 0)
			zoneLbl.Size = UDim2.new(0.44, -4, 1, 0)
			zoneLbl.BackgroundTransparency = 1
			zoneLbl.Font = Enum.Font.Gotham
			zoneLbl.TextSize = 9
			zoneLbl.TextXAlignment = Enum.TextXAlignment.Right
			zoneLbl.TextColor3 = Color3.fromRGB(148, 188, 218)
			zoneLbl.Text = wp.ZoneLabel
			zoneLbl.Parent = wpBtn

			wpBtn.Activated:Connect(function()
				if BoatDriveController.SetCourse(wp.Id) then
					closeHelmCourse()
				end
			end)
			waypointButtons[wp.Id] = wpBtn
		end
	end

	cancelCourseBtn = Instance.new("TextButton")
	cancelCourseBtn.Name = "CancelCourseButton"
	cancelCourseBtn.AnchorPoint = Vector2.new(0.5, 1)
	cancelCourseBtn.Position = UDim2.new(0.5, 0, 1, -9)
	cancelCourseBtn.Size = UDim2.new(1, -20, 0, 44)
	cancelCourseBtn.BackgroundColor3 = Color3.fromRGB(148, 56, 56)
	cancelCourseBtn.Font = Enum.Font.GothamBold
	cancelCourseBtn.TextSize = 11
	cancelCourseBtn.TextColor3 = Color3.new(1, 1, 1)
	cancelCourseBtn.Text = "Cancel Course"
	cancelCourseBtn.Visible = false
	cancelCourseBtn.Parent = courseFrame
	createCorner(cancelCourseBtn, UDim.new(0, 7))

	cancelCourseBtn.Activated:Connect(function()
		BoatDriveController.CancelCourse("Cancelled")
	end)

	-- Harbor Signal helm status and actions stay separate from the course picker.
	helmReadout = Instance.new("Frame")
	helmReadout.Name = "HarborHelmStatus"
	helmReadout.Size = UDim2.fromOffset(156, 81)
	helmReadout.BackgroundColor3 = Harbor.Panel
	helmReadout.Visible = false
	helmReadout.Parent = screenGui
	createCorner(helmReadout, UDim.new(0, 12))
	createStroke(helmReadout, Harbor.Edge, 0.35)
	Glyphs.Tile(helmReadout, "Boat", UDim2.fromOffset(9, 9), 25)
	local function readoutLabel(y: number, textSize: number, title: boolean): TextLabel
		local label = Instance.new("TextLabel")
		label.Position = UDim2.fromOffset(43, y)
		label.Size = UDim2.new(1, -51, 0, 18)
		label.BackgroundTransparency = 1
		label.Font = if title then Enum.Font.GothamBold else Enum.Font.GothamMedium
		label.TextSize = textSize
		label.TextColor3 = if title then Harbor.Shell else Harbor.Muted
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextTruncate = Enum.TextTruncate.AtEnd
		label.Parent = helmReadout
		return label
	end
	helmBoat = readoutLabel(9, 14, true)
	helmSpeed = readoutLabel(29, 11, false)
	local track = Instance.new("Frame")
	track.Position = UDim2.fromOffset(10, 59)
	track.Size = UDim2.new(1, -20, 0, 7)
	track.BackgroundColor3 = Harbor.Raised
	track.BorderSizePixel = 0
	track.Parent = helmReadout
	createCorner(track, UDim.new(1, 0))
	helmFill = Instance.new("Frame")
	helmFill.Size = UDim2.fromScale(0, 1)
	helmFill.BackgroundColor3 = Harbor.Sea
	helmFill.BorderSizePixel = 0
	helmFill.Parent = track
	createCorner(helmFill, UDim.new(1, 0))

	helmButtons = Instance.new("Frame")
	helmButtons.Name = "HarborHelmActions"
	helmButtons.Size = UDim2.fromOffset(106, 94)
	helmButtons.BackgroundTransparency = 1
	helmButtons.Visible = false
	helmButtons.Parent = screenGui
	local function helmButton(name: string, label: string, y: number): TextButton
		local button = Instance.new("TextButton")
		button.Name = name
		button.Position = UDim2.fromOffset(0, y)
		button.Size = UDim2.new(1, 0, 0, 44)
		button.BackgroundColor3 = Harbor.Raised
		button.Font = Enum.Font.GothamBold
		button.Text = label
		button.TextSize = 11
		button.TextColor3 = Harbor.Shell
		button.Parent = helmButtons
		createCorner(button, UDim.new(0, 8))
		createStroke(button, Harbor.Edge, 0.4)
		Motion.Button(button)
		return button
	end
	helmButton("LeaveHelm", "Leave Helm", 0).Activated:Connect(function()
		if not BoatDriveController.IsDriving() then return end
		local character = localPlayer.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		if humanoid then humanoid.Sit = false end
	end)
	toggleCourse = helmButton("ToggleCourse", "Set Course", 50)
	toggleCourse.Activated:Connect(function()
		if not BoatDriveController.IsDriving() then return end
		courseOpen = true
		refreshHelm()
		if courseFrame.Visible and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = closeCourse
		end
	end)

	-- Side-by-side Nearest Sell & Gear Shop Teleport pills (directly under CoinPill)
	local tpCluster = Instance.new("Frame")
	tpCluster.Name = "ShopTeleportCluster"
	tpCluster.AnchorPoint = Vector2.new(1, 0)
	tpCluster.Position = UDim2.new(1, -18, 0, 60)
	tpCluster.Size = UDim2.fromOffset(172, 38)
	tpCluster.BackgroundTransparency = 1
	tpCluster.Parent = screenGui

	local tpLayout = Instance.new("UIListLayout")
	tpLayout.FillDirection = Enum.FillDirection.Horizontal
	tpLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tpLayout.Padding = UDim.new(0, 6)
	tpLayout.Parent = tpCluster

	local function createShopTeleportPill(
		name: string,
		layoutOrder: number,
		titleText: string,
		dotColor: Color3,
		shopType: BoatConfig.ShopTeleportType
	): (TextButton, TextLabel, Frame)
		local btn = Instance.new("TextButton")
		btn.Name = name
		btn.LayoutOrder = layoutOrder
		btn.Size = UDim2.fromOffset(83, 38)
		btn.BackgroundColor3 = Color3.fromRGB(18, 24, 34)
		btn.BackgroundTransparency = 0.18
		btn.Text = ""
		btn.AutoButtonColor = true
		btn.Parent = tpCluster
		createCorner(btn, UDim.new(0, 12))
		createStroke(btn)

		local dot = Instance.new("Frame")
		dot.Name = "AccentDot"
		dot.AnchorPoint = Vector2.new(0, 0.5)
		dot.Position = UDim2.new(0, 9, 0, 12)
		dot.Size = UDim2.fromOffset(7, 7)
		dot.BackgroundColor3 = dotColor
		dot.BorderSizePixel = 0
		dot.Parent = btn
		createCorner(dot, UDim.new(1, 0))

		local title = Instance.new("TextLabel")
		title.Name = "TitleLabel"
		title.Position = UDim2.fromOffset(21, 4)
		title.Size = UDim2.new(1, -26, 0, 15)
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.GothamBold
		title.TextSize = 12
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextColor3 = Color3.fromRGB(236, 244, 255)
		title.Text = titleText
		title.Parent = btn

		local sub = Instance.new("TextLabel")
		sub.Name = "SubLabel"
		sub.Position = UDim2.fromOffset(8, 20)
		sub.Size = UDim2.new(1, -14, 0, 13)
		sub.BackgroundTransparency = 1
		sub.Font = Enum.Font.GothamMedium
		sub.TextSize = 9
		sub.TextXAlignment = Enum.TextXAlignment.Left
		sub.TextTruncate = Enum.TextTruncate.AtEnd
		sub.TextColor3 = Color3.fromRGB(154, 194, 224)
		sub.Text = "Nearest"
		sub.Parent = btn

		btn.MouseButton1Click:Connect(function()
			BoatUiController.TeleportToShop(shopType)
		end)

		return btn, sub, dot
	end

	sellTpBtn, sellTpSubLabel, sellTpDot =
		createShopTeleportPill("SellTeleportPill", 1, "Sell", SELL_DOT_READY_COLOR, "Sell")
	gearTpBtn, gearTpSubLabel, gearTpDot =
		createShopTeleportPill("GearTeleportPill", 2, "Gear", GEAR_DOT_READY_COLOR, "Gear")
end

function BoatUiController.TeleportToShop(shopType: BoatConfig.ShopTeleportType)
	if not remotes then return end
	local remaining = shopTeleportCooldownUntil - os.clock()
	if remaining > 0.05 then
		showToast(string.format("Shop teleport ready in %.1fs", math.max(0.1, remaining)), Color3.fromRGB(132, 46, 52))
		return
	end
	remotes.TeleportNearestShop:FireServer({ shopType = shopType })
end

local function resolveClientShopPos(spec: BoatConfig.ShopTeleportSpec): Vector3
	local cur: Instance = workspace
	for _, seg in ipairs(spec.PadPath) do
		local child = cur:FindFirstChild(seg)
		if not child then
			return spec.ArrivalLookAt
		end
		cur = child
	end
	local anchor = cur:FindFirstChild("SellingNpcAnchor") or cur:FindFirstChild("StallAnchor", true)
	if anchor and anchor:IsA("BasePart") then
		return anchor.Position
	end
	if cur:IsA("BasePart") then
		return cur.Position
	elseif cur:IsA("Model") then
		return cur:GetPivot().Position
	end
	return spec.ArrivalLookAt
end

local function formatShopDistanceSub(playerPos: Vector3, shopType: BoatConfig.ShopTeleportType): string
	local bestLabel = "Island"
	local bestDist = math.huge
	for _, shopId in ipairs(BoatConfig.SHOP_TELEPORT_ORDER) do
		local spec = BoatConfig.GetShopTeleportTarget(shopId)
		if spec then
			local eligible = if shopType == "Sell" then spec.SupportsSell else spec.SupportsGear
			if eligible then
				local targetPos = resolveClientShopPos(spec)
				local dx = playerPos.X - targetPos.X
				local dz = playerPos.Z - targetPos.Z
				local dist = math.sqrt(dx * dx + dz * dz)
				if dist < bestDist then
					bestDist = dist
					bestLabel = spec.ShortLabel
				end
			end
		end
	end
	if bestDist == math.huge then
		return "Island"
	end
	if bestDist <= BoatConfig.SHOP_TELEPORT_ALREADY_NEAR_STUDS then
		return bestLabel .. " · Here"
	elseif bestDist >= 1000 then
		return string.format("%s · %.1fkm", bestLabel, bestDist / 1000)
	else
		return string.format("%s · %dm", bestLabel, math.floor(bestDist + 0.5))
	end
end

local function refreshShopTeleportPills(now: number)
	if not sellTpBtn or not gearTpBtn then
		return
	end
	local remaining = shopTeleportCooldownUntil - now
	if remaining > 0.05 then
		local waitText = string.format("Wait %ds", math.ceil(remaining))
		sellTpSubLabel.Text = waitText
		gearTpSubLabel.Text = waitText
		sellTpBtn.BackgroundTransparency = 0.36
		gearTpBtn.BackgroundTransparency = 0.36
		sellTpDot.BackgroundColor3 = TELEPORT_DOT_COOLDOWN_COLOR
		gearTpDot.BackgroundColor3 = TELEPORT_DOT_COOLDOWN_COLOR
		return
	end

	sellTpBtn.BackgroundTransparency = 0.18
	gearTpBtn.BackgroundTransparency = 0.18
	sellTpDot.BackgroundColor3 = SELL_DOT_READY_COLOR
	gearTpDot.BackgroundColor3 = GEAR_DOT_READY_COLOR

	local char = localPlayer.Character
	local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if hrp and hrp:IsA("BasePart") then
		local pos = hrp.Position
		sellTpSubLabel.Text = formatShopDistanceSub(pos, "Sell")
		gearTpSubLabel.Text = formatShopDistanceSub(pos, "Gear")
	else
		sellTpSubLabel.Text = "Nearest"
		gearTpSubLabel.Text = "Nearest"
	end
end

function BoatUiController.CanSetCourse(): boolean
	return BoatDriveController.IsDriving()
end

function BoatUiController.OpenCoursePicker()
	if not BoatDriveController.IsDriving() then return end
	courseOpen = true
	refreshHelm()
	if courseFrame.Visible and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		local close = courseFrame:FindFirstChild("CloseCourse")
		if close and close:IsA("GuiButton") then GuiService.SelectedObject = close end
	end
end

function BoatUiController.OpenBoatDockModal(anchorPos: Vector3, dockTitle: string?, dockId: string?)
	dockAnchorPos = anchorPos
	currentDockId = dockId or "SunnyIsland"
	activeBoatTab = "Boats"
	if modalTitleLabel then
		modalTitleLabel.Text = if dockTitle and #dockTitle > 0 then dockTitle else "Boat Dock"
	end
	modalFrame.Visible = true
	refreshModal()
end

function BoatUiController.OnBoatActionResult(res: BoatActionResultPayload)
	local spec = BoatConfig.Get(res.boatId)
	local boatName = if spec then spec.DisplayName else "Boat"

	if res.ok then
		if res.action == "Buy" then
			selectedUpgradeBoatId = res.boatId
			showToast(string.format("Unlocked & Equipped %s!", boatName), Color3.fromRGB(32, 92, 68))
		elseif res.action == "Equip" then
			selectedUpgradeBoatId = res.boatId
			showToast(string.format("Equipped %s", boatName), Color3.fromRGB(40, 96, 142))
		elseif res.action == "Spawn" then
			showToast(string.format("%s ready at the dock!", boatName), Color3.fromRGB(32, 92, 68))
		elseif res.action == "Despawn" then
			showToast("Boat stored", Color3.fromRGB(46, 58, 76))
		elseif res.action == "FastTravel" then
			local destSpec = BoatConfig.GetFastTravelDock(res.dockId)
			local destName = if destSpec then destSpec.DisplayName else "Dock"
			showToast(string.format("Arrived at %s!", destName), Color3.fromRGB(32, 92, 68))
			closeModal()
		elseif res.action == "TeleportShop" then
			local destSpec = BoatConfig.GetShopTeleportTarget(res.shopId)
			local destName = if typeof(res.shopName) == "string" and #res.shopName > 0
				then res.shopName
				elseif destSpec then destSpec.DisplayName
				else "Shop"
			shopTeleportCooldownUntil = os.clock() + BoatConfig.SHOP_TELEPORT_COOLDOWN_SECONDS
			refreshShopTeleportPills(os.clock())
			showToast(string.format("Teleported to %s!", destName), Color3.fromRGB(32, 92, 68))
			closeModal()
		end
	elseif res.errorCode then
		if res.action == "TeleportShop" and res.errorCode == "ON_COOLDOWN" then
			local rem = if typeof(res.cooldownRemaining) == "number" then res.cooldownRemaining else 1.0
			shopTeleportCooldownUntil = math.max(shopTeleportCooldownUntil, os.clock() + rem)
			refreshShopTeleportPills(os.clock())
			showToast(string.format("Shop teleport ready in %.1fs", math.max(0.1, rem)), Color3.fromRGB(132, 46, 52))
		elseif res.action == "TeleportShop" and res.errorCode == "ALREADY_AT_SHOP" then
			local destSpec = BoatConfig.GetShopTeleportTarget(res.shopId)
			local destName = if typeof(res.shopName) == "string" and #res.shopName > 0
				then res.shopName
				elseif destSpec then destSpec.DisplayName
				else "the nearest shop"
			showToast(string.format("Already at %s", destName), Color3.fromRGB(46, 58, 76))
		else
			local msg = ERROR_MESSAGES[res.errorCode] or res.errorCode
			showToast(msg, Color3.fromRGB(132, 46, 52))
		end
	end

	refreshModal()
end

function BoatUiController.Init(boatRemotes: BoatUiRemotes)
	remotes = boatRemotes
	buildGui()

	EconomyStateStore.Subscribe(function()
		refreshModal()
	end)

	local courseDestinationId: string? = nil
	BoatDriveController.OnStateChanged(function(driveState: BoatDriveController.DriveState, reason: BoatDriveController.AutopilotReason)
		refreshCoursePanel(driveState)
		if reason == "Started" and driveState.activeWaypointId then
			local wp = BoatConfig.GetWaypoint(driveState.activeWaypointId)
			showToast(
				string.format("Auto-sail set for %s", if wp then wp.DisplayName else driveState.activeWaypointId),
				Color3.fromRGB(40, 96, 142)
			)
		elseif reason == "Arrived" then
			if courseDestinationId == "LanternHarbor" then
				showToast("Swim around the dock's end to the shallows. Walk on from shore.", Color3.fromRGB(32, 92, 68))
			else
				showToast("Arrived at destination! Ready to cast.", Color3.fromRGB(32, 92, 68))
			end
		elseif reason == "ManualOverride" then
			showToast("Manual helm engaged", Color3.fromRGB(46, 58, 76))
		elseif reason == "Cancelled" then
			showToast("Course cancelled", Color3.fromRGB(46, 58, 76))
		end
		courseDestinationId = driveState.activeWaypointId
	end)

	EconomyStateStore.OnUpgradeActionResult(function(res)
		if res.category ~= "Boat" then
			return
		end
		local boatSpec = if res.targetId then BoatConfig.Get(res.targetId) else nil
		local spec = UpgradesConfig.GetBoatUpgrade(res.upgradeId)
		local name = if spec then spec.DisplayName else res.upgradeId
		if res.ok then
			local label = if boatSpec then string.format("%s %s", boatSpec.DisplayName, name) else name
			showToast(string.format("Upgraded %s to Lv. %d!", label, res.level), Color3.fromRGB(32, 92, 68))
		elseif res.errorCode then
			local msg = ERROR_MESSAGES[res.errorCode] or res.errorCode
			showToast(msg, Color3.fromRGB(132, 46, 52))
		end
		refreshModal()
	end)

	localPlayer.CharacterRemoving:Connect(closeModal)

	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if toastFrame and toastFrame.Visible and now >= toastExpiry then
			toastFrame.Visible = false
		end

		if now - lastShopPreviewRefresh >= 0.4 then
			lastShopPreviewRefresh = now
			refreshShopTeleportPills(now)
		end

		if now - lastHelmUpdate >= 0.125 then
			lastHelmUpdate = now
			refreshHelm()
		end

		if courseFrame and courseFrame.Visible then
			local wpId = BoatDriveController.GetActiveWaypointId()
			local dist = BoatDriveController.GetDistanceToWaypoint()
			if wpId and dist then
				local wp = BoatConfig.GetWaypoint(wpId)
				courseStatusLabel.Text = string.format(
					"%s • %dm",
					if wp then wp.DisplayName else wpId,
					math.max(0, math.floor(dist + 0.5))
				)
			end
		end

		if modalFrame and modalFrame.Visible and dockAnchorPos then
			local char = localPlayer.Character
			local humanoid = if char then char:FindFirstChildOfClass("Humanoid") else nil
			local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
			if not humanoid or humanoid.Health <= 0 or not hrp or not hrp:IsA("BasePart") then
				closeModal()
			elseif (hrp.Position - dockAnchorPos).Magnitude > BoatConfig.BOAT_DOCK_PROXIMITY_STUDS then
				closeModal()
			end
		end
	end)
end

return BoatUiController
