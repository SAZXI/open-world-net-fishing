// Build the coordinated 1.5x horizontal expansion from the installed world.
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const dir=__dirname,root=path.resolve(dir,'../..');
const out=path.join(dir,'world_expansion_10_7');
const centers={SunnyIsland:[250,-270],LanternHarbor:[-560,-930],Driftshore:[450,-1620],DeepReef:[-540,-2700],SunkenReach:[800,-3750]};
const landIds={ALand:'SunnyIsland',BLand:'LanternHarbor',CLand:'Driftshore',DLand:'DeepReef',ELand:'SunkenReach'};
const offset=id=>centers[id].map(v=>v*.5);
const num=n=>String(Math.round(n*1000000)/1000000);
const vector=(s,dx,dz)=>s.replace(/Vector3\.new\((-?[\d.]+),\s*(-?[\d.]+),\s*(-?[\d.]+)\)/g,(_,x,y,z)=>'Vector3.new('+num(+x+dx)+', '+y+', '+num(+z+dz)+')');
const scaledVectors=s=>s.replace(/Vector3\.new\((-?[\d.]+),\s*(-?[\d.]+),\s*(-?[\d.]+)\)/g,(_,x,y,z)=>'Vector3.new('+num(+x*1.5)+', '+y+', '+num(+z*1.5)+')');
const points=(s,dx,dz,scale=1)=>s.replace(/\bpt\((-?[\d.]+),\s*(-?[\d.]+)\)/g,(_,x,z)=>'pt('+num(+x*scale+dx)+', '+num(+z*scale+dz)+')');
function section(s,a,b,fn){
 const i=s.indexOf(a),j=s.indexOf(b,i);
 if(i<0||j<0) throw Error('Missing section '+a);
 return s.slice(0,i)+fn(s.slice(i,j))+s.slice(j);
}
const files=[];
function write(p,fn){
 const saved=path.join(out,'original',p);
 const original=fs.readFileSync(fs.existsSync(saved)?saved:path.join(root,'src',p));
 const source=original.toString('utf8').replace(/\r\n/g,'\n');
 const changed=fn(source);
 if(changed===source) throw Error('No change '+p);
 const bytes=Buffer.from(changed.replace(/\n/g,'\r\n'));
 for(const [folder,data] of [['src',bytes],['original',original]]){
  const target=path.join(out,folder,p);fs.mkdirSync(path.dirname(target),{recursive:true});fs.writeFileSync(target,data);
 }
 const hash=b=>crypto.createHash('sha256').update(b).digest('hex');
 files.push({path:p,original:hash(original),expanded:hash(bytes)});
}
const shared='ReplicatedStorage/Shared/';
write(shared+'ZoneMapConfig.luau',s=>{
 for(const [key,value] of Object.entries({WORLD_MIN_X:-1950,WORLD_MAX_X:4050,WORLD_MIN_Z:-6780,WORLD_MAX_Z:420})){
  const re=new RegExp('(local '+key+' = )-?\\d+');
  if(!re.test(s)) throw Error(key);s=s.replace(re,'$1'+value);
 }
 s=section(s,'local SEAMS:','local function buildZoneSpec',v=>points(v,0,0,1.5));
 s=section(s,'local SunnyIslandPoly:','local ZONES_BY_ID:',v=>points(v,0,0,1.5));
 s=section(s,'local ZONES_BY_ID:','local ZONE_ORDER:',v=>{
  let id='';
  return v.split('\n').map(line=>{
   const m=line.match(/^\s*(\w+) = buildZoneSpec\(/);if(m)id=m[1];
   if(line.includes('Vector3.new'))return scaledVectors(line);
   if(centers[id])line=line.replace(/\b(MinX|MaxX|MinZ|MaxZ) = (-?[\d.]+)/g,(_,key,n)=>key+' = '+num(+n+offset(id)[key.endsWith('X')?0:1]));
   return line;
  }).join('\n');
 });
 s=section(s,'local LAND_CUTOUTS:','local function pointInPolygon',v=>v.split('\n').map(line=>{
  const id=line.match(/Id = "(\w+Land)"/)?.[1];
  return id&&landIds[id]?points(line,...offset(landIds[id])):line;
 }).join('\n'));
 return s;
});
write(shared+'IslandTravelLayout.luau',s=>{
 let id='';
 return s.split('\n').map(line=>{
  const key=line.match(/^\s*(\w+) = \{/);if(key&&centers[key[1]])id=key[1];
  if(/^\s*W\d+ = Vector3\.new/.test(line))return scaledVectors(line);
  const box=line.match(/Id\s*=\s*"(\w+)"/);
  if(box){
   const id=box[1].replace(/Dock$/,'');
   const dockIds={Sunny:'SunnyIsland',Harbor:'LanternHarbor',Drift:'Driftshore',Deep:'DeepReef',Sunken:'SunkenReach'};
   const island=centers[id]?id:dockIds[id];
   if(!island)throw Error('Unknown obstacle '+id);
   const [dx,dz]=offset(island);
   return line.replace(/(MinX|MaxX|MinZ|MaxZ)(\s*=\s*)(-?[\d.]+)/g,(_,k,eq,n)=>k+eq+num(+n+(k.endsWith('X')?dx:dz)));
  }
  if(centers[id]&&/Interaction =|Deck =/.test(line)){
   const [dx,dz]=offset(id);
   return line.replace(/(Interaction|Arrival|Deck|Spawn|Exit) = Vector3\.new\((-?[\d.]+),\s*(-?[\d.]+),\s*(-?[\d.]+)\)/g,(_,k,x,y,z)=>k+' = Vector3.new('+num(+x+dx)+', '+y+', '+num(+z+dz)+')');
  }
  if(line.includes('v.X>=-1300'))return line.replace('v.X>=-1300 and v.X<=2700 and v.Z>=-4520 and v.Z<=280','v.X>=-1950 and v.X<=4050 and v.Z>=-6780 and v.Z<=420');
  return line;
 }).join('\n');
});
write(shared+'BoatConfig.luau',s=>{
 s=section(s,'local WAYPOINTS:', 'local WAYPOINT_ORDER',scaledVectors);
 let id='';
 return s.split('\n').map(line=>{
  const key=line.match(/^\s*(\w+) = table\.freeze\(\{/);
  if(key){id=key[1].replace(/Market$/,'');}
  if(centers[id]&&/ArrivalFallbackPos|ArrivalLookAt/.test(line)){
   const [dx,dz]=offset(id);
   return line.replace(/(ArrivalFallbackPos|ArrivalLookAt) = Vector3\.new\((-?[\d.]+),\s*(-?[\d.]+),\s*(-?[\d.]+)\)/g,(_,k,x,y,z)=>k+' = Vector3.new('+num(+x+dx)+', '+y+', '+num(+z+dz)+')');
  }
  return line;
 }).join('\n');
});
write(shared+'OceanWaveMath.luau',s=>s.split('\n').map(line=>line.includes('CenterX=')&&line.includes('CenterZ=')?line.replace(/(CenterX|CenterZ)=(-?[\d.]+)/g,(_,k,n)=>k+'='+num(+n*1.5)):line).join('\n'));
write(shared+'WorldEnvironmentConfig.luau',s=>s.replace(/(OUTER_STORM_(?:START|FULL)_Z = )(-?[\d.]+)/g,(_,k,n)=>k+num(+n*1.5)));
write('StarterPlayer/StarterPlayerScripts/World/WorldEnvironmentController.luau',s=>s
 .replace('SUNNY_WARMTH_CENTER_X = 250','SUNNY_WARMTH_CENTER_X = 375')
 .replace('SUNNY_WARMTH_CENTER_Z = -270','SUNNY_WARMTH_CENTER_Z = -405'));
fs.writeFileSync(path.join(out,'manifest.json'),JSON.stringify({scale:1.5,origin:[0,0],files},null,2)+'\n');
console.log('Built '+files.length+' expansion sources');
