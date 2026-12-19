const fs = require('node:fs');
const path = require('node:path');
const dir = __dirname;
const root = path.resolve(dir, '../..');
const out = path.join(dir, 'sailing_cutover');
const manifest = [];
const read = p => fs.readFileSync(p, 'utf8').replace(/\r\n/g, '\n');
const study = p => read(path.join(dir, p));
const source = p => read(path.join(root, 'src', p));
function write(p, text) {
  const dest = path.join(out, p);
  fs.mkdirSync(path.dirname(dest), {recursive:true});
  fs.writeFileSync(dest, text);
  manifest.push(p);
}
function replace(s, a, b) {
  if (!s.includes(a)) throw Error('Missing ' + a.slice(0, 100));
  return s.replace(a, b);
}
function section(s, a, b, replacement = '') {
  const i = s.indexOf(a), j = s.indexOf(b, i);
  if (i < 0 || j < 0) throw Error('Missing section ' + a + ' / ' + b);
  return s.slice(0,i) + replacement + s.slice(j);
}
const shared = 'ReplicatedStorage/Shared/';
write(shared+'ZoneMapConfig.luau', study('ZoneMapConfig.proposed.luau'));
for (const name of ['OceanWaterQuery','SailingRoutePlanner'])
  write(shared+name+'.luau', study(name+'.proposed.luau'));
let layout = study('IslandTravelLayout.proposed.luau');
layout = replace(layout, 'export type Obstacle', `-- Include the dock structures in the padded sailing obstacles.
for _, box in {
 {Id="SunnyDock",MinX=464,MaxX=496,MinZ=-537,MaxZ=-462},
 {Id="HarborDock",MinX=-416,MaxX=-360,MinZ=-941,MaxZ=-859},
 {Id="DriftDock",MinX=634,MaxX=666,MinZ=-1614,MaxZ=-1546},
 {Id="DeepDock",MinX=-651,MaxX=-619,MinZ=-2728,MaxZ=-2672},
 {Id="SunkenDock",MinX=894,MaxX=926,MinZ=-3714,MaxZ=-3646},
} do table.insert(Layout.Obstacles, box) end

export type Obstacle`);
layout = replace(layout, ' local nodes: { Vector3 }={a,b}', ' if Layout.IsClear(a,b) then return {b} end\n local nodes: { Vector3 }={a,b}');
write(shared+'IslandTravelLayout.luau', layout);

let boats = study('shop_cutover/'+shared+'BoatConfig.luau');
for (const [id, point] of Object.entries({
 SunnyIsland:'300, 0, -660', LanternHarbor:'-200, 0, -930',
 Driftshore:'140, 0, -1620', Bluewide:'1650, 0, -1950',
 DeepReef:'-200, 0, -2700', SunkenReach:'800, 0, -3360'
})) {
  const re = new RegExp('('+id+' = table\\.freeze\\(\\{[\\s\\S]*?Position = Vector3\\.new\\()[^)]*');
  if (!re.test(boats)) throw Error('Missing waypoint '+id);
  boats = boats.replace(re, '$1'+point);
}
boats = replace(boats, '\n\t"RiftGate",\n', '\n');
boats = replace(boats, 'Vector3.new(36, 5.5, -30)', 'Vector3.new(480, 6.3, -499.5)');
boats = replace(boats, 'Vector3.new(36, 5.5, -60)', 'Vector3.new(480, 6.3, -520)');
boats = replace(boats, 'Vector3.new(42, 6.0, -452)', 'Vector3.new(-400, 6.3, -900)');
boats = replace(boats, 'Vector3.new(42, 6.0, -422)', 'Vector3.new(-380, 6.3, -900)');
write(shared+'BoatConfig.luau', boats);

