// Execute each page's scripts in order with a minimal canvas and DOM stub.
const assert=require("node:assert/strict");
const fs=require("node:fs"),path=require("node:path"),vm=require("node:vm");
function context() {
  return new Proxy({},{
    get(obj,key) {
      if(key==="createImageData") return (w,h)=>({data:new Uint8ClampedArray(w*h*4)});
      if(key==="createLinearGradient" || key==="createRadialGradient") return ()=>({addColorStop(){}});
      return obj[key]||(()=>{});
    }
  });
}
for(const page of ["index.html","families.html","compositing.html","fluid.html",
  "shader.html","matchmove.html","shutter.html","pathtrace.html","volume.html"]) {
  const html=fs.readFileSync(path.join(__dirname,page),"utf8"),elements={};
  for(const match of html.matchAll(/<[^>]+\bid="([^"]+)"[^>]*>/g)) {
    const tag=match[0],id=match[1],attr=n=>tag.match(new RegExp('\\b'+n+'="([^"]*)"'))?.[1];
    elements[id]={value:attr("value")||"",checked:/\bchecked\b/.test(tag),
      width:+attr("width")||512,height:+attr("height")||512,
      textContent:"",addEventListener(){},getContext:()=>context(),setPointerCapture(){},
      getBoundingClientRect:()=>({left:0,top:0,width:512,height:512})};
  }
  for(const match of html.matchAll(/<select\b[^>]*id="([^"]+)"[^>]*>([\s\S]*?)<\/select>/g)) {
    const options=[...match[2].matchAll(/<option([^>]*)>([^<]*)<\/option>/g)];
    const option=options.find(o=>/\bselected\b/.test(o[1]))||options[0];
    elements[match[1]].value=option?.[1].match(/value="([^"]*)"/)?.[1]||option?.[2]||"";
  }
  let frame;
  const document={
    getElementById(id) { assert.ok(elements[id],page+" missing "+id);return elements[id]; },
    querySelectorAll() {return [];},
    createElement() {return {width:512,height:512,getContext:()=>context()};}
  };
  const sandbox={document,window:{matchMedia:()=>({matches:false})},performance,
    requestAnimationFrame:fn=>{frame=fn;},console};
  vm.createContext(sandbox);
  for(const script of html.matchAll(/<script src="([^"]+)"><\/script>/g)) {
    vm.runInContext(fs.readFileSync(path.join(__dirname,script[1]),"utf8"),sandbox,{filename:script[1]});
  }
  if(frame) {frame(0);frame(16);}
  console.log("Page scripts passed",page);
}
