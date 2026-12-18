"use strict";
const fs=require("node:fs"), path=require("node:path"), p=require("./spatial-projection.cjs");
const width=1200,height=480;
function scene() {
  const shapes=[];
  const box=(x,y,w,h,fill,stroke=null,radius=0)=>shapes.push({type:"rect",x,y,w,h,fill,stroke,radius});
  const line=(x,y,x2,y2,fill)=>shapes.push({type:"line",x,y,x2,y2,fill});
  const text=(x,y,value,size=14,fill="#e6f0f5",bold=false)=>shapes.push({type:"text",x,y,value,size,fill,bold});
  box(0,0,width,height,"#0b1c27");
  text(20,14,"Spatial labels · perspective and overlap",26,"#f2f7fa",true);
  text(20,52,"Example camera 1000 × 600, vertical field of view 60° · schematic views",15,"#b9cdd6");
  const panels=[20,410,800];
  ["01  Camera view from above","02  Fixed screen labels","03  Offset with a leader"].forEach((t,i)=>{
    text(panels[i],89,t,18,"#81dfc5",true);
    box(panels[i],122,380,270,"#193343","#416071",10);
  });
  line(200,362,230,160,"#82a6b8"); line(200,362,210,200,"#82a6b8");
  box(194,355,12,12,"#81dfc5",null,6); text(212,351,"Camera",13);
  box(204,204,12,12,"#f1c875",null,6); text(222,199,"Dock A · z 20",13);
  box(224,154,12,12,"#81dfc5",null,6); text(244,149,"Dock B · z 25",13);
  const ex=p.example(), scale=1.6;
  function map(panelX,point) { return {x:panelX+190+(point.x-ex.anchors[0].x)*scale,y:225+(point.y-ex.anchors[0].y)*scale}; }
  function label(panelX,rect,name,color) {
    const pos=map(panelX,rect);
    box(pos.x,pos.y,rect.w*scale,rect.h*scale,"#203b4b",color,6);
    text(pos.x+9,pos.y+9,name,16,color,true);
  }
  label(410,ex.labels[0],"Dock A","#f1c875");
  // Outline the second label so the shared area stays visible.
  const b=map(410,ex.labels[1]);
  box(b.x,b.y,176,44.8,null,"#81dfc5",6);
  text(430,319,"Projected centers differ by ~1 px.",14,"#b9cdd6");
  text(430,344,"Gold · Dock A   /   Mint · Dock B",13,"#b9cdd6");
  const anchor=map(800,ex.anchors[1]), displaced=map(800,ex.displaced);
  const upper={...ex.labels[0],y:ex.labels[0].y-36}, upperPos=map(800,upper);
  line(anchor.x,anchor.y,upperPos.x+88,upperPos.y+44.8,"#f1c875");
  line(anchor.x,anchor.y,displaced.x+88,displaced.y,"#81dfc5");
  label(800,upper,"Dock A","#f1c875");
  label(800,ex.displaced,"Dock B","#81dfc5");
  box(anchor.x-3,anchor.y-3,6,6,"#f2f7fa",null,3);
  text(820,347,"Near-identical anchors need extra cues.",13,"#b9cdd6");
  text(20,411,"Screen labels preserve text size. Displacement needs an unambiguous leader and a stable placement rule.",16);
  text(20,442,"The center crop is enlarged for illustration. Depth, occlusion and viewport boundaries require separate checks.",14,"#b9cdd6");
  return shapes;
}
const esc=s=>String(s).replace(/&/g,"&amp;").replace(/</g,"&lt;").replace(/"/g,"&quot;");
function svg() {
  const body=scene().map(s=>s.type==="rect" ? `<rect x="${s.x}" y="${s.y}" width="${s.w}" height="${s.h}" rx="${s.radius}" fill="${s.fill||"none"}" stroke="${s.stroke||"none"}"/>`
    : s.type==="line" ? `<line x1="${s.x}" y1="${s.y}" x2="${s.x2}" y2="${s.y2}" stroke="${s.fill}" stroke-width="2"/>`
    : `<text x="${s.x}" y="${s.y+s.size}" font-size="${s.size}" font-weight="${s.bold?700:400}" fill="${s.fill}">${esc(s.value)}</text>`).join("\n");
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${width} ${height}" role="img" aria-label="Spatial label projection comparison"><g font-family="Segoe UI, sans-serif">${body}</g></svg>\n`;
}
if (require.main===module) {
  fs.writeFileSync(path.join(__dirname,"spatial-projection-sheet.svg"),svg());
  fs.writeFileSync(path.join(__dirname,"spatial-projection-sheet.json"),JSON.stringify(scene()));
}
module.exports={scene,svg,width,height};
