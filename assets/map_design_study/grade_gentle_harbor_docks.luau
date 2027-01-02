--!strict
-- Studio Edit. Blend the harbor ground under the quay and boat dock.
local harbor=workspace.LanternHarbor
local docks={harbor.Docks.Quay_3,harbor.Docks.BoatDock}
local moved=0
for i,p in harbor.Terrain:GetChildren() do
 if not p:IsA("BasePart") or p:GetAttribute("HarborDockGrade") then continue end
 local influence=0
 for _,dock in docks do
  local v=dock.CFrame:PointToObjectSpace(Vector3.new(p.Position.X,dock.Position.Y,p.Position.Z))
  local dx=math.max(0,math.abs(v.X)-dock.Size.X/2-5)
  local dz=math.max(0,math.abs(v.Z)-dock.Size.Z/2-5)
  local t=math.clamp(math.sqrt(dx*dx+dz*dz)/18,0,1)
  influence=math.max(influence,1-t*t*(3-2*t))
 end
 if influence>0 then
  p.CFrame+=Vector3.new(0,-.85*influence,0)
  p:SetAttribute("HarborDockGrade",true);moved+=1
 end
 if i%500==0 then task.wait() end
end
return moved