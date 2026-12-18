(function(root,factory){
  const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.FishDrawings=api;
})(typeof globalThis!=='undefined'?globalThis:this,function(){
  'use strict';
  // Eight authored centerlines. The head leads and the tail follows the bend.
  const xs=[0,22,55,94,129,155], widths=[0,19,27,24,13,4];
  const ys=[
    [-3,-3,-1,8,22,35],[-4,-3,3,17,33,39],
    [-3,-1,8,23,31,21],[-1,2,12,17,9,-12],
    [3,3,1,-8,-22,-35],[4,3,-3,-17,-33,-39],
    [3,1,-8,-23,-31,-21],[1,-2,-12,-17,-9,12]
  ];
  const shifts=[
    [0,0,0,-1,-3,-6],[0,0,-1,-3,-7,-12],[0,0,-1,-4,-7,-9],[0,0,-1,-3,-4,-3],
    [0,0,0,-1,-3,-6],[0,0,-1,-3,-7,-12],[0,0,-1,-4,-7,-9],[0,0,-1,-3,-4,-3]
  ];
  const drawing=i=>xs.map((x,k)=>[x+shifts[i%8][k],ys[i%8][k]]);
  const mix=(a,b,u)=>a.map((p,i)=>p.map((v,k)=>v+(b[i][k]-v)*u));
  function pose(frame,mode='authored'){
    const f=((frame%16)+16)%16;
    if(mode==='extremes')return f<8?mix(drawing(0),drawing(4),f/8):mix(drawing(4),drawing(0),(f-8)/8);
    const i=Math.floor(f/2),u=mode==='twos'?0:(f%2)/2;
    return mix(drawing(i),drawing((i+1)%8),u);
  }
  function tangent(points,i){
    const a=points[Math.max(0,i-1)],b=points[Math.min(points.length-1,i+1)];
    const d=[b[0]-a[0],b[1]-a[1]],n=Math.hypot(...d);return d.map(v=>v/n);
  }
  function outline(points){
    const upper=[],lower=[];
    points.forEach((p,i)=>{
      const [x,y]=tangent(points,i),w=widths[i];
      upper.push([p[0]+y*w,p[1]-x*w]);lower.push([p[0]-y*w,p[1]+x*w]);
    });
    return [...upper,...lower.slice(1).reverse()];
  }
  function path(points){
    const n=points.length;let d=`M ${points[0].join(' ')}`;
    for(let i=0;i<n;i++){
      const a=points[(i+n-1)%n],b=points[i],c=points[(i+1)%n],e=points[(i+2)%n];
      d+=` C ${b[0]+(c[0]-a[0])/6} ${b[1]+(c[1]-a[1])/6} ${c[0]-(e[0]-b[0])/6} ${c[1]-(e[1]-b[1])/6} ${c[0]} ${c[1]}`;
    }
    return d+' Z';
  }
  function parts(points){
    const end=points.at(-1),[tx,ty]=tangent(points,points.length-1);
    const p=(x,y)=>[end[0]+tx*x-ty*y,end[1]+ty*x+tx*y];
    const tail=[p(-4,-3),p(12,-16),p(30,-22),p(20,0),p(30,22),p(12,16),p(-4,3)];
    const eye=[points[1][0]-2,points[1][1]-5];
    return {body:path(outline(points)),tail:path(tail),eye};
  }
  return {drawing,pose,tangent,outline,path,parts};
});
