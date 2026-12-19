const fs=require('node:fs'),path=require('node:path');
const dir=__dirname,root=path.resolve(dir,'../..'),out=path.join(dir,'world_water_cutover');
const files=new Map();
const read=p=>fs.readFileSync(p,'utf8').replace(/\r\n/g,'\n');
const src=p=>{
 const original=path.join(dir,'world_water_source_backup_10_6','src',p);
 return read(fs.existsSync(original)?original:path.join(root,'src',p));
};
const candidate=(folder,p)=>read(path.join(dir,folder,p));
function replace(s,a,b) {
 if(!s.includes(a)) throw Error('Missing '+a.slice(0,100));
 return s.replace(a,b);
}
function section(s,a,b,value) {
 const i=s.indexOf(a),j=s.indexOf(b,i);
 if(i<0||j<0) throw Error('Missing section '+a);
 return s.slice(0,i)+value+s.slice(j);
}
function write(p,s) {
 const dest=path.join(out,p);
 fs.mkdirSync(path.dirname(dest),{recursive:true});fs.writeFileSync(dest,s);
 files.set(p,true);
}
// Merge the previous candidates in dependency order. Later stages take priority.
for(const folder of ['shop_cutover','plot_cutover','sailing_cutover']) {
 const manifest=JSON.parse(read(path.join(dir,folder,'manifest.json')));
 const list=Array.isArray(manifest)?manifest:manifest.files;
 for(const p of list) write(p,candidate(folder,p));
}
const shared='ReplicatedStorage/Shared/';
const world='StarterPlayer/StarterPlayerScripts/World/';
let wave=src(shared+'OceanWaveMath.luau');
wave=section(wave,'local DEFAULT_SHELTERS:', 'local function smoothstep01',`local DEFAULT_SHELTERS: { ShelterZone } = table.freeze({
 table.freeze({Id="SunnyIsland",CenterX=250,CenterZ=-270,InnerRadius=480,OuterRadius=680}),
 table.freeze({Id="LanternHarbor",CenterX=-560,CenterZ=-930,InnerRadius=190,OuterRadius=300}),
 table.freeze({Id="Driftshore",CenterX=450,CenterZ=-1620,InnerRadius=130,OuterRadius=230}),
 table.freeze({Id="DeepReef",CenterX=-540,CenterZ=-2700,InnerRadius=65,OuterRadius=130}),
 table.freeze({Id="SunkenReach",CenterX=800,CenterZ=-3750,InnerRadius=150,OuterRadius=260}),
})

`);
write(shared+'OceanWaveMath.luau',wave);
let env=src(shared+'WorldEnvironmentConfig.luau');
env=replace(env,'OUTER_STORM_START_Z = -560','OUTER_STORM_START_Z = -680');
env=replace(env,'OUTER_STORM_FULL_Z = -650','OUTER_STORM_FULL_Z = -2300');
write(shared+'WorldEnvironmentConfig.luau',env);

let ocean=src(world+'OceanWaveVisualController.luau');
ocean=replace(ocean,'local fallbackPlane: Part? = nil','local fallbackPlane: Part? = nil\nlocal fallbackTiles: {Part} = {}');
ocean=section(ocean,'local function destroyFallbackPlane()', 'local function ensureUnderwaterEffects()',`local function destroyFallbackPlane()
 for _, tile in fallbackTiles do
  if tile.Parent then tile:Destroy() end
 end
 table.clear(fallbackTiles)
 fallbackPlane=nil
 fallbackTexA=nil
 fallbackTexB=nil
end

local function ensureFallbackPlane(folder: Folder)
 if fallbackPlane and fallbackPlane.Parent then return end
 destroyFallbackPlane()
 local minX,maxX=ZoneMapConfig.WORLD_MIN_X,ZoneMapConfig.WORLD_MAX_X
 local minZ,maxZ=ZoneMapConfig.WORLD_MIN_Z,ZoneMapConfig.WORLD_MAX_Z
 local width,depth=(maxX-minX)/4,(maxZ-minZ)/4
 for x=0,3 do
  for z=0,3 do
   local tile=Instance.new("Part")
   tile.Name=string.format("OceanFallback_%d_%d",x,z)
   tile.Size=Vector3.new(width,0.2,depth)
   tile.CFrame=CFrame.new(minX+(x+0.5)*width,FALLBACK_PLANE_Y-0.1,minZ+(z+0.5)*depth)
   tile.Material=Enum.Material.SmoothPlastic
   tile.Color=liveOceanColor
   tile.Transparency=FALLBACK_WATER_TRANSPARENCY
   tile.TopSurface=Enum.SurfaceType.Smooth
   tile.BottomSurface=Enum.SurfaceType.Smooth
   configureVisualOnlyPart(tile)
   tile.Parent=folder
   table.insert(fallbackTiles,tile)
   if PBR_ASSETS.FallbackWaveTextureId~="" then
    local texture=Instance.new("Texture")
    texture.Name="WaveScrollPrimary"
    texture.Face=Enum.NormalId.Top
    texture.Texture=PBR_ASSETS.FallbackWaveTextureId
    texture.StudsPerTileU=48
    texture.StudsPerTileV=48
    texture.Transparency=0.72
    texture.Parent=tile
   end
  end
 end
 fallbackPlane=fallbackTiles[1]
end

`);
ocean=section(ocean,'\telseif fallbackPlane and fallbackPlane.Parent then','\n\tend\n\n\t-- 2. Distance-culled',`\telseif fallbackPlane and fallbackPlane.Parent then
  for _, tilePart in fallbackTiles do
   tilePart.Color=liveOceanColor
   local texture=tilePart:FindFirstChild("WaveScrollPrimary")
   if texture and texture:IsA("Texture") then
    texture.OffsetStudsU=uvAccumU*48
    texture.OffsetStudsV=uvAccumV*48
   end
  end`);
