--!strict
-- Studio Edit. Dress the land added to the broad Deep Rift coastline.
local storage=game:GetService("ServerStorage")
local tags=game:GetService("CollectionService")
local kit=storage.NativeVegetationKit
local ground=workspace.OuterWaters.DeepReef.RiftTerrain
local parent=workspace.ApprovedLandscapeDetails
assert(not parent:FindFirstChild("RiftInterior"))
local folder=Instance.new("Folder");folder.Name="RiftInterior";folder.Parent=parent
local ray=RaycastParams.new()
ray.FilterType=Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances={ground}
local rng=Random.new(512904)
local trees={"Coastal Pine","Broad Pine","Wind Pine","Young Pine"}
local grasses={"Meadow Grass","Coastal Grass","Wind Grass"}
local rocks={"Coastal Rock","Sandstone Shelf","Split Outcrop"}
local occupied:{Vector2}={}
local function sample(x:number,z:number):RaycastResult?
 if (Vector2.new(x,z)-Vector2.new(-884,-4050)).Magnitude<65 then return nil end
 local h=workspace:Raycast(Vector3.new(x,60,z),Vector3.new(0,-120,0),ray)
 if not h or h.Position.Y<2.8 or h.Normal.Y<.92 then return nil end
 return h
end
local function free(x:number,z:number,d:number):boolean
 local p=Vector2.new(x,z)
 for _,q in occupied do if (p-q).Magnitude<d then return false end end
 return true
end
local function place(h:RaycastResult,choices:{string},kind:string,scale:number)
 local src=kit:FindFirstChild(choices[rng:NextInteger(1,#choices)])
 assert(src and src:IsA("BasePart"))
 local p=src:Clone()
 p.Size=src.Size*scale;p.Anchored=true
 p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
 local bury=if kind=="tree" then .3 elseif kind=="grass" then .12 else p.Size.Y*.35
 local base=h.Position-Vector3.yAxis*bury
 p.CFrame=CFrame.new(base+Vector3.yAxis*p.Size.Y/2)*CFrame.Angles(0,rng:NextNumber(0,math.pi*2),0)
 p.Name=src.Name:gsub(" ","")
 if kind=="tree" or kind=="grass" then
  p:SetAttribute("WindPivot",base)
  tags:AddTag(p,if kind=="tree" then "HorizonWindTree" else "HorizonWindGrass")
 end
 if kind=="grass" then p.CastShadow=false end
 p.Parent=folder
 if kind~="grass" then table.insert(occupied,Vector2.new(h.Position.X,h.Position.Z)) end
end
for _,p in workspace.ApprovedLandscapeDetails.DeepReef:GetChildren() do
 if p:IsA("BasePart") and p.Size.Y>3 then table.insert(occupied,Vector2.new(p.Position.X,p.Position.Z)) end
end
for _,site in {{-690,-4160},{-625,-4110},{-550,-4050},{-700,-4000},{-580,-4180},{-630,-3980}} do
 for k=1,5 do
  for _=1,16 do
   local x,z=site[1]+rng:NextNumber(-17,17),site[2]+rng:NextNumber(-17,17)
   local h=sample(x,z)
   if h and free(x,z,7) then place(h,trees,"tree",rng:NextNumber(.65,1.0));break end
  end
 end
end
for _,site in {{-655,-4140},{-530,-4090},{-715,-4030},{-600,-3995}} do
 local h=sample(site[1],site[2])
 if h and free(site[1],site[2],9) then place(h,rocks,"rock",rng:NextNumber(.4,.8)) end
end
for patch=1,60 do
 local x,z=rng:NextNumber(-750,-480),rng:NextNumber(-4230,-3950)
 for k=1,rng:NextInteger(3,6) do
  local h=sample(x+rng:NextNumber(-5,5),z+rng:NextNumber(-5,5))
  if h and free(h.Position.X,h.Position.Z,2) then place(h,grasses,"grass",rng:NextNumber(.7,1.25)) end
 end
 if patch%10==0 then task.wait() end
end
return #folder:GetChildren()
