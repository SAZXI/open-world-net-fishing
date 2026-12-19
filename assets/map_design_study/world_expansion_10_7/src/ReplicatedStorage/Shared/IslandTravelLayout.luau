--!strict
-- Proposed Step 10.2 layout. Install only with the matching world geometry.
local Layout = {}
Layout.Shops = {
	SunnyIsland = { Interaction = Vector3.new(482, 5, -564.5), Arrival = Vector3.new(482, 6.5, -568), NetZoneIds = { "SunnyIsland" } },
	LanternHarbor = { Interaction = Vector3.new(-765, 5, -1355), Arrival = Vector3.new(-765, 6.5, -1359), NetZoneIds = { "LanternHarbor" } },
	Driftshore = { Interaction = Vector3.new(732, 5, -2390), Arrival = Vector3.new(736, 6.5, -2390), NetZoneIds = { "Driftshore", "Bluewide" } },
	DeepReef = { Interaction = Vector3.new(-869.5, 5, -4050), Arrival = Vector3.new(-873, 6.5, -4050), NetZoneIds = { "DeepReef" } },
	SunkenReach = { Interaction = Vector3.new(1215.112, 5, -5603.843), Arrival = Vector3.new(1212.787, 6.5, -5607.098), NetZoneIds = { "SunkenReach" } },
}
Layout.Docks = {
	SunnyIsland = { Deck = Vector3.new(605, 2.65, -634.5), Spawn = Vector3.new(605, 0, -700), Heading = Vector3.new(0, 0, -1), Exit = Vector3.new(605, 0, -755), FastTravel = true },
	LanternHarbor = { Deck = Vector3.new(-680, 2.65, -1365), Spawn = Vector3.new(-624, 0, -1365), Heading = Vector3.new(1, 0, 0), Exit = Vector3.new(-550, 0, -1365), FastTravel = true },
	Driftshore = { Deck = Vector3.new(875, 2.7, -2390), Spawn = Vector3.new(903, 0, -2390), Heading = Vector3.new(1, 0, 0), Exit = Vector3.new(925, 0, -2390), FastTravel = false },
	DeepReef = { Deck = Vector3.new(-905, 2.7, -4050), Spawn = Vector3.new(-934, 0, -4050), Heading = Vector3.new(-1, 0, 0), Exit = Vector3.new(-950, 0, -4050), FastTravel = false },
	SunkenReach = { Deck = Vector3.new(1310, 2.7, -5555), Spawn = Vector3.new(1340, 0, -5555), Heading = Vector3.new(1, 0, 0), Exit = Vector3.new(1450, 0, -5555), FastTravel = false },
}
Layout.Waypoints = {
	W1 = Vector3.new(450, 0, -990),
	W2 = Vector3.new(-300, 0, -1395),
	W3 = Vector3.new(210, 0, -2430),
	W4 = Vector3.new(-300, 0, -4050),
	W5 = Vector3.new(1200, 0, -5040),
	W6 = Vector3.new(675, 0, -1725),
	W7 = Vector3.new(2475, 0, -2925),
}
Layout.Links = {
	{ "W1", "W2" },
	{ "W2", "W3" },
	{ "W3", "W4" },
	{ "W4", "W5" },
	{ "W3", "W6" },
	{ "W6", "W7" },
	{ "W7", "W5" },
}
Layout.Obstacles = {
	{ Id = "SunnyIsland", MinX = -224, MaxX = 974, MinZ = -716, MaxZ = -187 },
	{ Id = "LanternHarbor", MinX = -1055, MaxX = -585, MinZ = -1600, MaxZ = -1190 },
	{ Id = "Driftshore", MinX = 490, MaxX = 870, MinZ = -2600, MaxZ = -2265 },
	{ Id = "DeepReef", MinX = -908, MaxX = -714, MinZ = -4137, MaxZ = -3963 },
	{ Id = "SunkenReach", MinX = 985, MaxX = 1415, MinZ = -5835, MaxZ = -5440 },
}

