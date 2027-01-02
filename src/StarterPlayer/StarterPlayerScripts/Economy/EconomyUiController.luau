--!strict
--[[
	Minimal Economy, Net Shop, & Showcase UI:
	- Top-right CoinPill (coins + bag count).
	- Floating EconomyToast for sale receipts, claims, and net shop feedback.
	- Sleek MarketModal with Sell & Nets tabs (plus remote NetBadge quick-switcher).
	- Sleek ShowcaseModal (Place / Claim / Swap / Remove).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BaitConfig = require(Shared:WaitForChild("BaitConfig"))
local EconomyConstants = require(Shared:WaitForChild("EconomyConstants"))
local EnchantsConfig = require(Shared:WaitForChild("EnchantsConfig"))
local FishConfig = require(Shared:WaitForChild("FishConfig"))
local NetConfig = require(Shared:WaitForChild("NetConfig"))
local IslandShopConfig = require(Shared:WaitForChild("IslandShopConfig"))
local UpgradesConfig = require(Shared:WaitForChild("UpgradesConfig"))

local EconomyStateStore = require(script.Parent:WaitForChild("EconomyStateStore"))
local FishInventoryPreview = require(script.Parent:WaitForChild("FishInventoryPreview"))
local NauticalUi = require(script.Parent.Parent:WaitForChild("NauticalUi"))
local ModalInput = require(script.Parent.Parent:WaitForChild("NauticalModalInput"))
local Art = require(script.Parent.Parent:WaitForChild("HarborIllustration"))

export type EconomyUiRemotes = {
	SellFish: RemoteEvent,
	SetShowcaseSlot: RemoteEvent,
	ClaimShowcaseCoins: RemoteEvent,
	BuyNet: RemoteEvent,
	EquipNet: RemoteEvent,
	BuyNetUpgrade: RemoteEvent,
	BuyShowcaseUpgrade: RemoteEvent,
	BuyBait: RemoteEvent,
	EquipBait: RemoteEvent,
	UnlockNetEnchantSlot: RemoteEvent,
	RollNetEnchant: RemoteEvent,
}

local MUTATION_BADGE_COLORS: { [string]: Color3 } = {
	Gold = Color3.fromRGB(235, 185, 52),
	Bubble = Color3.fromRGB(80, 200, 245),
	Moss = Color3.fromRGB(88, 196, 110),
	Frost = Color3.fromRGB(160, 224, 255),
	Lantern = Color3.fromRGB(255, 190, 88),
	Coral = Color3.fromRGB(255, 132, 148),
	Storm = Color3.fromRGB(128, 166, 255),
	Star = Color3.fromRGB(255, 240, 148),
	Shadow = Color3.fromRGB(152, 118, 224),
	Rainbow = Color3.fromRGB(255, 168, 236),
}

local SHOP_ERROR_MESSAGES: { [string]: string } = {
	INSUFFICIENT_COINS = "Not enough Coins",
	TOO_FAR = "Move closer to the shop",
	WRONG_SHOP_ZONE = "Visit that net's zone shop to buy it",
	ALREADY_OWNED = "Already owned",
	NOT_OWNED = "Net not owned yet",
	INVALID_NET = "Invalid net",
	INVALID_UPGRADE = "Invalid upgrade",
	TIER_CAPPED = "Tier cap reached — buy next net!",
	MAX_LEVEL = "Upgrade already maxed",
	NO_BOAT_OWNED = "Own a boat to unlock upgrades",
	INVALID_BAIT = "Invalid bait item",
	STACK_FULL = "Bait stack maxed (50)",
	NO_CHARGES = "No charges left — buy more first",
	MAX_SLOTS = "All enchant slots unlocked for this net",
	INVALID_SLOT = "Invalid enchant slot",
	SLOT_LOCKED = "Unlock this enchant slot first",
}

local EconomyUiController = {}

local localPlayer = Players.LocalPlayer
local remotes: EconomyUiRemotes

local coinTextLabel: TextLabel
local bagTextLabel: TextLabel
local toastFrame: Frame
local toastLabel: TextLabel
local toastExpiry = 0

local marketModal: Frame
local marketTitleLabel: TextLabel
local marketTabsFrame: Frame
local sellTabButton: TextButton
local netsTabButton: TextButton
local upgradesTabButton: TextButton
local sellTabContent: Frame
local netsTabContent: Frame
local upgradesTabContent: Frame
local upgradesListFrame: ScrollingFrame
local sellBagLabel: TextLabel
local sellListFrame: ScrollingFrame
local sellEmptyLabel: TextLabel
local sellSelectedBtn: TextButton
local sellAllBtn: TextButton
local netsListFrame: ScrollingFrame
local selectedUids: { [string]: boolean } = {}
local marketAnchorPos: Vector3? = nil
local activeMarketTab: "Sell" | "Nets" | "Upgrades" = "Sell"
local marketTitleText = "Fishmonger"
local marketSingleTab = false
local marketHideSellTab = false
local marketHideUpgradesTab = false
local marketRemoteQuickSwitch = false
local marketShopZoneId: string? = nil
local marketMaxProximityStuds = EconomyConstants.SHOP_PROXIMITY_STUDS

local showcaseModal: Frame
local showcaseTitleLabel: TextLabel
local showcaseBody: Frame
local activeShowcaseSlot: number? = nil
local showcaseSlotPos: Vector3? = nil
local showcasePickerMode = false
local aquariumMode = false
local aquariumTabs: Frame? = nil
local crateModal: Frame? = nil
local crateAnchor: Vector3? = nil
local function closeCrate()
	if crateModal then crateModal.Visible=false end
	crateAnchor=nil
end

local function formatNumber(n: number): string
	if typeof(n) ~= "number" or n ~= n or math.abs(n) == math.huge then
		return "0"
	end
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

local function computeShowcaseFishOddsAndRate(fish: EconomyStateStore.FishInstance, showcaseUpgradeLevel: number): (number, number)
	local sizeSpec = FishConfig.ResolveSizeTier(fish.sizeTier)
	local oddsDenom = if typeof(fish.oddsDenom) == "number"
			and fish.oddsDenom == fish.oddsDenom
			and math.abs(fish.oddsDenom) < math.huge
			and fish.oddsDenom >= 1
		then fish.oddsDenom
		else FishConfig.ComputeCatchOdds(fish.rarity, fish.mutations, sizeSpec.Id, fish.fishId)
	local yieldMult = UpgradesConfig.GetShowcaseYieldMultiplier(showcaseUpgradeLevel)
	local baseRate = EconomyConstants.ComputeCoinsPerSecond(oddsDenom)
	local rate = math.max(1, math.floor(baseRate * yieldMult + 0.5))
	return oddsDenom, rate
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

local function getFishDisplayName(fishId: string): string
	local spec = FishConfig.Get(fishId)
	return if spec then spec.DisplayName else fishId
end

local function createPillStroke(parent: Instance, color: Color3?, transparency: number?)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or Color3.fromRGB(130, 175, 210)
	stroke.Transparency = transparency or 0.72
	stroke.Thickness = 1
	stroke.Parent = parent
	return stroke
end

local function createCorner(parent: Instance, radius: UDim)
	local c = Instance.new("UICorner")
	c.CornerRadius = radius
	c.Parent = parent
	return c
end

local function clearChildrenOfClass(parent: Instance, className: string)
	for _, child in ipairs(parent:GetChildren()) do
		if child:IsA(className) then
			child:Destroy()
		end
	end
end

local function refreshCoinPill(state: EconomyStateStore.EconomyClientState)
	if coinTextLabel then
		coinTextLabel.Text = formatNumber(state.coins)
	end
	if bagTextLabel then
		bagTextLabel.Text = string.format("%d/%d", #state.fish, state.bagCapacity)
	end
end

local function closeMarketModal()
	if marketModal then
		marketModal.Visible = false
	end
	marketAnchorPos = nil
	marketSingleTab = false
	marketHideSellTab = false
	marketHideUpgradesTab = false
	marketRemoteQuickSwitch = false
	marketShopZoneId = nil
	marketMaxProximityStuds = EconomyConstants.SHOP_PROXIMITY_STUDS
	table.clear(selectedUids)
end

local function closeShowcaseModal()
	if showcaseModal then
		showcaseModal.Visible = false
	end
	activeShowcaseSlot = nil
	showcaseSlotPos = nil
	showcasePickerMode = false
	aquariumMode = false
end

local function buildFishMetaRow(parent: Instance, fish: EconomyStateStore.FishInstance, rightInset: number, leftInset: number?)
	local left = leftInset or 12
	local metaRow = Instance.new("Frame")
	metaRow.Name = "MetaRow"
	metaRow.Position = UDim2.fromOffset(left, 22)
	metaRow.Size = UDim2.new(1, -rightInset - (left - 12), 0, 16)
	metaRow.BackgroundTransparency = 1
	metaRow.ClipsDescendants = true
	metaRow.Parent = parent

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 5)
	layout.Parent = metaRow

	local sizeSpec = FishConfig.ResolveSizeTier(fish.sizeTier)
	if sizeSpec.Id ~= "Normal" then
		local sizeBadge = Instance.new("Frame")
		sizeBadge.Name = "SizeBadge"
		sizeBadge.LayoutOrder = 0
		sizeBadge.Size = UDim2.fromOffset(0, 14)
		sizeBadge.AutomaticSize = Enum.AutomaticSize.X
		sizeBadge.BackgroundColor3 = sizeSpec.AccentColor:Lerp(Color3.fromRGB(18, 24, 34), 0.72)
		sizeBadge.BorderSizePixel = 0
		sizeBadge.Parent = metaRow
		createCorner(sizeBadge, UDim.new(1, 0))
		createPillStroke(sizeBadge, sizeSpec.AccentColor, 0.35)

		local sPad = Instance.new("UIPadding")
		sPad.PaddingLeft = UDim.new(0, 5)
		sPad.PaddingRight = UDim.new(0, 5)
		sPad.Parent = sizeBadge

		local sLbl = Instance.new("TextLabel")
		sLbl.Size = UDim2.fromOffset(0, 14)
		sLbl.AutomaticSize = Enum.AutomaticSize.X
		sLbl.BackgroundTransparency = 1
		sLbl.Font = Enum.Font.GothamBold
		sLbl.TextSize = 9
		sLbl.TextColor3 = sizeSpec.AccentColor
		sLbl.Text = sizeSpec.DisplayName
		sLbl.Parent = sizeBadge
	end

	local oddsDenom = if typeof(fish.oddsDenom) == "number" and fish.oddsDenom >= 1
		then fish.oddsDenom
		else FishConfig.ComputeCatchOdds(fish.rarity, fish.mutations, sizeSpec.Id, fish.fishId)

	local weightLbl = Instance.new("TextLabel")
	weightLbl.Name = "WeightLabel"
	weightLbl.LayoutOrder = 1
	weightLbl.Size = UDim2.fromOffset(0, 15)
	weightLbl.AutomaticSize = Enum.AutomaticSize.X
	weightLbl.BackgroundTransparency = 1
	weightLbl.Font = Enum.Font.Gotham
	weightLbl.TextSize = 10
	weightLbl.TextXAlignment = Enum.TextXAlignment.Left
	weightLbl.TextColor3 = Color3.fromRGB(162, 178, 198)
	weightLbl.Text = string.format("%.2f kg • %s • %s", fish.weight, fish.rarity, FishConfig.FormatOdds(oddsDenom))
	weightLbl.Parent = metaRow

	local seen: { [string]: boolean } = {}
	local badgeCount = 0
	for _, mutId in ipairs(fish.mutations) do
		if typeof(mutId) == "string" and #mutId > 0 and not seen[mutId] then
			seen[mutId] = true
			badgeCount += 1
			local color = MUTATION_BADGE_COLORS[mutId] or Color3.fromRGB(185, 200, 220)

			local badge = Instance.new("Frame")
			badge.Name = "MutationBadge_" .. tostring(badgeCount)
			badge.LayoutOrder = 1 + badgeCount
			badge.Size = UDim2.fromOffset(0, 14)
			badge.AutomaticSize = Enum.AutomaticSize.X
			badge.BackgroundColor3 = color:Lerp(Color3.fromRGB(18, 24, 34), 0.72)
			badge.BorderSizePixel = 0
			badge.Parent = metaRow
			createCorner(badge, UDim.new(1, 0))
			createPillStroke(badge, color, 0.35)

			local pad = Instance.new("UIPadding")
			pad.PaddingLeft = UDim.new(0, 5)
			pad.PaddingRight = UDim.new(0, 5)
			pad.Parent = badge

			local mutLbl = Instance.new("TextLabel")
			mutLbl.Size = UDim2.fromOffset(0, 14)
			mutLbl.AutomaticSize = Enum.AutomaticSize.X
			mutLbl.BackgroundTransparency = 1
			mutLbl.Font = Enum.Font.GothamBold
			mutLbl.TextSize = 9
			mutLbl.TextColor3 = color
			mutLbl.Text = mutId
			mutLbl.Parent = badge

			if badgeCount >= 2 then
				break
			end
		end
	end
end

local function refreshSellTab()
	local state = EconomyStateStore.GetState()
	local totalVal = 0
	local validSet: { [string]: boolean } = {}
	for _, fish in ipairs(state.fish) do
		totalVal += fish.value
		validSet[fish.uid] = true
	end
	for uid in pairs(selectedUids) do
		if not validSet[uid] then
			selectedUids[uid] = nil
		end
	end

	sellBagLabel.Text = string.format("%d/%d • %s C", #state.fish, state.bagCapacity, formatNumber(totalVal))

	clearChildrenOfClass(sellListFrame, "TextButton")

	local sorted = table.clone(state.fish)
	table.sort(sorted, function(a, b)
		if a.value ~= b.value then
			return a.value > b.value
		end
		return a.weight > b.weight
	end)

	sellEmptyLabel.Visible = #sorted == 0

	local selectedCount = 0
	local selectedValue = 0

	for i, fish in ipairs(sorted) do
		local isSelected = selectedUids[fish.uid] == true
		if isSelected then
			selectedCount += 1
			selectedValue += fish.value
		end

		local row = Instance.new("TextButton")
		local hasMutation = #fish.mutations > 0
		local leftInset = if hasMutation then 58 else 12
		row.Name = "FishRow_" .. tostring(i)
		row.LayoutOrder = i
		row.Size = UDim2.new(1, -6, 0, if hasMutation then 50 else 42)
		row.BackgroundColor3 = if isSelected
			then Color3.fromRGB(36, 78, 66)
			else Color3.fromRGB(26, 34, 46)
		row.BackgroundTransparency = 0.12
		row.Text = ""
		row.AutoButtonColor = true
		row.Parent = sellListFrame
		createCorner(row, UDim.new(0, 10))
		if hasMutation then
			FishInventoryPreview.Mount(row, fish.fishId, fish.mutations, UDim2.fromOffset(8, 5), UDim2.fromOffset(42, 40))
		end
		createPillStroke(
			row,
			if isSelected then Color3.fromRGB(105, 235, 170) else Color3.fromRGB(120, 155, 190),
			if isSelected then 0.25 else 0.78
		)

		local nameLbl = Instance.new("TextLabel")
		nameLbl.Position = UDim2.fromOffset(leftInset, 4)
		nameLbl.Size = UDim2.new(1, -150 - (leftInset - 12), 0, 18)
		nameLbl.BackgroundTransparency = 1
		nameLbl.Font = Enum.Font.GothamBold
		nameLbl.TextSize = 13
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.TextColor3 = if fish.rarity == "Uncommon"
			then Color3.fromRGB(130, 224, 255)
			else Color3.fromRGB(238, 244, 252)
		nameLbl.Text = getFishDisplayName(fish.fishId)
		nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
		nameLbl.Parent = row

		buildFishMetaRow(row, fish, 150, leftInset)

		local valLbl = Instance.new("TextLabel")
		valLbl.AnchorPoint = Vector2.new(1, 0.5)
		valLbl.Position = UDim2.new(1, -62, 0.5, 0)
		valLbl.Size = UDim2.fromOffset(72, 22)
		valLbl.BackgroundTransparency = 1
		valLbl.Font = Enum.Font.GothamBold
		valLbl.TextSize = 13
		valLbl.TextXAlignment = Enum.TextXAlignment.Right
		valLbl.TextColor3 = Color3.fromRGB(255, 220, 110)
		valLbl.Text = formatNumber(fish.value) .. " C"
		valLbl.Parent = row

		local sellOneBtn = Instance.new("TextButton")
		sellOneBtn.Name = "SellOneButton"
		sellOneBtn.AnchorPoint = Vector2.new(1, 0.5)
		sellOneBtn.Position = UDim2.new(1, -8, 0.5, 0)
		sellOneBtn.Size = UDim2.fromOffset(48, 26)
		sellOneBtn.BackgroundColor3 = Color3.fromRGB(214, 154, 48)
		sellOneBtn.Font = Enum.Font.GothamBold
		sellOneBtn.TextSize = 11
		sellOneBtn.TextColor3 = Color3.new(1, 1, 1)
		sellOneBtn.Text = "Sell"
		sellOneBtn.Parent = row
		createCorner(sellOneBtn, UDim.new(0, 7))
		sellOneBtn.MouseButton1Click:Connect(function()
			selectedUids[fish.uid] = nil
			remotes.SellFish:FireServer({
				mode = "Selected",
				fishUids = { fish.uid },
			})
		end)

		row.MouseButton1Click:Connect(function()
			if selectedUids[fish.uid] then
				selectedUids[fish.uid] = nil
			else
				selectedUids[fish.uid] = true
			end
			refreshSellTab()
		end)
	end

	sellSelectedBtn.Text = string.format("Sell Selected (%d • %s)", selectedCount, formatNumber(selectedValue))
	sellSelectedBtn.BackgroundColor3 = if selectedCount > 0
		then Color3.fromRGB(40, 148, 102)
		else Color3.fromRGB(45, 54, 68)
	sellSelectedBtn.Active = selectedCount > 0

	sellAllBtn.Text = string.format("Sell All (%s)", formatNumber(totalVal))
	sellAllBtn.BackgroundColor3 = if #sorted > 0
		then Color3.fromRGB(214, 154, 48)
		else Color3.fromRGB(45, 54, 68)
	sellAllBtn.Active = #sorted > 0
end

local function focusNearestMarketControl(position: Vector2, previous: GuiObject)
	task.spawn(function()
		-- Net cards are rebuilt on refresh. Wait for their layout to settle.
		RunService.RenderStepped:Wait()
		if not ModalInput.Owns(marketModal) or activeMarketTab ~= "Nets" then return end
		local current = GuiService.SelectedObject
		if current and current ~= previous and current:IsDescendantOf(marketModal)
			and ModalInput.CanFocus(current) and current.Active then return end

		local nearest: GuiButton? = nil
		local distance = math.huge
		for _, item in marketModal:GetDescendants() do
			if item:IsA("GuiButton") and item.Active and ModalInput.CanFocus(item) then
				local center = item.AbsolutePosition + item.AbsoluteSize / 2
				local visible = true
				local parent = item.Parent
				while parent and parent ~= marketModal do
					if parent:IsA("ScrollingFrame") then
						local p, s = parent.AbsolutePosition, parent.AbsoluteSize
						if center.X < p.X or center.X > p.X + s.X or center.Y < p.Y or center.Y > p.Y + s.Y then
							visible = false
							break
						end
					end
					parent = parent.Parent
				end
				local d = (center - position).Magnitude
				if visible and d < distance then nearest, distance = item, d end
			end
		end
		local fallback = marketModal:FindFirstChild("CloseMarketButton")
		if nearest then
			GuiService.SelectedObject = nearest
		elseif fallback and fallback:IsA("GuiButton") and ModalInput.CanFocus(fallback) then
			GuiService.SelectedObject = fallback
		end
	end)
end

local function refreshNetsTab()
	local state = EconomyStateStore.GetState()
	local selected = GuiService.SelectedObject
	local becomingEquipped = selected ~= nil and selected:IsA("GuiButton")
		and selected:IsDescendantOf(netsListFrame) and selected.Parent ~= nil
		and selected.Parent.Name == "NetCard_" .. state.equippedNetId
	local previousPosition = if becomingEquipped and selected
		then selected.AbsolutePosition + selected.AbsoluteSize / 2 else nil
	clearChildrenOfClass(netsListFrame, "Frame")
	local equippedSpec = NetConfig.Get(state.equippedNetId)
	local equippedUpgrades = state.netUpgrades[state.equippedNetId]
	local equippedCap = if equippedSpec then equippedSpec.Capacity
		+ (if equippedSpec.IsSpecial and equippedSpec.SpecialPerk == "Magnet" then 2 else 0)
		+ UpgradesConfig.GetNetSizeBonus(if equippedUpgrades then equippedUpgrades.Size or 0 else 0) else 0
	local equippedReach = if equippedSpec then equippedSpec.Reach
		+ UpgradesConfig.GetNetReachBonus(if equippedUpgrades then equippedUpgrades.Reach or 0 else 0) else 0
	local equippedLuck = if equippedSpec then equippedSpec.Luck
		+ UpgradesConfig.GetNetLuckBonus(if equippedUpgrades then equippedUpgrades.Luck or 0 else 0) else 0

	local orderedNetIds: { string } = {}
	if marketShopZoneId then
		for _, netId in ipairs(NetConfig.Order) do
			local spec = NetConfig.Get(netId)
			if spec and IslandShopConfig.IsZoneAvailable(marketShopZoneId, spec.ShopZoneId) then
				table.insert(orderedNetIds, netId)
			end
		end
		for _, netId in ipairs(NetConfig.Order) do
			local spec = NetConfig.Get(netId)
			if not spec or not IslandShopConfig.IsZoneAvailable(marketShopZoneId, spec.ShopZoneId) then
				table.insert(orderedNetIds, netId)
			end
		end
	else
		for _, netId in ipairs(NetConfig.Order) do
			table.insert(orderedNetIds, netId)
		end
	end

	for i, netId in ipairs(orderedNetIds) do
		local netSpec = NetConfig.Get(netId)
		if netSpec then
			local isOwned = state.ownedNets[netId] == true
			local isEquipped = state.equippedNetId == netId
			local canAfford = state.coins >= netSpec.Price
			local isSoldHere = (not marketRemoteQuickSwitch)
				and marketShopZoneId ~= nil
				and IslandShopConfig.IsZoneAvailable(marketShopZoneId, netSpec.ShopZoneId)

			local card = Instance.new("Frame")
			card.Name = "NetCard_" .. netId
			card.LayoutOrder = i
			card.Size = UDim2.new(1, -4, 0, 104)
			card.BackgroundColor3 = if isSoldHere and not isOwned
				then Color3.fromRGB(28, 38, 52)
				else Color3.fromRGB(24, 32, 44)
			card.BackgroundTransparency = 0.1
			card.Parent = netsListFrame
			createCorner(card, UDim.new(0, 12))
			createPillStroke(
				card,
				if isEquipped
					then Color3.fromRGB(95, 225, 165)
					elseif isSoldHere and not isOwned then Color3.fromRGB(235, 185, 90)
					else Color3.fromRGB(120, 155, 190),
				if isEquipped then 0.3 elseif isSoldHere and not isOwned then 0.45 else 0.78
			)

			Art.Draw(card, "Net", UDim2.new(0, 4, 0.5, -25), Vector2.new(54, 50), netId, netSpec.Color)

			local nameLbl = Instance.new("TextLabel")
			nameLbl.Position = UDim2.fromOffset(62, 8)
			nameLbl.Size = UDim2.new(1, -206, 0, 24)
			nameLbl.BackgroundTransparency = 1
			nameLbl.Font = Enum.Font.Garamond
			nameLbl.TextSize = 19
			nameLbl.TextXAlignment = Enum.TextXAlignment.Left
			nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
			nameLbl.TextColor3 = Color3.fromRGB(240, 245, 255)
			local capLabel = netSpec.RarityCap
			if netSpec.IsSpecial then
				local _, bestCapLabel = NetConfig.GetHighestMainNetRank(state.ownedNets)
				capLabel = string.format("Special (%s)", bestCapLabel)
			end
			nameLbl.Text = if isSoldHere and not isOwned
				then string.format("%s  •  %s  •  Sold Here", netSpec.DisplayName, capLabel)
				else string.format("%s  •  %s", netSpec.DisplayName, capLabel)
			nameLbl.Parent = card

			local netMap = state.netUpgrades[netId]
			local sizeLv = if isOwned and netMap then (netMap.Size or 0) else 0
			local reachLv = if isOwned and netMap then (netMap.Reach or 0) else 0
			local luckLv = if isOwned and netMap then (netMap.Luck or 0) else 0
			local magnetBonus = if netSpec.IsSpecial and netSpec.SpecialPerk == "Magnet" then 2 else 0
			local effCap = netSpec.Capacity + magnetBonus + UpgradesConfig.GetNetSizeBonus(sizeLv)
			local effReach = netSpec.Reach + UpgradesConfig.GetNetReachBonus(reachLv)
			local effLuck = netSpec.Luck + UpgradesConfig.GetNetLuckBonus(luckLv)

			local statsLbl = Instance.new("TextLabel")
			statsLbl.Position = UDim2.fromOffset(62, 34)
			statsLbl.Size = UDim2.new(1, -206, 0, 18)
			statsLbl.BackgroundTransparency = 1
			statsLbl.Font = Enum.Font.GothamMedium
			statsLbl.TextSize = 12
			statsLbl.TextXAlignment = Enum.TextXAlignment.Left
			statsLbl.TextColor3 = Color3.fromRGB(178, 198, 222)
			statsLbl.Text = string.format("Cap %d  •  Reach %d  •  Luck %.2fx", effCap, effReach, effLuck)
			statsLbl.Parent = card

			local descLbl = Instance.new("TextLabel")
			descLbl.Position = UDim2.fromOffset(62, 54)
			descLbl.Size = UDim2.new(1, -206, 0, 22)
			descLbl.BackgroundTransparency = 1
			descLbl.Font = Enum.Font.Gotham
			descLbl.TextSize = 12
			descLbl.TextXAlignment = Enum.TextXAlignment.Left
			descLbl.TextColor3 = Color3.fromRGB(142, 158, 178)
			descLbl.Text = netSpec.Description
			descLbl.TextTruncate = Enum.TextTruncate.AtEnd
			descLbl.Parent = card
			if not isEquipped and equippedSpec then
				local comparison = Instance.new("TextLabel")
				comparison.BackgroundTransparency = 1
				comparison.Position = UDim2.fromOffset(62, 78)
				comparison.Size = UDim2.new(1, -206, 0, 18)
				comparison.Font = Enum.Font.GothamMedium
				comparison.TextSize = 11
				comparison.TextColor3 = if effCap < equippedCap or effReach < equippedReach or effLuck < equippedLuck
					then NauticalUi.Colors.Coral else NauticalUi.Colors.Sea
				comparison.TextXAlignment = Enum.TextXAlignment.Left
				comparison.TextTruncate = Enum.TextTruncate.AtEnd
				comparison.Text = string.format("vs equipped: %+d cap · %+d reach · %+.2fx luck", effCap - equippedCap, effReach - equippedReach, effLuck - equippedLuck)
				comparison.Parent = card
			end

			local actionBtn = Instance.new("TextButton")
			actionBtn.AnchorPoint = Vector2.new(1, 0.5)
			actionBtn.Position = UDim2.new(1, -12, 0.5, 0)
			actionBtn.Size = UDim2.fromOffset(124, 44)
			actionBtn.Font = Enum.Font.GothamBold
			actionBtn.TextSize = 12
			actionBtn.TextColor3 = Color3.new(1, 1, 1)
			actionBtn.Selectable = true
			actionBtn.Parent = card
			createCorner(actionBtn, UDim.new(0, 10))

			if isEquipped then
				actionBtn.Text = "Equipped"
				actionBtn.BackgroundColor3 = Color3.fromRGB(36, 134, 92)
				actionBtn.AutoButtonColor = false
				actionBtn.Active = false
				actionBtn.Selectable = false
			elseif isOwned then
				actionBtn.Text = "Equip"
				actionBtn.BackgroundColor3 = Color3.fromRGB(48, 114, 172)
				actionBtn.MouseButton1Click:Connect(function()
					remotes.EquipNet:FireServer({ netId = netId })
				end)
			elseif isSoldHere then
				actionBtn.Text = string.format("Buy • %s C", formatNumber(netSpec.Price))
				actionBtn.BackgroundColor3 = if canAfford
					then Color3.fromRGB(214, 154, 48)
					else Color3.fromRGB(52, 60, 74)
				actionBtn.TextColor3 = if canAfford
					then Color3.new(1, 1, 1)
					else Color3.fromRGB(165, 175, 190)
				actionBtn.MouseButton1Click:Connect(function()
					remotes.BuyNet:FireServer({ netId = netId })
				end)
			else
				actionBtn.Text = string.format("Sold at %s", netSpec.ShopZoneLabel)
				actionBtn.TextSize = 10
				actionBtn.TextWrapped = true
				actionBtn.BackgroundColor3 = Color3.fromRGB(42, 50, 62)
				actionBtn.TextColor3 = Color3.fromRGB(150, 162, 180)
				actionBtn.AutoButtonColor = false
				actionBtn.Active = false
			end
		end
	end
	if previousPosition and selected then
		focusNearestMarketControl(previousPosition, selected)
	end
end

local function refreshUpgradesTab()
	for _, child in ipairs(upgradesListFrame:GetChildren()) do
		if child:IsA("Frame") or child:IsA("TextLabel") then
			child:Destroy()
		end
	end

	local state = EconomyStateStore.GetState()
	local equippedNet = NetConfig.Get(state.equippedNetId) or NetConfig.Get(NetConfig.DefaultNetId)
	local equippedNetId = if equippedNet then equippedNet.Id else NetConfig.DefaultNetId
	local equippedNetName = if equippedNet then equippedNet.DisplayName else equippedNetId
	local extraLevels = EconomyConstants.ComputeRebirthExtraUpgradeLevels(state.rebirths)
	local tierCap = UpgradesConfig.GetNetTierCap(equippedNetId, extraLevels)
	local nextNetId = UpgradesConfig.GetNextNetId(equippedNetId)
	local nextNetSpec = if nextNetId then NetConfig.Get(nextNetId) else nil
	local netMap = state.netUpgrades[equippedNetId]

	-- Header banner showing equipped net & tier cap
	local headerBanner = Instance.new("Frame")
	headerBanner.Name = "EquippedNetBanner"
	headerBanner.LayoutOrder = 0
	headerBanner.Size = UDim2.new(1, -4, 0, 40)
	headerBanner.BackgroundColor3 = Color3.fromRGB(22, 34, 48)
	headerBanner.BackgroundTransparency = 0.08
	headerBanner.Parent = upgradesListFrame
	createCorner(headerBanner, UDim.new(0, 10))
	createPillStroke(headerBanner, Color3.fromRGB(95, 175, 225), 0.55)

	local bannerTitle = Instance.new("TextLabel")
	bannerTitle.Position = UDim2.fromOffset(12, 4)
	bannerTitle.Size = UDim2.new(1, -24, 0, 16)
	bannerTitle.BackgroundTransparency = 1
	bannerTitle.Font = Enum.Font.GothamBold
	bannerTitle.TextSize = 12
	bannerTitle.TextXAlignment = Enum.TextXAlignment.Left
	bannerTitle.TextColor3 = Color3.fromRGB(238, 246, 255)
	bannerTitle.Text = string.format("%s  •  Cap Lv. %d", equippedNetName, tierCap)
	bannerTitle.Parent = headerBanner

	local bannerSub = Instance.new("TextLabel")
	bannerSub.Position = UDim2.fromOffset(12, 21)
	bannerSub.Size = UDim2.new(1, -24, 0, 14)
	bannerSub.BackgroundTransparency = 1
	bannerSub.Font = Enum.Font.Gotham
	bannerSub.TextSize = 10
	bannerSub.TextXAlignment = Enum.TextXAlignment.Left
	bannerSub.TextColor3 = Color3.fromRGB(165, 204, 232)
	if equippedNet and equippedNet.IsSpecial then
		bannerSub.Text = "Side Net • Matches best main net cap • Up to Lv. " .. tostring(tierCap)
	elseif nextNetSpec then
		bannerSub.Text = string.format(
			"Next tier: %s (Cap Lv. %d) in Nets tab",
			nextNetSpec.DisplayName,
			UpgradesConfig.GetNetTierCap(nextNetSpec.Id, extraLevels)
		)
	else
		bannerSub.Text = "Top starter net tier unlocked • Up to Lv. " .. tostring(tierCap)
	end
	bannerSub.Parent = headerBanner

	for i, spec in ipairs(UpgradesConfig.GetOrderedNetStats()) do
		local lv = UpgradesConfig.ClampNetStatLevel(
			equippedNetId,
			if netMap then netMap[spec.Id] else 0,
			extraLevels
		)
		local nextPrice = UpgradesConfig.GetNextNetStatPrice(equippedNetId, spec.Id, lv, extraLevels)
		local isCapped = nextPrice == nil or lv >= tierCap
		local canAfford = not isCapped and nextPrice ~= nil and state.coins >= nextPrice

		local card = Instance.new("Frame")
		card.Name = "NetUpgradeCard_" .. spec.Id
		card.LayoutOrder = i
		card.Size = UDim2.new(1, -4, 0, 82)
		card.BackgroundColor3 = Color3.fromRGB(24, 32, 44)
		card.BackgroundTransparency = 0.1
		card.Parent = upgradesListFrame
		createCorner(card, UDim.new(0, 12))
		createPillStroke(
			card,
			if isCapped then Color3.fromRGB(95, 225, 165) else Color3.fromRGB(120, 155, 190),
			if isCapped then 0.35 else 0.78
		)

		local titleLbl = Instance.new("TextLabel")
		titleLbl.Position = UDim2.fromOffset(14, 8)
		titleLbl.Size = UDim2.fromOffset(230, 18)
		titleLbl.BackgroundTransparency = 1
		titleLbl.Font = Enum.Font.GothamBold
		titleLbl.TextSize = 13
		titleLbl.TextXAlignment = Enum.TextXAlignment.Left
		titleLbl.TextColor3 = Color3.fromRGB(240, 245, 255)
		titleLbl.Text = string.format("%s  •  Lv. %d/%d", spec.DisplayName, lv, tierCap)
		titleLbl.Parent = card

		local bonusText = UpgradesConfig.FormatNetStatBonus(spec.Id, lv)
		if not isCapped then
			bonusText = string.format("%s  →  %s", bonusText, UpgradesConfig.FormatNetStatBonus(spec.Id, lv + 1))
		elseif nextNetSpec then
			bonusText = string.format("%s (Tier Cap • Unlock %s)", bonusText, nextNetSpec.DisplayName)
		else
			bonusText = bonusText .. " (Maxed)"
		end

		local statsLbl = Instance.new("TextLabel")
		statsLbl.Position = UDim2.fromOffset(14, 29)
		statsLbl.Size = UDim2.new(1, -150, 0, 15)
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
		descLbl.Size = UDim2.new(1, -150, 0, 15)
		descLbl.BackgroundTransparency = 1
		descLbl.Font = Enum.Font.Gotham
		descLbl.TextSize = 11
		descLbl.TextXAlignment = Enum.TextXAlignment.Left
		descLbl.TextColor3 = Color3.fromRGB(142, 158, 178)
		descLbl.Text = spec.Description
		descLbl.TextTruncate = Enum.TextTruncate.AtEnd
		descLbl.Parent = card

		local actionBtn = Instance.new("TextButton")
		actionBtn.Name = "BuyNetUpgrade_" .. spec.Id
		actionBtn.AnchorPoint = Vector2.new(1, 0.5)
		actionBtn.Position = UDim2.new(1, -12, 0.5, 0)
		actionBtn.Size = UDim2.fromOffset(124, 34)
		actionBtn.Font = Enum.Font.GothamBold
		actionBtn.TextSize = 11
		actionBtn.TextColor3 = Color3.new(1, 1, 1)
		actionBtn.Parent = card
		createCorner(actionBtn, UDim.new(0, 10))

		if isCapped then
			actionBtn.Text = if nextNetSpec then string.format("Cap Lv. %d", tierCap) else "MAX"
			actionBtn.BackgroundColor3 = Color3.fromRGB(36, 98, 72)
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
			actionBtn.MouseButton1Click:Connect(function()
				remotes.BuyNetUpgrade:FireServer({ netId = equippedNetId, statId = spec.Id })
			end)
		end
	end

	-- Per-Net Enchant Slots (1–3) section
	local maxEnchantSlots = EnchantsConfig.GetMaxSlotsForNet(equippedNetId)
	if maxEnchantSlots > 0 then
		local enchantRec = state.netEnchants[equippedNetId]
		local unlockedSlots = if enchantRec then math.clamp(enchantRec.unlockedSlots, 0, maxEnchantSlots) else 0
		local rollCost = EnchantsConfig.GetRollCost(equippedNetId)

		local enchHeader = Instance.new("TextLabel")
		enchHeader.Name = "NetEnchantsSectionHeader"
		enchHeader.LayoutOrder = 6
		enchHeader.Size = UDim2.new(1, -4, 0, 20)
		enchHeader.BackgroundTransparency = 1
		enchHeader.Font = Enum.Font.GothamBold
		enchHeader.TextSize = 12
		enchHeader.TextXAlignment = Enum.TextXAlignment.Left
		enchHeader.TextColor3 = Color3.fromRGB(168, 210, 255)
		enchHeader.Text = string.format("%s Enchants  •  %d/%d Slots", equippedNetName, unlockedSlots, maxEnchantSlots)
		enchHeader.Parent = upgradesListFrame

		for slotIdx = 1, maxEnchantSlots do
			local isUnlocked = slotIdx <= unlockedSlots
			local isNextToUnlock = slotIdx == unlockedSlots + 1
			local enchantId = if isUnlocked and enchantRec then enchantRec.slots[slotIdx] else nil
			local enchantSpec = if enchantId then EnchantsConfig.Get(enchantId) else nil

			local card = Instance.new("Frame")
			card.Name = "NetEnchantSlotCard_" .. tostring(slotIdx)
			card.LayoutOrder = 6 + slotIdx
			card.Size = UDim2.new(1, -4, 0, 68)
			card.BackgroundColor3 = Color3.fromRGB(24, 32, 44)
			card.BackgroundTransparency = 0.1
			card.Parent = upgradesListFrame
			createCorner(card, UDim.new(0, 12))
			createPillStroke(
				card,
				if enchantSpec
					then enchantSpec.AccentColor
					elseif isUnlocked then Color3.fromRGB(120, 168, 218)
					else Color3.fromRGB(76, 92, 114),
				if enchantSpec then 0.35 elseif isUnlocked then 0.65 else 0.82
			)

			local titleLbl = Instance.new("TextLabel")
			titleLbl.Position = UDim2.fromOffset(14, 8)
			titleLbl.Size = UDim2.new(1, -158, 0, 18)
			titleLbl.BackgroundTransparency = 1
			titleLbl.Font = Enum.Font.GothamBold
			titleLbl.TextSize = 12
			titleLbl.TextXAlignment = Enum.TextXAlignment.Left
			titleLbl.TextColor3 = if enchantSpec
				then enchantSpec.AccentColor
				elseif isUnlocked then Color3.fromRGB(224, 236, 250)
				else Color3.fromRGB(145, 160, 180)
			titleLbl.Text = if enchantSpec
				then string.format("Slot %d • %s", slotIdx, enchantSpec.DisplayName)
				elseif isUnlocked then string.format("Slot %d • Empty", slotIdx)
				else string.format("Slot %d • Locked", slotIdx)
			titleLbl.Parent = card

			local descLbl = Instance.new("TextLabel")
			descLbl.Position = UDim2.fromOffset(14, 30)
			descLbl.Size = UDim2.new(1, -158, 0, 28)
			descLbl.BackgroundTransparency = 1
			descLbl.Font = Enum.Font.Gotham
			descLbl.TextSize = 10
			descLbl.TextWrapped = true
			descLbl.TextYAlignment = Enum.TextYAlignment.Top
			descLbl.TextXAlignment = Enum.TextXAlignment.Left
			descLbl.TextColor3 = Color3.fromRGB(154, 170, 192)
			descLbl.Text = if enchantSpec
				then enchantSpec.Description
				elseif isUnlocked then "Roll a passive net perk (no duplicates on this net)"
				elseif isNextToUnlock then "Unlock slot to roll a passive net perk"
				else string.format("Unlock Slot %d first", slotIdx - 1)
			descLbl.Parent = card

			local actionBtn = Instance.new("TextButton")
			actionBtn.AnchorPoint = Vector2.new(1, 0.5)
			actionBtn.Position = UDim2.new(1, -12, 0.5, 0)
			actionBtn.Size = UDim2.fromOffset(132, 34)
			actionBtn.Font = Enum.Font.GothamBold
			actionBtn.TextSize = 11
			actionBtn.TextColor3 = Color3.new(1, 1, 1)
			actionBtn.Parent = card
			createCorner(actionBtn, UDim.new(0, 10))

			if isUnlocked then
				local canAffordRoll = state.coins >= rollCost
				actionBtn.Name = "RollNetEnchant_" .. tostring(slotIdx)
				actionBtn.Text = string.format("%s • %s C", if enchantSpec then "Reroll" else "Roll", formatNumber(rollCost))
				actionBtn.BackgroundColor3 = if canAffordRoll
					then Color3.fromRGB(48, 114, 172)
					else Color3.fromRGB(52, 60, 74)
				actionBtn.TextColor3 = if canAffordRoll
					then Color3.new(1, 1, 1)
					else Color3.fromRGB(165, 175, 190)
				actionBtn.MouseButton1Click:Connect(function()
					remotes.RollNetEnchant:FireServer({ netId = equippedNetId, slotIndex = slotIdx })
				end)
			elseif isNextToUnlock then
				local unlockCost = EnchantsConfig.GetSlotUnlockCost(slotIdx) or 2500
				local canAffordUnlock = state.coins >= unlockCost
				actionBtn.Name = "UnlockNetEnchantSlot_" .. tostring(slotIdx)
				actionBtn.Text = string.format("Unlock • %s C", formatNumber(unlockCost))
				actionBtn.BackgroundColor3 = if canAffordUnlock
					then Color3.fromRGB(214, 154, 48)
					else Color3.fromRGB(52, 60, 74)
				actionBtn.TextColor3 = if canAffordUnlock
					then Color3.new(1, 1, 1)
					else Color3.fromRGB(165, 175, 190)
				actionBtn.MouseButton1Click:Connect(function()
					remotes.UnlockNetEnchantSlot:FireServer({ netId = equippedNetId })
				end)
			else
				actionBtn.Name = "LockedNetEnchantSlot_" .. tostring(slotIdx)
				actionBtn.Text = "Locked"
				actionBtn.BackgroundColor3 = Color3.fromRGB(44, 54, 68)
				actionBtn.TextColor3 = Color3.fromRGB(148, 162, 182)
				actionBtn.AutoButtonColor = false
				actionBtn.Active = false
			end
		end
	end

	-- Home Dock section + Showcase Pools upgrade
	local dockHeader = Instance.new("TextLabel")
	dockHeader.Name = "HomeDockSectionHeader"
	dockHeader.LayoutOrder = 10
	dockHeader.Size = UDim2.new(1, -4, 0, 20)
	dockHeader.BackgroundTransparency = 1
	dockHeader.Font = Enum.Font.GothamBold
	dockHeader.TextSize = 12
	dockHeader.TextXAlignment = Enum.TextXAlignment.Left
	dockHeader.TextColor3 = Color3.fromRGB(250, 214, 128)
	dockHeader.Text = "Home Dock"
	dockHeader.Parent = upgradesListFrame

	local scSpec = UpgradesConfig.SHOWCASE_UPGRADE
	local scMaxLevel = UpgradesConfig.GetShowcaseMaxLevel(extraLevels)
	local scLv = UpgradesConfig.ClampShowcaseLevel(state.showcaseUpgradeLevel, extraLevels)
	local scPrice = UpgradesConfig.GetNextShowcasePrice(scLv, extraLevels)
	local scMaxed = scPrice == nil
	local scCanAfford = not scMaxed and scPrice ~= nil and state.coins >= scPrice

	local scCard = Instance.new("Frame")
	scCard.Name = "ShowcaseUpgradeCard_ShowcasePools"
	scCard.LayoutOrder = 11
	scCard.Size = UDim2.new(1, -4, 0, 82)
	scCard.BackgroundColor3 = Color3.fromRGB(26, 33, 46)
	scCard.BackgroundTransparency = 0.1
	scCard.Parent = upgradesListFrame
	createCorner(scCard, UDim.new(0, 12))
	createPillStroke(
		scCard,
		if scMaxed then Color3.fromRGB(95, 225, 165) else Color3.fromRGB(218, 178, 92),
		if scMaxed then 0.35 else 0.72
	)

	local scTitle = Instance.new("TextLabel")
	scTitle.Position = UDim2.fromOffset(14, 8)
	scTitle.Size = UDim2.fromOffset(230, 18)
	scTitle.BackgroundTransparency = 1
	scTitle.Font = Enum.Font.GothamBold
	scTitle.TextSize = 13
	scTitle.TextXAlignment = Enum.TextXAlignment.Left
	scTitle.TextColor3 = Color3.fromRGB(240, 245, 255)
	scTitle.Text = string.format("%s  •  Lv. %d/%d", scSpec.DisplayName, scLv, scMaxLevel)
	scTitle.Parent = scCard

	local scBonusText = UpgradesConfig.FormatShowcaseBonus(scLv, extraLevels)
	if not scMaxed then
		scBonusText = string.format("%s  →  %s", scBonusText, UpgradesConfig.FormatShowcaseBonus(scLv + 1, extraLevels))
	else
		scBonusText = scBonusText .. " (Maxed)"
	end

	local scStats = Instance.new("TextLabel")
	scStats.Position = UDim2.fromOffset(14, 29)
	scStats.Size = UDim2.new(1, -150, 0, 15)
	scStats.BackgroundTransparency = 1
	scStats.Font = Enum.Font.GothamMedium
	scStats.TextSize = 11
	scStats.TextXAlignment = Enum.TextXAlignment.Left
	scStats.TextColor3 = Color3.fromRGB(255, 224, 138)
	scStats.Text = scBonusText
	scStats.Parent = scCard

	local scDesc = Instance.new("TextLabel")
	scDesc.Position = UDim2.fromOffset(14, 48)
	scDesc.Size = UDim2.new(1, -150, 0, 15)
	scDesc.BackgroundTransparency = 1
	scDesc.Font = Enum.Font.Gotham
	scDesc.TextSize = 11
	scDesc.TextXAlignment = Enum.TextXAlignment.Left
	scDesc.TextColor3 = Color3.fromRGB(142, 158, 178)
	scDesc.Text = scSpec.Description
	scDesc.TextTruncate = Enum.TextTruncate.AtEnd
	scDesc.Parent = scCard

	local scBtn = Instance.new("TextButton")
	scBtn.Name = "BuyShowcaseUpgrade_ShowcasePools"
	scBtn.AnchorPoint = Vector2.new(1, 0.5)
	scBtn.Position = UDim2.new(1, -12, 0.5, 0)
	scBtn.Size = UDim2.fromOffset(124, 34)
	scBtn.Font = Enum.Font.GothamBold
	scBtn.TextSize = 11
	scBtn.TextColor3 = Color3.new(1, 1, 1)
	scBtn.Parent = scCard
	createCorner(scBtn, UDim.new(0, 10))

	if scMaxed then
		scBtn.Text = "MAX"
		scBtn.BackgroundColor3 = Color3.fromRGB(36, 98, 72)
		scBtn.AutoButtonColor = false
		scBtn.Active = false
	else
		scBtn.Text = string.format("Upgrade • %s C", formatNumber(scPrice :: number))
		scBtn.BackgroundColor3 = if scCanAfford
			then Color3.fromRGB(214, 154, 48)
			else Color3.fromRGB(52, 60, 74)
		scBtn.TextColor3 = if scCanAfford
			then Color3.new(1, 1, 1)
			else Color3.fromRGB(165, 175, 190)
		scBtn.MouseButton1Click:Connect(function()
			remotes.BuyShowcaseUpgrade:FireServer({})
		end)
	end

	-- Bait & Chum section (Coin-purchased consumables)
	local activeBaitSpec = if state.equippedBaitId then BaitConfig.Get(state.equippedBaitId) else nil
	local activeBaitCharges = if activeBaitSpec then (state.baitCharges[activeBaitSpec.Id] or 0) else 0
	local baitHeaderRow = Instance.new("Frame")
	baitHeaderRow.Name = "BaitSectionHeader"
	baitHeaderRow.LayoutOrder = 20
	baitHeaderRow.Size = UDim2.new(1, -4, 0, 22)
	baitHeaderRow.BackgroundTransparency = 1
	baitHeaderRow.Parent = upgradesListFrame

	local baitHeader = Instance.new("TextLabel")
	baitHeader.Position = UDim2.fromOffset(0, 2)
	baitHeader.Size = UDim2.fromOffset(140, 18)
	baitHeader.BackgroundTransparency = 1
	baitHeader.Font = Enum.Font.GothamBold
	baitHeader.TextSize = 12
	baitHeader.TextXAlignment = Enum.TextXAlignment.Left
	baitHeader.TextColor3 = Color3.fromRGB(130, 224, 198)
	baitHeader.Text = "Bait & Chum"
	baitHeader.Parent = baitHeaderRow

	local baitStatusLbl = Instance.new("TextLabel")
	baitStatusLbl.AnchorPoint = Vector2.new(1, 0)
	baitStatusLbl.Position = UDim2.new(1, 0, 0, 2)
	baitStatusLbl.Size = UDim2.fromOffset(220, 18)
	baitStatusLbl.BackgroundTransparency = 1
	baitStatusLbl.Font = Enum.Font.GothamMedium
	baitStatusLbl.TextSize = 11
	baitStatusLbl.TextXAlignment = Enum.TextXAlignment.Right
	baitStatusLbl.TextTruncate = Enum.TextTruncate.AtEnd
	baitStatusLbl.TextColor3 = if activeBaitSpec
		then Color3.fromRGB(145, 240, 188)
		else Color3.fromRGB(152, 168, 190)
	baitStatusLbl.Text = if activeBaitSpec
		then string.format("Active: %s (%d left)", activeBaitSpec.DisplayName, activeBaitCharges)
		else "Active: None"
	baitStatusLbl.Parent = baitHeaderRow

	for idx, baitId in ipairs(BaitConfig.Order) do
		local bSpec = BaitConfig.Get(baitId)
		if bSpec then
			local charges = state.baitCharges[bSpec.Id] or 0
			local isEquipped = state.equippedBaitId == bSpec.Id and charges > 0
			local isStackFull = charges >= bSpec.MaxStack
			local canAfford = state.coins >= bSpec.Price

			local card = Instance.new("Frame")
			card.Name = "BaitCard_" .. bSpec.Id
			card.LayoutOrder = 20 + idx
			card.Size = UDim2.new(1, -4, 0, 78)
			card.BackgroundColor3 = Color3.fromRGB(24, 32, 44)
			card.BackgroundTransparency = 0.1
			card.Parent = upgradesListFrame
			createCorner(card, UDim.new(0, 12))
			createPillStroke(
				card,
				if isEquipped then Color3.fromRGB(95, 225, 165) else Color3.fromRGB(120, 155, 190),
				if isEquipped then 0.3 else 0.78
			)

			local dot = Instance.new("Frame")
			dot.Position = UDim2.fromOffset(12, 13)
			dot.Size = UDim2.fromOffset(9, 9)
			dot.BackgroundColor3 = bSpec.AccentColor
			dot.BorderSizePixel = 0
			dot.Parent = card
			createCorner(dot, UDim.new(1, 0))

			local titleLbl = Instance.new("TextLabel")
			titleLbl.Position = UDim2.fromOffset(26, 8)
			titleLbl.Size = UDim2.fromOffset(165, 18)
			titleLbl.BackgroundTransparency = 1
			titleLbl.Font = Enum.Font.GothamBold
			titleLbl.TextSize = 13
			titleLbl.TextXAlignment = Enum.TextXAlignment.Left
			titleLbl.TextColor3 = Color3.fromRGB(240, 246, 255)
			titleLbl.Text = bSpec.DisplayName
			titleLbl.Parent = card

			local chargeLbl = Instance.new("TextLabel")
			chargeLbl.Position = UDim2.fromOffset(14, 29)
			chargeLbl.Size = UDim2.fromOffset(150, 14)
			chargeLbl.BackgroundTransparency = 1
			chargeLbl.Font = Enum.Font.GothamMedium
			chargeLbl.TextSize = 11
			chargeLbl.TextXAlignment = Enum.TextXAlignment.Left
			chargeLbl.TextColor3 = if charges > 0 then Color3.fromRGB(145, 224, 190) else Color3.fromRGB(152, 168, 190)
			chargeLbl.Text = string.format("Charges: %d/%d", charges, bSpec.MaxStack)
			chargeLbl.Parent = card

			local descLbl = Instance.new("TextLabel")
			descLbl.Position = UDim2.fromOffset(14, 48)
			descLbl.Size = UDim2.new(1, -182, 0, 16)
			descLbl.BackgroundTransparency = 1
			descLbl.Font = Enum.Font.Gotham
			descLbl.TextSize = 10
			descLbl.TextXAlignment = Enum.TextXAlignment.Left
			descLbl.TextColor3 = Color3.fromRGB(150, 166, 186)
			descLbl.Text = bSpec.Description
			descLbl.TextTruncate = Enum.TextTruncate.AtEnd
			descLbl.Parent = card

			local buyBtn = Instance.new("TextButton")
			buyBtn.Name = "BuyBait_" .. bSpec.Id
			buyBtn.AnchorPoint = Vector2.new(1, 0)
			buyBtn.Position = UDim2.new(1, -12, 0, 8)
			buyBtn.Size = UDim2.fromOffset(148, 28)
			buyBtn.Font = Enum.Font.GothamBold
			buyBtn.TextSize = 11
			buyBtn.TextColor3 = Color3.new(1, 1, 1)
			buyBtn.Parent = card
			createCorner(buyBtn, UDim.new(0, 8))

			if isStackFull then
				buyBtn.Text = "Stack Full (50)"
				buyBtn.BackgroundColor3 = Color3.fromRGB(36, 98, 72)
				buyBtn.AutoButtonColor = false
				buyBtn.Active = false
			else
				buyBtn.Text = string.format("Buy +%d • %s C", bSpec.ChargesPerPurchase, formatNumber(bSpec.Price))
				buyBtn.BackgroundColor3 = if canAfford
					then Color3.fromRGB(214, 154, 48)
					else Color3.fromRGB(52, 60, 74)
				buyBtn.TextColor3 = if canAfford
					then Color3.new(1, 1, 1)
					else Color3.fromRGB(165, 175, 190)
				buyBtn.MouseButton1Click:Connect(function()
					remotes.BuyBait:FireServer({ baitId = bSpec.Id })
				end)
			end

			local equipBtn = Instance.new("TextButton")
			equipBtn.Name = "EquipBait_" .. bSpec.Id
			equipBtn.AnchorPoint = Vector2.new(1, 1)
			equipBtn.Position = UDim2.new(1, -12, 1, -8)
			equipBtn.Size = UDim2.fromOffset(148, 26)
			equipBtn.Font = Enum.Font.GothamBold
			equipBtn.TextSize = 11
			equipBtn.TextColor3 = Color3.new(1, 1, 1)
			equipBtn.Parent = card
			createCorner(equipBtn, UDim.new(0, 8))

			if isEquipped then
				equipBtn.Text = "Equipped (Unequip)"
				equipBtn.BackgroundColor3 = Color3.fromRGB(36, 134, 92)
				equipBtn.MouseButton1Click:Connect(function()
					remotes.EquipBait:FireServer({ baitId = nil })
				end)
			elseif charges > 0 then
				equipBtn.Text = "Equip"
				equipBtn.BackgroundColor3 = Color3.fromRGB(48, 114, 172)
				equipBtn.MouseButton1Click:Connect(function()
					remotes.EquipBait:FireServer({ baitId = bSpec.Id })
				end)
			else
				equipBtn.Text = "Need Charges"
				equipBtn.BackgroundColor3 = Color3.fromRGB(44, 54, 68)
				equipBtn.TextColor3 = Color3.fromRGB(148, 162, 182)
				equipBtn.AutoButtonColor = false
				equipBtn.Active = false
			end
		end
	end
end

local function refreshMarketModal()
	if not marketModal or not marketModal.Visible then
		return
	end

	local showTabs = (not marketRemoteQuickSwitch) and (not marketSingleTab)
	marketTabsFrame.Visible = showTabs
	sellTabButton.Visible = showTabs and (not marketHideSellTab)
	netsTabButton.Visible = showTabs
	upgradesTabButton.Visible = showTabs and (not marketHideUpgradesTab)
	marketTitleLabel.Size = UDim2.fromOffset(380, 24)
	marketTabsFrame.AnchorPoint = Vector2.new(0, 0)
	marketTabsFrame.Position = UDim2.fromOffset(18, 42)
	local contentTop = if showTabs then 82 else 48
	sellTabContent.Position = UDim2.fromOffset(0, contentTop)
	sellTabContent.Size = UDim2.new(1, 0, 1, -contentTop)
	netsTabContent.Position = UDim2.fromOffset(16, contentTop)
	netsTabContent.Size = UDim2.new(1, -32, 1, -contentTop - 16)
	upgradesTabContent.Position = UDim2.fromOffset(16, contentTop)
	upgradesTabContent.Size = UDim2.new(1, -32, 1, -contentTop - 16)
	if marketRemoteQuickSwitch then
		marketTitleLabel.Text = "My Nets"
		local headerIcon = marketModal:FindFirstChild("NauticalIcon_Net")
		if not headerIcon then headerIcon = NauticalUi.Icon(marketModal, "Net", UDim2.fromOffset(14, 8), 34) end
		if headerIcon:IsA("GuiObject") then headerIcon.Visible = true end
		marketTitleLabel.Position = UDim2.fromOffset(56, 8)
		marketTitleLabel.Size = UDim2.fromOffset(220, 34)
		marketTitleLabel.Font = Enum.Font.Garamond
		marketTitleLabel.TextSize = 24
		local closeButton = marketModal:FindFirstChild("CloseMarketButton")
		if closeButton and closeButton:IsA("TextButton") then
			closeButton.Size = UDim2.fromOffset(44, 44)
			closeButton.Position = UDim2.new(1, -10, 0, 5)
		end
		activeMarketTab = "Nets"
		sellTabContent.Visible = false
		netsTabContent.Visible = true
		upgradesTabContent.Visible = false
		local camera = workspace.CurrentCamera
		local wide = camera ~= nil and camera.ViewportSize.X >= 1020 and camera.ViewportSize.Y >= 680
		marketModal.Size = if wide then UDim2.fromOffset(680, 460) else UDim2.fromOffset(436, 380)
		netsTabContent.Position = UDim2.fromOffset(16, 54)
		netsTabContent.Size = UDim2.new(1, -32, 1, -70)
	else
		local closeButton = marketModal:FindFirstChild("CloseMarketButton")
		if closeButton and closeButton:IsA("TextButton") then
			closeButton.Size = UDim2.fromOffset(28, 28)
			closeButton.Position = UDim2.new(1, -14, 0, 12)
		end
		local headerIcon = marketModal:FindFirstChild("NauticalIcon_Net")
		if headerIcon and headerIcon:IsA("GuiObject") then headerIcon.Visible = false end
		marketTitleLabel.Position = UDim2.fromOffset(18, 14)
		marketTitleLabel.Font = Enum.Font.GothamBold
		marketTitleLabel.TextSize = 15
		netsTabContent.Position = UDim2.fromOffset(16, contentTop)
		netsTabContent.Size = UDim2.new(1, -32, 1, -contentTop - 16)
		if marketHideSellTab and activeMarketTab == "Sell" then
			activeMarketTab = "Nets"
		end
		if marketHideUpgradesTab and activeMarketTab == "Upgrades" then
			activeMarketTab = if marketHideSellTab then "Nets" else "Sell"
		end
		marketTitleLabel.Text = marketTitleText
		sellTabContent.Visible = activeMarketTab == "Sell"
		netsTabContent.Visible = activeMarketTab == "Nets"
		upgradesTabContent.Visible = activeMarketTab == "Upgrades"
		marketModal.Size = UDim2.fromOffset(436, (if activeMarketTab == "Sell" then 396 else 348) + (if showTabs then 34 else 0))

		sellTabButton.BackgroundColor3 = if activeMarketTab == "Sell"
			then Color3.fromRGB(46, 114, 168)
			else Color3.fromRGB(32, 42, 56)
		netsTabButton.BackgroundColor3 = if activeMarketTab == "Nets"
			then Color3.fromRGB(46, 114, 168)
			else Color3.fromRGB(32, 42, 56)
		upgradesTabButton.BackgroundColor3 = if activeMarketTab == "Upgrades"
			then Color3.fromRGB(46, 114, 168)
			else Color3.fromRGB(32, 42, 56)
	end

	if activeMarketTab == "Sell" then
		refreshSellTab()
	elseif activeMarketTab == "Upgrades" then
		refreshUpgradesTab()
	else
		refreshNetsTab()
	end
end

local function refreshShowcaseModal()
	if not showcaseModal or not showcaseModal.Visible or not activeShowcaseSlot then
		return
	end

	local theme = NauticalUi.Colors
	showcaseModal.BackgroundColor3 = if aquariumMode then theme.Panel else Color3.fromRGB(16, 22, 32)
	showcaseTitleLabel.TextColor3 = if aquariumMode then theme.Cream else Color3.fromRGB(242, 247, 255)
	local slotIdx = activeShowcaseSlot
	local state = EconomyStateStore.GetState()
	local slot = state.showcase[slotIdx]
	if not slot then
		return
	end

	clearChildrenOfClass(showcaseBody, "GuiObject")
	local tabs = aquariumTabs
	if tabs then
		tabs.Visible = aquariumMode
		showcaseBody.Position = UDim2.fromOffset(16, if aquariumMode then 98 else 48)
		showcaseBody.Size = UDim2.new(1, -32, 1, if aquariumMode then -114 else -64)
		if aquariumMode then
			for index = 1, EconomyConstants.SHOWCASE_SLOT_COUNT do
				local tab = tabs:FindFirstChild("FishSlot"..index)
				if tab and tab:IsA("TextButton") then
					local item = state.showcase[index]
					tab.Text = ("Slot %d • %s"):format(index, if item and item.fish then "Equipped" else "Empty")
					tab.BackgroundColor3 = if index == slotIdx then theme.Sea else theme.Deep
					tab.TextColor3 = if index == slotIdx then theme.Deep else theme.Cream
				end
			end
		end
	end

	local showPicker = showcasePickerMode or (slot.fish == nil)

	if not showPicker and slot.fish then
		local fish = slot.fish
		showcaseTitleLabel.Text = string.format("Showcase Slot %d", slotIdx)

		local infoCard = Instance.new("Frame")
		infoCard.Size = UDim2.new(1, 0, 0, 102)
		infoCard.BackgroundColor3 = if aquariumMode then theme.Deep else Color3.fromRGB(26, 34, 46)
		infoCard.BackgroundTransparency = 0.1
		infoCard.Parent = showcaseBody
		createCorner(infoCard, UDim.new(0, 12))
		createPillStroke(infoCard)

		local fishTitle = Instance.new("TextLabel")
		fishTitle.Position = UDim2.fromOffset(14, 10)
		fishTitle.Size = UDim2.new(1, -28, 0, 22)
		fishTitle.BackgroundTransparency = 1
		fishTitle.Font = Enum.Font.GothamBold
		fishTitle.TextSize = 15
		fishTitle.TextTruncate = Enum.TextTruncate.AtEnd
		fishTitle.TextXAlignment = Enum.TextXAlignment.Left
		fishTitle.TextColor3 = if fish.rarity == "Uncommon"
			then Color3.fromRGB(130, 224, 255)
			else Color3.fromRGB(240, 245, 255)
		local sizeSpec = FishConfig.ResolveSizeTier(fish.sizeTier)
		local displayFishName = getFishDisplayName(fish.fishId)
		fishTitle.Text = if sizeSpec.Id ~= "Normal"
			then string.format("%s %s", sizeSpec.DisplayName, displayFishName)
			else displayFishName
		fishTitle.Parent = infoCard

		local oddsDenom, fallbackRate = computeShowcaseFishOddsAndRate(fish, state.showcaseUpgradeLevel)
		local effectiveRate = if typeof(slot.coinsPerSecond) == "number"
				and slot.coinsPerSecond == slot.coinsPerSecond
				and math.abs(slot.coinsPerSecond) < math.huge
				and slot.coinsPerSecond > 0
			then slot.coinsPerSecond
			else fallbackRate
		local effectiveMaxCap = if typeof(slot.maxStoredCoins) == "number"
				and slot.maxStoredCoins == slot.maxStoredCoins
				and math.abs(slot.maxStoredCoins) < math.huge
				and slot.maxStoredCoins >= 500
			then slot.maxStoredCoins
			else EconomyConstants.ComputeMaxStoredCoinsFromRate(effectiveRate)
		local effectiveStored = if typeof(slot.storedCoins) == "number"
				and slot.storedCoins == slot.storedCoins
				and math.abs(slot.storedCoins) < math.huge
				and slot.storedCoins > 0
			then math.floor(slot.storedCoins)
			else 0

		local fishMeta = Instance.new("TextLabel")
		fishMeta.Position = UDim2.fromOffset(14, 34)
		fishMeta.Size = UDim2.new(1, -28, 0, 18)
		fishMeta.BackgroundTransparency = 1
		fishMeta.Font = Enum.Font.GothamMedium
		fishMeta.TextSize = 12
		fishMeta.TextTruncate = Enum.TextTruncate.AtEnd
		fishMeta.TextXAlignment = Enum.TextXAlignment.Left
		fishMeta.TextColor3 = if aquariumMode then theme.Muted else Color3.fromRGB(180, 196, 218)
		fishMeta.Text = string.format(
			"%.2f kg • +%s Coins/sec • %s",
			fish.weight,
			formatNumber(effectiveRate),
			FishConfig.FormatOdds(oddsDenom)
		)
		fishMeta.Parent = infoCard

		local fishTraits = Instance.new("TextLabel")
		fishTraits.Position = UDim2.fromOffset(14, 54)
		fishTraits.Size = UDim2.new(1, -28, 0, 18)
		fishTraits.BackgroundTransparency = 1
		fishTraits.Font = Enum.Font.GothamMedium
		fishTraits.TextSize = 11
		fishTraits.TextTruncate = Enum.TextTruncate.AtEnd
		fishTraits.TextXAlignment = Enum.TextXAlignment.Left
		fishTraits.TextColor3 = if #fish.mutations > 0
			then Color3.fromRGB(255, 214, 128)
			else Color3.fromRGB(160, 182, 208)
		fishTraits.Text = if #fish.mutations > 0
			then string.format("%s • %s", fish.rarity, table.concat(fish.mutations, " + "))
			else string.format("%s • Unmutated", fish.rarity)
		fishTraits.Parent = infoCard

		local storedLbl = Instance.new("TextLabel")
		storedLbl.Position = UDim2.fromOffset(14, 76)
		storedLbl.Size = UDim2.new(1, -28, 0, 18)
		storedLbl.BackgroundTransparency = 1
		storedLbl.Font = Enum.Font.GothamBold
		storedLbl.TextSize = 12
		storedLbl.TextTruncate = Enum.TextTruncate.AtEnd
		storedLbl.TextXAlignment = Enum.TextXAlignment.Left
		storedLbl.TextColor3 = if aquariumMode then theme.LightBrass else Color3.fromRGB(115, 240, 175)
		storedLbl.Text = string.format("Stored: %s / %s Coins", formatNumber(effectiveStored), formatNumber(effectiveMaxCap))
		storedLbl.Parent = infoCard

		local btnRow = Instance.new("Frame")
		btnRow.Position = UDim2.fromOffset(0, 114)
		btnRow.Size = UDim2.new(1, 0, 0, 38)
		btnRow.BackgroundTransparency = 1
		btnRow.Parent = showcaseBody

		local rowLayout = Instance.new("UIListLayout")
		rowLayout.FillDirection = Enum.FillDirection.Horizontal
		rowLayout.Padding = UDim.new(0, 8)
		rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		rowLayout.Parent = btnRow

		local claimBtn = Instance.new("TextButton")
		claimBtn.Size = UDim2.fromOffset(144, 38)
		claimBtn.BackgroundColor3 = if effectiveStored > 0
			then Color3.fromRGB(38, 168, 114)
			else Color3.fromRGB(45, 54, 68)
		claimBtn.Font = Enum.Font.GothamBold
		claimBtn.TextSize = 13
		claimBtn.TextColor3 = Color3.new(1, 1, 1)
		claimBtn.Text = string.format("Claim +%s", formatNumber(effectiveStored))
		claimBtn.Active = effectiveStored > 0
		claimBtn.Selectable = effectiveStored > 0
		claimBtn.Parent = btnRow
		createCorner(claimBtn, UDim.new(0, 10))

		claimBtn.Activated:Connect(function()
			if effectiveStored > 0 then
				remotes.ClaimShowcaseCoins:FireServer({ slotIndex = slotIdx })
				showToast(string.format("+%s Coins claimed", formatNumber(effectiveStored)), Color3.fromRGB(32, 92, 68))
			end
		end)

		local swapBtn = Instance.new("TextButton")
		swapBtn.Size = UDim2.fromOffset(104, 38)
		swapBtn.BackgroundColor3 = if aquariumMode then theme.Sea else Color3.fromRGB(54, 98, 152)
		swapBtn.Font = Enum.Font.GothamBold
		swapBtn.TextSize = 13
		swapBtn.TextColor3 = if aquariumMode then theme.Deep else Color3.new(1, 1, 1)
		swapBtn.Text = "Swap Fish"
		swapBtn.Parent = btnRow
		createCorner(swapBtn, UDim.new(0, 10))

		swapBtn.Activated:Connect(function()
			showcasePickerMode = true
			refreshShowcaseModal()
		end)

		local removeBtn = Instance.new("TextButton")
		removeBtn.Size = UDim2.fromOffset(96, 38)
		removeBtn.BackgroundColor3 = Color3.fromRGB(156, 62, 66)
		removeBtn.Font = Enum.Font.GothamBold
		removeBtn.TextSize = 13
		removeBtn.TextColor3 = Color3.new(1, 1, 1)
		removeBtn.Text = "Remove"
		removeBtn.Parent = btnRow
		createCorner(removeBtn, UDim.new(0, 10))

		removeBtn.Activated:Connect(function()
			remotes.SetShowcaseSlot:FireServer({ slotIndex = slotIdx, fishUid = nil })
			closeShowcaseModal()
		end)

		showcaseModal.Size = UDim2.fromOffset(420, if aquariumMode then 286 else 220)
		if aquariumMode then showcaseTitleLabel.Text = ("Aquarium  /  Fish %d"):format(slotIdx) end
	else
		showcaseTitleLabel.Text = string.format("Slot %d • Pick a Fish", slotIdx)
		showcaseModal.Size = UDim2.fromOffset(420, if aquariumMode then 386 else 340)
		if aquariumMode then showcaseTitleLabel.Text = if slot.fish then "Aquarium  /  Swap Fish" else "Aquarium  /  Equip Fish" end

		local list = Instance.new("ScrollingFrame")
		list.Size = UDim2.new(1, 0, 1, 0)
		list.BackgroundTransparency = 1
		list.BorderSizePixel = 0
		list.ScrollBarThickness = 4
		list.AutomaticCanvasSize = Enum.AutomaticSize.Y
		list.CanvasSize = UDim2.fromOffset(0, 0)
		list.Parent = showcaseBody

		local listLayout = Instance.new("UIListLayout")
		listLayout.Padding = UDim.new(0, 6)
		listLayout.SortOrder = Enum.SortOrder.LayoutOrder
		listLayout.Parent = list

		local sorted = table.clone(state.fish)
		table.sort(sorted, function(a, b)
			local aOdds, aRate = computeShowcaseFishOddsAndRate(a, state.showcaseUpgradeLevel)
			local bOdds, bRate = computeShowcaseFishOddsAndRate(b, state.showcaseUpgradeLevel)
			if aRate ~= bRate then
				return aRate > bRate
			end
			if aOdds ~= bOdds then
				return aOdds > bOdds
			end
			if a.value ~= b.value then
				return a.value > b.value
			end
			return a.weight > b.weight
		end)

		if #sorted == 0 then
			local empty = Instance.new("TextLabel")
			empty.Size = UDim2.new(1, 0, 0, 60)
			empty.BackgroundTransparency = 1
			empty.Font = Enum.Font.GothamMedium
			empty.TextSize = 13
			empty.TextColor3 = Color3.fromRGB(165, 180, 200)
			empty.Text = if aquariumMode then "No fish in your bag to equip." else "Catch some fish first to place here!"
			empty.Parent = list
		else
			for i, fish in ipairs(sorted) do
				local _, rate = computeShowcaseFishOddsAndRate(fish, state.showcaseUpgradeLevel)
				local row = Instance.new("TextButton")
				local hasMutation = #fish.mutations > 0
				local leftInset = if hasMutation then 58 else 12
				row.LayoutOrder = i
				row.Size = UDim2.new(1, -6, 0, if aquariumMode or hasMutation then 50 else 42)
				row.BackgroundColor3 = if aquariumMode then theme.Deep else Color3.fromRGB(26, 34, 46)
				row.BackgroundTransparency = 0.12
				row.Text = ""
				row.AutoButtonColor = true
				row.Parent = list
				createCorner(row, UDim.new(0, 10))
				if hasMutation then
					FishInventoryPreview.Mount(row, fish.fishId, fish.mutations, UDim2.fromOffset(8, 5), UDim2.fromOffset(42, 40))
				end
				createPillStroke(row)

				local nameLbl = Instance.new("TextLabel")
				nameLbl.Position = UDim2.fromOffset(leftInset, 4)
				nameLbl.Size = UDim2.new(1, -114 - (leftInset - 12), 0, 18)
				nameLbl.BackgroundTransparency = 1
				nameLbl.Font = Enum.Font.GothamBold
				nameLbl.TextSize = 13
				nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
				nameLbl.TextXAlignment = Enum.TextXAlignment.Left
				nameLbl.TextColor3 = if fish.rarity == "Uncommon"
					then Color3.fromRGB(130, 224, 255)
					else Color3.fromRGB(238, 244, 252)
				nameLbl.Text = getFishDisplayName(fish.fishId)
				nameLbl.Parent = row

				buildFishMetaRow(row, fish, 114, leftInset)

				local rateLbl = Instance.new("TextLabel")
				rateLbl.AnchorPoint = Vector2.new(1, 0.5)
				rateLbl.Position = if aquariumMode then UDim2.new(1, -12, 0, 24) else UDim2.new(1, -12, 0.5, 0)
				rateLbl.Size = UDim2.fromOffset(94, 22)
				rateLbl.BackgroundTransparency = 1
				rateLbl.Font = Enum.Font.GothamBold
				rateLbl.TextSize = 12
				rateLbl.TextXAlignment = Enum.TextXAlignment.Right
				rateLbl.TextColor3 = if aquariumMode then theme.LightBrass else Color3.fromRGB(115, 240, 175)
				rateLbl.Text = string.format("+%s/sec", formatNumber(rate))
				rateLbl.Parent = row

				if aquariumMode then
					local action = Instance.new("TextLabel")
					action.AnchorPoint = Vector2.new(1, 0)
					action.Position = UDim2.new(1, -10, 0, 5)
					action.Size = UDim2.fromOffset(72, 22)
					action.BackgroundColor3 = theme.Sea
					action.TextColor3 = theme.Deep
					action.FontFace = NauticalUi.Fonts.Strong
					action.TextSize = 13
					action.Text = if slot.fish then "Swap" else "Equip"
					action.Parent = row
					createCorner(action, UDim.new(0, 6))
				end

				row.Activated:Connect(function()
					remotes.SetShowcaseSlot:FireServer({ slotIndex = slotIdx, fishUid = fish.uid })
					if aquariumMode then showcasePickerMode = false else closeShowcaseModal() end
				end)
			end
		end
	end
end

local function buildGui()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("EconomyHUD")
	if existing then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "EconomyHUD"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 15
	screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	-- Top-Right Coin & Bag Pill
	local coinPill = Instance.new("Frame")
	coinPill.Name = "CoinPill"
	coinPill.AnchorPoint = Vector2.new(1, 0)
	coinPill.Position = UDim2.new(1, -18, 0, 16)
	coinPill.Size = UDim2.fromOffset(172, 36)
	coinPill.BackgroundColor3 = Color3.fromRGB(18, 24, 34)
	coinPill.BackgroundTransparency = 0.18
	coinPill.Parent = screenGui
	createCorner(coinPill, UDim.new(1, 0))
	createPillStroke(coinPill)

	local goldDot = Instance.new("Frame")
	goldDot.AnchorPoint = Vector2.new(0, 0.5)
	goldDot.Position = UDim2.new(0, 12, 0.5, 0)
	goldDot.Size = UDim2.fromOffset(10, 10)
	goldDot.BackgroundColor3 = Color3.fromRGB(255, 208, 72)
	goldDot.BorderSizePixel = 0
	goldDot.Parent = coinPill
	createCorner(goldDot, UDim.new(1, 0))

	coinTextLabel = Instance.new("TextLabel")
	coinTextLabel.AnchorPoint = Vector2.new(0, 0.5)
	coinTextLabel.Position = UDim2.new(0, 28, 0.5, 0)
	coinTextLabel.Size = UDim2.fromOffset(74, 22)
	coinTextLabel.BackgroundTransparency = 1
	coinTextLabel.Font = Enum.Font.GothamBold
	coinTextLabel.TextSize = 14
	coinTextLabel.TextXAlignment = Enum.TextXAlignment.Left
	coinTextLabel.TextColor3 = Color3.fromRGB(255, 232, 150)
	coinTextLabel.Text = "0"
	coinTextLabel.Parent = coinPill

	local divider = Instance.new("Frame")
	divider.AnchorPoint = Vector2.new(0, 0.5)
	divider.Position = UDim2.new(0, 105, 0.5, 0)
	divider.Size = UDim2.fromOffset(1, 18)
	divider.BackgroundColor3 = Color3.fromRGB(130, 160, 195)
	divider.BackgroundTransparency = 0.65
	divider.BorderSizePixel = 0
	divider.Parent = coinPill

	bagTextLabel = Instance.new("TextLabel")
	bagTextLabel.AnchorPoint = Vector2.new(1, 0.5)
	bagTextLabel.Position = UDim2.new(1, -12, 0.5, 0)
	bagTextLabel.Size = UDim2.fromOffset(56, 22)
	bagTextLabel.BackgroundTransparency = 1
	bagTextLabel.Font = Enum.Font.GothamMedium
	bagTextLabel.TextSize = 12
	bagTextLabel.TextXAlignment = Enum.TextXAlignment.Right
	bagTextLabel.TextColor3 = Color3.fromRGB(205, 220, 240)
	bagTextLabel.Text = "0/100"
	bagTextLabel.Parent = coinPill

	-- Top-Center Toast
	toastFrame = Instance.new("Frame")
	toastFrame.Name = "EconomyToast"
	toastFrame.AnchorPoint = Vector2.new(0.5, 0)
	toastFrame.Position = UDim2.new(0.5, 0, 0, 16)
	toastFrame.Size = UDim2.fromOffset(0, 32)
	toastFrame.AutomaticSize = Enum.AutomaticSize.X
	toastFrame.BackgroundColor3 = Color3.fromRGB(32, 92, 68)
	toastFrame.BackgroundTransparency = 0.1
	toastFrame.Visible = false
	toastFrame.Parent = screenGui
	createCorner(toastFrame, UDim.new(1, 0))
	createPillStroke(toastFrame, Color3.new(1, 1, 1), 0.78)

	local tPad = Instance.new("UIPadding")
	tPad.PaddingLeft = UDim.new(0, 16)
	tPad.PaddingRight = UDim.new(0, 16)
	tPad.Parent = toastFrame

	toastLabel = Instance.new("TextLabel")
	toastLabel.Size = UDim2.fromOffset(0, 32)
	toastLabel.AutomaticSize = Enum.AutomaticSize.X
	toastLabel.BackgroundTransparency = 1
	toastLabel.Font = Enum.Font.GothamBold
	toastLabel.TextSize = 13
	toastLabel.TextColor3 = Color3.fromRGB(245, 250, 255)
	toastLabel.Text = ""
	toastLabel.Parent = toastFrame

	-- Tabbed Fish Market / Nets Modal
	marketModal = Instance.new("Frame")
	marketModal.Name = "MarketModal"
	marketModal.AnchorPoint = Vector2.new(0.5, 0.5)
	marketModal.Position = UDim2.fromScale(0.5, 0.5)
	marketModal.Size = UDim2.fromOffset(436, 396)
	marketModal.BackgroundColor3 = Color3.fromRGB(16, 22, 32)
	marketModal.BackgroundTransparency = 0.08
	marketModal.Visible = false
	marketModal.Parent = screenGui
	createCorner(marketModal, UDim.new(0, 16))
	createPillStroke(marketModal)

	marketTitleLabel = Instance.new("TextLabel")
	marketTitleLabel.Position = UDim2.fromOffset(18, 14)
	marketTitleLabel.Size = UDim2.fromOffset(142, 24)
	marketTitleLabel.BackgroundTransparency = 1
	marketTitleLabel.Font = Enum.Font.GothamBold
	marketTitleLabel.TextSize = 15
	marketTitleLabel.TextXAlignment = Enum.TextXAlignment.Left
	marketTitleLabel.TextTruncate = Enum.TextTruncate.AtEnd
	marketTitleLabel.TextColor3 = Color3.fromRGB(242, 247, 255)
	marketTitleLabel.Text = "Fishmonger"
	marketTitleLabel.Parent = marketModal

	marketTabsFrame = Instance.new("Frame")
	marketTabsFrame.AnchorPoint = Vector2.new(0.5, 0)
	marketTabsFrame.Position = UDim2.new(0.5, 28, 0, 12)
	marketTabsFrame.Size = UDim2.fromOffset(196, 28)
	marketTabsFrame.BackgroundTransparency = 1
	marketTabsFrame.Parent = marketModal

	local tabsLayout = Instance.new("UIListLayout")
	tabsLayout.FillDirection = Enum.FillDirection.Horizontal
	tabsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabsLayout.Padding = UDim.new(0, 5)
	tabsLayout.Parent = marketTabsFrame

	sellTabButton = Instance.new("TextButton")
	sellTabButton.Name = "SellTab"
	sellTabButton.LayoutOrder = 1
	sellTabButton.Size = UDim2.fromOffset(54, 28)
	sellTabButton.BackgroundColor3 = Color3.fromRGB(46, 114, 168)
	sellTabButton.Font = Enum.Font.GothamBold
	sellTabButton.TextSize = 12
	sellTabButton.TextColor3 = Color3.new(1, 1, 1)
	sellTabButton.Text = "Sell"
	sellTabButton.Parent = marketTabsFrame
	createCorner(sellTabButton, UDim.new(1, 0))

	netsTabButton = Instance.new("TextButton")
	netsTabButton.Name = "NetsTab"
	netsTabButton.LayoutOrder = 2
	netsTabButton.Size = UDim2.fromOffset(56, 28)
	netsTabButton.BackgroundColor3 = Color3.fromRGB(32, 42, 56)
	netsTabButton.Font = Enum.Font.GothamBold
	netsTabButton.TextSize = 12
	netsTabButton.TextColor3 = Color3.new(1, 1, 1)
	netsTabButton.Text = "Nets"
	netsTabButton.Parent = marketTabsFrame
	createCorner(netsTabButton, UDim.new(1, 0))

	upgradesTabButton = Instance.new("TextButton")
	upgradesTabButton.Name = "UpgradesTab"
	upgradesTabButton.LayoutOrder = 3
	upgradesTabButton.Size = UDim2.fromOffset(76, 28)
	upgradesTabButton.BackgroundColor3 = Color3.fromRGB(32, 42, 56)
	upgradesTabButton.Font = Enum.Font.GothamBold
	upgradesTabButton.TextSize = 12
	upgradesTabButton.TextColor3 = Color3.new(1, 1, 1)
	upgradesTabButton.Text = "Upgrades"
	upgradesTabButton.Parent = marketTabsFrame
	createCorner(upgradesTabButton, UDim.new(1, 0))

	sellTabButton.MouseButton1Click:Connect(function()
		activeMarketTab = "Sell"
		refreshMarketModal()
	end)
	netsTabButton.MouseButton1Click:Connect(function()
		activeMarketTab = "Nets"
		refreshMarketModal()
	end)
	upgradesTabButton.MouseButton1Click:Connect(function()
		activeMarketTab = "Upgrades"
		refreshMarketModal()
	end)

	local closeMarketBtn = Instance.new("TextButton")
	closeMarketBtn.Name = "CloseMarketButton"
	closeMarketBtn.AnchorPoint = Vector2.new(1, 0)
	closeMarketBtn.Position = UDim2.new(1, -14, 0, 12)
	closeMarketBtn.Size = UDim2.fromOffset(28, 28)
	closeMarketBtn.BackgroundColor3 = Color3.fromRGB(38, 48, 62)
	closeMarketBtn.Font = Enum.Font.GothamBold
	closeMarketBtn.TextSize = 14
	closeMarketBtn.TextColor3 = Color3.fromRGB(220, 230, 242)
	closeMarketBtn.Text = "×"
	closeMarketBtn.Parent = marketModal
	createCorner(closeMarketBtn, UDim.new(1, 0))
	closeMarketBtn.MouseButton1Click:Connect(closeMarketModal)
	ModalInput.Register(marketModal, closeMarketModal, closeMarketBtn, true)

	-- Sell Tab Content
	sellTabContent = Instance.new("Frame")
	sellTabContent.Position = UDim2.fromOffset(0, 48)
	sellTabContent.Size = UDim2.new(1, 0, 1, -48)
	sellTabContent.BackgroundTransparency = 1
	sellTabContent.Parent = marketModal

	sellBagLabel = Instance.new("TextLabel")
	sellBagLabel.Position = UDim2.fromOffset(18, 0)
	sellBagLabel.Size = UDim2.new(1, -36, 0, 18)
	sellBagLabel.BackgroundTransparency = 1
	sellBagLabel.Font = Enum.Font.GothamMedium
	sellBagLabel.TextSize = 12
	sellBagLabel.TextXAlignment = Enum.TextXAlignment.Left
	sellBagLabel.TextColor3 = Color3.fromRGB(255, 220, 110)
	sellBagLabel.Text = "0/100 • 0 C"
	sellBagLabel.Parent = sellTabContent

	sellListFrame = Instance.new("ScrollingFrame")
	sellListFrame.Position = UDim2.fromOffset(16, 24)
	sellListFrame.Size = UDim2.new(1, -32, 1, -88)
	sellListFrame.BackgroundTransparency = 1
	sellListFrame.BorderSizePixel = 0
	sellListFrame.ScrollBarThickness = 4
	sellListFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sellListFrame.CanvasSize = UDim2.fromOffset(0, 0)
	sellListFrame.Parent = sellTabContent

	local sellListLayout = Instance.new("UIListLayout")
	sellListLayout.Padding = UDim.new(0, 6)
	sellListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sellListLayout.Parent = sellListFrame

	sellEmptyLabel = Instance.new("TextLabel")
	sellEmptyLabel.Size = UDim2.new(1, 0, 0, 80)
	sellEmptyLabel.BackgroundTransparency = 1
	sellEmptyLabel.Font = Enum.Font.GothamMedium
	sellEmptyLabel.TextSize = 13
	sellEmptyLabel.TextColor3 = Color3.fromRGB(160, 175, 195)
	sellEmptyLabel.Text = "Your fish bag is empty."
	sellEmptyLabel.Visible = false
	sellEmptyLabel.Parent = sellListFrame

	sellSelectedBtn = Instance.new("TextButton")
	sellSelectedBtn.AnchorPoint = Vector2.new(0, 1)
	sellSelectedBtn.Position = UDim2.new(0, 16, 1, -14)
	sellSelectedBtn.Size = UDim2.fromOffset(192, 38)
	sellSelectedBtn.BackgroundColor3 = Color3.fromRGB(45, 54, 68)
	sellSelectedBtn.Font = Enum.Font.GothamBold
	sellSelectedBtn.TextSize = 12
	sellSelectedBtn.TextColor3 = Color3.new(1, 1, 1)
	sellSelectedBtn.Text = "Sell Selected (0)"
	sellSelectedBtn.Parent = sellTabContent
	createCorner(sellSelectedBtn, UDim.new(0, 10))

	sellSelectedBtn.MouseButton1Click:Connect(function()
		local uids = {}
		for uid in pairs(selectedUids) do
			table.insert(uids, uid)
		end
		if #uids > 0 then
			remotes.SellFish:FireServer({ mode = "Selected", fishUids = uids })
			table.clear(selectedUids)
		end
	end)

	sellAllBtn = Instance.new("TextButton")
	sellAllBtn.AnchorPoint = Vector2.new(1, 1)
	sellAllBtn.Position = UDim2.new(1, -16, 1, -14)
	sellAllBtn.Size = UDim2.fromOffset(164, 38)
	sellAllBtn.BackgroundColor3 = Color3.fromRGB(214, 154, 48)
	sellAllBtn.Font = Enum.Font.GothamBold
	sellAllBtn.TextSize = 12
	sellAllBtn.TextColor3 = Color3.new(1, 1, 1)
	sellAllBtn.Text = "Sell All"
	sellAllBtn.Parent = sellTabContent
	createCorner(sellAllBtn, UDim.new(0, 10))

	sellAllBtn.MouseButton1Click:Connect(function()
		local state = EconomyStateStore.GetState()
		if #state.fish > 0 then
			remotes.SellFish:FireServer({ mode = "All" })
			table.clear(selectedUids)
		end
	end)

	-- Nets Tab Content
	netsTabContent = Instance.new("Frame")
	netsTabContent.Position = UDim2.fromOffset(16, 52)
	netsTabContent.Size = UDim2.new(1, -32, 1, -68)
	netsTabContent.BackgroundTransparency = 1
	netsTabContent.Visible = false
	netsTabContent.Parent = marketModal

	netsListFrame = Instance.new("ScrollingFrame")
	netsListFrame.Size = UDim2.fromScale(1, 1)
	netsListFrame.BackgroundTransparency = 1
	netsListFrame.BorderSizePixel = 0
	netsListFrame.ScrollBarThickness = 4
	netsListFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	netsListFrame.CanvasSize = UDim2.fromOffset(0, 0)
	netsListFrame.Parent = netsTabContent

	local netsLayout = Instance.new("UIListLayout")
	netsLayout.Padding = UDim.new(0, 8)
	netsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	netsLayout.Parent = netsListFrame

	-- Upgrades Tab Content
	upgradesTabContent = Instance.new("Frame")
	upgradesTabContent.Position = UDim2.fromOffset(16, 52)
	upgradesTabContent.Size = UDim2.new(1, -32, 1, -68)
	upgradesTabContent.BackgroundTransparency = 1
	upgradesTabContent.Visible = false
	upgradesTabContent.Parent = marketModal

	upgradesListFrame = Instance.new("ScrollingFrame")
	upgradesListFrame.Size = UDim2.fromScale(1, 1)
	upgradesListFrame.BackgroundTransparency = 1
	upgradesListFrame.BorderSizePixel = 0
	upgradesListFrame.ScrollBarThickness = 4
	upgradesListFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	upgradesListFrame.CanvasSize = UDim2.fromOffset(0, 0)
	upgradesListFrame.Parent = upgradesTabContent

	local upgradesLayout = Instance.new("UIListLayout")
	upgradesLayout.Padding = UDim.new(0, 8)
	upgradesLayout.SortOrder = Enum.SortOrder.LayoutOrder
	upgradesLayout.Parent = upgradesListFrame

	-- Showcase Modal
	showcaseModal = Instance.new("Frame")
	showcaseModal.Name = "ShowcaseModal"
	showcaseModal.AnchorPoint = Vector2.new(0.5, 0.5)
	showcaseModal.Position = UDim2.fromScale(0.5, 0.5)
	showcaseModal.Size = UDim2.fromOffset(420, 340)
	showcaseModal.BackgroundColor3 = Color3.fromRGB(16, 22, 32)
	showcaseModal.BackgroundTransparency = 0.08
	showcaseModal.Visible = false
	showcaseModal.Parent = screenGui
	createCorner(showcaseModal, UDim.new(0, 16))
	createPillStroke(showcaseModal)

	showcaseTitleLabel = Instance.new("TextLabel")
	showcaseTitleLabel.Position = UDim2.fromOffset(18, 14)
	showcaseTitleLabel.Size = UDim2.new(1, -74, 0, 24)
	showcaseTitleLabel.BackgroundTransparency = 1
	showcaseTitleLabel.Font = Enum.Font.GothamBold
	showcaseTitleLabel.TextSize = 15
	showcaseTitleLabel.TextXAlignment = Enum.TextXAlignment.Left
	showcaseTitleLabel.TextColor3 = Color3.fromRGB(242, 247, 255)
	showcaseTitleLabel.Text = "Showcase Slot"
	showcaseTitleLabel.Parent = showcaseModal

	local closeShowBtn = Instance.new("TextButton")
	closeShowBtn.AnchorPoint = Vector2.new(1, 0)
	closeShowBtn.Position = UDim2.new(1, -14, 0, 12)
	closeShowBtn.Size = UDim2.fromOffset(44, 36)
	closeShowBtn.BackgroundColor3 = Color3.fromRGB(38, 48, 62)
	closeShowBtn.Font = Enum.Font.GothamBold
	closeShowBtn.TextSize = 14
	closeShowBtn.TextColor3 = Color3.fromRGB(220, 230, 242)
	closeShowBtn.Text = "×"
	closeShowBtn.Parent = showcaseModal
	createCorner(closeShowBtn, UDim.new(1, 0))
	closeShowBtn.Activated:Connect(closeShowcaseModal)
	ModalInput.Register(showcaseModal, closeShowcaseModal, closeShowBtn)

	showcaseBody = Instance.new("Frame")
	showcaseBody.Position = UDim2.fromOffset(16, 48)
	showcaseBody.Size = UDim2.new(1, -32, 1, -64)
	showcaseBody.BackgroundTransparency = 1
	showcaseBody.Parent = showcaseModal

	local tabs = Instance.new("Frame")
	tabs.Name = "AquariumSlots"
	tabs.BackgroundTransparency = 1
	tabs.Position = UDim2.fromOffset(16, 48)
	tabs.Size = UDim2.new(1, -32, 0, 42)
	tabs.Visible = false
	tabs.Parent = showcaseModal
	aquariumTabs = tabs
	for index = 1, EconomyConstants.SHOWCASE_SLOT_COUNT do
		local tab = Instance.new("TextButton")
		tab.Name = "FishSlot"..index
		tab.Size = UDim2.new(1/3, -5, 1, 0)
		tab.Position = UDim2.new((index-1)/3, 0, 0, 0)
		tab.Font = Enum.Font.GothamBold
		tab.TextSize = 13
		tab.TextColor3 = Color3.fromRGB(248, 240, 215)
		tab.Parent = tabs
		createCorner(tab, UDim.new(0, 8))
		tab.Activated:Connect(function()
			activeShowcaseSlot = index
			showcasePickerMode = false
			refreshShowcaseModal()
		end)
	end
	local scale = Instance.new("UIScale")
	scale.Parent = showcaseModal
	local function fitShowcase()
		local room = screenGui.AbsoluteSize
		if room.X > 0 and room.Y > 0 then
			scale.Scale = math.min(1, (room.X - 24)/420, (room.Y - 20)/math.max(showcaseModal.Size.Y.Offset, 1))
		end
	end
	screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitShowcase)
	showcaseModal:GetPropertyChangedSignal("Size"):Connect(fitShowcase)
	fitShowcase()
end

function EconomyUiController.OpenMarketModal(
	anchorPos: Vector3,
	initialTab: ("Sell" | "Nets" | "Upgrades")?,
	title: string?,
	singleTab: boolean?,
	hideSellTab: boolean?,
	hideUpgradesTab: boolean?,
	shopZoneId: string?,
	maxProximityStuds: number?
)
	closeCrate()
	closeShowcaseModal()
	table.clear(selectedUids)
	marketAnchorPos = anchorPos
	marketTitleText = if title and #title > 0 then title else "Fishmonger"
	marketSingleTab = singleTab == true
	marketHideSellTab = hideSellTab == true
	marketHideUpgradesTab = hideUpgradesTab == true
	marketRemoteQuickSwitch = false
	marketShopZoneId = if typeof(shopZoneId) == "string" and #shopZoneId > 0 then shopZoneId else nil
	marketMaxProximityStuds = if typeof(maxProximityStuds) == "number" and maxProximityStuds > 0
		then maxProximityStuds
		else EconomyConstants.SHOP_PROXIMITY_STUDS
	activeMarketTab = initialTab or (if marketHideSellTab then "Nets" else "Sell")
	marketModal.Visible = true
	refreshMarketModal()
end

function EconomyUiController.OpenSellModal(anchorPos: Vector3)
	EconomyUiController.OpenMarketModal(anchorPos, "Sell", "Fishmonger", false, false, false, "SunnyIsland", EconomyConstants.SHOP_PROXIMITY_STUDS)
end

function EconomyUiController.OpenNetQuickSwitcher()
	closeCrate()
	if marketModal and marketModal.Visible and marketRemoteQuickSwitch then
		closeMarketModal()
		return
	end
	closeShowcaseModal()
	marketAnchorPos = nil
	marketSingleTab = false
	marketHideSellTab = false
	marketHideUpgradesTab = false
	marketRemoteQuickSwitch = true
	marketShopZoneId = nil
	marketMaxProximityStuds = EconomyConstants.SHOP_PROXIMITY_STUDS
	activeMarketTab = "Nets"
	marketModal.Visible = true
	refreshMarketModal()
end

function EconomyUiController.OpenShowcaseSlot(slotIndex: number, slotPos: Vector3, isAquarium: boolean?)
	closeCrate()
	aquariumMode = isAquarium == true
	closeMarketModal()
	activeShowcaseSlot = slotIndex
	showcaseSlotPos = slotPos
	showcasePickerMode = false
	showcaseModal.Visible = true
	refreshShowcaseModal()
end

local HC = NauticalUi.Colors
local crateList: ScrollingFrame? = nil
local crateStatus: TextLabel? = nil
local crateBagTab: TextButton? = nil
local crateStoredTab: TextButton? = nil
local crateView: "Bag" | "Stored" = "Bag"

local function crateLabel(parent: Instance, value: string, size: number, color: Color3, bold: boolean): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.TextColor3 = color
	label.FontFace = if bold then NauticalUi.Fonts.Strong else NauticalUi.Fonts.Text
	label.TextSize = size
	label.Text = value
	label.Parent = parent
	return label
end

local function crateButton(parent: Instance, value: string): TextButton
	local button = Instance.new("TextButton")
	button.Text = value
	button.FontFace = NauticalUi.Fonts.Strong
	button.TextSize = 14
	button.TextColor3 = HC.Cream
	button.BackgroundColor3 = HC.Deep
	button.Parent = parent
	createCorner(button, UDim.new(0, 9))
	return button
end

local function refreshCrate()
	local list, status, bagTab, storedTab = crateList, crateStatus, crateBagTab, crateStoredTab
	if not crateModal or not crateModal.Visible or not list or not status or not bagTab or not storedTab then return end
	local state = EconomyStateStore.GetState()
	local quantity = #state.crate
	local depositing = crateView == "Bag"
	local focused = GuiService.SelectedObject
	local oldFocus = if focused and focused:IsDescendantOf(list) then focused.Name else nil
	local previousScroll = list.CanvasPosition
	status.Text = string.format("Crate %d / 20   |   Bag %d / %d", quantity, #state.fish, state.bagCapacity)
	for _, tab in { bagTab, storedTab } do
		local selected = (tab == bagTab) == depositing
		tab.BackgroundColor3 = if selected then HC.Sea else HC.Deep
		tab.TextColor3 = if selected then HC.Deep else HC.Cream
	end
	clearChildrenOfClass(list, "GuiObject")
	local entries = if depositing then state.fish else state.crate
	local blocked = if depositing then quantity >= 20 else #state.fish >= state.bagCapacity
	if #entries == 0 then
		local empty = crateLabel(list, if depositing then "Catch fish to store them here." else "No fish stored yet.", 15, HC.Muted, false)
		empty.Size = UDim2.new(1, -8, 0, 54)
		if oldFocus then GuiService.SelectedObject = if depositing then bagTab else storedTab end
		return
	end

	for index, fish in ipairs(entries) do
		local row = crateButton(list, "")
		row.Name = fish.uid
		row.LayoutOrder = index
		row.BackgroundColor3 = HC.Deep
		row.Size = UDim2.new(1, -8, 0, 54)
		row.Active = not blocked
		row.Selectable = not blocked
		row.AutoButtonColor = not blocked

		local title = crateLabel(row, getFishDisplayName(fish.fishId), 15, HC.Cream, true)
		title.Position = UDim2.fromOffset(12, 6)
		title.Size = UDim2.new(1, -120, 0, 20)
		local detail = crateLabel(row, string.format("%s  /  %.2f kg", fish.rarity, fish.weight), 12, HC.Muted, false)
		detail.Position = UDim2.fromOffset(12, 27)
		detail.Size = UDim2.new(1, -120, 0, 18)

		local action = if depositing then "Deposit" else "Withdraw"
		local caption = if blocked then (if depositing then "Crate full" else "Bag full") else (if depositing then "Store" else "Retrieve")
		local badge = crateLabel(row, caption, 13, if blocked then HC.Muted else HC.Deep, true)
		badge.AnchorPoint = Vector2.new(1, 0.5)
		badge.Position = UDim2.new(1, -8, 0.5, 0)
		badge.Size = UDim2.fromOffset(90, 30)
		badge.TextXAlignment = Enum.TextXAlignment.Center
		badge.BackgroundTransparency = 0
		badge.BackgroundColor3 = if blocked then HC.Panel else HC.Sea
		createCorner(badge, UDim.new(0, 7))
		if not blocked then
			row.Activated:Connect(function()
				remotes.SetShowcaseSlot:FireServer({ crateAction = action, fishUid = fish.uid })
			end)
			if oldFocus == row.Name then GuiService.SelectedObject = row end
		end
	end
	list.CanvasPosition = previousScroll
	if oldFocus and (not GuiService.SelectedObject or not GuiService.SelectedObject:IsDescendantOf(list)) then
		GuiService.SelectedObject = if depositing then bagTab else storedTab
	end
end

function EconomyUiController.OpenCatchCrate(anchorPos: Vector3)
	closeMarketModal()
	closeShowcaseModal()
	if not crateModal then
		local hud = localPlayer:WaitForChild("PlayerGui"):WaitForChild("EconomyHUD")
		local frame = Instance.new("Frame")
		frame.Name = "PilotCatchCrate"
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position = UDim2.fromScale(0.5, 0.5)
		frame.Size = UDim2.new(1, -24, 1, -30)
		frame.BackgroundColor3 = HC.Panel
		frame.Visible = false
		frame.Parent = hud
		createCorner(frame, UDim.new(0, 16))
		createPillStroke(frame)

		local limit = Instance.new("UISizeConstraint")
		limit.MaxSize = Vector2.new(490, 480)
		limit.Parent = frame

		NauticalUi.Icon(frame, "Fish", UDim2.fromOffset(12, 11), 30)
		local title = crateLabel(frame, "Fish Crate", 20, HC.Cream, true)
		title.Position = UDim2.fromOffset(49, 8)
		title.Size = UDim2.new(1, -112, 0, 27)
		local status = crateLabel(frame, "", 13, HC.Muted, false)
		status.Position = UDim2.fromOffset(49, 35)
		status.Size = UDim2.new(1, -110, 0, 20)

		local close = crateButton(frame, "Close")
		close.Position = UDim2.new(1, -60, 0, 8)
		close.Size = UDim2.fromOffset(50, 44)
		close.Activated:Connect(closeCrate)
		ModalInput.Register(frame, closeCrate, close, true)

		local bagTab = crateButton(frame, "From Bag")
		bagTab.Position = UDim2.fromOffset(12, 61)
		bagTab.Size = UDim2.new(0.5, -15, 0, 44)
		local storedTab = crateButton(frame, "Stored Fish")
		storedTab.Position = UDim2.new(0.5, 3, 0, 61)
		storedTab.Size = bagTab.Size

		local list = Instance.new("ScrollingFrame")
		list.Position = UDim2.fromOffset(12, 113)
		list.Size = UDim2.new(1, -24, 1, -124)
		list.BackgroundTransparency = 1
		list.BorderSizePixel = 0
		list.CanvasSize = UDim2.new()
		list.AutomaticCanvasSize = Enum.AutomaticSize.Y
		list.ScrollBarThickness = 4
		list.ScrollBarImageColor3 = HC.Sea
		list.Parent = frame
		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, 6)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = list

		bagTab.Activated:Connect(function()
			crateView = "Bag"
			list.CanvasPosition = Vector2.zero
			refreshCrate()
		end)
		storedTab.Activated:Connect(function()
			crateView = "Stored"
			list.CanvasPosition = Vector2.zero
			refreshCrate()
		end)
		crateModal, crateList, crateStatus = frame, list, status
		crateBagTab, crateStoredTab = bagTab, storedTab
	end
	crateAnchor = anchorPos
	crateModal.Visible = true
	refreshCrate()
end

function EconomyUiController.Init(economyRemotes: EconomyUiRemotes)
	remotes = economyRemotes
	buildGui()

	EconomyStateStore.Subscribe(function(state)
		refreshCrate()
		refreshCoinPill(state)
		refreshMarketModal()
		refreshShowcaseModal()
	end)

	EconomyStateStore.OnSellCompleted(function(receipt)
		showToast(
			string.format("Sold %d fish • +%s Coins", receipt.soldCount, formatNumber(receipt.coinsEarned)),
			Color3.fromRGB(32, 92, 68)
		)
	end)

	EconomyStateStore.OnNetShopResult(function(res)
		local netSpec = NetConfig.Get(res.netId)
		local netName = if netSpec then netSpec.DisplayName else res.netId
		if res.ok then
			if res.action == "Buy" then
				showToast(string.format("Unlocked & Equipped %s!", netName), Color3.fromRGB(32, 92, 68))
			else
				showToast(string.format("Equipped %s", netName), Color3.fromRGB(40, 96, 142))
			end
		elseif res.errorCode then
			local msg = if res.errorCode == "WRONG_SHOP_ZONE" and netSpec
				then string.format("Sold at %s", netSpec.ShopZoneLabel)
				else (SHOP_ERROR_MESSAGES[res.errorCode] or res.errorCode)
			showToast(msg, Color3.fromRGB(132, 46, 52))
		end
	end)

	EconomyStateStore.OnUpgradeActionResult(function(res)
		if res.category == "Net" then
			local netSpec = if res.targetId then NetConfig.Get(res.targetId) else nil
			local statSpec = UpgradesConfig.GetNetStat(res.upgradeId)
			local name = if statSpec then statSpec.DisplayName else (res.upgradeId or "Upgrade")
			if res.ok then
				local label = if netSpec then string.format("%s %s", netSpec.DisplayName or netSpec.Id, name) else name
				showToast(string.format("Upgraded %s to Lv. %d!", label, res.level), Color3.fromRGB(32, 92, 68))
			elseif res.errorCode then
				local msg = SHOP_ERROR_MESSAGES[res.errorCode] or res.errorCode
				showToast(msg, Color3.fromRGB(132, 46, 52))
			end
			refreshMarketModal()
		elseif res.category == "Showcase" then
			if res.ok then
				showToast(string.format("Upgraded Showcase Pools to Lv. %d!", res.level), Color3.fromRGB(32, 92, 68))
			elseif res.errorCode then
				local msg = SHOP_ERROR_MESSAGES[res.errorCode] or res.errorCode
				showToast(msg, Color3.fromRGB(132, 46, 52))
			end
			refreshMarketModal()
		end
	end)

	EconomyStateStore.OnBaitActionResult(function(res)
		local bSpec = if res.baitId then BaitConfig.Get(res.baitId) else nil
		local bName = if bSpec then bSpec.DisplayName else "Bait"
		if res.ok then
			if res.action == "Buy" then
				showToast(
					string.format("Bought %s! (%d charges)", bName, res.charges or 0),
					Color3.fromRGB(32, 92, 68)
				)
			elseif res.action == "Equip" then
				showToast(string.format("Equipped %s", bName), Color3.fromRGB(40, 96, 142))
			elseif res.action == "Unequip" then
				showToast("Bait unequipped", Color3.fromRGB(46, 58, 76))
			end
		elseif res.errorCode then
			local msg = SHOP_ERROR_MESSAGES[res.errorCode] or res.errorCode
			showToast(msg, Color3.fromRGB(132, 46, 52))
		end
		refreshMarketModal()
	end)

	EconomyStateStore.OnEnchantActionResult(function(res)
		if res.ok then
			if res.action == "UnlockSlot" then
				showToast(
					string.format("Unlocked Enchant Slot %d!", res.unlockedSlots or res.slotIndex or 1),
					Color3.fromRGB(32, 92, 68)
				)
			elseif res.action == "Roll" then
				local eSpec = if res.enchantId then EnchantsConfig.Get(res.enchantId) else nil
				local eName = if eSpec then eSpec.DisplayName else (res.enchantId or "Enchant")
				showToast(
					string.format("Slot %d Enchant: %s!", res.slotIndex or 1, eName),
					Color3.fromRGB(40, 96, 142)
				)
			end
		elseif res.errorCode then
			local msg = SHOP_ERROR_MESSAGES[res.errorCode] or res.errorCode
			showToast(msg, Color3.fromRGB(132, 46, 52))
		end
		refreshMarketModal()
	end)

	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if toastFrame and toastFrame.Visible and now >= toastExpiry then
			toastFrame.Visible = false
		end

		local char = localPlayer.Character
		local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
		if hrp and hrp:IsA("BasePart") then
			if crateModal and crateModal.Visible and crateAnchor and (hrp.Position-crateAnchor).Magnitude>10 then
				closeCrate()
			end
			if marketModal and marketModal.Visible and not marketRemoteQuickSwitch and marketAnchorPos then
				if (hrp.Position - marketAnchorPos).Magnitude > marketMaxProximityStuds then
					closeMarketModal()
				end
			end
			if showcaseModal and showcaseModal.Visible and showcaseSlotPos then
				if (hrp.Position - showcaseSlotPos).Magnitude > EconomyConstants.SHOWCASE_PROXIMITY_STUDS + 2 then
					closeShowcaseModal()
				end
			end
		elseif crateModal and crateModal.Visible then
			closeCrate()
		end
	end)
end

return EconomyUiController
