--!strict
-- Studio Edit. Keep the shallow shelf just above the older seabed patches.
local roots={workspace.SunnyIsland.Terrain,workspace.LanternHarbor.Terrain,
 workspace.OuterWaters.Driftshore.RebuiltTerrain21,workspace.OuterWaters.DeepReef.RiftTerrain}
local sampleOnly=false
local function smooth(t:number):number t=math.clamp(t,0,1);return t*t*(3-2*t) end
local counts={}
for _,root in roots do
 if sampleOnly and root~=workspace.SunnyIsland.Terrain then continue end
 local n=0
 for _,p in root:GetChildren() do
  if not p:IsA("BasePart") or p.Name~="GroundFacet" then continue end
  local y=p.Position.Y
  if y>=-.5 or y<=-75 then continue end
  local original=p:GetAttribute("ShelfOriginalCFrame")
  local cf=if typeof(original)=="CFrame" then original else p.CFrame
  local dy=1.8*smooth((-cf.Position.Y-.5)/7)*(1-smooth((-cf.Position.Y-45)/30))
  if not original then p:SetAttribute("ShelfOriginalCFrame",cf) end
  p.CFrame=cf+Vector3.yAxis*dy;n+=1
 end
 counts[root:GetFullName()]=n;task.wait()
end
return counts