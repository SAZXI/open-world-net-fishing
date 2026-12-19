// Schematic teaching diagrams. Distances and vertical relief are exaggerated.
const fs=require('node:fs'), path=require('node:path');
const dir=__dirname;
const t=(x,y,s,size=15,c='#eaf6f4')=>'<text x="'+x+'" y="'+y+'" font-size="'+size+'" fill="'+c+'">'+s+'</text>';
const p=(d,c)=>'<path d="'+d+'" fill="'+c+'"/>';
const line=(d,c='#d2f2f2')=>'<path d="'+d+'" fill="none" stroke="'+c+'" stroke-width="2"/>';
function save(name,w,h,content) {
  fs.writeFileSync(path.join(dir,name),'<svg xmlns="http://www.w3.org/2000/svg" width="'+w+'" height="'+h+'" viewBox="0 0 '+w+' '+h+'"><rect width="100%" height="100%" fill="#102735"/><g font-family="Arial,sans-serif">'+content+'</g></svg>');
}
let b=t(24,32,'How an ocean margin can form',23)+t(24,55,'Schematic section • vertical relief exaggerated');
b+=p('M24 105 H876 V355 H24 Z','#23577d');
b+=p('M24 88 L95 95 L145 126 L210 144 L320 151 L395 160 L425 180 L478 257 L545 297 L620 315 L725 317 L790 305 L876 317 L876 355 L24 355 Z','#766a55');
b+=p('M24 88 L95 95 L145 126 L210 144 L320 151 L395 160 L425 180 L478 257 L545 297 L620 315 L725 317 L790 305 L876 317 L876 327 L790 315 L725 327 L620 325 L545 307 L478 269 L418 192 L390 172 L320 163 L210 156 L140 138 L90 107 L24 100 Z','#c2a777');
b+=line('M95 105 H876')+t(690,97,'Sea level')+t(34,81,'Land')+t(205,131,'Shelf')+t(430,155,'Slope')+t(526,277,'Rise')+t(690,293,'Deep plain');
b+=line('M446 161 L460 222 M540 282 L553 298 M734 298 L738 316');
b+=t(24,383,'Crustal structure sets broad relief. Sediment can accumulate along the margin.',15);
save('ocean-margin-section.svg',900,405,b);

b=t(24,32,'Sediment follows energy and supply',23)+t(24,55,'Coastal plan view • arrows show an example flow direction');
b+=p('M24 80 H876 V370 H24 Z','#23577d');
b+=p('M24 80 H876 V130 L780 140 L670 126 L570 144 L460 130 L370 145 L260 130 L145 155 L24 140 Z','#77915b');
b+=p('M24 140 L145 155 L260 130 L370 145 L460 130 L570 144 L670 126 L780 140 L876 130 L876 177 L780 190 L670 172 L570 185 L460 168 L370 188 L260 170 L145 199 L24 179 Z','#bca475');
b+=p('M425 80 L450 80 L470 132 L500 190 L470 192 L440 140 Z','#537d91');
b+=p('M468 190 Q530 188 577 208 Q532 220 473 204 Z','#bca475');
b+=line('M105 225 Q200 211 296 219 L283 211 M296 219 L284 226','#a9e7ef');
b+=line('M585 226 Q675 211 775 223 L761 214 M775 223 L761 230','#a9e7ef');
b+=t(54,112,'Land')+t(70,175,'Beach',14,'#172735')+t(383,110,'River mouth',14,'#172735')+t(480,245,'Sediment fan')+t(104,253,'Alongshore transport')+t(605,253,'Current') ;
for(let k=0;k<7;k++) {
  let y=282+k*9;
  b+=line('M'+(270+k*3)+' '+y+' q35 -6 70 0 t70 0','#68a0b5');
}
b+=t(452,311,'Ripple field',14)+t(24,394,'Deposition depends on grain size, flow, and available sediment.',15);
save('sediment-transport.svg',900,420,b);
