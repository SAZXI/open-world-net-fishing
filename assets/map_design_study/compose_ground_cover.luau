--!strict
-- Studio Edit only. Compose the reference pass around existing trees and rock shelves.
-- Call with false to inspect the proposed sites, true to install with a reversible backup.
return function(apply:boolean):any
 local rs=game:GetService("RunService")
 local storage=game:GetService("ServerStorage")
 local tags=game:GetService("CollectionService")
 assert(not rs:IsRunning(),"Studio Edit only")
 assert(not storage:FindFirstChild("GroundCoverCompositionBackup"),"Composition backup already exists")
 local outer=workspace:WaitForChild("OuterWaters")
 local configs={
  {island=workspace:WaitForChild("SunnyIsland"),sites=6,reef=false},
  {island=workspace:WaitForChild("LanternHarbor"),sites=4,reef=false},
  {island=outer:WaitForChild("Driftshore"),sites=4,reef=false},
  {island=outer:WaitForChild("DeepReef"),sites=5,reef=true},
 }
 local grass=storage:WaitForChild("Grass Patch Mesh"):FindFirstChildWhichIsA("MeshPart",true)
 assert(grass,"Missing grass source")
 local plans={}
 for _,cfg in configs do
  local island=cfg.island
  local old=island:FindFirstChild("ReferenceGroundCover")
  assert(old,"Missing reference pass")
  local terrain=island:FindFirstChild("Terrain") or island
  local rp=RaycastParams.new()
  rp.FilterType=Enum.RaycastFilterType.Include;rp.FilterDescendantsInstances={terrain}
  local protected:{BasePart}={}
  local function collect(root:Instance)
   if root:IsA("BasePart") then table.insert(protected,root) end
   for _,p in root:GetDescendants() do if p:IsA("BasePart") then table.insert(protected,p) end end
  end
  for _,name in {"Paths","Plots","Facilities","Docks","ArtDetails","Trails","Landmarks","Arch","HarborDetails","SpawnLocation","OldManBarnaby","HarborKeeperMira","RecordBoardPad","DriftshoreDock","Driftshore_ShopPad","DeepRiftDock","DeepRift_ShopPad"} do
   local p=island:FindFirstChild(name);if p then collect(p) end
  end
  for _,name in {"IslandShops","BoatDocks"} do
   local p=workspace:FindFirstChild(name);if p then collect(p) end
  end
  local function ground(x:number,z:number,margin:number):RaycastResult?
   local hit=workspace:Raycast(Vector3.new(x,60,z),Vector3.new(0,-90,0),rp)
   if not hit or not hit.Instance:IsA("BasePart") or hit.Position.Y<0 or hit.Normal.Y<0.9 then return nil end
   if terrain==island and hit.Instance.Name~="GroundFacet" then return nil end
   if not cfg.reef and hit.Instance.Color.G<=hit.Instance.Color.R*1.04 then return nil end
   for _,p in protected do
    local q=p.CFrame:PointToObjectSpace(hit.Position)
    local s=p.Size/2
    if math.abs(q.X)<s.X+margin and math.abs(q.Y)<s.Y+7 and math.abs(q.Z)<s.Z+margin then return nil end
   end
   return hit
  end
  local rocks={}
  for _,p in old:GetChildren() do
   if p.Name=="ReferenceOutcrop" and p:IsA("Model") then table.insert(rocks,p) end
  end
  table.sort(rocks,function(a,b) return a:GetPivot().Position.X<b:GetPivot().Position.X end)
  assert(#rocks>0,"Missing rock templates")
  local trees={}
  local large=island:FindFirstChild("LargeTreeVariants")
  if large then for _,p in large:GetChildren() do
   local pivot=p:GetAttribute("WindPivot")
   if typeof(pivot)=="Vector3" then table.insert(trees,{pos=pivot,large=true}) end
  end end
  local short=island:FindFirstChild("ShortlistLandscape")
  if short then for _,p in short:GetChildren() do
   if p.Name=="KitTree" then
    local pivot=p:GetAttribute("WindPivot")
    if typeof(pivot)=="Vector3" then table.insert(trees,{pos=pivot,large=false}) end
   end
  end end
  table.sort(trees,function(a,b)
   if a.large~=b.large then return a.large end
   return a.pos.X<b.pos.X
  end)
  local sites={}
  local function farFromSites(p:Vector3,dist:number):boolean
   for _,s in sites do if (Vector2.new(s.center.X-p.X,s.center.Z-p.Z)).Magnitude<dist then return false end end
   return true
  end
  if cfg.reef then
   for _,rock in rocks do
    if #sites>=cfg.sites then break end
    local box=rock:GetBoundingBox()
    local hit=ground(box.X,box.Z,8)
    if hit and farFromSites(hit.Position,35) then
     table.insert(sites,{center=hit.Position,dir=Vector3.new(1,0,0),normal=hit.Normal,tree=nil,reef=true})
    end
   end
  else
   local mean=Vector3.zero
   for _,tree in trees do mean+=Vector3.new(tree.pos.X,0,tree.pos.Z) end
   if #trees>0 then mean/= #trees end
   for _,tree in trees do
    if #sites>=cfg.sites then break end
    local t=tree.pos
    if not farFromSites(t,48) then continue end
    -- Seek a clear, gently sloped shoulder beside the tree.
    local best=nil
    local bestScore=-math.huge
    local inland=Vector3.new(mean.X-t.X,0,mean.Z-t.Z)
    if inland.Magnitude>1 then inland=inland.Unit else inland=Vector3.xAxis end
    local preferred=CFrame.Angles(0,if #sites%2==0 then 0.55 else -0.55,0):VectorToWorldSpace(inland)
    for k=0,7 do
     local angle=k*math.pi/4
     local dir=Vector3.new(math.cos(angle),0,math.sin(angle))
     local pos=t+dir*(if tree.large then 15 else 11)
     local hit=ground(pos.X,pos.Z,10)
     if not hit then continue end
     local clear=true
     for _,other in trees do
      if (Vector2.new(other.pos.X-pos.X,other.pos.Z-pos.Z)).Magnitude<7 then clear=false;break end
     end
     if not clear then continue end
     local score=hit.Normal.Y*10-math.abs(hit.Position.Y-t.Y)*0.4
     -- Prefer the side away from the nearest protected route or facility.
     local near=100
     for _,p in protected do
      local d=(Vector2.new(p.Position.X-pos.X,p.Position.Z-pos.Z)).Magnitude
      if d<near then near=d end
     end
     score+=math.min(near,60)*0.04
     score+=dir:Dot(preferred)*2
     if score>bestScore then bestScore=score;best={center=hit.Position,dir=dir,normal=hit.Normal,tree=t,reef=false} end
    end
    if best then table.insert(sites,best) end
   end
  end
  table.insert(plans,{cfg=cfg,old=old,rocks=rocks,sites=sites,ground=ground})
  task.wait()
 end
 local report={}
 for _,plan in plans do
  local sites={}
  for _,s in plan.sites do table.insert(sites,tostring(s.center)) end
  report[plan.cfg.island.Name]={sites=sites,count=#sites}
 end
 if not apply then return report end
 local backup=Instance.new("Folder");backup.Name="GroundCoverCompositionBackup"
 for _,plan in plans do
  local root=Instance.new("Folder");root.Name="ReferenceGroundCover"
  local function rockAt(pos:Vector3,dir:Vector3,width:number,index:number)
   local src=plan.rocks[(index-1)%#plan.rocks+1]
   local p=src:Clone()
   local _,sz=p:GetBoundingBox()
   p:ScaleTo(p:GetScale()*width/math.max(sz.X,sz.Z))
   local box,size=p:GetBoundingBox()
   local yaw=math.atan2(-dir.Z,dir.X)
   p:PivotTo(CFrame.new(pos+Vector3.yAxis*(size.Y/2-math.min(1.2,size.Y*0.3)))*CFrame.Angles(0,yaw,0)*box:Inverse()*p:GetPivot())
   p.Name="ComposedRock";p.Parent=root
  end
  for i,site in plan.sites do
   local dir=site.dir
   local along=Vector3.new(-dir.Z,0,dir.X)
   local center=site.center
   rockAt(center,along,if site.reef then 14 else 11,i)
   for j,offset in {-7,6} do
    local q=center+along*offset+dir*(if j==1 then 2 else -2)
    local hit=plan.ground(q.X,q.Z,5)
    if hit then rockAt(hit.Position,along,if j==1 then 5.5 else 4,i+j) end
   end
   if not site.reef then
    -- Two staggered, overlapping bands curve from the rock toward its tree.
    for row=1,2 do
     for k=-2,2 do
      local bend=(k*k)*0.5
      local q=center+along*(k*3.0+(if row==2 then 1.5 else 0))-dir*(row*3.0+bend)
      local hit=plan.ground(q.X,q.Z,3.5)
      if not hit then continue end
      local p=grass:Clone()
      local w=if math.abs(k)==2 then 4.1 else 5.8
      p.Size=Vector3.new(w,0.9,w*0.9)
      local up=hit.Normal
      local right=(along-up*along:Dot(up)).Unit
      local back=right:Cross(up).Unit
      p.CFrame=CFrame.fromMatrix(hit.Position+up*(p.Size.Y/2-0.13),right,up,back)
      p.Name="FineGrassPatch"
      p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
      p.Color=Color3.fromRGB(106,139,55)
      p:SetAttribute("CreatorAssetId",6461638343)
      p:SetAttribute("ReferenceGrassPatch",true)
      p:SetAttribute("WindPivot",hit.Position-up*0.13)
      tags:AddTag(p,"HorizonWindGrass")
      p.Parent=root
     end
    end
   end
  end
  -- Keep the previous pass intact for restoration.
  local b=Instance.new("Folder");b.Name=plan.cfg.island.Name;b.Parent=backup
  for _,p in plan.old:GetDescendants() do
   if tags:HasTag(p,"HorizonWindGrass") then
    p:SetAttribute("CompositionBackupWindTag",true)
    tags:RemoveTag(p,"HorizonWindGrass")
   end
  end
  plan.old.Parent=b
  root.Parent=plan.cfg.island
  task.wait()
 end
 backup.Parent=storage
 return report
end
