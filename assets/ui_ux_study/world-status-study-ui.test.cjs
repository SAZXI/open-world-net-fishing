"use strict";
const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");
const model = require("./world-status-study.js");

test("disclosure, event selection and Escape update the interface", () => {
  const elements=new Map(), handlers={}; let tick, now=0;
  function get(id) {
    if (!elements.has(id)) elements.set(id,{
      value:({width:"665",layout:"lines",event:"glowtide",phase:"idle"})[id] || "",
      checked:false, style:{}, attrs:{}, listeners:{}, classList:{toggle(){}},
      addEventListener(name,fn){this.listeners[name]=fn;},
      setAttribute(name,value){this.attrs[name]=value;}, focus(){this.focused=true;}
    });
    return elements.get(id);
  }
  vm.runInNewContext(fs.readFileSync(require.resolve("./world-status-study-ui.js"),"utf8"),{
    WorldStatusStudy:model, document:{getElementById:get,addEventListener(n,f){handlers[n]=f;}},
    setInterval(fn){tick=fn;}, Date:{now:()=>now}
  });
  get("layout").value="current"; get("layout").listeners.change();
  get("event").value="storm"; get("phase").value="active"; get("phase").listeners.change();
  get("pill").listeners.click();
  assert.equal(get("panel").hidden,false);
  assert.equal(get("notice").hidden,false);
  assert.match(get("collision").textContent,/overlaps/);
  assert.match(get("modifiers").textContent,/Challenge Window/);
  const name=get("pill").attrs["aria-label"];
  assert.match(name,/Storm Surge, active/);
  now=1500; tick();
  assert.equal(get("pill").attrs["aria-label"],name);
  assert.match(get("event-detail").textContent,/2:29/);
  get("layout").value="lines"; get("layout").listeners.change();
  assert.equal(get("notice").hidden,true);
  handlers.keydown({key:"Escape",preventDefault(){}});
  assert.equal(get("panel").hidden,true); assert.equal(get("pill").focused,true);
  assert.equal(typeof tick,"function");
});
