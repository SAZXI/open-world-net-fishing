// Planning illustration only. X and Z are in studs; north is negative Z.
const fs = require('node:fs');
const path = require('node:path');
const coast = [[170,-520],[225,-470],[300,-455],[375,-470],[430,-520],[480,-490],[520,-440],[590,-405],[650,-365],[705,-315],[730,-260],[700,-140],[620,-105],[500,-100],[410,-110],[370,-120],[300,-85],[230,-120],[190,-110],[80,-100],[-20,-105],[-100,-140],[-130,-260],[-105,-315],[-20,-365],[80,-410],[120,-490]].map(([x,z])=>[250+(x-300)*4/3,-270+(z+260)*1.1]);
const plots = [
  [-177,-292],[-43,-292],[90,-292],[-177,-182],[-43,-182],[90,-182],
  [410,-292],[543,-292],[677,-292],[410,-182],[543,-182],[677,-182]
];
function inside(p, polygon) {
  let hit=false;
  for(let i=0,j=polygon.length-1;i<polygon.length;j=i++) {
    const a=polygon[i],b=polygon[j];
    if((a[1]>p[1])!==(b[1]>p[1]) && p[0]<(b[0]-a[0])*(p[1]-a[1])/(b[1]-a[1])+a[0]) hit=!hit;
  }
  return hit;
}
module.exports = { coast, plots, inside };
if (require.main === module) {
for(const [x,z,w,d] of [...plots.map(([x,z])=>[x-40,z-40,80,80]),[342,-438,36,36]]) {
  for(const p of [[x,z],[x+w,z],[x,z+d],[x+w,z+d]]) {
    if(!inside(p,coast)) throw Error('Pad corner outside proposed coast: '+p);
    if(((p[0]-250)/600)**2+((p[1]+270)/330)**2>=1) throw Error('Pad outside reservation: '+p);
  }
}
const xy=([x,z])=>[45+(x+400)*.5,112+(z+700)*.5];
const rect=(x,y,w,h,c,stroke='none',extra='')=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${c}" stroke="${stroke}" ${extra}/>`;
const txt=(x,y,t,n=14,c='#e9f4ec',extra='')=>`<text x="${x}" y="${y}" font-size="${n}" fill="${c}" ${extra}>${t}</text>`;
const poly=(a,c,stroke='none')=>`<polygon points="${a.map(p=>xy(p).join(',')).join(' ')}" fill="${c}" stroke="${stroke}" stroke-width="1.5"/>`;
const wr=(x,z,w,d,c,stroke='none',extra='')=>{const [u,v]=xy([x,z]);return rect(u,v,w*.5,d*.5,c,stroke,extra);};
const line=(a,b,c,w=2,d='')=>{const [x,y]=xy(a),[u,v]=xy(b);return `<path d="M${x} ${y} L${u} ${v}" stroke="${c}" stroke-width="${w}" fill="none" stroke-dasharray="${d}"/>`;};
const badge=(p,n)=>{const [x,y]=xy(p);return `<circle cx="${x}" cy="${y}" r="10" fill="#102735" stroke="#fff0bb" stroke-width="1.5"/>`+txt(x,y+4,n,12,'#fff0bb','text-anchor="middle" font-weight="bold"');};
let s='<svg xmlns="http://www.w3.org/2000/svg" width="1150" height="750" viewBox="0 0 1150 750"><g font-family="Arial,sans-serif">';
s+=rect(0,0,1150,750,'#102735')+txt(24,35,'Sunny Island | expanded spatial proposal',25)+txt(24,59,'Planning views • coordinates in studs • north is up',14,'#a9c9cf');
s+=rect(45,112,650,400,'#236b80','#8bb5bd');
for(let x=-400;x<=900;x+=50) s+=line([x,-700],[x,100],'#477f8c',.6);
for(let z=-700;z<=100;z+=50) s+=line([-400,z],[900,z],'#477f8c',.6);
const [cx,cy]=xy([250,-270]);
s+=`<ellipse cx="${cx}" cy="${cy}" rx="300" ry="165" fill="none" stroke="#b9d4d1" stroke-dasharray="5 5"/>`;
s+=poly(coast,'#d7b777','#f1d79b');
s+='<defs><clipPath id="land">'+poly(coast,'white')+'</clipPath></defs><g clip-path="url(#land)">';
s+=poly([[-120,-280],[-65,-320],[100,-360],[190,-450],[235,-410],[300,-420],[360,-430],[430,-480],[550,-380],[700,-285],[690,-125],[410,-130],[300,-100],[190,-130],[-80,-130]],'#669862');
s+=poly([[220,-260],[235,-300],[295,-290],[350,-300],[380,-250],[360,-205],[300,-105],[240,-180]],'#457b54');
s+=poly([[235,-255],[295,-290],[300,-220]],'#588b59')+poly([[300,-220],[350,-300],[380,-250]],'#78a66b')+poly([[240,-190],[300,-220],[360,-205],[300,-105]],'#396b4d');
s+='</g>';
// Promenades run between the plot rows.
for(const [a,b] of [[-177,90],[410,677]]) s+=line([a,-237],[b,-237],'#e7cf96',6);
s+=line([90,-237],[200,-237],'#e7cf96',6)+line([200,-237],[300,-340],'#e7cf96',6);
s+=line([410,-237],[350,-237],'#e7cf96',6)+line([350,-237],[350,-350],'#e7cf96',6);
s+=line([300,-340],[300,-465],'#e7cf96',8)+line([300,-370],[360,-420],'#e7cf96',6)+line([360,-420],[480,-470],'#e7cf96',5);
s+=line([258,-315],[300,-315],'#e7cf96',5);
plots.forEach(([x,z],i)=>{
  s+=wr(x-40,z-40,80,80,'#8eae70','#e2d29a');
  const rear=z===-182;
  const localZ=(offset,depth)=>z+(rear?-offset-depth:offset);
  for(let row=0;row<2;row++) for(let col=0;col<3;col++)
    s+=wr(x-28+col*17,localZ(-30+row*17,12),12,12,row?'none':'#49a9b1','#d5e4bd',row?'stroke-dasharray="2 2"':'');
  s+=wr(x-22,localZ(5,25),35,25,'#b39364','#dfc994');
  s+=line([x+30,z+(rear?-40:40)],[x+30,-237],'#e7cf96',4);
  const [u,v]=xy([x+30,z+32]);s+=txt(u,v,String(i+1),11,'#243f32','text-anchor="middle" font-weight="bold"');
});
s+=wr(294,-565,12,110,'#ac774b','#e4bd83')+wr(282,-577,36,12,'#ac774b','#e4bd83');
s+=wr(474,-527,12,55,'#ac774b','#e4bd83')+wr(462,-539,36,12,'#ac774b','#e4bd83');
s+=wr(342,-438,36,36,'#bd8451','#f1d79b')+wr(249,-321,18,12,'#795638','#f1d79b');
s+=line([300,-340],[300,-660],'#fff0bb',1.5,'4 4');
[[[300,-340],'1'],[[300,-510],'2'],[[486,-510],'3'],[[360,-420],'4'],[[258,-315],'5']].forEach(([p,n])=>s+=badge(p,n));
s+=txt(45,535,'– – –  Island reservation',13,'#a9c9cf')+txt(285,535,'Cove and open sea to the north',13,'#a9c9cf');
s+=txt(45,557,'12 plots · 80 × 80 studs · two rows of three on each wing',14);
s+=txt(45,579,'Blue pools are inside each plot. Dashed pools reserve space for later.',13,'#a9c9cf');
// Compare the old and new reservations at the same scale.
s+=txt(45,610,'Footprint comparison',16);
s+='<ellipse cx="165" cy="674" rx="108" ry="59.4" fill="#296c80" stroke="#b9d4d1"/><ellipse cx="165" cy="674" rx="81" ry="54" fill="none" stroke="#e7cf96" stroke-dasharray="4 4"/>';
s+=txt(290,651,'New · 1,200 × 660 studs',15)+txt(290,676,'Previous · 900 × 600 studs',14,'#e7cf96')+txt(290,700,'About 47% more reserved area',14,'#a9c9cf');
// Side section is illustrative and vertically exaggerated.
s+='<g transform="translate(45 0)">';
s+=rect(690,90,386,230,'#193744','#41606b','rx="8"')+txt(706,115,'Side view · center of cove',17);
s+=rect(706,130,354,155,'#345d72')+rect(706,219,354,66,'#26748a');
s+='<path d="M706 233 L750 230 L795 219 L827 207 L862 202 L903 174 L941 180 L986 199 L1028 217 L1060 224 L1060 285 L706 285Z" fill="#a98a58"/><path d="M827 207 L862 202 L903 174 L941 180 L986 199 L1028 217 L986 207 L940 190 L905 185 L864 209Z" fill="#669862"/>';
s+=rect(757,213,75,5,'#c49762')+txt(713,306,'Water Y 0 · beach +2 · ridge +14 to +24',12,'#c1d8d7');
s+=rect(690,332,386,270,'#193744','#41606b','rx="8"')+txt(706,357,'Player view · facing north',17);
s+=rect(706,372,354,199,'#71b3c4');
s+='<path d="M706 455 L758 439 L798 449 L833 432 L864 448 L900 439 L950 452 L1004 434 L1060 450 L1060 504 L706 504Z" fill="#669862"/><path d="M706 471 L770 454 L828 468 L879 451 L933 463 L991 452 L1060 469 L1060 571 L706 571Z" fill="#267f93"/><path d="M706 515 L776 493 L837 506 L898 493 L965 503 L1012 485 L1060 496 L1060 571 L706 571Z" fill="#d7b777"/><path d="M865 494 L876 494 L884 467 L875 467Z M854 465 L900 465 L900 470 L854 470Z" fill="#ac774b"/>';
s+=txt(706,590,'Dock centered in the first view',12,'#c1d8d7')+txt(690,630,'Map key',17);
['1  Spawn','2  Fishing pier','3  Boat dock','4  Shop and selling','5  Record board','Blue  Start pools','Dashed  Future pools'].forEach((v,i)=>s+=txt(690+(i>=4?190:0),655+(i%4)*24,v,13,'#dcece8'));
s+='</g>'+txt(24,741,'Horizon • Step 3 • Proposed layout for review',14,'#a9c9cf')+'</g></svg>';
fs.writeFileSync(path.join(__dirname,'sunny-island-spatial-proposal.svg'),s);

// Enlarged view of one plot so its expansion space is easy to review.
let detail='<svg xmlns="http://www.w3.org/2000/svg" width="820" height="510" viewBox="0 0 820 510"><g font-family="Arial,sans-serif">';
detail+=rect(0,0,820,510,'#102735')+txt(24,35,'Player plot | 80 × 80 studs',24)+txt(24,59,'Proposed layout · north is up',14,'#a9c9cf');
detail+=rect(65,85,360,360,'#8eae70','#e2d29a','stroke-width="2"');
detail+=txt(245,80,'80 studs',12,'#c1d8d7','text-anchor="middle"')+txt(48,265,'80',13,'#c1d8d7','text-anchor="middle"');
for(let row=0;row<2;row++) for(let col=0;col<3;col++) {
  detail+=rect(65+(12+col*17)*4.5,85+(10+row*17)*4.5,54,54,row?'none':'#49a9b1','#d5e4bd',row?'stroke-dasharray="5 4"':'');
}
detail+=rect(65+18*4.5,85+45*4.5,35*4.5,25*4.5,'#b39364','#dfc994');
detail+=rect(65+65*4.5,85+8*4.5,8*4.5,72*4.5,'#e7cf96');
detail+=rect(65,445,360,14,'#e7cf96')+txt(245,481,'Promenade side',13,'#c1d8d7','text-anchor="middle"');
detail+=txt(466,110,'Plot contents',19);
['Three starting showcase pools','Space for three future pools','Cabin or building area','Path to the entrance','Room for decorations'].forEach((v,i)=>{
  const colors=['#49a9b1','#8eae70','#b39364','#e7cf96','#8eae70'];
  detail+=rect(467,133+i*46,17,17,colors[i],'#d5e4bd',i===1?'stroke-dasharray="3 3"':'')+txt(495,147+i*46,v,15);
});
detail+=txt(466,391,'Previous pad 52 × 52',14,'#a9c9cf')+txt(466,414,'Proposed pad 80 × 80',14,'#a9c9cf')+txt(466,442,'About 2.37× the area',17,'#fff0bb');
detail+='</g></svg>';
fs.writeFileSync(path.join(__dirname,'sunny-player-plot-detail.svg'),detail);
}
