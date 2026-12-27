--!strict
--[[
	Client UI & Overhead Title Renderer for Cosmetic Shop & Fair Robux Store:
	- Compact bottom-right frosted ShopPill (96x36) keeping all 5 top-bar HUD pills clear.
	- Dark-frosted CosmeticShopModal (460x360) with fairness header, 3 tabs, swatches, Buy/Equip/Unequip CTAs.
	- Renders EquippedTitle overhead BillboardGui tags above players cleanly.
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ShopTheme = require(script.Parent:WaitForChild("ShopTheme"))
local ShopColors = ShopTheme.Colors
local Glyphs = require(script.Parent.Parent:WaitForChild("HudGlyphs"))
local HarborPanel = Color3.fromRGB(20, 43, 52)
local HarborCard = Color3.fromRGB(32, 61, 71)
local HarborBorder = Color3.fromRGB(69, 98, 107)
local HarborCream = Color3.fromRGB(255, 243, 220)
local HarborMuted = Color3.fromRGB(194, 211, 205)
local HarborMint = Color3.fromRGB(118, 216, 199)
local ModalInput = require(script.Parent.Parent:WaitForChild("NauticalModalInput"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CosmeticsConfig = require(Shared:WaitForChild("CosmeticsConfig"))

local EconomyStateStore = require(script.Parent:WaitForChild("EconomyStateStore"))

export type CosmeticShopRemotes = {
	BuyCosmetic: RemoteEvent,
	EquipCosmetic: RemoteEvent,
}

local CosmeticShopUiController = {}

local localPlayer = Players.LocalPlayer
local remotes: CosmeticShopRemotes

local modalFrame: Frame
local listContainer: ScrollingFrame
local walletSummary: TextLabel
local tabButtons: { [CosmeticsConfig.CosmeticSlot]: TextButton } = {}
local selectedTab: CosmeticsConfig.CosmeticSlot = "netSkin"

local toastFrame: Frame
local toastLabel: TextLabel
local toastExpiry = 0

local playerConnections: { [Player]: { RBXScriptConnection } } = {}
local initialized = false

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

local function createStroke(parent: Instance, color: Color3?, transparency: number?, thickness: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or Color3.fromRGB(130, 175, 210)
	s.Transparency = transparency or 0.72
	s.Thickness = thickness or 1
	s.Parent = parent
	return s
end

local function showToast(msg: string, isError: boolean)
	if not toastFrame or not toastLabel then
		return
	end
	toastLabel.Text = msg
	toastLabel.TextColor3 = if isError then Color3.fromRGB(255, 160, 150) else Color3.fromRGB(162, 240, 192)
	toastFrame.Visible = true
	toastExpiry = os.clock() + 3.0
end

local function updateCharacterTitleTag(player: Player, char: Model?)
	if not char or not char.Parent then
		return
	end
	task.spawn(function()
		local head = char:FindFirstChild("Head") or char:WaitForChild("Head", 10)
		if not char.Parent or not head or not head:IsA("BasePart") then
			return
		end

		local existing = head:FindFirstChild("AnglerTitleTag")
		local titleId = player:GetAttribute("EquippedTitle")
		local spec = if typeof(titleId) == "string" then CosmeticsConfig.Get(titleId) else nil
		if not spec or spec.Slot ~= "title" or not spec.TitleText then
			if existing then
				existing:Destroy()
			end
			return
		end

		local billboard: BillboardGui
		local displayText = if spec.HasGlowingCrown then "👑 " .. spec.TitleText else spec.TitleText
		if existing and existing:IsA("BillboardGui") then
			billboard = existing
		else
			billboard = Instance.new("BillboardGui")
			billboard.Name = "AnglerTitleTag"
			billboard.Size = UDim2.fromOffset(186, 30)
			billboard.StudsOffset = Vector3.new(0, 2.35, 0)
			billboard.MaxDistance = 75
			billboard.AlwaysOnTop = false
			billboard.Adornee = head
			billboard.Parent = head

			local bg = Instance.new("Frame")
			bg.Name = "TagPill"
			bg.AnchorPoint = Vector2.new(0.5, 0.5)
			bg.Position = UDim2.fromScale(0.5, 0.5)
			bg.Size = UDim2.fromOffset(168, 24)
			bg.BackgroundColor3 = Color3.fromRGB(14, 20, 30)
			bg.BackgroundTransparency = if spec.HasGlowingCrown then 0.12 else 0.25
			bg.Parent = billboard
			createCorner(bg, UDim.new(1, 0))
			createStroke(bg, spec.PrimaryColor, if spec.HasGlowingCrown then 0.15 else 0.45, if spec.HasGlowingCrown then 1.8 else 1)

			local lbl = Instance.new("TextLabel")
			lbl.Name = "TitleLabel"
			lbl.Size = UDim2.fromScale(1, 1)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.GothamBold
			lbl.TextSize = if spec.HasGlowingCrown then 12 else 11
			lbl.TextColor3 = spec.PrimaryColor
			lbl.Text = displayText
			lbl.Parent = bg
		end

		local bg = billboard:FindFirstChild("TagPill")
		local lbl = bg and bg:FindFirstChild("TitleLabel")
		local stroke = bg and bg:FindFirstChildOfClass("UIStroke")
		if bg and bg:IsA("Frame") then
			bg.BackgroundTransparency = if spec.HasGlowingCrown then 0.12 else 0.25
		end
		if lbl and lbl:IsA("TextLabel") then
			lbl.Text = displayText
			lbl.TextColor3 = spec.PrimaryColor
			lbl.TextSize = if spec.HasGlowingCrown then 12 else 11
		end
		if stroke then
			stroke.Color = spec.PrimaryColor
			stroke.Transparency = if spec.HasGlowingCrown then 0.15 else 0.45
			stroke.Thickness = if spec.HasGlowingCrown then 1.8 else 1
		end

		-- Optional Glowing Netmaster Crown halo above head
		local existingCrown = head:FindFirstChild("NetmasterCrownGlow")
		if spec.HasGlowingCrown then
			if not existingCrown then
				local glow = Instance.new("PointLight")
				glow.Name = "NetmasterCrownGlow"
				glow.Color = spec.PrimaryColor
				glow.Brightness = 1.2
				glow.Range = 7
				glow.Parent = head
			end
		elseif existingCrown then
			existingCrown:Destroy()
		end
	end)
end

local function watchPlayerTitles(player: Player)
	local existing = playerConnections[player]
	if existing then
		for _, conn in ipairs(existing) do
			conn:Disconnect()
		end
	end
	local conns: { RBXScriptConnection } = {}
	playerConnections[player] = conns

	table.insert(
		conns,
		player.CharacterAdded:Connect(function(char: Model)
			updateCharacterTitleTag(player, char)
		end)
	)
	table.insert(
		conns,
		player:GetAttributeChangedSignal("EquippedTitle"):Connect(function()
			updateCharacterTitleTag(player, player.Character)
		end)
	)

	if player.Character then
		updateCharacterTitleTag(player, player.Character)
	end
end

local function refreshTabsVisuals()
	for slot, btn in pairs(tabButtons) do
		local active = (slot == selectedTab)
		btn.BackgroundColor3 = if active then ShopColors.Teal else ShopColors.Quiet
		btn.TextColor3 = if active then ShopColors.Ink else ShopColors.Muted
	end
end

local function refreshModal()
	if not modalFrame or not modalFrame.Visible or not listContainer then
		return
	end

	refreshTabsVisuals()

	for _, child in ipairs(listContainer:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	local state = EconomyStateStore.GetState()
	walletSummary.Text = string.format("Wallet  ·  %s C", formatNumber(state.coins))
	local items = CosmeticsConfig.GetItemsBySlot(selectedTab)
	local equippedId = state.cosmetics.equippedCosmetics[selectedTab]
	local isStudio = RunService:IsStudio()

	for idx, spec in ipairs(items) do
		local owned = state.cosmetics.ownedCosmetics[spec.Id] == true
		local equipped = equippedId == spec.Id

		local card = Instance.new("Frame")
		card.Name = "Item_" .. spec.Id
		card.Size = UDim2.new(1, -6, 0, 66)
		card.LayoutOrder = idx
		card.BackgroundColor3 = if equipped then Color3.fromRGB(35, 71, 75) else HarborCard
		card.Parent = listContainer
		createCorner(card, UDim.new(0, 7))
		createStroke(
			card,
			if equipped then Color3.fromRGB(108, 224, 168) else Color3.fromRGB(98, 134, 174),
			if equipped then 0.25 else 0.72,
			1
		)

		local swatch = Instance.new("Frame")
		swatch.Name = "Swatch"
		swatch.AnchorPoint = Vector2.new(0, 0.5)
		swatch.Position = UDim2.new(0, 8, 0.5, 0)
		swatch.Size = UDim2.fromOffset(32, 32)
		swatch.BackgroundColor3 = HarborPanel
		swatch.Parent = card
		createCorner(swatch, UDim.new(0, 10))
		createStroke(swatch, spec.AccentColor or HarborMuted, 0.68, 1)
		local tone = Instance.new("Frame")
		tone.Name = "PrimaryColor"
		tone.Position = UDim2.fromOffset(7, 7)
		tone.Size = UDim2.new(1, -14, 1, -14)
		tone.BackgroundColor3 = spec.PrimaryColor
		tone.BorderSizePixel = 0
		tone.Parent = swatch
		createCorner(tone, UDim.new(0, 6))
		createStroke(tone, spec.AccentColor or HarborCream, 0.35, 1)

		local nameLabel = Instance.new("TextLabel")
		nameLabel.Name = "NameLabel"
		nameLabel.Position = UDim2.fromOffset(47, 7)
		nameLabel.Size = UDim2.new(1, -147, 0, 18)
		nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
		nameLabel.BackgroundTransparency = 1
		nameLabel.Font = Enum.Font.GothamBold
		nameLabel.TextSize = 13
		nameLabel.TextXAlignment = Enum.TextXAlignment.Left
		nameLabel.TextColor3 = HarborCream
		nameLabel.Text = spec.DisplayName
		nameLabel.Parent = card

		local descLabel = Instance.new("TextLabel")
		descLabel.Name = "DescLabel"
		descLabel.Position = UDim2.fromOffset(47, 25)
		descLabel.Size = UDim2.new(1, -147, 0, 16)
		descLabel.BackgroundTransparency = 1
		descLabel.Font = Enum.Font.Gotham
		descLabel.TextSize = 11
		descLabel.TextXAlignment = Enum.TextXAlignment.Left
		descLabel.TextColor3 = HarborMuted
		descLabel.Text = spec.Description
		descLabel.TextTruncate = Enum.TextTruncate.AtEnd
		descLabel.Parent = card

		local priceLabel = Instance.new("TextLabel")
		priceLabel.Name = "PriceLabel"
		priceLabel.Position = UDim2.fromOffset(47, 43)
		priceLabel.Size = UDim2.new(1, -147, 0, 14)
		priceLabel.TextTruncate = Enum.TextTruncate.AtEnd
		priceLabel.BackgroundTransparency = 1
		priceLabel.Font = Enum.Font.GothamBold
		priceLabel.TextSize = 11
		priceLabel.TextXAlignment = Enum.TextXAlignment.Left
		if owned then
			priceLabel.TextColor3 = HarborMint
			priceLabel.Text = if equipped then "Equipped" else "Owned"
		elseif spec.Currency == "Reward" then
			priceLabel.TextColor3 = Color3.fromRGB(255, 212, 118)
			priceLabel.Text = "Seasonal Rank Reward"
		elseif spec.Currency == "Coins" then
			priceLabel.TextColor3 = Color3.fromRGB(255, 218, 102)
			priceLabel.Text = string.format("%s Coins", formatNumber(spec.CoinPrice))
		else
			priceLabel.TextColor3 = Color3.fromRGB(128, 224, 172)
			if spec.GamePassId == 0 and isStudio then
				priceLabel.Text = string.format("%d R$ (Studio Mock)", spec.RobuxPrice)
			else
				priceLabel.Text = string.format("%d Robux", spec.RobuxPrice)
			end
		end
		priceLabel.Parent = card

		local cta = Instance.new("TextButton")
		cta.Name = "ActionButton"
		cta.AnchorPoint = Vector2.new(1, 0.5)
		cta.Position = UDim2.new(1, -12, 0.5, 0)
		cta.Size = UDim2.fromOffset(88, 44)
		cta.Font = Enum.Font.GothamBold
		cta.TextSize = 12
		cta.Parent = card
		createCorner(cta, UDim.new(0, 8))

		if equipped then
			cta.Text = "Unequip"
			cta.BackgroundColor3 = ShopColors.Quiet
			cta.TextColor3 = ShopColors.Ink
			cta.Activated:Connect(function()
				remotes.EquipCosmetic:FireServer({ slot = spec.Slot, cosmeticId = nil })
			end)
		elseif owned then
			cta.Text = "Equip"
			cta.BackgroundColor3 = ShopColors.Green
			cta.TextColor3 = Color3.fromRGB(246, 255, 248)
			cta.Activated:Connect(function()
				remotes.EquipCosmetic:FireServer({ slot = spec.Slot, cosmeticId = spec.Id })
			end)
		elseif spec.Currency == "Reward" then
			cta.Text = "Rank Reward"
			cta.AutoButtonColor = false
			cta.Active = false
			cta.BackgroundColor3 = ShopColors.Disabled
			cta.TextColor3 = Color3.fromRGB(168, 182, 202)
		else
			local canAffordCoins = spec.Currency ~= "Coins" or state.coins >= spec.CoinPrice
			cta.Text = if not canAffordCoins then "Can't afford"
				elseif spec.Currency == "Robux" then string.format("%d R$", spec.RobuxPrice) else "Buy"
			cta.BackgroundColor3 = if not canAffordCoins
				then Color3.fromRGB(46, 56, 74)
				elseif spec.Currency == "Robux" then Color3.fromRGB(44, 152, 98)
				else Color3.fromRGB(52, 132, 214)
			cta.TextColor3 = if canAffordCoins
				then ShopColors.Ink
				else Color3.fromRGB(162, 178, 198)
			cta.Activated:Connect(function()
				remotes.BuyCosmetic:FireServer({ cosmeticId = spec.Id })
			end)
		end
	end
end

local function closeModal()
	if modalFrame then
		modalFrame.Visible = false
	end
end

function CosmeticShopUiController.OpenModal(initialTab: CosmeticsConfig.CosmeticSlot?)
	if initialTab and CosmeticsConfig.IsValidSlot(initialTab) then
		selectedTab = initialTab
	end
	if modalFrame then
		modalFrame.Visible = true
		refreshModal()
	end
end

local function toggleModal()
	if not modalFrame then
		return
	end
	modalFrame.Visible = not modalFrame.Visible
	if modalFrame.Visible then
		refreshModal()
	end
end

local function buildGui()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("CosmeticShopHUD")
	if existing then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "CosmeticShopHUD"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 40
	screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui
	if playerGui:IsA("PlayerGui") then ShopTheme.Start(playerGui) end

	-- Compact Bottom-Right Frosted Shop Pill
	local shopPill = Instance.new("TextButton")
	shopPill.Name = "ShopPill"
	shopPill.AnchorPoint = Vector2.new(1, 1)
	shopPill.Position = UDim2.new(1, -18, 1, -18)
	shopPill.Size = UDim2.fromOffset(96, 44)
	shopPill.BackgroundColor3 = ShopColors.Panel
	shopPill.BackgroundTransparency = 0.18
	shopPill.Text = ""
	shopPill.AutoButtonColor = true
	shopPill.Parent = screenGui
	createCorner(shopPill, UDim.new(0, 12))
	createStroke(shopPill, ShopColors.Edge, 0.45)
	ShopTheme.Tag(shopPill, ShopTheme.Tags.Button)

	local shopDot = Instance.new("Frame")
	shopDot.Name = "SparkleDot"
	shopDot.AnchorPoint = Vector2.new(0, 0.5)
	shopDot.Position = UDim2.new(0, 12, 0.5, 0)
	shopDot.Size = UDim2.fromOffset(10, 10)
	shopDot.BackgroundColor3 = ShopColors.Gold
	shopDot.BorderSizePixel = 0
	shopDot.Parent = shopPill
	createCorner(shopDot, UDim.new(1, 0))

	local shopLabel = Instance.new("TextLabel")
	shopLabel.Name = "ShopLabel"
	shopLabel.Position = UDim2.fromOffset(28, 0)
	shopLabel.Size = UDim2.new(1, -36, 1, 0)
	shopLabel.BackgroundTransparency = 1
	shopLabel.Font = Enum.Font.GothamBold
	shopLabel.TextSize = 13
	shopLabel.TextXAlignment = Enum.TextXAlignment.Left
	shopLabel.TextColor3 = ShopColors.Ink
	shopLabel.Text = "Shop"
	shopLabel.Parent = shopPill

	shopPill.Activated:Connect(toggleModal)

	-- Centered Cosmetic Shop Modal (460 x 360)
	modalFrame = Instance.new("Frame")
	modalFrame.Name = "CosmeticShopModal"
	modalFrame:SetAttribute("FishnettShopWalletInHeader", true)
	modalFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	modalFrame.Position = UDim2.fromScale(0.5, 0.5)
	modalFrame.Size = UDim2.fromScale(0.92, 0.9)
	local modalBounds = Instance.new("UISizeConstraint")
	modalBounds.MaxSize = Vector2.new(444, 360)
	modalBounds.Parent = modalFrame
	modalFrame.BackgroundColor3 = HarborPanel
	modalFrame.BackgroundTransparency = 0
	modalFrame.Visible = false
	modalFrame.Parent = screenGui
	createCorner(modalFrame, UDim.new(0, 11))
	createStroke(modalFrame, HarborBorder, 0, 1)
	ShopTheme.WatchButtons(modalFrame)

	local headerTitle = Instance.new("TextLabel")
	headerTitle.Name = "TitleLabel"
	headerTitle.Position = UDim2.fromOffset(54, 12)
	headerTitle.Size = UDim2.new(1, -152, 0, 26)
	headerTitle.BackgroundTransparency = 1
	headerTitle.Font = Enum.Font.GothamBold
	headerTitle.TextSize = 19
	headerTitle.TextXAlignment = Enum.TextXAlignment.Left
	headerTitle.TextColor3 = HarborCream
	headerTitle.TextTruncate = Enum.TextTruncate.AtEnd
	headerTitle.Text = "Cosmetic Shop"
	headerTitle.Parent = modalFrame

	Glyphs.Tile(modalFrame, "Shop", UDim2.fromOffset(13, 14), 29)

	walletSummary = Instance.new("TextLabel")
	walletSummary.Name = "WalletSummary"
	walletSummary.Position = UDim2.fromOffset(54, 39)
	walletSummary.Size = UDim2.new(1, -152, 0, 16)
	walletSummary.BackgroundTransparency = 1
	walletSummary.Font = Enum.Font.GothamMedium
	walletSummary.TextSize = 11
	walletSummary.TextColor3 = HarborMuted
	walletSummary.TextXAlignment = Enum.TextXAlignment.Left
	walletSummary.TextTruncate = Enum.TextTruncate.AtEnd
	walletSummary.Parent = modalFrame

	local fairBadge = Instance.new("TextLabel")
	fairBadge.Name = "FairnessBadge"
	fairBadge.Position = UDim2.fromOffset(13, 56)
	fairBadge.Size = UDim2.new(1, -26, 0, 22)
	fairBadge.BackgroundColor3 = HarborCard
	fairBadge.Font = Enum.Font.GothamBold
	fairBadge.TextSize = 11
	fairBadge.TextColor3 = HarborMint
	fairBadge.Text = "Cosmetics only  ·  No stat boosts"
	fairBadge.Parent = modalFrame
	createCorner(fairBadge, UDim.new(0, 7))

	local closeBtn = Instance.new("TextButton")
	closeBtn.Name = "CloseButton"
	closeBtn.AnchorPoint = Vector2.new(1, 0)
	closeBtn.Position = UDim2.new(1, -14, 0, 6)
	closeBtn.Size = UDim2.fromOffset(63, 44)
	closeBtn.BackgroundTransparency = 1
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextSize = 14
	closeBtn.TextColor3 = ShopColors.Ink
	closeBtn.Text = ""
	closeBtn.Parent = modalFrame
	local closeFace = Instance.new("TextLabel")
	closeFace.Name = ShopTheme.ButtonFaceName
	closeFace.Position = UDim2.fromOffset(0, 8)
	closeFace.Size = UDim2.new(1, 0, 0, 28)
	closeFace.BackgroundColor3 = HarborCard
	closeFace.Text = "Close"
	closeFace.Font = Enum.Font.GothamBold
	closeFace.TextSize = 12
	closeFace.TextColor3 = HarborCream
	closeFace.Parent = closeBtn
	createCorner(closeFace, UDim.new(0, 7))
	createStroke(closeFace, HarborBorder, 0, 1)
	closeBtn.Activated:Connect(closeModal)
	ModalInput.Register(modalFrame, closeModal, closeBtn, true)

	local tabCount = #CosmeticsConfig.SLOTS
	local tabInset, tabGap = 13, 8
	local tabOffsets = (2 * tabInset + (tabCount - 1) * tabGap) / tabCount
	for idx, slot in ipairs(CosmeticsConfig.SLOTS) do
		local tabBtn = Instance.new("TextButton")
		tabBtn.Name = "Tab_" .. slot
		tabBtn.Position = UDim2.new((idx - 1) / tabCount, tabInset + (idx - 1) * (tabGap - tabOffsets), 0, 85)
		tabBtn.Size = UDim2.new(1 / tabCount, -tabOffsets, 0, 44)
		tabBtn.Font = Enum.Font.GothamBold
		tabBtn.TextSize = 12
		tabBtn.Text = CosmeticsConfig.SLOT_LABELS[slot]
		tabBtn.Parent = modalFrame
		createCorner(tabBtn, UDim.new(0, 8))
		tabButtons[slot] = tabBtn
		tabBtn.Activated:Connect(function()
			selectedTab = slot
			refreshModal()
		end)
	end

	listContainer = Instance.new("ScrollingFrame")
	listContainer.Name = "ItemsList"
	listContainer.Position = UDim2.fromOffset(12, 137)
	listContainer.Size = UDim2.new(1, -24, 1, -148)
	listContainer.BackgroundTransparency = 1
	listContainer.BorderSizePixel = 0
	listContainer.ScrollBarThickness = 5
	listContainer.AutomaticCanvasSize = Enum.AutomaticSize.Y
	listContainer.CanvasSize = UDim2.fromScale(0, 0)
	listContainer.Parent = modalFrame

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = listContainer

	toastFrame = Instance.new("Frame")
	toastFrame.Name = "CosmeticToast"
	toastFrame.AnchorPoint = Vector2.new(0.5, 0)
	toastFrame.Position = UDim2.new(0.5, 0, 0, 72)
	toastFrame.Size = UDim2.new(0.92, 0, 0, 38)
	local toastBounds = Instance.new("UISizeConstraint")
	toastBounds.MaxSize = Vector2.new(360, 38)
	toastBounds.Parent = toastFrame
	toastFrame.BackgroundColor3 = Color3.fromRGB(18, 26, 36)
	toastFrame.BackgroundTransparency = 0.08
	toastFrame.Visible = false
	toastFrame.Parent = screenGui
	createCorner(toastFrame, UDim.new(0, 12))
	createStroke(toastFrame, Color3.fromRGB(120, 210, 170), 0.45, 1)

	toastLabel = Instance.new("TextLabel")
	toastLabel.Name = "ToastLabel"
	toastLabel.Size = UDim2.fromScale(1, 1)
	toastLabel.BackgroundTransparency = 1
	toastLabel.Font = Enum.Font.GothamBold
	toastLabel.TextSize = 13
	toastLabel.TextColor3 = Color3.fromRGB(162, 240, 192)
	toastLabel.Text = ""
	toastLabel.Parent = toastFrame
end

function CosmeticShopUiController.Init(shopRemotes: CosmeticShopRemotes)
	if initialized then
		return
	end
	initialized = true
	remotes = shopRemotes

	buildGui()

	EconomyStateStore.Subscribe(function()
		refreshModal()
	end)

	EconomyStateStore.OnCosmeticActionResult(function(res: EconomyStateStore.CosmeticActionResultPayload)
		local spec = CosmeticsConfig.Get(res.cosmeticId)
		local itemName = if spec then spec.DisplayName else "Cosmetic"

		if res.action == "PromptPass" and res.ok and typeof(res.gamePassId) == "number" and res.gamePassId > 0 then
			pcall(function()
				MarketplaceService:PromptGamePassPurchase(localPlayer, res.gamePassId)
			end)
			return
		end

		if res.ok then
			if res.action == "Buy" then
				local suffix = if res.isMockRobux then " (Studio Mock)" else ""
				showToast("Unlocked & Equipped: " .. itemName .. suffix, false)
			elseif res.action == "Equip" then
				showToast("Equipped: " .. itemName, false)
			elseif res.action == "Unequip" then
				showToast("Unequipped cosmetic slot", false)
			end
			refreshModal()
		elseif res.errorCode then
			if res.errorCode == "INSUFFICIENT_COINS" then
				showToast("Not enough Coins for " .. itemName, true)
			elseif res.errorCode == "PASS_NOT_CONFIGURED" then
				showToast("Robux GamePass ID not published yet.", true)
			else
				showToast("Shop notice: " .. tostring(res.errorCode), true)
			end
		end
	end)

	Players.PlayerAdded:Connect(watchPlayerTitles)
	Players.PlayerRemoving:Connect(function(player: Player)
		local conns = playerConnections[player]
		if conns then
			for _, conn in ipairs(conns) do
				conn:Disconnect()
			end
			playerConnections[player] = nil
		end
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		watchPlayerTitles(player)
	end

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.Escape and modalFrame and modalFrame.Visible then
			if modalFrame then ModalInput.CloseIfActive(modalFrame, closeModal) end
		end
	end)

	RunService.Heartbeat:Connect(function()
		if toastFrame and toastFrame.Visible and os.clock() >= toastExpiry then
			toastFrame.Visible = false
		end
	end)
end

return CosmeticShopUiController
