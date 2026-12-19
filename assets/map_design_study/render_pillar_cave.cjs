const fs=require('node:fs'),path=require('node:path'),dir=__dirname;
const m=JSON.parse(fs.readFileSync(path.join(dir,'studio_outer_blockout_manifest.json'),'utf8'));
const ux=50/Math.hypot(50,70),uz=70/Math.hypot(50,70);
const local=([x,y,z])=>[(x-800)*ux+(z+3750)*uz,-(x-800)*uz+(z+3750)*ux,y];
const rock=m.triangles.filter(t=>/^SunkenReach_(Column|Spur)/.test(t.name)).map(t=>t.points.map(local));
function edge(y){
 let best=0;
 for(const tri of rock){
  const hits=[];
  for(let i=0;i<3;i++){
   let a=tri[i],b=tri[(i+1)%3];
   if((a[2]>y)!==(b[2]>y)){let t=(y-a[2])/(b[2]-a[2]);hits.push([a[0]+t*(b[0]-a[0]),a[1]+t*(b[1]-a[1])])}
  }
  if(hits.length===2&&(hits[0][1]>0)!==(hits[1][1]>0)){
   let t=-hits[0][1]/(hits[1][1]-hits[0][1]);best=Math.max(best,hits[0][0]+t*(hits[1][0]-hits[0][0]))
  }
 }return best;
}
const X=u=>90+u*7,Y=y=>525-(y+15)*6;
const text=(x,y,s,n=16)=>`<text x="${x}" y="${y}" font-size="${n}" fill="#f1e7cf" font-family="Arial">${s}</text>`;
let s='<svg xmlns="http://www.w3.org/2000/svg" width="940" height="640"><rect width="940" height="640" fill="#102735"/>';
s+=text(24,35,'Sunken Reach · market inside the pillar',24)+text(24,60,'Center section · entrance faces the landing');
s+=`<rect x="70" y="100" width="800" height="440" fill="#28576a"/>`;
let p=[[X(0),Y(-15)],[X(0),Y(55)]];
for(let y=55;y>=-15;y-=.5)p.push([X(Math.min(100,edge(y))),Y(y)]);
s+=`<polygon points="${p.map(a=>a.join(',')).join(' ')}" fill="#61767d"/>`;
// The opening is the center section of the carved volume.
s+=`<path d="M${X(18)} ${Y(2.8)} L${X(18)} ${Y(18)} L${X(edge(18))} ${Y(18)} L${X(edge(2.8))} ${Y(2.8)}Z" fill="#28576a"/>`;
s+=`<rect x="${X(18)}" y="${Y(3.23)}" width="${68*7}" height="5" fill="#bd854c"/>`;
s+=`<rect x="${X(30)}" y="${Y(6.1)}" width="20" height="17" fill="#d9b27a"/><rect x="${X(30)}" y="${Y(12)}" width="24" height="8" fill="#e0ac4f"/>`;
s+=`<path d="M70 ${Y(0)} H870" stroke="#abd9dc" stroke-dasharray="6 4"/>`;
s+=text(650,Y(0)+19,'Water level')+text(X(23),Y(12)-15,'Market')+text(X(62),Y(3)+26,'Landing approach');
s+=text(24,579,'The opening leads to a counter and walkway inside the rock.')+text(24,610,'Section derived from the pillar geometry. Vertical scale is exaggerated.',14)+'</svg>';
fs.writeFileSync(path.join(dir,'pillar-market-section.svg'),s);
