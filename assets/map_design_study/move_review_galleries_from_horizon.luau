--!strict
-- Studio Edit. Move review galleries away from the playable horizon, preserving them.
local galleries={
 {name="SunnyTreeReview_10_12",offset=Vector3.new(9000,-100,-1200)},
 {name="SunnyRockReview_10_13",offset=Vector3.new(9200,-104,-1400)},
 {name="SurfaceAssetReview",offset=Vector3.new(9500,0,-1500)},
}
local counts={}
for _,entry in galleries do
 local f=workspace:FindFirstChild(entry.name)
 if not f then continue end
 assert(not f:GetAttribute("ReviewGalleryOffset"),"Gallery already moved")
 f:SetAttribute("ReviewGalleryOffset",entry.offset)
 local n=0
 for _,p in f:GetDescendants() do
  if p:IsA("BasePart") then p.CFrame+=entry.offset;n+=1 end
 end
 counts[entry.name]=n
 task.wait()
end
return counts