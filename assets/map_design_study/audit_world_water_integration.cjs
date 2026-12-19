const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const dir=__dirname,root=path.resolve(dir,'../..'),candidate=path.join(dir,'world_water_cutover');
const read=p=>fs.readFileSync(p,'utf8');
const manifest=JSON.parse(read(path.join(candidate,'manifest.json')));
assert.equal(new Set(manifest.files).size,manifest.files.length);
let dependencies=0;
for(const file of manifest.files) {
 const source=read(path.join(candidate,file));
 assert(source.startsWith('--!strict'),file+' needs strict mode');
 for(const match of source.matchAll(/require\(Shared:WaitForChild\("([^"]+)"\)\)/g)) {
  const dep='ReplicatedStorage/Shared/'+match[1]+'.luau';
  assert(manifest.files.includes(dep)||fs.existsSync(path.join(root,'src',dep)),file+' missing '+dep);
  dependencies++;
 }
}
const manifestFrame=JSON.parse(read(path.join(dir,'studio_world_frame_manifest.json')));
const {bounds,tiles}=manifestFrame;
const area=(bounds.maxX-bounds.minX)*(bounds.maxZ-bounds.minZ);
let covered=0;
for(let i=0;i<tiles.length;i++) {
 const {center:[x,z],size:[w,d]}=tiles[i];
 assert(w<=2048&&d<=2048);
 assert(x-w/2>=bounds.minX&&x+w/2<=bounds.maxX);
 assert(z-d/2>=bounds.minZ&&z+d/2<=bounds.maxZ);
 covered+=w*d;
 for(const other of tiles.slice(i+1)) {
  const [ox,oz]=other.center,[ow,od]=other.size;
  assert(Math.abs(x-ox)>=(w+ow)/2||Math.abs(z-oz)>=(d+od)/2,'Overlapping tiles');
 }
}
assert.equal(covered,area);
const renderer=read(path.join(candidate,'StarterPlayer/StarterPlayerScripts/World/OceanWaveVisualController.luau'));
for(const bound of ['WORLD_MIN_X','WORLD_MAX_X','WORLD_MIN_Z','WORLD_MAX_Z'])
 assert(renderer.includes('ZoneMapConfig.'+bound));
assert(renderer.includes('for x=0,3 do')&&renderer.includes('for z=0,3 do'));
const report={candidateFiles:manifest.files.length,sharedDependencies:dependencies,
 worldStuds:[bounds.maxX-bounds.minX,bounds.maxZ-bounds.minZ],fallbackTiles:tiles.length,
 coveredArea:covered,scope:'Disk structure and planar coverage only. Studio compilation and runtime remain unverified.'};
fs.writeFileSync(path.join(dir,'world_water_audit.json'),JSON.stringify(report,null,2)+'\n');
console.log(report);
