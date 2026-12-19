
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
