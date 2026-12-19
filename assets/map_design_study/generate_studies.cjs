// Generate learning diagrams without changing Studio or game data.
const fs = require('node:fs');
const path = require('node:path');
const source = fs.readFileSync(path.join(__dirname, '../../src/ReplicatedStorage/Shared/ZoneMapConfig.luau'), 'utf8');
const s = {};
for (let n = 1; n <= 5; n++) {
  const block = source.match(new RegExp('local SEAM_S' + n + ':.*?table\\.freeze\\(\\{(.*?)\\}\\)', 's'));
  if (!block) throw Error('Missing seam ' + n);
  s[n] = [...block[1].matchAll(/pt\((-?\d+),\s*(-?\d+)\)/g)].map(m => [+m[1], +m[2]]);
}
const rev = a => [...a].reverse();
const polys = [
  s[1], [[-1100,80], ...s[2], ...rev(s[1])],
  [...s[2].slice(0,8), ...rev(s[3])],
  [[960,80],[2500,80], ...rev(s[4]), ...s[3], ...s[2].slice(8)],
  [...s[4], ...rev(s[5])], [...s[5], [2500,-4320],[-1100,-4320]]
];
const xy = ([x,z]) => [70+(x+1100)*.17,90+(z+4320)*.17];
const txt = (x,y,t,size=14,anchor='start') => '<text x="'+x+'" y="'+y+'" font-size="'+size+'" text-anchor="'+anchor+'" fill="#eaf6f4">'+t+'</text>';
function write(name,w,h,body) {
  fs.writeFileSync(path.join(__dirname,name), '<svg xmlns="http://www.w3.org/2000/svg" width="'+w+'" height="'+h+'" viewBox="0 0 '+w+' '+h+'"><rect width="100%" height="100%" fill="#102735"/><g font-family="Arial,sans-serif">'+body+'</g></svg>');
}
let body=txt(70,34,'Horizon | zone plan study',23)+txt(70,58,'X east →   Z south ↓   •   schematic from ZoneMapConfig');
const colors=['#2996ae','#397c98','#28688a','#23577d','#24436c','#263654'];
polys.forEach((p,i)=>{body+='<polygon points="'+p.map(xy).map(a=>a.join(',')).join(' ')+'" fill="'+colors[i]+'" stroke="#91c5ce" stroke-width="1.2"/>';});
for(const [x,z,name] of [[0,-72,'Sunny'],[0,-463,'Lantern'],[180,-1120,'Driftshore'],[1620,-1240,'Bluewide'],[-260,-2700,'Deep Reef'],[1180,-3550,'Sunken']]) {
  const [a,b]=xy([x,z]); body+=txt(a,b,name,14,'middle');
}
for(const [x,z,rx,rz] of [[0,-25,58,55],[0,-560,84,70],[0,-1120,82,82],[-520,-2700,112,112],[1450,-3550,104,104]]) {
  const [a,b]=xy([x,z]); body+='<ellipse cx="'+a+'" cy="'+b+'" rx="'+rx*.17+'" ry="'+rz*.17+'" fill="#c9a66a" stroke="#f8da96"/>';
}
body+=txt(70,852,'Gold = indicative land anchors; shapes are illustrative. Zones are gameplay areas.',13);
write('zone-plan.svg',760,880,body);

body=txt(28,34,'Terrain form study',23)+txt(28,58,'Same camera and grid • geometry only • illustrative local patch');
for(let panel=0;panel<3;panel++) {
  const ox=170+panel*310, oy=190;
  function height(i,j) {
    const u=(i-4)/4,v=(j-4)/4;
    if(panel===0) return 0;
    if(panel===1) return 2.7*Math.max(0,1-u*u-v*v);
    return 3.2*Math.exp(-((u+.28)**2*3+(v-.15)**2*2))-.9*Math.exp(-((u-.4)**2*8+(v+.6)**2*6));
  }
  const project=([i,j])=>[ox+(i-j)*13,oy+(i+j-8)*6-height(i,j)*19];
  for(let total=0;total<=16;total++) for(let i=0;i<8;i++) {
    const j=total-i; if(j<0||j>=8) continue;
    for(const tri of [[[i,j],[i+1,j],[i+1,j+1]],[[i,j],[i+1,j+1],[i,j+1]]]) {
      const [a,b,c]=tri, dx=height(...b)-height(...a), dz=height(...c)-height(...a);
      const sh=Math.max(0,Math.min(1,.62+dx*.3-dz*.2));
      const col='rgb('+[55+sh*90,85+sh*100,65+sh*65].map(Math.floor).join(',')+')';
      body+='<polygon points="'+tri.map(project).map(a=>a.join(',')).join(' ')+'" fill="'+col+'" stroke="'+col+'" stroke-width=".6"/>';
    }
  }
  body+=txt(ox,285,['Flat shelf','Symmetric mound','Asymmetric ridge &amp; cove'][panel],14,'middle');
}
write('terrain-forms.svg',950,315,body);

// Concept section only. Coordinates are drawing pixels, not surveyed studs.
body=txt(28,34,'Cove section | construction study',23)+txt(28,58,'Illustrative section • not a production elevation');
body+='<path d="M28 185 L950 185 L950 290 L28 290 Z" fill="#28688a"/>';
body+='<path d="M28 265 L110 254 L200 240 L285 223 L350 199 L405 180 L465 162 L545 145 L630 111 L710 120 L780 145 L850 145 L950 160 L950 290 L28 290 Z" fill="#b99b69"/>';
body+='<path d="M405 180 L465 162 L545 145 L630 111 L710 120 L780 145 L850 145 L950 160 L950 179 L850 164 L780 164 L710 139 L630 130 L545 160 L465 177 Z" fill="#6f995c"/>';
body+='<path d="M28 185 H405" stroke="#a9e7ef" stroke-width="2" stroke-dasharray="6 4"/>';
body+='<path d="M270 163 H440 M310 163 V225 M400 163 V182" fill="none" stroke="#d8ae6c" stroke-width="6"/>';
body+=txt(32,174,'Waterline Y = 0',13)+txt(75,280,'Submerged shelf',13)+txt(282,145,'Dock',13)+txt(440,208,'Beach',13)+txt(580,95,'Ridge',13)+txt(802,133,'Level pad',13);
body+='<g stroke="#eaf6f4" stroke-width="1" fill="none"><path d="M460 197 L442 177"/><path d="M612 98 L630 111"/><path d="M842 136 L842 145"/></g>';
write('cove-section.svg',980,310,body);
