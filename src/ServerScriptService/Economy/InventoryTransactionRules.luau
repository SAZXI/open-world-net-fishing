--!strict
-- Pure inventory transaction rules kept separate so their contracts can be tested without a live profile.

export type SaleSelection = {
	soldIndices: { [number]: boolean },
	soldCount: number,
	coinsEarned: number,
}

local InventoryTransactionRules = {}

-- Move the original entry only after all checks pass. This function never yields.
function InventoryTransactionRules.TransferFish(
 source: { any }, destination: { any }, uid: string, capacity: number
): (boolean,string?)
 if typeof(uid)~="string" or #uid==0 or #uid>64 then return false,"INVALID_UID" end
 if #destination>=capacity then return false,"DESTINATION_FULL" end
 for _,fish in destination do
  if fish.uid==uid then return false,"DUPLICATE_UID" end
 end
 for index,fish in source do
  if fish.uid==uid then
   table.insert(destination,table.remove(source,index))
   return true,nil
  end
 end
 return false,"FISH_NOT_FOUND"
end

local function normalizeValue(value: any): number
	if typeof(value) ~= "number" or value ~= value or math.abs(value) >= math.huge then
		return 0
	end
	return math.max(0, math.floor(value + 0.5))
end

function InventoryTransactionRules.NormalizeCoins(value: number): number
	return normalizeValue(value)
end

function InventoryTransactionRules.SelectFishForSale(
	fishList: { any },
	mode: string,
	fishUids: { string }?
): SaleSelection
	local soldIndices: { [number]: boolean } = {}
	local selectedUids: { [string]: boolean } = {}
	if mode == "Selected" and fishUids then
		for _, uid in ipairs(fishUids) do
			selectedUids[uid] = true
		end
	end

	local soldCount = 0
	local coinsEarned = 0
	for index, fish in ipairs(fishList) do
		local shouldSell = mode == "All" or (mode == "Selected" and selectedUids[fish.uid] == true)
		if shouldSell then
			soldIndices[index] = true
			soldCount += 1
			coinsEarned += normalizeValue(fish.value)
			if mode == "Selected" then
				selectedUids[fish.uid] = nil
			end
		end
	end

	return {
		soldIndices = soldIndices,
		soldCount = soldCount,
		coinsEarned = coinsEarned,
	}
end

return table.freeze(InventoryTransactionRules)
