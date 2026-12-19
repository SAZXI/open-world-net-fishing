--!strict
-- Pure geometry audit. Pass the candidate layout, zone map and route planner.
-- The planner's water dependency must be a test double using the zone cutouts.
return function(layout: any, zones: any, planner: any)
	local result = { links = 0, courses = 0, docks = 0, failed = 0 }
	local ids = {"SunnyIsland","LanternHarbor","Driftshore","Bluewide","DeepReef","SunkenReach"}
	local function check(start: Vector3, route: {Vector3}?)
		if not route or #route == 0 then result.failed += 1; return end
		local last = start
		for _, p in route do
			-- A dock exit may start inside a padded obstacle. Its water
			-- clearance is checked by the planner's water dependency.
			if layout.IsClear(last,last) and not layout.IsClear(last,p) then result.failed += 1 end
			if not zones.IsWithinWorldBounds(p.X,p.Z) then result.failed += 1 end
			last = p
		end
	end
	for _, link in layout.Links do
		if layout.IsClear(layout.Waypoints[link[1]],layout.Waypoints[link[2]]) then
			result.links += 1
		else result.failed += 1 end
	end
	for _, start in layout.Waypoints do
		for _, id in ids do
			check(start, planner.PlanCourse(start,id,RaycastParams.new(),5))
			result.courses += 1
		end
	end
	for _, dock in layout.Docks do
		for _, id in ids do
			check(dock.Spawn, planner.PlanCourse(dock.Spawn,id,RaycastParams.new(),5))
			result.docks += 1
		end
	end
	return result
end
