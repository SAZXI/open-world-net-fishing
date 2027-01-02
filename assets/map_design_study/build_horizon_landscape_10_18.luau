--!strict
-- Studio Edit only. Reusable terrain surfaces and detail templates for Horizon.
local AssetService=game:GetService("AssetService")
local Storage=game:GetService("ServerStorage")
local V=Vector3.new
local old=workspace:FindFirstChild("HorizonTerrainNatural_10_16")
local backup=Storage:FindFirstChild("HorizonTerrainBackup_10_15")
assert(old and backup and not workspace:FindFirstChild("HorizonLandscape_10_18") and not backup:FindFirstChild("BeforeLandscape18"),"Missing or duplicate landscape")
local stage=Instance.new("Folder");stage.Name="LandscapeStage18";stage.Parent=Storage
local function folder(parent: Instance,name: string): Folder
 local f=Instance.new("Folder");f.Name=name;f.Parent=parent;return f
end
local function smooth(x: number): number
 x=math.clamp(x,0,1);return x*x*(3-2*x)
end
local function include(list: {Instance}): RaycastParams
 local p=RaycastParams.new();p.FilterType=Enum.RaycastFilterType.Include;p.FilterDescendantsInstances=list;return p
end
local function ground(rp: RaycastParams,x: number,z: number): RaycastResult?
 return workspace:Raycast(V(x,350,z),V(0,-500,0),rp)
end
type Spec={name:string,root:Instance,center:Vector3,lo:Vector2,hi:Vector2,palette:Color3,stone:Color3}
local sunny=workspace.SunnyIsland
local harbor=workspace.LanternHarbor
local specs: {Spec}={
 {name="SunnyIsland",root=sunny.Terrain,center=V(370,0,-460),lo=Vector2.new(-220,-740),hi=Vector2.new(950,-180),palette=Color3.fromRGB(110,139,78),stone=Color3.fromRGB(123,126,104)},
 {name="LanternHarbor",root=harbor.Terrain,center=V(-850,0,-1390),lo=Vector2.new(-1080,-1610),hi=Vector2.new(-600,-1180),palette=Color3.fromRGB(99,126,83),stone=Color3.fromRGB(102,115,108)},
}
local drift=workspace.OuterWaters.Driftshore
local driftGround: {Instance}={}
for _,p in drift:GetDescendants() do if p:IsA("BasePart") and (p.Name:match("^Driftshore_Land_") or p.Name:match("^Driftshore_Shore_")) then table.insert(driftGround,p) end end
local driftRoot=folder(stage,"DriftGroundFilter")
table.insert(specs,{name="Driftshore",root=drift,center=V(700,0,-2450),lo=Vector2.new(485,-2610),hi=Vector2.new(865,-2275),palette=Color3.fromRGB(147,148,91),stone=Color3.fromRGB(148,135,108)})
local protected: {BasePart}={}
for _,root in {sunny.Paths,sunny.Plots,sunny.Facilities,sunny.Docks,sunny.SpawnLocation,sunny.OldManBarnaby,sunny.RecordBoardPad,harbor.Trails,harbor.Landmarks,harbor.Arch,harbor.Docks,harbor.Facilities,harbor.HarborKeeperMira,harbor.RecordBoardPad,drift} do
 if root~=drift then
  if root:IsA("BasePart") then table.insert(protected,root) end
  for _,p in root:GetDescendants() do if p:IsA("BasePart") then table.insert(protected,p) end end
 end
end
local function maskAt(list: {BasePart},x:number,z:number):number
 local d=100
 for _,p in list do
  local q=p.CFrame:PointToObjectSpace(V(x,p.Position.Y,z))
  local a=math.max(0,math.abs(q.X)-p.Size.X/2)
  local b=math.max(0,math.abs(q.Z)-p.Size.Z/2)
  d=math.min(d,math.sqrt(a*a+b*b))
 end
 return smooth((d-3)/22)
