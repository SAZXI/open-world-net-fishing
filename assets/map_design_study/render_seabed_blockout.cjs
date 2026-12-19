const fs=require('node:fs'),path=require('node:path');
const {bounds,islands}=require('./build_redesign_blueprint.cjs');
const {floor}=require('./audit_seabed_blockout.cjs');
const ts=JSON.parse(fs.readFileSync(path.join(__dirname,'studio_seabed_manifest.json'),'utf8'));
const xy=p=>[40+(p[0]-bounds.minX)*.12,100+(p[2]-bounds.minZ)*.12];
const text=(x,y,s,n=15)=>`<text x="${x}" y="${y}" fill="#e5ede4" font-size="${n}" font-family="Arial">${s}</text>`;
const color=y=>y> -16?'#a39a6e':y> -35?'#7d856c':y> -60?'#627475':'#4e646f';
let s='<svg xmlns="http://www.w3.org/2000/svg" width="1100" height="740"><rect width="1100" height="740" fill="#102735"/>';
s+=text(24,36,'Horizon · seabed blockout',24)+text(24,60,'Generated floor geometry · water level Y 0');
for(const t of ts)s+=`<polygon points="${t.points.map(p=>xy(p).join(',')).join(' ')}" fill="${color(t.points.reduce((n,p)=>n+p[1],0)/3)}"/>`;
for(const o of islands){const [x,y]=xy([o.x,0,o.z]);s+=text(x+5,y,o.id,14)}
s+=text(580,110,'Depth bands',20);
for(const [i,[name,c]] of [['0 to −16','#a39a6e'],['−16 to −35','#7d856c'],['−35 to −60','#627475'],['Below −60','#4e646f']].entries()){
 s+=`<rect x="580" y="${130+i*28}" width="22" height="18" fill="${c}"/>`+text(610,144+i*28,name);
}
function section(x,z1,z2,y,title){
 const pts=Array.from({length:101},(_,i)=>{const z=z1+(z2-z1)*i/100;return [580+i*4.7,y-floor(x,z)*1.25]});
 return text(580,y-25,title,17)+`<path d="M580 ${y} ${pts.map(p=>'L'+p.join(' ')).join(' ')} L1050 ${y}Z" fill="#7d856c"/><path d="M580 ${y} H1050" stroke="#a2cbd0" stroke-dasharray="4 4"/>`;
}
s+=section(300,-750,0,300,'Sunny area · north–south section');
s+=section(-540,-3000,-2400,445,'Deep Rift · north–south section');
s+=section(800,-4200,-3350,590,'Sunken Reach · north–south section');
s+=text(580,724,'Sections use generated floor heights.',13)+'</svg>';
fs.writeFileSync(path.join(__dirname,'studio-seabed-plan.svg'),s);
