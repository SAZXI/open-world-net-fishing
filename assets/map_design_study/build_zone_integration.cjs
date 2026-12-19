const fs=require('node:fs'),path=require('node:path'),dir=__dirname;
const {zones,bounds,seams,islands}=require('./build_redesign_blueprint.cjs');
const {coast:sunny}=require('./build_sunny_spatial_proposal.cjs');
const {coast:harbor}=require('./build_lantern_harbor_proposal.cjs');
const {regions}=require('./build_outer_regions_proposal.cjs');
const root=path.resolve(dir,'../..');
let src=fs.readFileSync(path.join(root,'src/ReplicatedStorage/Shared/ZoneMapConfig.luau'),'utf8').replace(/\r\n/g,'\n');
function replaceSection(start,end,value){
 const a=src.indexOf(start),b=src.indexOf(end,a);
 if(a<0||b<0)throw Error('Missing section '+start);
 src=src.slice(0,a)+value+'\n\n'+src.slice(b);
}
const pts=p=>p.map(([x,z])=>`pt(${+x.toFixed(3)}, ${+z.toFixed(3)})`).join(', ');
src=src.replace(/local WORLD_MIN_X = -1100[\s\S]*?local WATER_SURFACE_Y = 0/,
 `local WORLD_MIN_X = ${bounds.minX}\nlocal WORLD_MAX_X = ${bounds.maxX}\nlocal WORLD_MIN_Z = ${bounds.minZ}\nlocal WORLD_MAX_Z = ${bounds.maxZ}\nlocal WATER_SURFACE_Y = 0`);
src=src.replace('Shape: "Box" | "Circle",','Shape: "Box" | "Circle" | "Polygon",\n\tPolygon: { Point2D }?,');
const seamNames=['SunnyIsland_LanternHarbor','LanternHarbor_Driftshore','Inner_OuterWaters','Bluewide_DeepReef','DeepReef_SunkenReach'];
const chains=[...seams,[[1000,280],seams[0].at(-1),seams[1].at(-1),[1000,-2200]]];
replaceSection('-- Shared curved interior seam polylines','local function buildZoneSpec',
 'local SEAMS: { SeamSpec } = table.freeze({\n'+chains.map((p,i)=>
 `\ttable.freeze({ Id = "S${i+1}", Label = "${seamNames[i]}", Color = Color3.fromRGB(120, 190, 210), Points = table.freeze({ ${pts(p)} }) }),`).join('\n')+'\n})');
const ids=['SunnyIsland','LanternHarbor','Driftshore','Bluewide','DeepReef','SunkenReach'];
replaceSection('local sunnyPoly:', 'local ZONES_BY_ID:',
 zones.map((z,i)=>`local ${ids[i]}Poly: { Point2D } = { ${pts(z.poly)} }`).join('\n'));
for(let i=0;i<ids.length;i++){
 const re=new RegExp('(\\n\\t'+ids[i]+' = buildZoneSpec\\([\\s\\S]*?)\\b(?:sunnyPoly|harborPoly|driftPoly|bluewidePoly|deepReefPoly|sunkenPoly)');
 if(!re.test(src))throw Error('Missing zone '+ids[i]);
 src=src.replace(re,(_,prefix)=>prefix+ids[i]+'Poly');
}
const anchors=islands.map(o=>[o.x,o.z]);
for(const [old,p] of [[0,anchors[0]],[1,anchors[1]],[2,anchors[2]],[3,[1650,-1950]],[4,anchors[3]],[5,anchors[4]]]){
 const re=new RegExp('(\\n\\t'+ids[old]+' = buildZoneSpec\\([\\s\\S]*?)Vector3.new\\([^)]*\\)');
 src=src.replace(re,(_,prefix)=>prefix+`Vector3.new(${p[0]}, 0, ${p[1]})`);
}
src=src.replace(/MinX = -385,[\s\S]*?Chance = 0.72,/,'MinX = 70,\n\t\t\tMaxX = 570,\n\t\t\tMinZ = -630,\n\t\t\tMaxZ = -540,\n\t\t\tChance = 0.72,');
src=src.replace(/MinX = -53,[\s\S]*?Chance = 0.70,/,'MinX = -410,\n\t\t\tMaxX = -280,\n\t\t\tMinZ = -955,\n\t\t\tMaxZ = -855,\n\t\t\tChance = 0.70,');
const coasts=[sunny,harbor,...regions.map(r=>r.coast.map(([x,z])=>[x+r.center[0],z+r.center[1]]))];
replaceSection('-- Solid island footprints','local function pointInPolygon',
 'local LAND_CUTOUTS: { LandCutout } = table.freeze({\n'+coasts.map((p,i)=>
 `\ttable.freeze({ Id = "${islands[i].id}Land", Shape = "Polygon" :: "Polygon", Polygon = table.freeze({ ${pts(p)} }) }),`).join('\n')+'\n})');
src=src.replace('if cutout.Shape == "Circle" then','if cutout.Shape == "Polygon" then\n\t\t\tlocal poly = cutout.Polygon :: { Point2D }\n\t\t\tif pointInPolygon(x, z, poly) then return true end\n\t\t\tfor j = 1, #poly do\n\t\t\t\tlocal a, b = poly[j], poly[j % #poly + 1]\n\t\t\t\tif distSqPointToSegment(x, z, a.X, a.Z, b.X, b.Z) <= margin * margin + 1e-8 then return true end\n\t\t\tend\n\t\telseif cutout.Shape == "Circle" then');
src=src.replace(/--\[\[[\s\S]*?\]\]/,'-- Proposed Step 10.1 layout. Review before replacing the live ZoneMapConfig.');
fs.writeFileSync(path.join(dir,'ZoneMapConfig.proposed.luau'),src);
console.log('Wrote proposed zone configuration with '+coasts.length+' land exclusions');
