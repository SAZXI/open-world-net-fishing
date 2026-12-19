const fs=require('node:fs'),path=require('node:path');
const dir=__dirname,m=JSON.parse(fs.readFileSync(path.join(dir,'studio_outer_blockout_manifest.json'),'utf8'));
const centers=[['Driftshore',450,-1620,1.25],['DeepRift',-540,-2700,2.1],['SunkenReach',800,-3750,.85]];
const label=(x,y,s,n=15)=>`<text x="${x}" y="${y}" font-size="${n}" fill="#f6e8c6" font-family="Arial">${s}</text>`;
const col=c=>'rgb('+c.join(',')+')';
const hull=p=>{p=[...new Map(p.map(a=>[a.join(','),a])).values()].sort((a,b)=>a[0]-b[0]||a[1]-b[1]);
 const cross=(a,b,c)=>(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]);
 const half=q=>{let h=[];for(let a of q){while(h.length>1&&cross(h.at(-2),h.at(-1),a)<=0)h.pop();h.push(a)}return h};
 return [...half(p).slice(0,-1),...half(p.slice().reverse()).slice(0,-1)]};
let s='<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="860"><rect width="1200" height="860" fill="#102735"/>';
s+=label(28,36,'Outer regions · proposed blockout',25);
for(let i=0;i<3;i++){
 const [name,cx,cz,k]=centers[i],ox=20+(i%2)*590,oy=65+Math.floor(i/2)*385;
 s+=`<g transform="translate(${ox} ${oy})"><rect width="570" height="365" rx="8" fill="#246b80"/>`;
 s+=label(15,25,name,19);
 const xy=p=>[285+(p[0]-cx)*k*.9,190+(p[2]-cz)*k*.9];
 const ts=m.triangles.filter(t=>t.name.startsWith(name)).sort((a,b)=>Math.max(...a.points.map(p=>p[1]))-Math.max(...b.points.map(p=>p[1])));
 for(const t of ts){const p=t.points.map(xy);s+=`<polygon points="${p.map(q=>q.join(',')).join(' ')}" fill="${col(t.color)}"/>`}
 for(const b of m.boxes.filter(b=>b.name.startsWith(name)&&!b.name.includes('Pile'))){
  let [x,y,z]=b.position,[w,h,d]=b.size;
  s+=`<rect x="${285+(x-cx-w/2)*k*.9}" y="${190+(z-cz-d/2)*k*.9}" width="${w*k*.9}" height="${d*k*.9}" fill="${col(b.color)}"/>`;
 }
 s+='</g>';
}
s+='<g transform="translate(610 450)"><rect width="570" height="365" rx="8" fill="#246b80"/>'+label(15,25,'Bluewide · open water',19)+label(25,75,'Fishing and sailing corridor',16)+label(25,101,'W7 remains clear of island geometry.',14)+'</g>';
s+=label(25,846,'Plan views from the generated manifest · Studio staging pending',15)+'</svg>';
fs.writeFileSync(path.join(dir,'outer-blockout-plan.svg'),s);
