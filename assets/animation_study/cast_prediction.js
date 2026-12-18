/* Fixed-tick teaching model. Gameplay decisions belong to the server. */
(function(root,factory){
  const api=factory();
  if(typeof module==='object' && module.exports)module.exports=api;
  else root.CastPrediction=api;
})(typeof globalThis!=='undefined'?globalThis:this,function(){
  const RELEASE=6, END=12, COOLDOWN=24;
  function initial(){return {tick:0,action:null,readyAt:0,lastSeq:0};}
  function step(previous,input,permit=true){
    const s={...previous,tick:previous.tick+1,action:previous.action?{...previous.action}:null};
    const events=[];
    function emit(name,seq){events.push({id:seq+':'+name,name,seq,tick:s.tick});}
    if(input && input.kind==='cast' && Number.isSafeInteger(input.seq) && input.seq>s.lastSeq){
      s.lastSeq=input.seq;
      if(permit && !s.action && s.tick>=s.readyAt){
        s.action={seq:input.seq,start:s.tick,released:false};
        s.readyAt=s.tick+COOLDOWN;emit('start',input.seq);
      }
    }
    if(s.action){
      const a=s.action,age=s.tick-a.start;
      if(input && input.kind==='cancel' && input.seq===a.seq && !a.released){
        emit('cancel',a.seq);s.action=null;
      }else{
        if(age>=RELEASE && !a.released){a.released=true;emit('release',a.seq);}
        if(age>=END){emit('end',a.seq);s.action=null;}
      }
    }
    return {state:s,events};
  }
  function phase(s){
    if(!s.action)return 'idle';
    if(s.action.released)return 'recovery';
    return 'windup';
  }
  function simulate(inputs,lag=3,denyFirst=false){
    if(!Number.isInteger(lag)||lag<0||lag>20)throw Error('Invalid delay');
    let client=initial(),server=initial(),serverEvents=[],queue=[],ledger=new Map(),frames=[];
    function predicted(events){
      for(const e of events)if(!ledger.has(e.id))ledger.set(e.id,{...e,status:'pending'});
    }
    for(let wall=1;wall<=inputs.length+2*lag;wall++){
      if(wall<=inputs.length){
        const out=step(client,inputs[wall-1]);client=out.state;predicted(out.events);
      }
      const serverTick=wall-lag;
      if(serverTick>=1 && serverTick<=inputs.length){
        const input=inputs[serverTick-1];
        const out=step(server,input,!(denyFirst && input && input.kind==='cast' && input.seq===1));
        server=out.state;serverEvents.push(...out.events);
        queue.push({arrival:wall+lag,state:server,events:serverEvents.slice()});
      }
      while(queue.length && queue[0].arrival<=wall){
        const snapshot=queue.shift(),confirmed=new Set(snapshot.events.map(e=>e.id));
        for(const entry of ledger.values()){
          if(entry.status==='pending' && entry.tick<=snapshot.state.tick)
            entry.status=confirmed.has(entry.id)?'confirmed':'rejected';
        }
        for(const e of snapshot.events){
          if(!ledger.has(e.id))ledger.set(e.id,{...e,status:'confirmed'});
          else if(ledger.get(e.id).status!=='confirmed')ledger.set(e.id,{...e,status:'confirmed'});
        }
        client={...snapshot.state,action:snapshot.state.action?{...snapshot.state.action}:null};
        for(let tick=snapshot.state.tick+1;tick<=Math.min(wall,inputs.length);tick++){
          const out=step(client,inputs[tick-1]);client=out.state;predicted(out.events);
        }
      }
      frames.push({wall,client,server,clientPhase:phase(client),serverPhase:phase(server),
        cues:[...ledger.values()].map(e=>({...e}))});
    }
    return {frames,client,server,cues:[...ledger.values()]};
  }
  function scenario(cancel=false){
    const inputs=Array(44).fill(null);
    inputs[1]={kind:'cast',seq:1};
    if(cancel)inputs[5]={kind:'cancel',seq:1};
    inputs[26]={kind:'cast',seq:2};
    return inputs;
  }
  return {RELEASE,END,COOLDOWN,initial,step,phase,simulate,scenario};
});
