(function(root,factory){
  const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.MotionMatching=api;
})(globalThis,function(){
  'use strict';
  const dt=1/30, horizons=[0.2,0.5,1], tau=2*Math.PI;
  const clips=[
    {name:'idle',speed:0,side:0,turn:0,frequency:0.5},
    {name:'walk',speed:1.4,side:0,turn:0,frequency:1.5},
    {name:'run',speed:3.5,side:0,turn:0,frequency:3},
    {name:'strafe',speed:0.4,side:1.3,turn:0,frequency:1.5},
    {name:'turn',speed:1.1,side:0,turn:1.5,frequency:1.5},
    {name:'turn left',speed:1.1,side:0,turn:-1.5,frequency:1.5}
  ];
  // Local axes are forward and left. Integrate constant body velocity over time.
  function trajectory(c,t){
    const a=c.turn*t;
    if(Math.abs(c.turn)<1e-8)return [c.speed*t,c.side*t,a];
    const s=Math.sin(a)/c.turn,k=(1-Math.cos(a))/c.turn;
    return [c.speed*s-c.side*k,c.speed*k+c.side*s,a];
  }
  function feet(c,phase){
    const amp=c.speed===0&&c.side===0?0:Math.hypot(c.speed,c.side)/(4*c.frequency);
    const angle=phase*tau;
    return [0,1].map(i=>{
      const p=angle+i*Math.PI;
      const lift=Math.max(0,Math.sin(p));
      return {position:[amp*Math.cos(p), (i? -1:1)*0.12, lift*lift*amp*0.65],
        velocity:[-amp*tau*c.frequency*Math.sin(p),0,2*lift*amp*0.65*tau*c.frequency*Math.cos(p)],
        planted:amp===0||Math.sin(p)<=0};
    });
  }
  function feature(c,phase){
    const f=feet(c,phase), future=horizons.flatMap(t=>{
      const [x,y,a]=trajectory(c,t);return [x,y,Math.cos(a),Math.sin(a)];
    });
    return {trajectory:future,position:f.flatMap(x=>x.position),velocity:f.flatMap(x=>x.velocity),contact:f.map(x=>x.planted)};
  }
  function database(){
    return clips.flatMap((c,clip)=>Array.from({length:60},(_,frame)=>({clip,frame,
      feature:feature(c,(frame*dt*c.frequency)%1)})));
  }
  function scales(rows){
    const result={};
    for(const key of ['trajectory','position','velocity']){
      result[key]=rows[0].feature[key].map((_,i)=>{
        const mean=rows.reduce((s,r)=>s+r.feature[key][i],0)/rows.length;
        return Math.max(0.05,Math.sqrt(rows.reduce((s,r)=>s+(r.feature[key][i]-mean)**2,0)/rows.length));
      });
    }
    return result;
  }
  function costs(a,b,scale,weights){
    const out={};
    for(const key of ['trajectory','position','velocity']){
      out[key]=a[key].reduce((s,x,i)=>s+((x-b[key][i])/scale[key][i])**2,0)/a[key].length*(weights[key]??1);
    }
    out.contact=a.contact.reduce((s,x,i)=>s+Number(x!==b.contact[i]),0)*(weights.contact??1);
    return out;
  }
  function search(rows,query,scale,options={}){
    const {weights={},current=null,allowed=null,switchPenalty=0,continuationWeight=0}=options;
    let best=null;
    for(const row of rows){
      if(allowed&&!allowed.includes(row.clip))continue;
      const parts=costs(query,row.feature,scale,weights);
      const distance=current&&current.clip===row.clip?Math.min(Math.abs(row.frame-(current.frame+1)%60),60-Math.abs(row.frame-(current.frame+1)%60)):0;
      const penalty=current?(current.clip!==row.clip?switchPenalty:continuationWeight*(distance/30)**2):0;
      const total=Object.values(parts).reduce((a,b)=>a+b,penalty);
      if(!best||total<best.total)best={row,parts,penalty,total};
    }
    return best;
  }
  return {dt,horizons,clips,trajectory,feet,feature,database,scales,costs,search};
});
