-- Edit-mode cutover command. Run after installing the matching island geometry
-- and IslandShops folder. This removes only the four retired world models.
local collection=game:GetService("CollectionService")
local shops=workspace:FindFirstChild("IslandShops")
assert(shops,"Install IslandShops with the redesigned world first")
local ids={"SunnyIsland","LanternHarbor","Driftshore","DeepReef","SunkenReach"}
local anchors={}
for _,id in ids do
 local market=shops:FindFirstChild(id)
 local anchor=market and market:FindFirstChild("InteractionAnchor")
 assert(anchor and anchor:IsA("BasePart"),"Missing island shop "..id)
 table.insert(anchors,{id=id,part=anchor})
end
local outer=workspace:FindFirstChild("OuterWaters")
local retired={}
if outer then
 for _,name in {"DriftshoreSupplyRaft","BluewideSupplyRaft","DeepReefSupplyRaft","SunkenReachSupplyRaft"} do
  local inst=outer:FindFirstChild(name)
  if inst then table.insert(retired,inst) end
 end
end
for _,entry in anchors do
 local anchor=entry.part
 anchor:SetAttribute("ShopZoneId",entry.id)
 for _,tag in {"FishBuyer","GearStall","NetShopAnchor"} do collection:AddTag(anchor,tag) end
end
local count=#retired
for _,inst in retired do inst:Destroy() end
return {registered=#anchors,removed=count}
