// Small Monte Carlo path tracer for a fixed teaching scene.
const addPT=(a,b)=>a.map((v,i)=>v+b[i]);
const subPT=(a,b)=>a.map((v,i)=>v-b[i]);
const mulPT=(a,s)=>a.map(v=>v*s);
const prodPT=(a,b)=>a.map((v,i)=>v*b[i]);
const dotPT=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2];
const crossPT=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
const unitPT=a=>mulPT(a,1/Math.sqrt(dotPT(a,a)));
const reflectPT=(v,n)=>subPT(v,mulPT(n,2*dotPT(v,n)));
function randomPT(seed) {
  let state=seed>>>0;
  return ()=>{state=(Math.imul(state,1664525)+1013904223)>>>0;return state/4294967296;};
}
const lightPT={center:[-1.5,4,1],radius:.65,kind:"light",color:[14,12,9]};
const objectsPT=[
  {center:[-1.18,.75,0],radius:.75,kind:"diffuse",color:[.75,.13,.07]},
  {center:[.25,.83,.15],radius:.83,kind:"glass",color:[.98,.99,1]},
  {center:[1.62,.65,-.35],radius:.65,kind:"mirror",color:[.88,.91,.95]},
  lightPT
];
function hitPT(origin,dir,max=Infinity) {
  let best=max,hit=null;
  for(const obj of objectsPT) {
    const oc=subPT(origin,obj.center),b=dotPT(oc,dir);
    const c=dotPT(oc,oc)-obj.radius*obj.radius,disc=b*b-c;
    if(disc<0) continue;
    let t=-b-Math.sqrt(disc);
    if(t<.0001) t=-b+Math.sqrt(disc);
    if(t<.0001 || t>=best) continue;
    best=t;
    const point=addPT(origin,mulPT(dir,t)),out=unitPT(subPT(point,obj.center));
    const front=dotPT(dir,out)<0;
    hit={point,normal:front?out:mulPT(out,-1),front,kind:obj.kind,color:obj.color};
  }
  if(Math.abs(dir[1])>1e-6) {
    const t=-origin[1]/dir[1];
    if(t>.0001 && t<best) {
      const point=addPT(origin,mulPT(dir,t));
      const checker=(Math.floor(point[0])+Math.floor(point[2]))&1;
      hit={point,normal:[0,dir[1]<0?1:-1,0],front:dir[1]<0,kind:"diffuse",
        color:checker?[.55,.59,.62]:[.20,.25,.29]};
    }
  }
  return hit;
}
function sphereSamplePT(rng) {
  const z=1-2*rng(),a=2*Math.PI*rng(),r=Math.sqrt(1-z*z);
  return [r*Math.cos(a),z,r*Math.sin(a)];
}
function cosinePT(n,rng) {
  const a=2*Math.PI*rng(),r=Math.sqrt(rng());
  const t=unitPT(crossPT(Math.abs(n[1])<.9?[0,1,0]:[1,0,0],n));
  const b=crossPT(n,t);
  return unitPT(addPT(addPT(mulPT(t,r*Math.cos(a)),mulPT(b,r*Math.sin(a))),
    mulPT(n,Math.sqrt(1-r*r))));
}
function directPT(hit,rng) {
  const normal=sphereSamplePT(rng);
  const target=addPT(lightPT.center,mulPT(normal,lightPT.radius));
  const delta=subPT(target,hit.point),dist2=dotPT(delta,delta),dist=Math.sqrt(dist2);
  const dir=mulPT(delta,1/dist),cosSurface=Math.max(0,dotPT(hit.normal,dir));
  const cosLight=Math.max(0,-dotPT(normal,dir));
  if(cosSurface===0 || cosLight===0) return [0,0,0];
  const origin=addPT(hit.point,mulPT(hit.normal,.0002));
  if(hitPT(origin,dir,dist-.001)) return [0,0,0];
  const area=4*Math.PI*lightPT.radius**2;
  return mulPT(lightPT.color,cosSurface*cosLight*area/(Math.PI*dist2));
}
function tracePT(origin,dir,rng,bounces=5,direct=true) {
  let radiance=[0,0,0],weight=[1,1,1],specular=true;
  for(let depth=0;depth<bounces;depth++) {
    const hit=hitPT(origin,dir);
    if(!hit) {
      const t=.5*(dir[1]+1);
      const sky=addPT(mulPT([.08,.12,.18],1-t),mulPT([.35,.48,.65],t));
      radiance=addPT(radiance,prodPT(weight,sky));break;
    }
    if(hit.kind==="light") {
      if(!direct || specular) radiance=addPT(radiance,prodPT(weight,hit.color));
      break;
    }
    if(hit.kind==="diffuse") {
      if(direct) radiance=addPT(radiance,prodPT(prodPT(weight,hit.color),directPT(hit,rng)));
      dir=cosinePT(hit.normal,rng);specular=false;
    } else if(hit.kind==="mirror") {
      dir=reflectPT(dir,hit.normal);specular=true;
    } else {
      const eta=hit.front?1/1.5:1.5,cos=Math.min(-dotPT(dir,hit.normal),1);
      const sin=Math.sqrt(1-cos*cos),r0=((1-eta)/(1+eta))**2;
      const fresnel=r0+(1-r0)*Math.pow(1-cos,5);
      if(eta*sin>1 || rng()<fresnel) dir=reflectPT(dir,hit.normal);
      else {
        const perpendicular=mulPT(addPT(dir,mulPT(hit.normal,cos)),eta);
        dir=addPT(perpendicular,mulPT(hit.normal,-Math.sqrt(Math.max(0,1-dotPT(perpendicular,perpendicular)))));
      }
      specular=true;
    }
    weight=prodPT(weight,hit.color);
    const offset=dotPT(dir,hit.normal)>0?.0002:-.0002;
    origin=addPT(hit.point,mulPT(hit.normal,offset));
    dir=unitPT(dir);
  }
  return radiance;
}
const cameraPT=[0,1.65,5.2];
const forwardPT=unitPT(subPT([0,.85,0],cameraPT));
const rightPT=unitPT(crossPT(forwardPT,[0,1,0]));
const upPT=crossPT(rightPT,forwardPT);
function pixelPT(x,y,w,h,rng,bounces,direct) {
  const sx=(2*(x+rng())/w-1)*(w/h)*Math.tan(Math.PI/9);
  const sy=(1-2*(y+rng())/h)*Math.tan(Math.PI/9);
  const dir=unitPT(addPT(forwardPT,addPT(mulPT(rightPT,sx),mulPT(upPT,sy))));
  return tracePT(cameraPT,dir,rng,bounces,direct);
}
function displayPT(x) {
  const t=Math.max(0,x)/(1+Math.max(0,x));
  return t<=.0031308?12.92*t:1.055*Math.pow(t,1/2.4)-.055;
}
if(typeof module!=="undefined" && module.exports)
  module.exports={randomPT,tracePT,pixelPT,displayPT};
