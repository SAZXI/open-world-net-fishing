(function(root,factory){
  const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.ExposureStudy=api;
})(typeof globalThis!=='undefined'?globalThis:this,function(){
  'use strict';
  function times(frameTime,fps,angle,count,row=.5,readout=0){
    if(!(fps>0&&angle>=0&&angle<=360&&Number.isInteger(count)&&count>0))throw Error('Invalid shutter');
    const center=frameTime+(row-.5)*readout/fps, duration=angle/360/fps;
    return Array.from({length:count},(_,i)=>center+((i+.5)/count-.5)*duration);
  }
  const toSrgb=x=>Math.round(255*(x<=.0031308?12.92*x:1.055*Math.pow(x,1/2.4)-.055));
  function motion(t,w,h){
    return {x:w/2+w*.32*Math.sin(2*Math.PI*.8*t),y:h/2+h*.15*Math.sin(2*Math.PI*1.3*t),angle:2*Math.PI*2.5*t};
  }
  function render(w,h,{time=0,fps=24,angle=180,samples=24,readout=0}={}){
    const bg=[.014,.035,.05], light=[.28,.82,.70], dark=[.035,.20,.20];
    const accum=new Float32Array(w*h*3), radius=Math.min(w,h)*.15;
    // With rolling readout each row has its own exposure center.
    const rows=readout?Array.from({length:h},(_,y)=>[y,y+1,(y+.5)/h]):[[0,h,.5]];
    for(const [y0,y1,row] of rows){
      const shutter=times(time,fps,angle,samples,row,readout);
      for(const t of shutter){
        const m=motion(t,w,h);
        const left=Math.max(0,Math.floor(m.x-radius-1)),right=Math.min(w-1,Math.ceil(m.x+radius+1));
        const top=Math.max(y0,Math.floor(m.y-radius-1)),bottom=Math.min(y1-1,Math.ceil(m.y+radius+1));
        for(let y=top;y<=bottom;y++)for(let x=left;x<=right;x++){
          const dx=x+.5-m.x,dy=y+.5-m.y,d=Math.hypot(dx,dy),coverage=Math.max(0,Math.min(1,radius+.5-d));
          if(!coverage)continue;
          const a=Math.atan2(dy,dx)-m.angle;
          const color=d>radius*.83||d<radius*.19||Math.cos(4*a)>0.55?light:dark;
          const i=(y*w+x)*3;
          for(let k=0;k<3;k++)accum[i+k]+=(color[k]-bg[k])*coverage/samples;
        }
      }
    }
    const pixels=new Uint8ClampedArray(w*h*4);
    for(let i=0;i<w*h;i++){
      for(let k=0;k<3;k++)pixels[4*i+k]=toSrgb(Math.max(0,Math.min(1,bg[k]+accum[3*i+k])));
      pixels[4*i+3]=255;
    }
    return pixels;
  }
  return {times,motion,render,toSrgb};
});