const server = 'ServerScriptService/NetCasting/';
const requireWater = 'local OceanWaterQuery = require(Shared:WaitForChild("OceanWaterQuery"))\n';
const params = `local function buildWaterRaycastParams(): RaycastParams
 local excluded: {Instance} = {}
 for _, player in Players:GetPlayers() do
  if player.Character then table.insert(excluded, player.Character) end
 end
 for _, name in {"NetCastingVisuals", "FishShadows", "ActiveBoats", "ShowcaseFishVisuals"} do
  local folder = workspace:FindFirstChild(name)
  if folder then table.insert(excluded, folder) end
 end
 return OceanWaterQuery.CreateParams(excluded)
end

`;
let net = source(server+'NetCastingService.luau');
net = replace(net, 'local ZoneMapConfig =', requireWater+'local ZoneMapConfig =');
net = section(net, 'local function buildWaterRaycastParams()', 'local function resolveCastTarget(', params+`local function findWaterSurfaceAt(xzPos: Vector3, _originY: number, rayParams: RaycastParams): (boolean, Vector3?, string?)
 local pos = OceanWaterQuery.GetSurface(xzPos, rayParams)
 if not pos then return false, nil, nil end
 return true, pos, ZoneMapConfig.GetZoneAtPosition(pos.X, pos.Z)
end

`);
write(server+'NetCastingService.luau', net);
let fish = source(server+'FishSpawnerService.luau');
fish = replace(fish, 'local ZoneMapConfig =', requireWater+'local ZoneMapConfig =');
fish = section(fish, 'local function buildWaterRaycastParams()', 'local function isPointInsideZone(', params+`local function probeWaterPoint(worldXZ: Vector3, _refY: number, rayParams: RaycastParams): (boolean, Vector3?)
 local center = OceanWaterQuery.GetSurface(worldXZ, rayParams)
 if not center then return false, nil end
 for _, offset in {Vector3.new(DOCK_CLEARANCE,0,0), Vector3.new(-DOCK_CLEARANCE,0,0), Vector3.new(0,0,DOCK_CLEARANCE), Vector3.new(0,0,-DOCK_CLEARANCE)} do
  if not OceanWaterQuery.GetSurface(worldXZ + offset, rayParams) then return false, nil end
 end
 return true, center
end

`);
fish = replace(fish, 'local centerHit = workspace:Raycast(Vector3.new(worldXZ.X, refY + 12, worldXZ.Z), Vector3.new(0, -45, 0), rayParams)\n\tif not centerHit or not isWaterHit(centerHit) then',
 'local centerHit = OceanWaterQuery.GetSurface(worldXZ, rayParams)\n\tif not centerHit then');
fish = replace(fish, 'local hit = workspace:Raycast(Vector3.new(px, refY + 12, pz), Vector3.new(0, -45, 0), rayParams)\n\t\tif not hit or not isWaterHit(hit) then',
 'local hit = OceanWaterQuery.GetSurface(Vector3.new(px, 0, pz), rayParams)\n\t\tif not hit then');
fish = fish.replaceAll('centerHit.Position', 'centerHit');
write(server+'FishSpawnerService.luau', fish);

const client = 'StarterPlayer/StarterPlayerScripts/';
let drive = source(client+'Boats/BoatDriveController.luau');
drive = replace(drive, 'local BoatConfig =', 'local SailingRoutePlanner = require(Shared:WaitForChild("SailingRoutePlanner"))\nlocal OceanWaterQuery = require(Shared:WaitForChild("OceanWaterQuery"))\nlocal BoatConfig =');
drive = section(drive, 'type IslandObstacle =', 'local UPRIGHT_STABILIZER_CF');
drive = section(drive, 'local function segmentIntersectsBoxXZ', 'local function getCurrentDriveState()');
drive = replace(drive, '\tactiveWaypointId = wp.Id\n\trouteLegs = buildAutopilotRoute(activeHull.Position, wp.Position)',
	`\tlocal excluded: {Instance} = {}
\tif activeHull.Parent then table.insert(excluded, activeHull.Parent) end
\tif localPlayer.Character then table.insert(excluded, localPlayer.Character) end
\tlocal boats = workspace:FindFirstChild("ActiveBoats")
\tif boats then table.insert(excluded, boats) end
\tlocal params = OceanWaterQuery.CreateParams(excluded)
\tlocal route = SailingRoutePlanner.PlanCourse(activeHull.Position, wp.Id, params, math.max(5, activeHull.Size.X / 2 + 3))
\tif not route then return false end
\tactiveWaypointId = wp.Id
\trouteLegs = route`);
write(client+'Boats/BoatDriveController.luau', drive);