-- Include the dock structures in the padded sailing obstacles.
for _, box in {
 {Id="SunnyDock",MinX=589,MaxX=621,MinZ=-672,MaxZ=-597},
 {Id="HarborDock",MinX=-696,MaxX=-640,MinZ=-1406,MaxZ=-1324},
 {Id="DriftDock",MinX=859,MaxX=891,MinZ=-2424,MaxZ=-2356},
 {Id="DeepDock",MinX=-921,MaxX=-889,MinZ=-4078,MaxZ=-4022},
 {Id="SunkenDock",MinX=1294,MaxX=1326,MinZ=-5589,MaxZ=-5521},
} do table.insert(Layout.Obstacles, box) end

export type Obstacle = { Id: string, MinX: number, MaxX: number, MinZ: number, MaxZ: number }

local function intersects(a: Vector3, b: Vector3, box: Obstacle): boolean
 local lo,hi=0,1
 for _,axis in { {a.X,b.X,box.MinX,box.MaxX}, {a.Z,b.Z,box.MinZ,box.MaxZ} } do
  local start,finish,minimum,maximum=axis[1],axis[2],axis[3],axis[4]
  local delta=finish-start
  if math.abs(delta)<1e-8 then
   if start<minimum or start>maximum then return false end
  else
   local t1,t2=(minimum-start)/delta,(maximum-start)/delta
   lo=math.max(lo,math.min(t1,t2));hi=math.min(hi,math.max(t1,t2))
   if lo>hi then return false end
  end
 end
 return true
end

function Layout.IsClear(a: Vector3,b: Vector3): boolean
 for _,box in Layout.Obstacles do
  if intersects(a,b,box) then return false end
 end
 return true
end

-- Returns nil when either endpoint lies inside a padded obstacle.
-- A caller near a dock must first obtain a safe water exit point.
function Layout.PlanRoute(start: Vector3,goal: Vector3): { Vector3 }?
 local function finite(v: Vector3): boolean
  return v.X==v.X and v.Z==v.Z and v.X>=-1950 and v.X<=4050 and v.Z>=-6780 and v.Z<=420
 end
 if not finite(start) or not finite(goal) then return nil end
 local a,b=Vector3.new(start.X,0,start.Z),Vector3.new(goal.X,0,goal.Z)
 if not Layout.IsClear(a,a) or not Layout.IsClear(b,b) then return nil end
 if Layout.IsClear(a,b) then return {b} end
 local nodes: { Vector3 }={a,b}
 for _,box in Layout.Obstacles do
  for _,x in {box.MinX-35,box.MaxX+35} do
   for _,z in {box.MinZ-35,box.MaxZ+35} do
    local p=Vector3.new(x,0,z)
    if Layout.IsClear(p,p) then table.insert(nodes,p) end
   end
  end
 end
 local dist: { [number]: number }={[1]=0}
 local previous: { [number]: number }={}
 local used: { [number]: boolean }={}
 for _=1,#nodes do
  local current=0
  local best=math.huge
  for i=1,#nodes do
   local d=dist[i] or math.huge
   if not used[i] and d<best then current=i;best=d end
  end
  if current==0 then return nil end
  if current==2 then
   local result: { Vector3 }={nodes[2]}
   local i=2
   while i~=1 do
    i=previous[i]
    if i~=1 then table.insert(result,1,nodes[i]) end
   end
   return result
  end
  used[current]=true
  for i=1,#nodes do
   if not used[i] and Layout.IsClear(nodes[current],nodes[i]) then
    local d=best+(nodes[current]-nodes[i]).Magnitude
    if d<(dist[i] or math.huge) then dist[i]=d;previous[i]=current end
   end
  end
 end
 return nil
end

-- The initial exit leg is authored for each dock and checked against staged
-- geometry separately. Dynamic obstacles and actual steering still need testing.
function Layout.PlanDockRoute(dockId: string,goal: Vector3): { Vector3 }?
 local dock=(Layout.Docks :: { [string]: { Exit: Vector3 } })[dockId]
 if not dock then return nil end
 local route=Layout.PlanRoute(dock.Exit,goal)
 if not route then return nil end
 table.insert(route,1,dock.Exit)
 return route
end

return table.freeze(Layout)
