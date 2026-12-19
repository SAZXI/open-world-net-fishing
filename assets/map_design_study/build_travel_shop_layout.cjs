const fs=require('node:fs'),path=require('node:path'),dir=__dirname;
const {islands,points,route,alternate}=require('./build_redesign_blueprint.cjs');
const {coast:sunny}=require('./build_sunny_spatial_proposal.cjs');
const {coast:harbor}=require('./build_lantern_harbor_proposal.cjs');
const {regions}=require('./build_outer_regions_proposal.cjs');
const coasts=[sunny,harbor,...regions.map(r=>r.coast.map(([x,z])=>[x+r.center[0],z+r.center[1]]))];
const ids=['SunnyIsland','LanternHarbor','Driftshore','DeepReef','SunkenReach'];
const u=[50/Math.hypot(50,70),70/Math.hypot(50,70)];
const specs=[
 {shop:[357,5,-429.5],arrival:[357,6.5,-433],dock:[480,2.65,-499.5],zones:['SunnyIsland']},
 {shop:[-485,5,-890],arrival:[-485,6.5,-894],dock:[-400,2.65,-900],zones:['LanternHarbor']},
 {shop:[507,5,-1580],arrival:[511,6.5,-1580],dock:[650,2.7,-1580],zones:['Driftshore','Bluewide']},
 {shop:[-599.5,5,-2700],arrival:[-603,6.5,-2700],dock:[-635,2.7,-2700],zones:['DeepReef']},
 {shop:[800+26*u[0],5,-3750+26*u[1]],arrival:[800+22*u[0],6.5,-3750+22*u[1]],dock:[910,2.7,-3680],zones:['SunkenReach']}
];
const spawns=[[480,0,-565],[-344,0,-900],[678,0,-1580],[-664,0,-2700],[940,0,-3680]];
const headings=[[0,0,-1],[1,0,0],[1,0,0],[-1,0,0],[1,0,0]];
const exits=[[480,0,-620],[-270,0,-900],[700,0,-1580],[-680,0,-2700],[1050,0,-3680]];
const vec=a=>'Vector3.new('+a.map(n=>+n.toFixed(3)).join(', ')+')';
const str=a=>'{ '+a.map(v=>JSON.stringify(v)).join(', ')+' }';
let src='--!strict\n-- Proposed Step 10.2 layout. Install only with the matching world geometry.\n';
src+='local Layout = {}\nLayout.Shops = {\n';
ids.forEach((id,i)=>{const s=specs[i];src+=`\t${id} = { Interaction = ${vec(s.shop)}, Arrival = ${vec(s.arrival)}, NetZoneIds = ${str(s.zones)} },\n`});
src+='}\nLayout.Docks = {\n';
ids.forEach((id,i)=>{src+=`\t${id} = { Deck = ${vec(specs[i].dock)}, Spawn = ${vec(spawns[i])}, Heading = ${vec(headings[i])}, Exit = ${vec(exits[i])}, FastTravel = ${i<2?'true':'false'} },\n`});
src+='}\nLayout.Waypoints = {\n';
for(const [id,[x,z]] of Object.entries(points))src+=`\t${id} = ${vec([x,0,z])},\n`;
src+='}\nLayout.Links = {\n';
for(const [a,b] of [...route,...alternate])src+=`\t{ "${a}", "${b}" },\n`;
src+='}\nLayout.Obstacles = {\n';
coasts.forEach((p,i)=>{
 const xs=p.map(a=>a[0]),zs=p.map(a=>a[1]),m=25;
 const b=[Math.floor(Math.min(...xs)-m),Math.ceil(Math.max(...xs)+m),Math.floor(Math.min(...zs)-m),Math.ceil(Math.max(...zs)+m)];
 src+=`\t{ Id = "${ids[i]}", MinX = ${b[0]}, MaxX = ${b[1]}, MinZ = ${b[2]}, MaxZ = ${b[3]} },\n`;
});
src+='}\n';
src+=fs.readFileSync(path.join(dir,'travel_layout_functions.luau'),'utf8');
fs.writeFileSync(path.join(dir,'IslandTravelLayout.proposed.luau'),src);
fs.writeFileSync(path.join(dir,'island_travel_shop_data.json'),JSON.stringify({ids,specs,points,route,alternate},null,2)+'\n');
console.log('Prepared five shops, five docks and seven waypoints');
