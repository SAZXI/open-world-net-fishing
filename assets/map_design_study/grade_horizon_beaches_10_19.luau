--!strict
-- Studio Edit only. Replace coastal visual slopes with graded sand.
local A=game:GetService("AssetService")
local world=workspace:FindFirstChild("HorizonLandscape_10_18")
local old=workspace:FindFirstChild("HorizonTerrainNatural_10_16")
local backup=game:GetService("ServerStorage").HorizonTerrainBackup_10_15
assert(world and old and not backup:FindFirstChild("BeforeBeach19"))
local hold=Instance.new("Folder");hold.Name="BeforeBeach19";hold.Parent=backup
local drift: {Instance}={}
for _,p in workspace.OuterWaters.Driftshore:GetDescendants() do
 if p:IsA("BasePart") and (p.Name:match("^Driftshore_Land_") or p.Name:match("^Driftshore_Shore_")) then table.insert(drift,p) end
end
local configs={{"SunnyIsland",Vector3.new(370,0,-460),650,{workspace.SunnyIsland.Terrain}},
 {"LanternHarbor",Vector3.new(-850,0,-1390),320,{workspace.LanternHarbor.Terrain}},
 {"Driftshore",Vector3.new(700,0,-2450),260,drift}}
for _,cfg in configs do
 local name,center,radius,list=cfg[1],cfg[2],cfg[3],cfg[4]
 local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include;rp.FilterDescendantsInstances=list
 local function sample(x:number,z:number):number?
  local h=workspace:Raycast(Vector3.new(x,350,z),Vector3.new(0,-500,0),rp)
  return if h then h.Position.Y else nil
 end
 local edges={}
 for i=0,95 do
  local a=i*math.pi*2/96;local d=Vector3.new(math.cos(a),0,math.sin(a))
  local r=radius
  while r>0 do
   local y=sample(center.X+d.X*r,center.Z+d.Z*r)
   if y and y>-.5 then break end
   r-=4
  end
  edges[i+1]={r,d}
 end
 for start=1,96,8 do
  local m=A:CreateEditableMesh();assert(m)
  local rows={}
  local colors={Color3.fromRGB(195,177,135),Color3.fromRGB(189,169,128),Color3.fromRGB(166,150,115),Color3.fromRGB(147,135,107),Color3.fromRGB(132,127,104),Color3.fromRGB(117,119,99)}
  for j=0,8 do
   local idx=(start+j-1)%96+1
   local e=edges[idx];local r,d=e[1],e[2]
   local w=20+4*math.sin(idx*.63)+2*math.cos(idx*1.3)
   local row={}
   for k=1,6 do
    local rr=r+({-10,-1,6,13,23,38})[k]
    local x,z=center.X+d.X*rr,center.Z+d.Z*rr
    local y=if k==1 then (sample(x,z) or 2.3)-.12 elseif k==2 then (sample(x,z) or 2.3)-.08 elseif k==3 then .65 elseif k==4 then -1.8 elseif k==5 then -6 else -15
    row[k]=m:AddVertex(Vector3.new(x,y,z)-center)
   end
   rows[j+1]=row
  end
  for j=1,8 do
   if math.abs(edges[(start+j-2)%96+1][1]-edges[(start+j-1)%96+1][1])<24 then
    for k=1,5 do
     for _,v in {{rows[j][k],rows[j+1][k],rows[j+1][k+1]},{rows[j][k],rows[j+1][k+1],rows[j][k+1]}} do
      local a,b,c=m:GetPosition(v[1]),m:GetPosition(v[2]),m:GetPosition(v[3])
      if (b-a):Cross(c-a).Y<0 then v[2],v[3]=v[3],v[2] end
      local f=m:AddTriangle(v[1],v[2],v[3])
      local ids={}
      for _,id in v do
       local col=if id==rows[j][k] or id==rows[j+1][k] then colors[k] else colors[k+1]
       table.insert(ids,m:AddColor(col,1))
      end
      m:SetFaceColors(f,ids)
     end
    end
   end
  end
  local result,content=A:CreateDataModelContentAsync(Content.fromObject(m));assert(result==Enum.CreateContentResult.Success)
  local p=A:CreateMeshPartAsync(content);p.Name="Beach19_"..start;p.CFrame=CFrame.new(center);p.Color=Color3.new(1,1,1)
  p.Material=Enum.Material.Sand;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.DoubleSided=true
  p.Parent=world:FindFirstChild(name)
  m:Destroy()
 end
 local f=world:FindFirstChild(name)
 if f then
  local h=Instance.new("Folder");h.Name=name;h.Parent=hold
  for _,p in f:GetChildren() do if p.Name:match("^Beach18_") then p.Parent=h end end
 end
 task.wait()
end
return hold:GetFullName()

