--!strict
-- Read-only Studio Edit sampler. Returns compact, terrain-aligned meadow rows.
return function(level:number,firstRow:number,lastRow:number):string
 assert(not game:GetService("RunService"):IsRunning())
 local island=workspace:WaitForChild("SunnyIsland")
 local terrain=island:WaitForChild("Terrain")
 local ray=RaycastParams.new()
 ray.FilterType=Enum.RaycastFilterType.Include;ray.FilterDescendantsInstances={terrain}
 local step=7.4*level
 local width=8.5*level
 local blocks:{[string]:{any}}={}
 local cell=32
 local function add(root:Instance,margin:number)
  local minX,minZ,maxX,maxZ=math.huge,math.huge,-math.huge,-math.huge
  local function part(p:BasePart)
   local cf,s=p.CFrame,p.Size/2
   local r,u,v=cf.RightVector,cf.UpVector,cf.LookVector
   local x=math.abs(r.X)*s.X+math.abs(u.X)*s.Y+math.abs(v.X)*s.Z
   local z=math.abs(r.Z)*s.X+math.abs(u.Z)*s.Y+math.abs(v.Z)*s.Z
   minX=math.min(minX,cf.X-x);maxX=math.max(maxX,cf.X+x)
   minZ=math.min(minZ,cf.Z-z);maxZ=math.max(maxZ,cf.Z+z)
  end
  if root:IsA("BasePart") then part(root) end
  for _,p in root:GetDescendants() do if p:IsA("BasePart") then part(p) end end
  if minX==math.huge then return end
  minX-=margin;minZ-=margin;maxX+=margin;maxZ+=margin
  -- Keep the orientation of individual path pieces. Their world-space boxes
  -- can cover large triangular areas of otherwise usable lawn.
  local b={minX,minZ,maxX,maxZ,part=if root:IsA("BasePart") then root else nil,margin=margin}
  for x=math.floor(minX/cell),math.floor(maxX/cell) do
   for z=math.floor(minZ/cell),math.floor(maxZ/cell) do
    local k=x..":"..z
    blocks[k]=blocks[k] or {};table.insert(blocks[k],b)
   end
  end
 end
 local margin=width*0.46
 for _,n in {"Paths","Plots","Facilities","Docks"} do
  local f=island:FindFirstChild(n)
  if f then for _,p in f:GetChildren() do add(p,margin+0.5) end end
 end
 local art=island:FindFirstChild("ArtDetails")
 if art then for _,n in {"Market","ShowcaseRims","TimberDocks","ShoreRocks"} do
  local f=art:FindFirstChild(n)
  if f then for _,p in f:GetChildren() do add(p,margin+0.5) end end
 end end
 for _,n in {"SpawnLocation","OldManBarnaby","RecordBoardPad"} do
  local p=island:FindFirstChild(n);if p then add(p,margin+0.5) end
 end
 -- Grass can overlap scenery. Excluding the bounding boxes of tree and rock
 -- groups leaves conspicuous rectangular clearings around their footprints.
 for _,n in {"IslandShops","BoatDocks"} do
  local f=workspace:FindFirstChild(n)
  if f then for _,p in f:GetChildren() do add(p,margin+0.5) end end
 end
 local function blocked(x:number,z:number):boolean
  local list=blocks[math.floor(x/cell)..":"..math.floor(z/cell)]
  if list then for _,b in list do
   if x>=b[1] and z>=b[2] and x<=b[3] and z<=b[4] then
    local p=b.part
    if not p then return true end
    local q=p.CFrame:PointToObjectSpace(Vector3.new(x,p.Position.Y,z))
    if math.abs(q.X)<=p.Size.X/2+b.margin and math.abs(q.Z)<=p.Size.Z/2+b.margin then return true end
   end
  end end
  return false
 end
 local function ground(x:number,z:number):RaycastResult?
  local h=workspace:Raycast(Vector3.new(x,55,z),Vector3.new(0,-80,0),ray)
  if not h or not h.Instance:IsA("BasePart") or h.Position.Y<1 or h.Normal.Y<0.9 then return nil end
  local c=h.Instance.Color
  if c.G<=c.R*1.04 then return nil end
  return h
 end
 local lines={}
 local maxI=math.floor(1170/step)
 for iz=firstRow,lastRow do
  for ix=0,maxI do
   local x=-210+ix*step+(iz%2)*step/2
   local z=-710+iz*step
   if x>960 or z> -190 or blocked(x,z) then continue end
   local h=ground(x,z)
   if not h then continue end
   local up=h.Normal
   local valid=true
   local d=width*0.39
   for _,dx in {-d,d} do for _,dz in {-d,d} do
    local c=ground(x+dx,z+dz)
    local expected=h.Position.Y-(up.X*dx+up.Z*dz)/up.Y
    if not c or math.abs(c.Position.Y-expected)>0.5*level then valid=false end
   end end
   if valid then
    table.insert(lines,string.format("{%d,%d,%d,%d,%d}",ix,iz,math.round(h.Position.Y*20),math.round(up.X*1000),math.round(up.Z*1000)))
   end
  end
  task.wait()
 end
 return table.concat(lines,",")
end
