--!strict
--[[
	Server-side Monetization & Fair Robux Store Framework:
	- Reconciles GamePass ownership via MarketplaceService.UserOwnsGamePassAsync on join.
	- Handles MarketplaceService.PromptGamePassPurchaseFinished and ProcessReceipt scaffold.
	- Supports safe Studio-only mock Robux purchases when GamePassId == 0 and ALLOW_STUDIO_MOCK_ROBUX == true.
	- Strictly rejects unconfigured GamePassId == 0 purchases in live production servers.
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CosmeticsConfig = require(Shared:WaitForChild("CosmeticsConfig"))

local PlayerInventoryService = require(script.Parent:WaitForChild("PlayerInventoryService"))

local MonetizationService = {}

local cosmeticResultRemote: RemoteEvent? = nil
local initialized = false

local function reconcilePlayerGamePasses(player: Player)
	for _, id in ipairs(CosmeticsConfig.Order) do
		local spec = CosmeticsConfig.Items[id]
		if spec and spec.Currency == "Robux" and spec.GamePassId > 0 then
			if not player.Parent then
				return
			end
			if not PlayerInventoryService.HasCosmetic(player, spec.Id) then
				local ok, ownsPass = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, spec.GamePassId)
				end)
				if ok and ownsPass and player.Parent then
					PlayerInventoryService.GrantCosmetic(player, spec.Id, false)
				end
			end
		end
	end
end

function MonetizationService.RequestRobuxCosmetic(
	player: Player,
	spec: CosmeticsConfig.CosmeticSpec
): (string, boolean, number?, boolean?, string?)
	if PlayerInventoryService.HasCosmetic(player, spec.Id) then
		return "Buy", false, nil, nil, "ALREADY_OWNED"
	end

	if spec.GamePassId > 0 then
		local ok, ownsPass = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, spec.GamePassId)
		end)
		if not PlayerInventoryService.IsProfileLoaded(player) then
			return "Buy", false, spec.GamePassId, false, "NO_PROFILE"
		end
		if ok and ownsPass then
			local granted, errCode = PlayerInventoryService.GrantCosmetic(player, spec.Id, true)
			return "Buy", granted, spec.GamePassId, false, errCode
		end
		return "PromptPass", true, spec.GamePassId, false, nil
	end

	if RunService:IsStudio() and CosmeticsConfig.ALLOW_STUDIO_MOCK_ROBUX then
		local granted, errCode = PlayerInventoryService.GrantCosmetic(player, spec.Id, true)
		return "Buy", granted, 0, true, errCode
	end

	return "Buy", false, nil, false, "PASS_NOT_CONFIGURED"
end

function MonetizationService.Init(cosmeticActionResultRemote: RemoteEvent)
	if initialized then
		return
	end
	initialized = true
	cosmeticResultRemote = cosmeticActionResultRemote

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, gamePassId: number, wasPurchased: boolean)
		if not wasPurchased or not player.Parent then
			return
		end
		local spec = CosmeticsConfig.GetByGamePassId(gamePassId)
		if not spec then
			return
		end
		local ok, errCode = PlayerInventoryService.GrantCosmetic(player, spec.Id, true)
		if cosmeticResultRemote then
			cosmeticResultRemote:FireClient(player, {
				action = "Buy",
				ok = ok,
				cosmeticId = spec.Id,
				slot = spec.Slot,
				gamePassId = gamePassId,
				errorCode = errCode,
			})
		end
	end)

	-- Scaffold ProcessReceipt for future Launch/Update 1 Developer Products
	MarketplaceService.ProcessReceipt = function(_receiptInfo)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	Players.PlayerAdded:Connect(function(player: Player)
		task.spawn(reconcilePlayerGamePasses, player)
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(reconcilePlayerGamePasses, player)
	end
end

return MonetizationService
