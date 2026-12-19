--!strict
-- Proposed Step 10.2 layout. Install only with the matching world geometry.
local Layout = {}
Layout.Shops = {
	SunnyIsland = { Interaction = Vector3.new(357, 5, -429.5), Arrival = Vector3.new(357, 6.5, -433), NetZoneIds = { "SunnyIsland" } },
	LanternHarbor = { Interaction = Vector3.new(-485, 5, -890), Arrival = Vector3.new(-485, 6.5, -894), NetZoneIds = { "LanternHarbor" } },
	Driftshore = { Interaction = Vector3.new(507, 5, -1580), Arrival = Vector3.new(511, 6.5, -1580), NetZoneIds = { "Driftshore", "Bluewide" } },
	DeepReef = { Interaction = Vector3.new(-599.5, 5, -2700), Arrival = Vector3.new(-603, 6.5, -2700), NetZoneIds = { "DeepReef" } },
	SunkenReach = { Interaction = Vector3.new(815.112, 5, -3728.843), Arrival = Vector3.new(812.787, 6.5, -3732.098), NetZoneIds = { "SunkenReach" } },
}
Layout.Docks = {
	SunnyIsland = { Deck = Vector3.new(480, 2.65, -499.5), Spawn = Vector3.new(480, 0, -565), Heading = Vector3.new(0, 0, -1), Exit = Vector3.new(480, 0, -620), FastTravel = true },
	LanternHarbor = { Deck = Vector3.new(-400, 2.65, -900), Spawn = Vector3.new(-344, 0, -900), Heading = Vector3.new(1, 0, 0), Exit = Vector3.new(-270, 0, -900), FastTravel = true },
	Driftshore = { Deck = Vector3.new(650, 2.7, -1580), Spawn = Vector3.new(678, 0, -1580), Heading = Vector3.new(1, 0, 0), Exit = Vector3.new(700, 0, -1580), FastTravel = false },
	DeepReef = { Deck = Vector3.new(-635, 2.7, -2700), Spawn = Vector3.new(-664, 0, -2700), Heading = Vector3.new(-1, 0, 0), Exit = Vector3.new(-680, 0, -2700), FastTravel = false },
	SunkenReach = { Deck = Vector3.new(910, 2.7, -3680), Spawn = Vector3.new(940, 0, -3680), Heading = Vector3.new(1, 0, 0), Exit = Vector3.new(1050, 0, -3680), FastTravel = false },
}
Layout.Waypoints = {
	W1 = Vector3.new(300, 0, -660),
	W2 = Vector3.new(-200, 0, -930),
	W3 = Vector3.new(140, 0, -1620),
	W4 = Vector3.new(-200, 0, -2700),
	W5 = Vector3.new(800, 0, -3360),
	W6 = Vector3.new(450, 0, -1150),
	W7 = Vector3.new(1650, 0, -1950),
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
	{ Id = "SunnyIsland", MinX = -349, MaxX = 849, MinZ = -581, MaxZ = -52 },
	{ Id = "LanternHarbor", MinX = -775, MaxX = -305, MinZ = -1135, MaxZ = -725 },
	{ Id = "Driftshore", MinX = 265, MaxX = 645, MinZ = -1790, MaxZ = -1455 },
	{ Id = "DeepReef", MinX = -638, MaxX = -444, MinZ = -2787, MaxZ = -2613 },
	{ Id = "SunkenReach", MinX = 585, MaxX = 1015, MinZ = -3960, MaxZ = -3565 },
}

-- Include the dock structures in the padded sailing obstacles.
for _, box in {
 {Id="SunnyDock",MinX=464,MaxX=496,MinZ=-537,MaxZ=-462},
 {Id="HarborDock",MinX=-416,MaxX=-360,MinZ=-941,MaxZ=-859},
 {Id="DriftDock",MinX=634,MaxX=666,MinZ=-1614,MaxZ=-1546},
 {Id="DeepDock",MinX=-651,MaxX=-619,MinZ=-2728,MaxZ=-2672},
 {Id="SunkenDock",MinX=894,MaxX=926,MinZ=-3714,MaxZ=-3646},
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
  return v.X==v.X and v.Z==v.Z and v.X>=-1300 and v.X<=2700 and v.Z>=-4520 and v.Z<=280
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
