(function(root,factory){
  const api=factory();
  if(typeof module==='object'&&module.exports)module.exports=api;
  else root.AlphaComposite=api;
})(typeof globalThis!=='undefined'?globalThis:this,function(){
  const clamp=x=>Math.max(0,Math.min(1,x));
  const linear=x=>x<=.04045?x/12.92:Math.pow((x+.055)/1.055,2.4);
  const srgb=x=>x<=.0031308?12.92*x:1.055*Math.pow(x,1/2.4)-.055;
  // Inputs and outputs are premultiplied RGBA in the same working space.
  function over(a,b){
    const t=1-a[3];
    return [a[0]+t*b[0],a[1]+t*b[1],a[2]+t*b[2],a[3]+t*b[3]];
  }
  function prepare(tex,mode){
    if(!['straight','encoded','linear'].includes(mode))throw Error('Invalid mode.');
    return tex.map(([r,g,b,a])=>{
      let c=mode==='linear'?[linear(r),linear(g),linear(b)]:[r,g,b];
      if(mode!=='straight')c=c.map(x=>x*a);
      return [...c,a];
    });
  }
  function sample(tex,w,h,x,y){
    if(w<1||h<1||tex.length!==w*h)throw Error('Invalid texture.');
    const xx=clamp(x)*(w-1),yy=clamp(y)*(h-1),ix=Math.floor(xx),iy=Math.floor(yy);
    const fx=xx-ix,fy=yy-iy;
    const a=tex[iy*w+ix],b=tex[iy*w+Math.min(ix+1,w-1)];
    const c=tex[Math.min(iy+1,h-1)*w+ix],d=tex[Math.min(iy+1,h-1)*w+Math.min(ix+1,w-1)];
    return a.map((v,k)=>(v*(1-fx)+b[k]*fx)*(1-fy)+(c[k]*(1-fx)+d[k]*fx)*fy);
  }
  function composite(sample,bg,mode,opacity=1){
    const a=sample[3]*clamp(opacity);
    const rgb=sample.slice(0,3).map(v=>mode==='straight'?v*a:v*clamp(opacity));
    const back=bg.map(v=>mode==='linear'?linear(v):v);
    const out=over([...rgb,a],[...back,1]);
    return out.slice(0,3).map(v=>clamp(mode==='linear'?srgb(v):v));
  }
  return {linear,srgb,over,prepare,sample,composite};
});
