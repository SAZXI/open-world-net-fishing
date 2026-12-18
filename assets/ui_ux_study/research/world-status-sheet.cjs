"use strict";
const fs = require("node:fs");
const path = require("node:path");
const WIDTH = 1340, HEIGHT = 690;

function scene() {
  const shapes = [];
  const rect = (x,y,w,h,fill,stroke=null,radius=0) => shapes.push({type:"rect",x,y,w,h,fill,stroke,radius});
  const text = (x,y,value,size=14,fill="#e8f1f5",bold=false) => shapes.push({type:"text",x,y,value,size,fill,bold});
  const ink="#102432", panel="#203746", muted="#b9cdd6", accent="#81dfc5";
  rect(0,0,WIDTH,HEIGHT,"#0b1c27");
  text(20,14,"World status HUD · compact layout study",26,"#f2f7fa",true);
  text(20,52,"Client-coordinate drawing · illustrative colors and scene · each panel shows a cropped HUD region",15,muted);
  const variants = [
    {title:"01  Current", note:"Measured compact pill", w:134.28, h:22.38},
    {title:"02  Status at a glance", note:"Proposed two-line control", w:188, h:44},
    {title:"03  Details on demand", note:"Proposed shorter control", w:88, h:44},
  ];
  variants.forEach((v,i) => {
    const x=20+440*i;
    text(x,86,v.title,19,accent,true); text(x,114,v.note,14,muted);
    for (const [j, title] of ["Calm state","Active event"].entries()) {
      const y=150+j*180;
      text(x,y,title,14,muted,true);
      rect(x,y+25,420,112,"#608fa4",null,8);
      rect(x,y+94,420,43,"#457a83",null,0);
      rect(x+8,y+37,130,22,panel,null,9);
      text(x+16,y+39,"Lv. 1   Deckhand",10,"#e1edf4",true);
      const px=x+144, py=y+37;
      rect(px,py,v.w,v.h,ink,i ? accent : null,Math.min(12,v.h/2));
      if (i===0) text(px+8,py+4,j ? "Glowtide 2:41 · Day" : "Day · Clear · High Tide",8,"#e1edf4");
      if (i===1) {
        text(px+10,py+4,j ? "Glowtide · 2:41" : "Day · Clear",13,"#f2f7fa",true);
        text(px+10,py+23,j ? "View event details  ›" : "High tide  ›",12,muted);
      }
      if (i===2) {
        text(px+9,py+5,j ? "Event" : "World",14,"#f2f7fa",true);
        text(px+9,py+24,j ? "2:41  ›" : "Status  ›",11,muted);
      }
      text(x+9,y+111,`${Math.round(v.w)} × ${Math.round(v.h)} units`,12,"#f2f7fa",true);
    }
    const y=520;
    text(x,y,["Small text and target","More information visible","More taps for details"][i],17,"#f2f7fa",true);
    const lines=[
      ["Compact, but the measured height","is below the project target."],
      ["Larger target preserves the status.","Check long names and nearby HUD."],
      ["Uses less horizontal space.","Weather and tide require opening."],
    ][i];
    lines.forEach((s,k)=>text(x,y+31+k*22,s,14,muted));
  });
  text(20,651,"Proposals are visual hypotheses. Verify actual text bounds, touch input and overlap in Studio.",14,muted);
  return shapes;
}
const escape = s => String(s).replace(/&/g,"&amp;").replace(/</g,"&lt;").replace(/"/g,"&quot;");
function svg() {
  const body=scene().map(s=>s.type==="rect"
    ? `<rect x="${s.x}" y="${s.y}" width="${s.w}" height="${s.h}" rx="${s.radius}" fill="${s.fill}" stroke="${s.stroke||"none"}"/>`
    : `<text x="${s.x}" y="${s.y+s.size}" font-size="${s.size}" font-weight="${s.bold?700:400}" fill="${s.fill}">${escape(s.value)}</text>`).join("\n");
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${WIDTH} ${HEIGHT}" role="img" aria-label="World status HUD layout comparison"><g font-family="Segoe UI, sans-serif">${body}</g></svg>\n`;
}
if (require.main===module) {
  fs.writeFileSync(path.join(__dirname,"world-status-sheet.svg"),svg());
  fs.writeFileSync(path.join(__dirname,"world-status-sheet.json"),JSON.stringify(scene()));
}
module.exports={scene,svg,WIDTH,HEIGHT};
