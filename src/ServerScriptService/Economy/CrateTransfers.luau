--!strict
local CrateTransfers = {}
CrateTransfers.Capacity = 20

-- Both lists belong to the same server-owned profile. No yielding between checks and move.
function CrateTransfers.Move(source: { any }, destination: { any }, capacity: number, uid: string?): (boolean, string?)
	if typeof(uid) ~= "string" or #uid == 0 or #uid > 64 then return false, "INVALID_ID" end
	if #destination >= capacity then return false, "DESTINATION_FULL" end
	for index, fish in ipairs(source) do
		if fish.uid == uid then
			table.insert(destination, table.remove(source,index))
			return true, nil
		end
	end
	return false, "FISH_NOT_FOUND"
end

return table.freeze(CrateTransfers)
