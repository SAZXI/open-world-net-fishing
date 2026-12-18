--!strict
-- Select visual previews without changing the order or contents of awarded catches.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FishConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FishConfig"))

export type Entry = { fishId: string, mutations: { string } }
local HaulPreviewSelection = {}

function HaulPreviewSelection.Select(entries: { Entry }, limit: number): { Entry }
	local ranked: { { entry: Entry, rank: number, mutations: number, index: number } } = {}
	for index, entry in ipairs(entries) do
		local spec = FishConfig.Get(entry.fishId)
		if spec then
			table.insert(ranked, { entry = entry, rank = spec.RarityRank, mutations = #entry.mutations, index = index })
		end
	end
	table.sort(ranked, function(a, b)
		if a.rank ~= b.rank then return a.rank > b.rank end
		if a.mutations ~= b.mutations then return a.mutations > b.mutations end
		return a.index < b.index
	end)
	local selected: { Entry } = {}
	for i = 1, math.min(#ranked, math.max(0, math.floor(limit))) do
		table.insert(selected, ranked[i].entry)
	end
	return selected
end

return HaulPreviewSelection
