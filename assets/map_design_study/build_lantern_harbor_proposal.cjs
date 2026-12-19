// Planning illustration. X/Z coordinates are in studs.
const fs=require('node:fs');
const path=require('node:path');
const coast=[[-750,-940],[-722,-1030],[-650,-1090],[-560,-1110],[-465,-1070],[-400,-1030],[-350,-1000],[-330,-975],[-400,-970],[-470,-960],[-490,-930],[-470,-905],[-445,-900],[-420,-880],[-350,-875],[-390,-825],[-480,-765],[-600,-750],[-700,-790],[-750,-865]];
function inside([x,z],poly) {
  let hit=false;
  for(let i=0,j=poly.length-1;i<poly.length;j=i++) {
    const a=poly[i],b=poly[j];
    if((a[1]>z)!==(b[1]>z) && x<(b[0]-a[0])*(z-a[1])/(b[1]-a[1])+a[0]) hit=!hit;
  }
  return hit;
}
for(const [x,z] of coast) if(((x+560)/260)**2+((z+930)/200)**2>=1) throw Error('Coast outside footprint '+[x,z]);
for(const p of [[-498,-898],[-462,-898],[-498,-862],[-462,-862],[-650,-1060],[-395,-1015]]) {
  if(!inside(p,coast)) throw Error('Land feature outside coast '+p);
}
module.exports = { coast, inside };
if (require.main === module) {
const xy=([x,z])=>[45+(x+850)*.9,112+(z+1160)*.9];
const rect=(x,y,w,h,c,stroke='none',extra='')=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${c}" stroke="${stroke}" ${extra}/>`;
const txt=(x,y,t,n=14,c='#e9f4ec',extra='')=>`<text x="${x}" y="${y}" font-size="${n}" fill="${c}" ${extra}>${t}</text>`;
const poly=(p,c,stroke='none')=>`<polygon points="${p.map(q=>xy(q).join(',')).join(' ')}" fill="${c}" stroke="${stroke}" stroke-width="1.5"/>`;
const line=(a,b,c,w=2,d='')=>{const [x,y]=xy(a),[u,v]=xy(b);return `<path d="M${x} ${y} L${u} ${v}" stroke="${c}" stroke-width="${w}" stroke-dasharray="${d}" fill="none"/>`;};
const wr=(x,z,w,d,c,stroke='none')=>{const [u,v]=xy([x,z]);return rect(u,v,w*.9,d*.9,c,stroke);};
const badge=(p,n)=>{const [x,y]=xy(p);return `<circle cx="${x}" cy="${y}" r="10" fill="#102735" stroke="#fff0bb" stroke-width="1.5"/>`+txt(x,y+4,n,12,'#fff0bb','text-anchor="middle" font-weight="bold"');};
let s='<svg xmlns="http://www.w3.org/2000/svg" width="1100" height="710" viewBox="0 0 1100 710"><g font-family="Arial,sans-serif">';
s+=rect(0,0,1100,710,'#102735')+txt(24,35,'Lantern Harbor | spatial design proposal',25)+txt(24,59,'Planning views · coordinates in studs · north is up',14,'#a9c9cf');
s+=rect(45,112,630,405,'#236b80','#8bb5bd');
for(let x=-850;x<=-150;x+=50) s+=line([x,-1160],[x,-710],'#477f8c',.6);
for(let z=-1150;z<=-710;z+=50) s+=line([-850,z],[-150,z],'#477f8c',.6);
const [cx,cy]=xy([-560,-930]);
s+=`<ellipse cx="${cx}" cy="${cy}" rx="234" ry="180" fill="none" stroke="#b9d4d1" stroke-dasharray="5 5"/>`;
s+=poly(coast,'#bd9c66','#e4ca8d');
s+='<defs><clipPath id="land">'+poly(coast,'white')+'</clipPath></defs><g clip-path="url(#land)">';
s+=poly([[-760,-950],[-715,-1040],[-640,-1090],[-550,-1100],[-470,-1050],[-390,-1020],[-440,-985],[-530,-970],[-560,-910],[-470,-855],[-400,-820],[-500,-760],[-700,-790]],'#669862');
s+=poly([[-745,-950],[-690,-1050],[-600,-1070],[-620,-980],[-700,-910]],'#527653');
s+=poly([[-690,-1050],[-640,-1090],[-600,-1070],[-620,-980]],'#82a46c');
s+=poly([[-470,-1050],[-400,-1030],[-350,-1000],[-410,-990]],'#7c9369')+'</g>';
// Quay and paths follow the sheltered southern shore.
s+=line([-650,-1060],[-585,-1000],'#e7cf96',5)+line([-585,-1000],[-540,-925],'#e7cf96',5);
s+=line([-540,-925],[-480,-880],'#e7cf96',7)+line([-480,-880],[-430,-890],'#e7cf96',6);
s+=line([-540,-925],[-490,-930],'#e7cf96',6)+line([-585,-1000],[-560,-1060],'#e7cf96',4);
s+=line([-560,-1060],[-470,-1040],'#e7cf96',4)+line([-470,-1040],[-395,-1015],'#e7cf96',4);
s+=line([-490,-930],[-470,-905],'#ac774b',9)+line([-470,-905],[-430,-890],'#ac774b',9);
s+=wr(-430,-906,60,12,'#ac774b','#e4bd83')+wr(-382,-918,12,36,'#ac774b','#e4bd83');
s+=wr(-498,-898,36,36,'#bd8451','#f1d79b')+wr(-658,-1068,16,16,'#e4d5a6','#f1d79b');
s+=wr(-411,-1027,32,24,'#8b785d','#e4bd83');
s+=line([-200,-930],[-355,-900],'#fff0bb',2,'5 4');
[[[-650,-1060],'1'],[[-395,-1015],'2'],[[-480,-880],'3'],[[-480,-925],'4'],[[-375,-900],'5'],[[-200,-930],'W']].forEach(([p,n])=>s+=badge(p,n));
s+=txt(45,540,'– – –  Island reservation',13,'#a9c9cf')+txt(285,540,'Gold line · boat approach',13,'#a9c9cf');
s+=txt(45,571,'Footprint · 520 × 400 studs',18)+txt(45,596,'East facing inlet shelters the quay and boat dock.',14,'#a9c9cf');
s+=txt(45,620,'Water enters from W2 to the east. The arch marks the north headland.',14,'#a9c9cf');
// Illustrative views, with exaggerated vertical scale.
s+=rect(705,90,370,225,'#193744','#41606b','rx="8"')+txt(721,115,'Side view · harbor entrance',17);
s+=rect(721,130,338,150,'#345d72')+rect(721,217,338,63,'#26748a');
s+='<path d="M721 255 L760 248 L796 237 L831 218 L863 212 L895 197 L931 183 L960 176 L992 193 L1026 211 L1059 220 L1059 280 L721 280Z" fill="#a98a58"/><path d="M831 218 L863 212 L895 197 L931 183 L960 176 L992 193 L1026 211 L992 201 L960 186 L934 192 L900 206 L865 220Z" fill="#669862"/>';
s+=rect(763,211,78,5,'#c49762')+txt(721,300,'Water Y 0 · quay +3 · cliffs rise inland',12,'#c1d8d7');
s+=rect(705,328,370,235,'#193744','#41606b','rx="8"')+txt(721,353,'Boat view · approaching from east',17);
s+=rect(721,367,338,168,'#71b3c4')+rect(721,470,338,65,'#267f93');
s+='<path d="M721 470 L752 441 L780 434 L819 451 L846 443 L880 459 L915 444 L943 421 L978 429 L1010 445 L1059 463 L1059 480 L721 480Z" fill="#537e59"/><path d="M721 470 L752 451 L780 448 L819 460 L846 453 L880 469 L915 455 L943 436 L978 442 L1010 454 L1059 463 L1059 480 L721 480Z" fill="#8b785d"/>';
s+='<path d="M771 446 L776 404 L788 404 L794 446Z" fill="#e4d5a6"/><path d="M772 404 L782 395 L792 404Z" fill="#bd8451"/><path d="M945 443 L947 421 L960 414 L980 417 L988 442 L978 443 L974 429 L960 428 L956 443Z" fill="#665f4e"/><path d="M818 480 L900 480 L910 485 L811 485Z" fill="#ac774b"/>';
s+=txt(721,550,'Lighthouse and arch frame the inlet',12,'#c1d8d7')+txt(705,595,'Map key',17);
['1  Lighthouse','2  Rock arch','3  Shop and selling','4  Curved quay','5  Boat dock','W  W2 approach'].forEach((v,i)=>s+=txt(705+(i>=3?185:0),620+(i%3)*23,v,13,'#dcece8'));
s+=txt(24,692,'Horizon · Step 4 · Proposed layout for review',14,'#a9c9cf')+'</g></svg>';
fs.writeFileSync(path.join(__dirname,'lantern-harbor-spatial-proposal.svg'),s);
}
