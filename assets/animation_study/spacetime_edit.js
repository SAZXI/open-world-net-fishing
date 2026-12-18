(function(root,factory){
  const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.SpacetimeEdit=api;
})(globalThis,function(){
  'use strict';
  const count=61,dt=1/30;
  const smooth=x=>{x=Math.max(0,Math.min(1,x));return x*x*(3-2*x);};
  function solve(A,b){
    const n=b.length,m=A.map((row,i)=>[...row,b[i]]);
    for(let i=0;i<n;i++){
      if(Math.abs(m[i][i])<1e-12)throw Error('Singular system');
      const d=m[i][i];for(let j=i;j<=n;j++)m[i][j]/=d;
      for(let k=0;k<n;k++)if(k!==i){
        const f=m[k][i];for(let j=i;j<=n;j++)m[k][j]-=f*m[i][j];
      }
    }
    return m.map(row=>row[n]);
  }
  function hessian(n,lambda){
    const H=Array.from({length:n},(_,i)=>Array.from({length:n},(_,j)=>i===j?lambda:0));
    for(let i=1;i<n-1;i++){
      const ids=[i-1,i,i+1],v=[1,-2,1];
      for(let a=0;a<3;a++)for(let b=0;b<3;b++)H[ids[a]][ids[b]]+=v[a]*v[b];
    }
    return H;
  }
  function minimize(H,fixed){
    const n=H.length,free=Array.from({length:n},(_,i)=>i).filter(i=>!fixed.has(i));
    const A=free.map(i=>free.map(j=>H[i][j]));
    const rhs=free.map(i=>-Array.from(fixed,([j,v])=>H[i][j]*v).reduce((a,b)=>a+b,0));
    const x=free.length?solve(A,rhs):[],delta=Array(n).fill(0);
    for(const [i,v] of fixed)delta[i]=v;
    free.forEach((i,j)=>delta[i]=x[j]);
    return delta;
  }
  function constraints(original,targets,first,last,lambda){
    const n=original.length;
    if(n<4||!Number.isInteger(first)||!Number.isInteger(last)||first<1||last>=n-1||
      first>last||!(lambda>0&&Number.isFinite(lambda))||targets.length!==n||
      !original.every(Number.isFinite)||!targets.every(Number.isFinite))throw Error('Invalid constraints');
    const fixed=new Map([[0,0],[n-1,0]]);
    for(let i=first;i<=last;i++)fixed.set(i,targets[i]-original[i]);
    return fixed;
  }
  function edit(original,targets,first,last,lambda=1e-4){
    const fixed=constraints(original,targets,first,last,lambda);
    const delta=minimize(hessian(original.length,lambda),fixed);
    return {delta,values:original.map((v,i)=>v+delta[i])};
  }
  function boundedEdit(original,targets,first,last,lambda=1e-4,lower=0){
    if(!Number.isFinite(lower))throw Error('Invalid lower bound');
    const fixed=constraints(original,targets,first,last,lambda),n=original.length,H=hessian(n,lambda);
    const bounds=original.map(v=>lower-v),active=new Set();
    if([...fixed].some(([i,v])=>v<bounds[i]-1e-10))throw Error('Infeasible fixed contact');
    let d=bounds.map(v=>Math.max(0,v));
    for(const [i,v] of fixed)d[i]=v;
    for(let iteration=0;iteration<10*n;iteration++){
      const locked=new Map(fixed);
      for(const i of active)locked.set(i,bounds[i]);
      const candidate=minimize(H,locked);
      let step=1,hit=-1;
      for(let i=1;i<n-1;i++)if(!locked.has(i)&&candidate[i]<bounds[i]-1e-10){
        const fraction=(d[i]-bounds[i])/(d[i]-candidate[i]);
        if(fraction<step){step=Math.max(0,fraction);hit=i;}
      }
      if(hit>=0){
        d=d.map((v,i)=>v+step*(candidate[i]-v));d[hit]=bounds[hit];active.add(hit);continue;
      }
      d=candidate;
      let release=-1,mostNegative=-1e-10;
      for(const i of active){
        const gradient=H[i].reduce((s,h,j)=>s+h*d[j],0);
        if(gradient<mostNegative){mostNegative=gradient;release=i;}
      }
      if(release<0)return {delta:d,values:original.map((v,i)=>v+d[i]),active:[...active]};
      active.delete(release);
    }
    throw Error('Bounded solve did not converge');
  }
  function energy(d,lambda){
    let e=lambda*d.reduce((s,v)=>s+v*v,0);
    for(let i=1;i<d.length-1;i++)e+=(d[i-1]-2*d[i]+d[i+1])**2;
    return e;
  }
  function study(first=20,last=40,moving=false,lambda=1e-4,ground=false){
    const deck=t=>moving ? .08*Math.sin(Math.PI*t) : 0;
    const original=Array.from({length:count},(_,i)=>.1*Math.sin(1.4*Math.PI*i*dt)+.05*i*dt);
    const anchor=original[first]-deck(first*dt);
    const targets=original.map((_,i)=>anchor+deck(i*dt));
    const hard=original.map((v,i)=>i>=first&&i<=last?targets[i]:v);
    const smoothEdit=edit(original,targets,first,last,lambda);
    const local=original.map((v,i)=>{
      if(i>=first&&i<=last)return targets[i];
      const edge=i<first?first:last,distance=Math.abs(i-edge);
      const width=Math.min(7,i<first?first:count-1-last);
      const blend=smooth(1-distance/width);
      return v+(targets[edge]-original[edge])*blend;
    });
    const footY=original.map((_,i)=>.025*(.5+.5*Math.cos(1.4*Math.PI*i*dt)));
    const zero=Array(count).fill(0);
    const localY=footY.map((v,i)=>{
      if(i>=first&&i<=last)return 0;
      const edge=i<first?first:last;
      const width=Math.min(7,i<first?first:count-1-last);
      return v-footY[edge]*smooth(1-Math.abs(i-edge)/width);
    });
    const verticalEdit=ground?boundedEdit(footY,zero,first,last,lambda):edit(footY,zero,first,last,lambda);
    return {original,targets,hard,local,smooth:smoothEdit.values,first,last,lambda,
      activeGroundFrames:verticalEdit.active||[],
      hip:original.map((_,i)=>[.14*(i*dt-1),.82+.025*Math.cos(Math.PI*i*dt)]),
      vertical:{original:footY,hard:footY.map((v,i)=>i>=first&&i<=last?0:v),
        local:localY,smooth:verticalEdit.values}};
  }
  return {count,dt,edit,boundedEdit,energy,study};
});
