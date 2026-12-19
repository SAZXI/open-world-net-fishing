const fs=require('node:fs'),path=require('node:path'),dir=__dirname;
const read=n=>JSON.parse(fs.readFileSync(path.join(dir,n),'utf8'));
const parts=read('studio_underwater_art_readback.json'),sites=read('underwater_art_sites.json');
const dot=(a,b)=>a.reduce((s,v,i)=>s+v*b[i],0),sub=(a,b)=>a.map((v,i)=>v-b[i]);
const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
const unit=a=>a.map(v=>v/(Math.hypot(...a)||1));
const fw=[[0,1,2],[3,5,4],[0,3,4,1],[1,4,5,2],[0,2,5,3]];
const fb=[[0,1,3,2],[4,6,7,5],[0,4,5,1],[2,3,7,6],[0,2,6,4],[1,5,7,3]];
const txt=(x,y,s,n=16)=>`<text x="${x}" y="${y}" font-size="${n}" font-family="Arial" fill="#f4ead0">${s}</text>`;
function panel(name,index,title){
 const site=sites[Number(name.split('_')[1])-1],origin=[site.x,site.y,site.z];
 const view=unit([1,.85,1]),right=unit([view[2],0,-view[0]]),up=unit(cross(view,right));
 const proj=p=>[dot(p,right),-dot(p,up)],faces=[];
 function add(v,color){
  const n=unit(cross(sub(v[1],v[0]),sub(v[2],v[0])));
  const shade=.72+.28*Math.abs(dot(n,unit([-.4,1,-.3])));
  faces.push({v,d:v.reduce((s,a)=>s+dot(a,view),0)/v.length,c:'rgb('+color.map(k=>Math.round(k*shade)).join(',')+')'});
 }
 for(let j=1;j<7;j++)for(let i=1;i<7;i++){
  const p=(a,b)=>[-20+a*5,site.grid[b][a]-site.y-.07,-20+b*5];
  add([p(i,j),p(i+1,j),p(i+1,j+1)],[144,139,107]);
  add([p(i,j),p(i+1,j+1),p(i,j+1)],[151,144,111]);
 }
 for(const p of parts.filter(p=>p.site===name))for(const f of (p.kind==='WedgePart'?fw:fb))
  add(f.map(i=>sub(p.points[i],origin)),p.color);
 const ps=faces.flatMap(f=>f.v.map(proj)),lo=[0,1].map(i=>Math.min(...ps.map(p=>p[i]))),hi=[0,1].map(i=>Math.max(...ps.map(p=>p[i])));
 const x=15+index*395,y=70,w=380,h=340,scale=Math.min((w-24)/(hi[0]-lo[0]),(h-48)/(hi[1]-lo[1]));
 const ox=x+(w-(hi[0]-lo[0])*scale)/2,oy=y+34+(h-45-(hi[1]-lo[1])*scale)/2;
 let out=`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="8" fill="#28576a"/>`+txt(x+12,y+23,title,17);
 for(const f of faces.sort((a,b)=>a.d-b.d)){
  const q=f.v.map(p=>{const [u,v]=proj(p);return [ox+(u-lo[0])*scale,oy+(v-lo[1])*scale]});
  out+=`<polygon points="${q.map(a=>a.map(n=>n.toFixed(1)).join(',')).join(' ')}" fill="${f.c}" stroke="${f.c}" stroke-width=".25"/>`;
 }
 return out;
}
let svg='<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="450"><rect width="1200" height="450" fill="#102735"/>';
svg+=txt(20,33,'Horizon · underwater art',24)+txt(20,55,'Studio geometry projections',14);
[['Sunny_1','Sunny · sand ripples'],['Harbor_3','Harbor · reef'],['Bluewide_9','Bluewide · rock ridge']].forEach(([n,t],i)=>svg+=panel(n,i,t));
svg+=txt(20,436,'Floor and lighting are approximated. Water appearance is not shown.',14)+'</svg>';
fs.writeFileSync(path.join(dir,'underwater-art-projection.svg'),svg);
