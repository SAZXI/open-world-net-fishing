--!strict
-- Studio Edit. Blend adjacent facet colors across the island surfaces.
local roots={workspace.SunnyIsland.Terrain,workspace.LanternHarbor.Terrain,
 workspace.OuterWaters.Driftshore.RebuiltTerrain21,workspace.OuterWaters.DeepReef.RiftTerrain}
local sampleOnly=false
type Entry={part:BasePart,pos:Vector3,color:Color3}
local function key(x:number,z:number):string return math.floor(x/12)..":"..math.floor(z/12) end
local counts={}
for _,root in roots do
 local bins:{[string]:{Entry}}={}
 local entries:{Entry}={}
 for _,p in root:GetChildren() do
  if not p:IsA("BasePart") or p.Name~="GroundFacet" or p.Position.Y < -12 or p.Position.Y>12 then continue end
  local before=p:GetAttribute("TerrainColorBeforeBlend")
  local e={part=p,pos=p.Position,color=if typeof(before)=="Color3" then before else p.Color}
  table.insert(entries,e)
  local k=key(e.pos.X,e.pos.Z);bins[k]=bins[k] or {};table.insert(bins[k],e)
 end
 local changed=0
 for i,e in entries do
  if sampleOnly and (root~=workspace.SunnyIsland.Terrain or
   (Vector2.new(e.pos.X,e.pos.Z)-Vector2.new(156,-644)).Magnitude>60) then continue end
  local ix,iz=math.floor(e.pos.X/12),math.floor(e.pos.Z/12)
  local r,g,b,w=0,0,0,0
  for x=ix-2,ix+2 do for z=iz-2,iz+2 do
   for _,n in bins[x..":"..z] or {} do
    local d=(e.pos-n.pos).Magnitude
    if d<17 and math.abs(e.pos.Y-n.pos.Y)<3 then
     local weight=(1-d/17)^2
     r+=n.color.R*weight;g+=n.color.G*weight;b+=n.color.B*weight;w+=weight
    end
   end
  end end
  if w>0 then
   local avg=Color3.new(r/w,g/w,b/w)
   if not e.part:GetAttribute("TerrainColorBeforeBlend") then e.part:SetAttribute("TerrainColorBeforeBlend",e.color) end
   e.part.Color=e.color:Lerp(avg,.68);changed+=1
  end
  if i%1000==0 then task.wait() end
 end
 counts[root:GetFullName()]=changed
 task.wait()
end
return counts