const fs=require('node:fs'),path=require('node:path'),dir=__dirname;
const root=path.resolve(dir,'../..'),out=path.join(dir,'shop_cutover');
const data=JSON.parse(fs.readFileSync(path.join(dir,'island_travel_shop_data.json'),'utf8'));
const manifest=[];
function read(rel){return fs.readFileSync(path.join(root,'src',rel),'utf8').replace(/\r\n/g,'\n')}
function write(rel,s){
 const target=path.join(out,rel);fs.mkdirSync(path.dirname(target),{recursive:true});
 fs.writeFileSync(target,s);manifest.push(rel);
}
function replace(s,a,b){
 if(!s.includes(a))throw Error('Missing text '+a.slice(0,100));
 return s.replace(a,b);
}
function section(s,a,b,replacement=''){
 const i=s.indexOf(a),j=s.indexOf(b,i);
 if(i<0||j<0)throw Error('Missing section '+a+' / '+b);
 return s.slice(0,i)+replacement+s.slice(j);
}
const shared='ReplicatedStorage/Shared/';
write(shared+'IslandShopConfig.luau',fs.readFileSync(path.join(dir,'IslandShopConfig.proposed.luau'),'utf8'));
let s=read(shared+'EconomyConstants.luau');
s=replace(s,'\tRAFT_SHOP_PROXIMITY_STUDS = 36,\n','');write(shared+'EconomyConstants.luau',s);
s=read(shared+'NetConfig.luau');
s=s.replace(/ShopZoneLabel = "(Driftshore|Deep Reef|Sunken Reach) Raft"/g,'ShopZoneLabel = "$1 Market"')
 .replace(/ShopZoneLabel = "Bluewide Raft"/g,'ShopZoneLabel = "Driftshore Market · Bluewide stock"');
write(shared+'NetConfig.luau',s);
const vec=a=>'Vector3.new('+a.map(n=>+n.toFixed(3)).join(', ')+')';
s=read(shared+'BoatConfig.luau');
let targets='-- Island market teleport destinations.\nlocal SHOP_TELEPORT_TARGETS: { [string]: ShopTeleportSpec } = table.freeze({\n';
data.ids.forEach((id,i)=>{
 const spec=data.specs[i],name=({SunnyIsland:'Sunny Island',LanternHarbor:'Lantern Harbor',Driftshore:'Driftshore',DeepReef:'Deep Rift',SunkenReach:'Sunken Reach'})[id];
 const offset=spec.arrival.map((n,k)=>n-spec.shop[k]);
 targets+=`\t${id}Market = table.freeze({\n\t\tId = "${id}Market", DisplayName = "${name} Market", ShortLabel = "${name}", IslandId = "${id}",\n\t\tSupportsSell = true, SupportsGear = true,\n\t\tPadPath = table.freeze({ "IslandShops", "${id}", "InteractionAnchor" }),\n\t\tArrivalOffset = ${vec(offset)}, ArrivalFallbackPos = ${vec(spec.arrival)}, ArrivalLookAt = ${vec(spec.shop)},\n\t}),\n`;
});
targets+='})\n\nlocal SHOP_TELEPORT_ORDER = table.freeze({ '+data.ids.map(id=>'"'+id+'Market"').join(', ')+' })\n\n';
s=section(s,'-- Island-only shop teleport destinations','BoatConfig.WAYPOINTS =',targets);
write(shared+'BoatConfig.luau',s);
const server='ServerScriptService/';
s=read(server+'Economy/EconomyService.luau');
s=replace(s,'local NetConfig = require(Shared:WaitForChild("NetConfig"))','local NetConfig = require(Shared:WaitForChild("NetConfig"))\nlocal IslandShopConfig = require(Shared:WaitForChild("IslandShopConfig"))');
s=section(s,'local OUTER_RAFT_FALLBACKS:', 'type NetShopAnchorEntry');
s=replace(s,'EconomyConstants.RAFT_SHOP_PROXIMITY_STUDS','EconomyConstants.SHOP_PROXIMITY_STUDS');
s=section(s,'\t\tlocal defaultDist = if inst:GetAttribute("IsSupplyRaft")','\t\tlocal maxDist =','\t\tlocal defaultDist = fallbackDist\n');
s=section(s,'\tlocal outerWaters = workspace:FindFirstChild("OuterWaters")','\n\treturn entries');
s=replace(s,'if entry.shopZoneId == requiredZoneId then','if IslandShopConfig.IsZoneAvailable(entry.shopZoneId, requiredZoneId) then');
s=section(s,'\t-- 3b. Outer-Zone Floating Supply Rafts','\t-- 4. Tagged Quest NPCs');
const register=`local function registerIslandShops()
 local folder=workspace:FindFirstChild("IslandShops")
 if not folder then return end
 for _,market in folder:GetChildren() do
  if IslandShopConfig.IsShopId(market.Name) then
   local anchor=market:FindFirstChild("InteractionAnchor")
   if anchor and anchor:IsA("BasePart") then
    anchor:SetAttribute("ShopZoneId",market.Name)
    anchor:SetAttribute("MaxBuyDistance",EconomyConstants.SHOP_PROXIMITY_STUDS)
    anchor:SetAttribute("IslandMarket",true)
    for _,tag in {EconomyConstants.FISH_BUYER_TAG,EconomyConstants.GEAR_STALL_TAG,EconomyConstants.NET_SHOP_ANCHOR_TAG} do
     if not CollectionService:HasTag(anchor,tag) then CollectionService:AddTag(anchor,tag) end
    end
    if not anchor:FindFirstChild("IslandMarketPrompt") then
     local prompt=Instance.new("ProximityPrompt")
     prompt.Name="IslandMarketPrompt";prompt.ActionText="Open Market";prompt.ObjectText=market.Name.." Market"
     prompt.HoldDuration=0;prompt.MaxActivationDistance=12;prompt.RequiresLineOfSight=false;prompt.Parent=anchor
    end
   end
  end
 end
end

`;
s=replace(s,'local function ensureWorldPrompts()',register+'local function ensureWorldPrompts()\n\tregisterIslandShops()');
s=replace(s,'for _, srcInst in ipairs(buyerSources) do','for _, srcInst in ipairs(buyerSources) do\n\t\tif srcInst:GetAttribute("IslandMarket") == true then continue end');
s=replace(s,'for _, srcInst in ipairs(gearSources) do','for _, srcInst in ipairs(gearSources) do\n\t\tif srcInst:GetAttribute("IslandMarket") == true then continue end');
write(server+'Economy/EconomyService.luau',s);
s=read(server+'Boats/BoatService.luau');
s=section(s,'local function isSupplyRaftInstance','local function resolveShopPadInstance');
s=replace(s,'\tif isSupplyRaftInstance(cur) then\n\t\treturn nil\n\tend\n','');
s=replace(s,'if not inst or isSupplyRaftInstance(inst) then','if not inst then');
// Only offer destinations that exist in the installed world.
s=replace(s,'\t\t\t\tlocal refPos = if anchorPart then anchorPart.Position else spec.ArrivalLookAt','\t\t\t\tif not anchorPart then continue end\n\t\t\t\tlocal refPos = anchorPart.Position');
s=section(s,'local function computeShopArrivalCFrame','function BoatService.GetActiveBoat',`local function computeShopArrivalCFrame(spec: BoatConfig.ShopTeleportSpec, anchorPart: BasePart?): CFrame
 if not anchorPart then return CFrame.lookAt(spec.ArrivalFallbackPos,spec.ArrivalLookAt) end
 -- Arrival points were placed on the market floor during the layout pass.
 local pos=anchorPart.Position+spec.ArrivalOffset
 local look=Vector3.new(anchorPart.Position.X,pos.Y,anchorPart.Position.Z)
 if (look-pos).Magnitude<.01 then look=pos+Vector3.new(0,0,-1) end
 return CFrame.lookAt(pos,look)
end

`);
write(server+'Boats/BoatService.luau',s);
const client='StarterPlayer/StarterPlayerScripts/';
s=read(client+'Economy/EconomyUiController.luau');
s=replace(s,'local NetConfig = require(Shared:WaitForChild("NetConfig"))','local NetConfig = require(Shared:WaitForChild("NetConfig"))\nlocal IslandShopConfig = require(Shared:WaitForChild("IslandShopConfig"))');
s=s.replace(/spec\.ShopZoneId == marketShopZoneId/g,'IslandShopConfig.IsZoneAvailable(marketShopZoneId, spec.ShopZoneId)')
 .replace(/spec\.ShopZoneId ~= marketShopZoneId/g,'not IslandShopConfig.IsZoneAvailable(marketShopZoneId, spec.ShopZoneId)')
 .replace(/netSpec\.ShopZoneId == marketShopZoneId/g,'IslandShopConfig.IsZoneAvailable(marketShopZoneId, netSpec.ShopZoneId)');