let aim = source(client+'NetCasting/NetAimPreview.luau');
aim = replace(aim, 'local CastingConstants =', 'local OceanWaterQuery = require(Shared:WaitForChild("OceanWaterQuery"))\nlocal CastingConstants =');
aim = replace(aim, '\tparams.IgnoreWater = false', '\tparams.IgnoreWater = true\n\tparams.RespectCanCollide = true');
aim = replace(aim, '\tparams.FilterDescendantsInstances = exclude', '\tparams = OceanWaterQuery.CreateParams(exclude)');
aim = section(aim, 'local function isWaterHit(', 'local function isCursorOverButton(');
aim = replace(aim, `\tif worldHit then
\t\taimPoint = worldHit.Position
\telseif ray.Direction.Y < -0.02 then
\t\tlocal t = (originPos.Y - 1.5 - ray.Origin.Y) / ray.Direction.Y
\t\tif t > 0 and t < 400 then
\t\t\taimPoint = ray.Origin + ray.Direction * t
\t\tend
\tend`, `\tif worldHit then aimPoint = worldHit.Position end
\tif ray.Direction.Y < -0.02 then
\t\tlocal t = (ZoneMapConfig.WATER_SURFACE_Y - ray.Origin.Y) / ray.Direction.Y
\t\tif t > 0 and t < 400 and (not worldHit or t < worldHit.Distance) then
\t\t\taimPoint = ray.Origin + ray.Direction * t
\t\tend
\tend`);
if (!aim.includes('local ZoneMapConfig =')) {
  aim = replace(aim, 'local OceanWaterQuery =', 'local ZoneMapConfig = require(Shared:WaitForChild("ZoneMapConfig"))\nlocal OceanWaterQuery =');
}
aim = section(aim, '\tlocal downHit = workspace:Raycast(', '\t\tlocal snappedShadowId:', `\tlocal waterPos = OceanWaterQuery.GetSurface(clampedXZ, rayParams)
\tif not waterPos then
\t\treturn { isValid = false, targetPos = nil, aimDirection = aimDir, suggestedShadowId = nil, invalidReason = "Aim at water" }, nil, false, false
\tend
\tif distXZ > effectiveReach then
\t\treturn { isValid = false, targetPos = nil, aimDirection = aimDir, suggestedShadowId = nil, invalidReason = "Out of range" }, waterPos, false, false
\tend
\tdo
\t\tlocal finalPos = waterPos
`);
aim = section(aim, '\t\t\t\t\t\tlocal shadowWater = workspace:Raycast(', '\t\t\t\t\t\t\tbestShadowDist = cursorDist', `\t\t\t\t\t\tlocal shadowWater = OceanWaterQuery.GetSurface(shadowPos, rayParams)
\t\t\t\t\t\tif shadowWater then
`);
aim = replace(aim, 'finalPos = shadowWater.Position', 'finalPos = shadowWater');
aim = section(aim, '\t-- Invalid surface (land/dock)', '\nend\n\nfunction NetAimPreview.SetManualAim', '');
write(client+'NetCasting/NetAimPreview.luau', aim);

let service = study('shop_cutover/ServerScriptService/Boats/BoatService.luau');
service = replace(service, 'for _, tagged in ipairs(CollectionService:GetTagged("BoatDock")) do',
 `local stagedDocks = workspace:FindFirstChild("BoatDocks")
 if stagedDocks then
  for _, dock in stagedDocks:GetChildren() do register(dock) end
 end
 for _, tagged in ipairs(CollectionService:GetTagged("BoatDock")) do`);
service = replace(service, 'if typeof(dockAttr) == "string" and BoatConfig.GetFastTravelDock(dockAttr) then',
 'if typeof(dockAttr) == "string" and dockAttr ~= "" then');
service = replace(service, 'prompt.ObjectText = if isHarborDock then "Lantern Harbor Dock" else "Sunny Island Marina"',
 'prompt.ObjectText = if dock:GetAttribute("DockId") then tostring(dock:GetAttribute("DockId")) .. " Dock" elseif isHarborDock then "Lantern Harbor Dock" else "Sunny Island Marina"');
service = service.replaceAll('return CFrame.lookAt(dockSpec.ArrivalFallbackPos, dockSpec.ArrivalLookAt)', 'return nil');
write('ServerScriptService/Boats/BoatService.luau', service);
fs.writeFileSync(path.join(out,'manifest.json'), JSON.stringify({
 stage:'10.5', status:'candidate; requires coordinated world cutover', files:manifest
},null,2)+'\n');
