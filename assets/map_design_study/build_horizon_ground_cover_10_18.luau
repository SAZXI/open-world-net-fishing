--!strict
-- Studio Edit only. Reuse three grass variants and two stone variants.
local AssetService=game:GetService("AssetService")
local CollectionService=game:GetService("CollectionService")
local Storage=game:GetService("ServerStorage")
local world=workspace:FindFirstChild("HorizonLandscape_10_18")
assert(world and not world:FindFirstChild("GroundCover"),"Landscape missing or cover already placed")
local rng=Random.new(1818)
local templates=Instance.new("Folder");templates.Name="HorizonCoverTemplates18";templates.Parent=Storage
local cover=Instance.new("Folder");cover.Name="GroundCover";cover.Parent=world
local function make(name:string,stone:boolean,variant:number):MeshPart
 local m=AssetService:CreateEditableMesh();assert(m)
 local function face(a:number,b:number,c:number,col:Color3)
  local f=m:AddTriangle(a,b,c);local k=m:AddColor(col,1);m:SetFaceColors(f,{k,k,k})
 end
 if not stone then
  local base=Color3.fromRGB(75+variant*4,105+variant*4,54)
  local tip=Color3.fromRGB(129+variant*4,151+variant*3,76)
  for i=1,9 do
   local a=i*2.39996+variant
   local dir=Vector3.new(math.cos(a),0,math.sin(a))
   local side=Vector3.new(-dir.Z,0,dir.X)
   local root=dir*rng:NextNumber(.04,.26)
   local h=rng:NextNumber(.48,1.08)*(1+variant*.09)
   local mid=root+dir*.19+Vector3.new(0,h*.6,0)
   local top=root+dir*rng:NextNumber(.3,.55)+Vector3.new(0,h,0)
   local p=m:AddVertex(root-side*.075);local q=m:AddVertex(root+side*.075)
   local r=m:AddVertex(mid+side*.045);local s=m:AddVertex(mid-side*.045);local t=m:AddVertex(top)
   face(p,q,r,base);face(p,r,s,base:Lerp(tip,.35));face(s,r,t,tip)
  end
 else
  local rings: {{number}}={}
  for j=1,3 do
   local row: {number}={}
   for i=1,7 do
    local a=i*math.pi*2/7
    local r=({.68,.76,.34})[j]*rng:NextNumber(.85,1.15)
    table.insert(row,m:AddVertex(Vector3.new(math.cos(a)*r,({0,.38,.69})[j]*rng:NextNumber(.85,1.1),math.sin(a)*r*.8)))
   end
   rings[j]=row
  end
  local c=Color3.fromRGB(112+variant*6,119+variant*4,102+variant*5)
  for j=1,2 do for i=1,7 do
   local n=i%7+1
   face(rings[j][i],rings[j+1][i],rings[j+1][n],c)
   face(rings[j][i],rings[j+1][n],rings[j][n],c:Lerp(Color3.fromRGB(140,142,120),.15))
  end end
  for i=2,6 do face(rings[3][1],rings[3][i+1],rings[3][i],c) end
 end
 local result,content=AssetService:CreateDataModelContentAsync(Content.fromObject(m));assert(result==Enum.CreateContentResult.Success)
 local p=AssetService:CreateMeshPartAsync(content)
 p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.DoubleSided=true
 p.Material=Enum.Material.SmoothPlastic;p.Parent=templates;m:Destroy();return p
end
local grass={make("GrassA",false,1),make("GrassB",false,2),make("GrassC",false,3)}
local stones={make("StoneA",true,1),make("StoneB",true,2)}
local configs={
 {name="SunnyIsland",root=workspace.SunnyIsland.Terrain,lo=Vector2.new(-200,-720),hi=Vector2.new(940,-190),n=300},
 {name="LanternHarbor",root=workspace.LanternHarbor.Terrain,lo=Vector2.new(-1070,-1600),hi=Vector2.new(-610,-1190),n=120},
 {name="Driftshore",root=workspace.OuterWaters.Driftshore,lo=Vector2.new(490,-2610),hi=Vector2.new(860,-2280),n=75},
}
for _,cfg in configs do
 local f=Instance.new("Folder");f.Name=cfg.name;f.Parent=cover
 local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include
 rp.FilterDescendantsInstances={cfg.root,world:FindFirstChild(cfg.name) :: Instance,workspace.HorizonTerrainNatural_10_16:FindFirstChild(cfg.name) :: Instance}
 for _=1,cfg.n do
  local x=rng:NextNumber(cfg.lo.X,cfg.hi.X);local z=rng:NextNumber(cfg.lo.Y,cfg.hi.Y)
  local cluster=if rng:NextNumber()<.13 then stones else grass
  for k=1,rng:NextInteger(2,5) do
   local xx=x+rng:NextNumber(-4,4);local zz=z+rng:NextNumber(-4,4)
   local h=workspace:Raycast(Vector3.new(xx,350,zz),Vector3.new(0,-500,0),rp)
   if h and (h.Instance.Name:match("^Grass_") or h.Instance.Name:match("^Hill_") or h.Instance.Name:match("^Driftshore_Land_") or h.Instance.Name:match("^Ground_") or h.Instance.Name=="SunnyConnectedRidge") then
    local check=workspace:Raycast(Vector3.new(xx,350,zz),Vector3.new(0,-500,0))
    if check and (check.Instance==h.Instance or check.Position.Y<=h.Position.Y+.45) then
     local p=cluster[rng:NextInteger(1,#cluster)]:Clone()
     local scale=rng:NextNumber(.65,if cluster==stones then 2.2 else 1.4)
     p.Size=p.Size*scale
     p.CFrame=CFrame.new(xx,h.Position.Y-.08+p.Size.Y/2,zz)*CFrame.Angles(0,rng:NextNumber(0,math.pi*2),0)
     p.Parent=f
     if cluster==grass then
      p:SetAttribute("WindPivot",Vector3.new(xx,h.Position.Y-.08,zz))
      CollectionService:AddTag(p,"HorizonWindGrass")
     end
    end
   end
  end
 end
 task.wait()
end
local pines=workspace.SunnyIsland:FindFirstChild("ApprovedCoastalPines")
if pines then for _,p in pines:GetChildren() do if p:IsA("BasePart") then
 p:SetAttribute("WindPivot",p.Position-Vector3.new(0,8*p.Size.Y/17.54671,0))
 CollectionService:AddTag(p,"HorizonWindTree")
end end end
local palms=workspace.SunnyIsland.ArtDetails:FindFirstChild("CoastalPalms")
if palms then for _,g in palms:GetChildren() do
 local sum=Vector3.zero;local n=0
 for _,p in g:GetDescendants() do if p:IsA("BasePart") and p.Name=="Frond" then sum+=p.Position;n+=1 end end
 if n>0 then g:SetAttribute("WindPivot",sum/n);CollectionService:AddTag(g,"HorizonWindCrown") end
end end
return {cover=#cover:GetDescendants(),templates=#templates:GetChildren()}

