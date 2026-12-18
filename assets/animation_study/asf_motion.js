(function(root,factory){
  const api=factory();
  if(typeof module==='object'&&module.exports)module.exports=api;
  else root.AsfMotion=api;
})(typeof globalThis!=='undefined'?globalThis:this,function(){
  const I=[1,0,0,0,1,0,0,0,1];
  const mul=(a,b)=>Array.from({length:9},(_,i)=>{
    const r=Math.floor(i/3),c=i%3;
    return a[r*3]*b[c]+a[r*3+1]*b[c+3]+a[r*3+2]*b[c+6];
  });
  const transpose=a=>[a[0],a[3],a[6],a[1],a[4],a[7],a[2],a[5],a[8]];
  const apply=(a,v)=>[0,1,2].map(r=>a[r*3]*v[0]+a[r*3+1]*v[1]+a[r*3+2]*v[2]);
  const add=(a,b)=>a.map((x,i)=>x+b[i]);
  function euler(v){
    const [x,y,z]=v.map(d=>d*Math.PI/180),a=Math.cos(x),b=Math.sin(x),
      c=Math.cos(y),d=Math.sin(y),e=Math.cos(z),f=Math.sin(z);
    return mul([e,-f,0,f,e,0,0,0,1],mul([c,0,d,0,1,0,-d,0,c],[1,0,0,0,a,-b,0,b,a]));
  }
  function parseSkeleton(text){
    const root={name:'root',parent:null,dir:[0,0,0],length:0,axis:[0,0,0],dof:[]};
    if(!/\border\s+TX TY TZ RX RY RZ/i.test(text)||!/\borientation\s+0\s+0\s+0/i.test(text))
      throw Error('This study supports the CMU root convention only.');
    const boneText=text.split(':bonedata')[1]?.split(':hierarchy')[0];
    if(!boneText)throw Error('Missing bone data.');
    const bones=[root],byName={root};
    for(const match of boneText.matchAll(/\bbegin\b([\s\S]*?)\bend\b/g)){
      const fields={};
      for(const line of match[1].split(/\r?\n/)){
        const [key,...v]=line.trim().split(/\s+/);if(key)fields[key]=v;
      }
      const name=fields.name?.[0],axis=fields.axis;
      if(!name||byName[name]||axis?.[3]!=='XYZ')throw Error('Unsupported bone.');
      const b={name,parent:null,dir:fields.direction.map(Number),length:Number(fields.length[0]),
        axis:axis.slice(0,3).map(Number),dof:fields.dof||[]};
      if(b.dir.length!==3||!b.dir.every(Number.isFinite)||!Number.isFinite(b.length)||
        b.dof.some(x=>!['rx','ry','rz'].includes(x)))throw Error('Invalid bone.');
      bones.push(b);byName[name]=b;
    }
    const hierarchy=text.split(':hierarchy')[1];
    if(!hierarchy)throw Error('Missing hierarchy.');
    for(const line of hierarchy.split(/\r?\n/)){
      const [parent,...children]=line.trim().split(/\s+/);
      if(!byName[parent])continue;
      for(const name of children){
        if(!byName[name]||byName[name].parent)throw Error('Invalid hierarchy.');
        byName[name].parent=parent;
      }
    }
    if(bones.slice(1).some(b=>!b.parent))throw Error('Disconnected skeleton.');
    // Sort parents before children and reject cycles.
    const ordered=[root],remaining=bones.slice(1);
    while(remaining.length){
      const i=remaining.findIndex(b=>ordered.some(p=>p.name===b.parent));
      if(i<0)throw Error('Cyclic hierarchy.');
      ordered.push(remaining.splice(i,1)[0]);
    }
    return ordered;
  }
  function parseMotion(text,bones){
    if(!text.includes(':DEGREES'))throw Error('Expected degree motion.');
    const byName=Object.fromEntries(bones.map(b=>[b.name,b])),frames=[];
    let frame=null;
    for(const line of text.split(/\r?\n/)){
      const a=line.trim().split(/\s+/);
      if(/^\d+$/.test(a[0])){frame={number:+a[0],channels:{}};frames.push(frame);continue;}
      if(!frame||!byName[a[0]])continue;
      const name=a[0],v=a.slice(1).map(Number),expected=name==='root'?6:byName[name].dof.length;
      if(v.length!==expected||!v.every(Number.isFinite))throw Error('Invalid channels: '+name);
      frame.channels[name]=v;
    }
    if(!frames.length||frames.some((f,i)=>f.number!==i+1||!f.channels.root||
      bones.some(b=>b.dof.length&&!f.channels[b.name])))throw Error('Incomplete motion.');
    return frames;
  }
  function pose(bones,frame){
    const out={},points={};
    for(const b of bones){
      const values=frame.channels[b.name]||[],angles=[0,0,0];
      if(b.name==='root')angles.splice(0,3,...values.slice(3,6));
      else b.dof.forEach((d,i)=>angles[{rx:0,ry:1,rz:2}[d]]=values[i]);
      const C=euler(b.axis),local=mul(mul(C,euler(angles)),transpose(C));
      const parent=b.parent?out[b.parent]:null;
      const rotation=parent?mul(parent.rotation,local):local;
      const start=parent?parent.end:values.slice(0,3);
      const end=add(start,apply(rotation,b.dir.map(v=>v*b.length)));
      out[b.name]={rotation,start,end};points[b.name]=end;
    }
    return out;
  }
  function smoothFrames(frames,radius){
    if(!Number.isInteger(radius)||radius<0)throw Error('Invalid smoothing radius.');
    const unwrapped=[];
    for(const frame of frames){
      const channels={};
      for(const [name,values] of Object.entries(frame.channels)){
        channels[name]=values.map((value,k)=>{
          const previous=unwrapped.at(-1)?.channels[name]?.[k];
          if(previous===undefined||(name==='root'&&k<3))return value;
          const delta=((value-previous+180)%360+360)%360-180;
          return previous+delta;
        });
      }
      unwrapped.push({number:frame.number,channels});
    }
    return frames.map((f,i)=>{
      const lo=Math.max(0,i-radius),hi=Math.min(frames.length-1,i+radius),channels={};
      for(const [name,values] of Object.entries(f.channels)){
        channels[name]=values.map((_,k)=>{
          let sum=0;
          for(let j=lo;j<=hi;j++)sum+=unwrapped[j].channels[name][k];
          return sum/(hi-lo+1);
        });
      }
      return {number:f.number,channels};
    });
  }
  return {I,mul,transpose,apply,euler,parseSkeleton,parseMotion,pose,smoothFrames};
});
