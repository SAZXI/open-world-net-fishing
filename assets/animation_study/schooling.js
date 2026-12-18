(function(root,factory){
  const api=factory();
  if(typeof module==='object'&&module.exports)module.exports=api;
  else root.Schooling=api;
})(typeof globalThis!=='undefined'?globalThis:this,function(){
  const W=800,H=440,R=70,SEP=25,DT=1/60;
  const wrap=(x,n)=>(x%n+n)%n;
  const delta=(x,n)=>x-Math.round(x/n)*n;
  function limit(x,y,max){
    const n=Math.hypot(x,y);
    return n>max?[x*max/n,y*max/n]:[x,y];
  }
  function initial(count=72,seed=42){
    if(!Number.isInteger(count)||count<1||count>300)throw Error('Invalid count.');
    let s=(seed>>>0)||1;
    function rand(){s=(Math.imul(s,1664525)+1013904223)>>>0;return s/4294967296;}
    return Array.from({length:count},(_,id)=>{
      const a=rand()*Math.PI*2,heading=.2+(rand()-.5)*1.5;
      const r=25+rand()*130;
      return {id,x:wrap(W/2+Math.cos(a)*r*1.6,W),y:wrap(H/2+Math.sin(a)*r,H),
        vx:Math.cos(heading)*55,vy:Math.sin(heading)*55,phase:rand()*Math.PI*2};
    });
  }
  function gridFor(fish){
    const nx=Math.floor(W/R),ny=Math.floor(H/R),cw=W/nx,ch=H/ny;
    const cells=Array.from({length:nx*ny},()=>[]);
    for(let i=0;i<fish.length;i++){
      const f=fish[i],x=Math.floor(wrap(f.x,W)/cw),y=Math.floor(wrap(f.y,H)/ch);
      cells[y*nx+x].push(i);
    }
    return {nx,ny,cw,ch,cells};
  }
  function candidates(f,g){
    const x=Math.floor(wrap(f.x,W)/g.cw),y=Math.floor(wrap(f.y,H)/g.ch),seen=new Set(),out=[];
    for(let j=-1;j<=1;j++)for(let i=-1;i<=1;i++){
      const k=wrap(y+j,g.ny)*g.nx+wrap(x+i,g.nx);
      if(!seen.has(k)){seen.add(k);out.push(...g.cells[k]);}
    }
    return out.sort((a,b)=>a-b);
  }
  function step(fish,options={},dt=DT,method='grid'){
    if(!(dt>0&&dt<=.1)||!['grid','brute'].includes(method))throw Error('Invalid step.');
    const {separation=true,alignment=true,cohesion=true,obstacle=true,
      obstacleX=W/2,obstacleY=H/2}=options;
    const grid=method==='grid'?gridFor(fish):null;
    let checks=0,neighbors=0;
    const next=fish.map((f,i)=>{
      let sx=0,sy=0,ax=0,ay=0,cx=0,cy=0,n=0;
      const ids=grid?candidates(f,grid):fish.map((_,j)=>j);
      for(const j of ids){
        if(i===j)continue;
        checks++;
        const q=fish[j],dx=delta(q.x-f.x,W),dy=delta(q.y-f.y,H),d2=dx*dx+dy*dy;
        if(d2>=R*R)continue;
        n++;neighbors++;
        ax+=q.vx;ay+=q.vy;cx+=dx;cy+=dy;
        if(d2<SEP*SEP){
          if(d2<1e-8){sx+=f.id<q.id?-1:1;}
          else{const d=Math.sqrt(d2),strength=1-d/SEP;sx-=dx/d*strength;sy-=dy/d*strength;}
        }
      }
      let fx=0,fy=0;
      if(separation){fx+=sx*135;fy+=sy*135;}
      if(n&&alignment){fx+=(ax/n-f.vx)*1.6;fy+=(ay/n-f.vy)*1.6;}
      if(n&&cohesion){fx+=cx/n*1.15;fy+=cy/n*1.15;}
      if(obstacle){
        const dx=delta(f.x-obstacleX,W),dy=delta(f.y-obstacleY,H),d=Math.hypot(dx,dy);
        if(d<105){
          const strength=(105-d)/105;
          const ux=d>1e-6?dx/d:1,uy=d>1e-6?dy/d:0;
          fx+=ux*330*strength;fy+=uy*330*strength;
        }
      }
      [fx,fy]=limit(fx,fy,145);
      let [vx,vy]=limit(f.vx+fx*dt,f.vy+fy*dt,85);
      const speed=Math.hypot(vx,vy);
      if(speed<28){if(speed>1e-8){vx*=28/speed;vy*=28/speed;}else{vx=28;vy=0;}}
      return {...f,x:wrap(f.x+vx*dt,W),y:wrap(f.y+vy*dt,H),vx,vy};
    });
    return {fish:next,checks,neighbors};
  }
  function polarization(fish){
    let x=0,y=0;
    for(const f of fish){const s=Math.hypot(f.vx,f.vy);if(s){x+=f.vx/s;y+=f.vy/s;}}
    return fish.length?Math.hypot(x,y)/fish.length:0;
  }
  return {W,H,R,SEP,DT,initial,step,polarization};
});