write(world+'OceanWaveVisualController.luau',ocean);
let swim=src(world+'WaterSwimController.luau');
swim=replace(swim,'local WORLD_MARGIN_EXTRA = -360','local WORLD_MARGIN_EXTRA = 0');
write(world+'WaterSwimController.luau',swim);
let lighting=src(world+'WorldEnvironmentController.luau');
lighting=replace(lighting,'local SUNNY_WARMTH_CENTER_X = 0','local SUNNY_WARMTH_CENTER_X = 250');
lighting=replace(lighting,'local SUNNY_WARMTH_CENTER_Z = -25','local SUNNY_WARMTH_CENTER_Z = -270');
lighting=replace(lighting,'lighthouse and lighthouse:FindFirstChild("BeaconCore")','lighthouse and lighthouse:FindFirstChild("BeaconCore", true)');
write(world+'WorldEnvironmentController.luau',lighting);
// Preserve the shop cutover's removal of raft cues.
let landmarks=candidate('shop_cutover',world+'DistantLandmarkVfx.luau');
landmarks=replace(landmarks,'sunny:FindFirstChild("MainDock", true)','sunny:FindFirstChild("BoatDock_Deck", true)');
landmarks=replace(landmarks,'local landmarks = if harbor then harbor:FindFirstChild("Landmarks") else nil\n\t\treturn if landmarks then landmarks:FindFirstChild(name) else nil',
 'return if harbor then harbor:FindFirstChild(name, true) else nil');
write(world+'DistantLandmarkVfx.luau',landmarks);
let boatClient=src('StarterPlayer/StarterPlayerScripts/Boats/BoatsClient.client.luau');
boatClient=replace(boatClient,`\t\tlocal harbor = workspace:FindFirstChild("LanternHarbor")
\t\tlocal dockId = if harbor and prompt:IsDescendantOf(harbor) then "LanternHarbor" else "SunnyIsland"`,`\t\tlocal dock = if parent then parent:FindFirstAncestorWhichIsA("Model") else nil
\t\tlocal dockId = if dock then dock:GetAttribute("DockId") else nil`);
write('StarterPlayer/StarterPlayerScripts/Boats/BoatsClient.client.luau',boatClient);
let boatUi=candidate('shop_cutover','StarterPlayer/StarterPlayerScripts/Boats/BoatUiController.luau');
boatUi=replace(boatUi,'currentDockId = if dockId and BoatConfig.GetFastTravelDock(dockId) then dockId else "SunnyIsland"',
 'currentDockId = dockId or "SunnyIsland"');
boatUi=replace(boatUi,'return if currentDockId == "LanternHarbor" then "SunnyIsland" else "LanternHarbor"',
 'return if currentDockId == "SunnyIsland" then "LanternHarbor" else "SunnyIsland"');
write('StarterPlayer/StarterPlayerScripts/Boats/BoatUiController.luau',boatUi);
fs.writeFileSync(path.join(out,'manifest.json'),JSON.stringify({
 stage:'10.6',status:'candidate, not installed',files:[...files.keys()]
},null,2)+'\n');