end
local function makeSurface(spec: Spec)
 local rp=include(if spec.name=="Driftshore" then driftGround else {spec.root})
 local dest=folder(stage,spec.name)
 local nearby: {BasePart}={}
 for _,p in protected do
  if (Vector2.new(p.Position.X,p.Position.Z)-(spec.lo+spec.hi)/2).Magnitude < (spec.hi-spec.lo).Magnitude then table.insert(nearby,p) end
 end
 local function grass(h: RaycastResult?):boolean
  if not h then return false end
  local n=h.Instance.Name
  return n:match("^Grass_")~=nil or n:match("^Hill_")~=nil or n:match("^Summit_")~=nil or n:match("^Driftshore_Land_")~=nil
 end
 local size=96
 for x0=math.floor(spec.lo.X/size)*size,spec.hi.X,size do
  for z0=math.floor(spec.lo.Y/size)*size,spec.hi.Y,size do
   local tileList: {BasePart}={}
   for _,p in nearby do
    if math.abs(p.Position.X-x0-size/2)<size/2+p.Size.Magnitude/2+27 and math.abs(p.Position.Z-z0-size/2)<size/2+p.Size.Magnitude/2+27 then table.insert(tileList,p) end
   end
   local m=AssetService:CreateEditableMesh()
   assert(m,"EditableMesh allocation failed")
   local ids: {{number}}={};local valid: {{boolean}}={};local colors: {[number]: Color3}={}
   local origin=V(x0,0,z0)
   local faces=0
   for i=0,12 do
    local row: {number}={};local ok: {boolean}={}
    for j=0,12 do
     local x,z=x0+i*8,z0+j*8
     local h=ground(rp,x,z)
     local land=grass(h)
     local y=if h then h.Position.Y else -15
     local coast=1
     if land then
      for k=0,3 do
       local a=k*math.pi/2
       if not grass(ground(rp,x+math.cos(a)*12,z+math.sin(a)*12)) then coast=0 end
      end
     else coast=0 end
     local n=math.noise(x*.007,z*.007,4)
     local n2=math.noise(x*.021,z*.021,8)
     local ridge=1-math.abs(math.noise(x*.011+z*.004,z*.009,2))
     local rise=(1.1+5.2*smooth(n+.48)*ridge+1.1*n2)*coast*maskAt(tileList,x,z)
     local col=spec.palette:Lerp(spec.stone,math.clamp(n2*.13,0,.15))
     if h and h.Instance:IsA("BasePart") then col=h.Instance.Color:Lerp(col,.15) end
     local id=m:AddVertex(V(x,y+rise-.12,z)-origin)
     table.insert(row,id);table.insert(ok,land)
     colors[id]=col
    end
    ids[i+1]=row;valid[i+1]=ok
   end
   for i=1,12 do for j=1,12 do
    if valid[i][j] and valid[i+1][j] and valid[i][j+1] and valid[i+1][j+1] then
     local a,b,c,d=ids[i][j],ids[i+1][j],ids[i+1][j+1],ids[i][j+1]
     local f1=m:AddTriangle(a,c,b);local f2=m:AddTriangle(a,d,c)
     for f,vs in {[f1]={a,c,b},[f2]={a,d,c}} do
      local cs={}
      for _,v in vs do table.insert(cs,m:AddColor(colors[v],1)) end
      m:SetFaceColors(f,cs)
     end
     faces+=2
    end
   end end
   if faces>0 then
    local result,content=AssetService:CreateDataModelContentAsync(Content.fromObject(m))
    assert(result==Enum.CreateContentResult.Success,"Mesh storage failed")
    local p=AssetService:CreateMeshPartAsync(content,{CollisionFidelity=Enum.CollisionFidelity.Default})
    p.Name="Ground_"..x0.."_"..z0;p.CFrame=CFrame.new(origin);p.Color=Color3.new(1,1,1)
    p.Material=Enum.Material.Grass;p.Anchored=true;p.CanTouch=false;p.Parent=dest
   end
   m:Destroy()
   task.wait()
  end
 end
end
for _,spec in specs do makeSurface(spec) end
driftRoot:Destroy()
local saved=folder(backup,"BeforeLandscape18")
for _,spec in specs do
 local f=old:FindFirstChild(spec.name)
 if f then
  local hold=folder(saved,spec.name)
  for _,p in f:GetChildren() do if p.Name:match("^Ridge_") or p.Name:match("^SunnyConnectedRidge") then p.Parent=hold end end
 end
end
stage.Name="HorizonLandscape_10_18";stage.Parent=workspace
workspace.GlobalWind=V(5,0,2)
workspace.Terrain.Decoration=true
return {surface=stage:GetFullName(),backup=saved:GetFullName()}

