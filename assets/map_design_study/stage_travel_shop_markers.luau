--!strict
-- Run in Edit with the proposed layout source substituted below.
local makeLayout=loadstring([==[__LAYOUT__]==])
assert(makeLayout)
local layout=makeLayout()
local stage=game:GetService("ServerStorage").HorizonBlockout_Staging
assert(not stage:FindFirstChild("Integration_10_2"),"Markers already staged")
local root=Instance.new("Folder");root.Name="Integration_10_2";root.Parent=stage
local shops=Instance.new("Folder");shops.Name="IslandShops";shops.Parent=root
local docks=Instance.new("Folder");docks.Name="BoatDocks";docks.Parent=root
local function marker(parent: Instance,name: string,pos: Vector3): Part
 local p=Instance.new("Part");p.Name=name;p.Size=Vector3.new(2,.2,2)
 p.Anchored=true;p.Transparency=1;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
 p.Position=pos;p.Parent=parent;return p
end
for id,shop in layout.Shops do
 local model=Instance.new("Model");model.Name=id;model.Parent=shops
 model:SetAttribute("ShopZoneId",id)
 model:SetAttribute("NetZoneIds",table.concat(shop.NetZoneIds,","))
 marker(model,"InteractionAnchor",shop.Interaction)
 marker(model,"ArrivalMarker",shop.Arrival)
end
for id,dock in layout.Docks do
 local model=Instance.new("Model");model.Name=id;model.Parent=docks
 model:SetAttribute("DockId",id)
 model:SetAttribute("FastTravel",dock.FastTravel)
 marker(model,"BoatDockPad",dock.Deck)
 local spawn=marker(model,"BoatSpawnMarker",dock.Spawn)
 spawn.CFrame=CFrame.lookAt(dock.Spawn,dock.Spawn+dock.Heading)
end
return {shops=#shops:GetChildren(),docks=#docks:GetChildren(),path=root:GetFullName()}
