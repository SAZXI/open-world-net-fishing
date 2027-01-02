--!strict
local BoatConfig = require(script.Parent:WaitForChild("BoatConfig"))
local Layout = require(script.Parent:WaitForChild("IslandTravelLayout"))
local Water = require(script.Parent:WaitForChild("OceanWaterQuery"))

local Planner = {}
local destinations = {
	SunnyIsland = "W1", LanternHarbor = "W2", Driftshore = "W3",
	DeepReef = "W4", SunkenReach = "W5", Bluewide = "W7",
}

local function flat(p: Vector3): Vector3
	return Vector3.new(p.X, 0, p.Z)
end

local function length(start: Vector3, points: { Vector3 }): number
	local total = 0
	local last = start
	for _, p in points do total += (p - last).Magnitude; last = p end
	return total
end

local function append(points: { Vector3 }, p: Vector3)
	if #points == 0 or (points[#points] - p).Magnitude > 0.01 then table.insert(points, p) end
end

local function openStart(start: Vector3, params: RaycastParams, clearance: number): Vector3?
	if Layout.IsClear(start, start) then return start end
	local candidates: { Vector3 } = {}
	for _, box in Layout.Obstacles do
		if start.X >= box.MinX and start.X <= box.MaxX and start.Z >= box.MinZ and start.Z <= box.MaxZ then
			local xs = { box.MinX - 35, box.MaxX + 35 }
			local zs = { box.MinZ - 35, box.MaxZ + 35 }
			for _, x in xs do table.insert(candidates, Vector3.new(x, 0, start.Z)) end
			for _, z in zs do table.insert(candidates, Vector3.new(start.X, 0, z)) end
			for _, x in xs do
				for _, z in zs do table.insert(candidates, Vector3.new(x, 0, z)) end
			end
		end
	end
	table.sort(candidates, function(a, b) return (a - start).Magnitude < (b - start).Magnitude end)
	for _, p in candidates do
		if Layout.IsClear(p, p) and Water.IsClearWaterSegment(start, p, params, clearance) then return p end
	end
	return nil
end

function Planner.PlanCourse(position: Vector3, destinationId: string, params: RaycastParams, clearance: number): { Vector3 }?
	local start = flat(position)
	local target = destinations[destinationId]
	if not target then
		local waypoint = BoatConfig.GetWaypoint(destinationId)
		if not waypoint then
			return nil
		end
		local entry = openStart(start, params, clearance)
		if not entry then
			return nil
		end
		local goal = flat(waypoint.Position)
		local route = Layout.PlanRoute(entry, goal)
		if not route then
			return nil
		end
		local result: { Vector3 } = {}
		if (entry - start).Magnitude > 0.01 then
			append(result, entry)
		end
		for _, p in route do
			append(result, p)
		end
		return result
	end
	local entry = openStart(start, params, clearance)
	if not entry then return nil end
	local nodes = Layout.Waypoints :: { [string]: Vector3 }
	local distance: { [string]: number } = {}
	local previous: { [string]: string } = {}
	local entryRoutes: { [string]: { Vector3 } } = {}
	-- Seed the network with direct approaches. Use the visibility graph only
	-- when the boat cannot see any network node from its current position.
	for id, point in nodes do
		if Layout.IsClear(entry, point) then
			distance[id] = (point - entry).Magnitude
			entryRoutes[id] = { point }
		end
	end
	if next(distance) == nil then
		local route = Layout.PlanRoute(entry, nodes[target])
		if not route then return nil end
		distance[target] = length(entry, route)
		entryRoutes[target] = route
	end
	local used: { [string]: boolean } = {}
	for _ in nodes do
		local current: string? = nil
		local best = math.huge
		for id, d in distance do
			if not used[id] and d < best then current = id; best = d end
		end
		if not current then
			local route = Layout.PlanRoute(entry, nodes[target])
			if not route then return nil end
			local result: { Vector3 } = {}
			if (entry - start).Magnitude > 0.01 then append(result, entry) end
			for _, p in route do append(result, p) end
			return result
		end
		if current == target then
			local chain: { string } = { current }
			while previous[current] do
				current = previous[current]
				table.insert(chain, 1, current)
			end
			local result: { Vector3 } = {}
			if (entry - start).Magnitude > 0.01 then append(result, entry) end
			for _, p in entryRoutes[chain[1]] do append(result, p) end
			for i = 2, #chain do append(result, nodes[chain[i]]) end
			return result
		end
		used[current] = true
		for _, link in Layout.Links do
			local neighbor = if link[1] == current then link[2] elseif link[2] == current then link[1] else nil
			if neighbor and not used[neighbor] and Layout.IsClear(nodes[current], nodes[neighbor]) then
				local d = best + (nodes[current] - nodes[neighbor]).Magnitude
				if d < (distance[neighbor] or math.huge) then
					distance[neighbor] = d
					previous[neighbor] = current
				end
			end
		end
	end
	return nil
end

return table.freeze(Planner)