write(client+'Economy/EconomyUiController.luau',s);
s=read(client+'Economy/EconomyClient.client.luau');
s=section(s,'\telseif prompt.Name == "NetShopPrompt" then','\telseif prompt.Name == "ShowcaseSlotPrompt" then','');
s=replace(s,'\tif prompt.Name == "SellFishPrompt" then',`\tif prompt.Name == "IslandMarketPrompt" then
  local shopZoneId,maxDist=resolveNetShopMeta(prompt)
  EconomyUiController.OpenMarketModal(anchorPos,"Sell",prompt.ObjectText,false,false,false,shopZoneId,maxDist)
 elseif prompt.Name == "SellFishPrompt" then`);
write(client+'Economy/EconomyClient.client.luau',s);
s=read(client+'Boats/BoatUiController.luau');
s=replace(s,'\tif cur:GetAttribute("IsSupplyRaft") == true then\n\t\treturn spec.ArrivalLookAt\n\tend\n','');
s=s.replace(' (directly under CoinPill, excluding Supply Rafts)',' (directly under CoinPill)');
write(client+'Boats/BoatUiController.luau',s);
s=read(client+'Boats/BoatDriveController.luau');
s=s.replace(' (+ adjacent Supply Rafts)','');write(client+'Boats/BoatDriveController.luau',s);
s=read(client+'World/DistantLandmarkVfx.luau');
s=s.split('\n').filter(line=>!line.includes('SupplyRaft')).join('\n');
s=section(s,'\tlocal outer = workspace:FindFirstChild("OuterWaters")','\nend','\treturn nil');
write(client+'World/DistantLandmarkVfx.luau',s);
fs.writeFileSync(path.join(out,'manifest.json'),JSON.stringify(manifest,null,2)+'\n');
console.log('Prepared '+manifest.length+' source files in '+out);
