"use strict";

// Camera coordinates use +Z forward, +Y up. FOV is vertical, in degrees.
function camera(width,height,verticalFov,near=0.1) {
  if (![width,height,verticalFov,near].every(Number.isFinite) || width<=0 || height<=0 ||
      verticalFov<=0 || verticalFov>=180 || near<=0) throw new RangeError("Invalid camera");
  const focal=height/(2*Math.tan(verticalFov*Math.PI/360));
  return {width,height,near,focal};
}
function project(c,p) {
  if (!p || ![p.x,p.y,p.z].every(Number.isFinite)) throw new RangeError("Invalid point");
  if (p.z<=c.near) return null;
  return {x:c.width/2+c.focal*p.x/p.z, y:c.height/2-c.focal*p.y/p.z};
}
function intersects(a,b) { return a.x<b.x+b.w && a.x+a.w>b.x && a.y<b.y+b.h && a.y+a.h>b.y; }
function billboard(c,point,worldWidth,worldHeight) {
  if (![worldWidth,worldHeight].every(Number.isFinite) || worldWidth<=0 || worldHeight<=0) throw new RangeError("Invalid size");
  const center=project(c,point);
  if (!center) return null;
  const w=c.focal*worldWidth/point.z, h=c.focal*worldHeight/point.z;
  return {x:center.x-w/2,y:center.y-h/2,w,h};
}
function screenLabel(c,point,w,h,dx=0,dy=0) {
  if (![w,h,dx,dy].every(Number.isFinite) || w<=0 || h<=0) throw new RangeError("Invalid label");
  const anchor=project(c,point);
  if (!anchor) return null;
  return {x:anchor.x+dx-w/2,y:anchor.y+dy-h/2,w,h};
}
function surfaceBounds(c,center,right,up,w,h) {
  if (![w,h].every(Number.isFinite) || w<=0 || h<=0) throw new RangeError("Invalid surface");
  const points=[];
  for (const a of [-1,1]) for (const b of [-1,1]) {
    const p={x:center.x+a*w*right.x/2+b*h*up.x/2,
      y:center.y+a*w*right.y/2+b*h*up.y/2,z:center.z+a*w*right.z/2+b*h*up.z/2};
    const q=project(c,p);
    if (!q) return null; // Near-plane clipping is outside this teaching model.
    points.push(q);
  }
  const xs=points.map(p=>p.x), ys=points.map(p=>p.y);
  return {x:Math.min(...xs),y:Math.min(...ys),w:Math.max(...xs)-Math.min(...xs),h:Math.max(...ys)-Math.min(...ys)};
}
function example() {
  const c=camera(1000,600,60), a={x:2,y:1,z:20}, b={x:2.5,y:1.2,z:25};
  const first=screenLabel(c,a,110,28), second=screenLabel(c,b,110,28);
  return {camera:c,anchors:[project(c,a),project(c,b)],labels:[first,second],
    displaced:screenLabel(c,b,110,28,0,36),overlap:intersects(first,second),
    nearBillboard:billboard(c,a,2.5,0.5),farBillboard:billboard(c,b,2.5,0.5)};
}
if (require.main===module) console.log(JSON.stringify(example(),null,2));
module.exports={camera,project,intersects,billboard,screenLabel,surfaceBounds,example};
