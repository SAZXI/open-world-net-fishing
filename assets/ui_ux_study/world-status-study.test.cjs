"use strict";
const { test } = require("node:test");
const assert = require("node:assert/strict");
const m = require("./world-status-study.js");

test("warning advances to active with a fresh notice and handles elapsed time", () => {
  const s=m.update(m.initial(),{type:"phase",value:"warning",event:"storm"});
  assert.equal(s.remaining,15);
  const active=m.update(s,{type:"tick",seconds:17});
  assert.equal(active.phase,"active"); assert.equal(active.remaining,148); assert.equal(active.toast,3);
  const idle=m.update(active,{type:"tick",seconds:200});
  assert.equal(idle.phase,"idle"); assert.equal(idle.toast,0);
});
test("layouts retain disclosure state and expose different sizes", () => {
  const open=m.update(m.initial(),{type:"toggle"});
  const compact=m.update(open,{type:"layout",value:"compact"});
  assert.equal(compact.open,true);
  assert.equal(m.geometry("compact",665).pill.h,44);
  assert.ok(m.geometry("current",665).pill.h<44);
  assert.equal(m.update(compact,{type:"close"}).open,false);
});
test("notice overlap depends on scene width", () => {
  assert.equal(m.geometry("current",665).overlap,true);
  assert.equal(m.geometry("current",1020).overlap,true);
  assert.equal(m.geometry("current",1200).overlap,false);
});
test("enlarged proposals grow and leave room for the panel", () => {
  assert.equal(m.geometry("lines",665,true).pill.h,60);
  assert.equal(m.geometry("lines",665,true).panel.y,76);
  assert.equal(m.geometry("current",665,true).pill.h,22.38);
});
test("invalid actions and time are rejected", () => {
  assert.throws(()=>m.update(m.initial(),{type:"layout",value:"missing"}),RangeError);
  assert.throws(()=>m.update(m.initial(),{type:"phase",value:"active",event:"missing"}),RangeError);
  assert.throws(()=>m.update(m.initial(),{type:"tick",seconds:-1}),RangeError);
  assert.throws(()=>m.geometry("lines",NaN),RangeError);
});
