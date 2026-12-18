"use strict";
const {test}=require("node:test");
const assert=require("node:assert/strict");
const p=require("./spatial-projection.cjs");
const close=(a,b)=>assert.ok(Math.abs(a-b)<1e-8,`${a} != ${b}`);
test("perspective uses vertical FOV and camera depth",()=>{
  const c=p.camera(1000,600,90);
  close(c.focal,300); assert.deepEqual(p.project(c,{x:0,y:0,z:10}),{x:500,y:300});
  close(p.project(c,{x:1,y:1,z:2}).x,650);
  close(p.project(c,{x:1,y:1,z:2}).y,150);
  assert.equal(p.project(c,{x:0,y:0,z:0}),null);
});
test("world size shrinks with depth while screen size stays fixed",()=>{
  const c=p.camera(1000,600,90), a={x:0,y:0,z:10}, b={x:0,y:0,z:20};
  close(p.billboard(c,a,2,1).h,30); close(p.billboard(c,b,2,1).h,15);
  assert.equal(p.screenLabel(c,a,110,28).h,p.screenLabel(c,b,110,28).h);
});
test("surface orientation changes projected bounds",()=>{
  const c=p.camera(1000,600,90), center={x:0,y:0,z:10}, up={x:0,y:1,z:0};
  const front=p.surfaceBounds(c,center,{x:1,y:0,z:0},up,2,1);
  const edge=p.surfaceBounds(c,center,{x:0,y:0,z:1},up,2,1);
  close(front.w,60); close(front.h,30); close(edge.w,0);
  assert.equal(p.surfaceBounds(c,{x:0,y:0,z:0.5},{x:0,y:0,z:1},up,2,1),null);
});
test("different depths can overlap and displacement separates the example",()=>{
  const e=p.example(); assert.equal(e.overlap,true); assert.equal(p.intersects(e.labels[0],e.displaced),false);
  assert.ok(e.nearBillboard.h>e.farBillboard.h);
});
test("invalid projection parameters are rejected",()=>{
  assert.throws(()=>p.camera(100,100,180),RangeError);
  assert.throws(()=>p.project(p.camera(100,100,60),{x:NaN,y:0,z:1}),RangeError);
});
