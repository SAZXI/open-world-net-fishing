--!strict
-- Studio Edit. Seat the Harbor lighthouse and trail on the lowered terrain.
local harbor=workspace.LanternHarbor
local base=harbor.Landmarks:WaitForChild("LighthouseBase") :: BasePart
local q=RaycastParams.new()
q.FilterType=Enum.RaycastFilterType.Include
q.FilterDescendantsInstances={harbor.Terrain}
local h=workspace:Raycast(Vector3.new(base.Position.X,60,base.Position.Z),Vector3.new(0,-150,0),q)
assert(h,"No terrain below lighthouse")
assert(not base:GetAttribute("HarborGradeOriginal"),"Lighthouse already graded")
local delta=h.Position.Y-(base.Position.Y-base.Size.Y*.5)-.12
local center=Vector2.new(base.Position.X,base.Position.Z)
local tower:{BasePart}={}
for _,p in harbor.Landmarks:GetDescendants() do
 if p:IsA("BasePart") and (Vector2.new(p.Position.X,p.Position.Z)-center).Magnitude<18 then
  table.insert(tower,p)
 end
end
for _,p in harbor.HarborDetails.HarborLighthouse:GetDescendants() do
 if p:IsA("BasePart") then table.insert(tower,p) end
end
assert(#tower>200,"Unexpected lighthouse composition")
for _,p in tower do
 p:SetAttribute("HarborGradeOriginal",p.CFrame)
 p.CFrame+=Vector3.yAxis*delta
end
local trails=0
for _,p in harbor.Trails:GetDescendants() do
 if not p:IsA("BasePart") or not p.Name:match("^LighthouseTrail_") then continue end
 local v=p.Position
 local hit=workspace:Raycast(Vector3.new(v.X,60,v.Z),Vector3.new(0,-150,0),q)
 if not hit then continue end
 p:SetAttribute("HarborGradeOriginal",p.CFrame)
 local normal=p.CFrame.RightVector
 if normal.Y<0 then normal=-normal end
 local axis=normal:Cross(Vector3.yAxis)
 local rotation=if axis.Magnitude>1e-5 then CFrame.fromAxisAngle(axis.Unit,math.acos(math.clamp(normal:Dot(Vector3.yAxis),-1,1))) else CFrame.identity
 p.CFrame=CFrame.new(v.X,hit.Position.Y+.04,v.Z)*rotation*p.CFrame.Rotation
 trails+=1
end
return {tower=#tower,trail=trails,loweredBy=-delta}