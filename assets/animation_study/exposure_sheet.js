(function(root,factory){
  const api=factory();
  if(typeof module==='object'&&module.exports)module.exports=api;
  else root.ExposureSheet=api;
})(typeof globalThis!=='undefined'?globalThis:this,function(){
  const drawings=[
    {role:'Key',x:165,y:222,angle:-10},{role:'Inbetween',x:235,y:170,angle:-24},
    {role:'Breakdown',x:310,y:123,angle:-30},{role:'Inbetween',x:390,y:90,angle:-15},
    {role:'Key',x:470,y:88,angle:10},{role:'Inbetween',x:550,y:117,angle:24},
    {role:'Breakdown',x:625,y:170,angle:32},{role:'Inbetween',x:700,y:222,angle:12}
  ];
  function preset(hold){
    if(!Number.isInteger(hold)||hold<1||hold>4)throw Error('Invalid hold.');
    return drawings.flatMap((_,i)=>Array(hold).fill(i));
  }
  function validate(frames){
    if(!Array.isArray(frames)||frames.length<1||frames.length>96||
      !Array.from(frames).every(x=>x===null||(Number.isInteger(x)&&x>=0&&x<drawings.length)))throw Error('Invalid exposure sheet.');
    return frames.slice();
  }
  function validatePoints(points){
    if(!Array.isArray(points)||points.length!==6)throw Error('Invalid drawing.');
    for(let i=0;i<points.length;i++){
      const p=points[i];
      if(!Array.isArray(p)||p.length!==2||!Array.from(p).every(Number.isFinite)||
        p[0]<-30||p[0]>200||p[1]<-90||p[1]>90||(i>0&&p[0]-points[i-1][0]<3))
        throw Error('Invalid drawing points.');
    }
    return points.map(p=>p.slice());
  }
  function movePoint(points,index,x,y){
    const next=validatePoints(points);
    if(!Number.isInteger(index)||index<0||index>=next.length||![x,y].every(Number.isFinite))throw Error('Invalid point.');
    const low=index?next[index-1][0]+3:-30,high=index+1<next.length?next[index+1][0]-3:200;
    next[index]=[Math.max(low,Math.min(high,x)),Math.max(-90,Math.min(90,y))];
    return validatePoints(next);
  }
  function project(frames,poses,fps){
    if(!Array.isArray(poses)||poses.length!==drawings.length||![12,24,30].includes(fps))throw Error('Invalid project.');
    return {version:1,frames:validate(frames),poses:Array.from(poses,validatePoints),fps};
  }
  function readProject(data){
    if(!data||data.version!==1)throw Error('Unsupported project.');
    return project(data.frames,data.poses,data.fps);
  }
  function neighbor(frames,index,direction,distinct=true){
    if(!Number.isInteger(index)||index<0||index>=frames.length||![-1,1].includes(direction))throw Error('Invalid position.');
    if(!distinct){
      const i=index+direction;
      return i>=0&&i<frames.length&&frames[i]!==null?i:null;
    }
    for(let i=index+direction;i>=0&&i<frames.length;i+=direction)
      if(frames[i]!==null&&(!distinct||frames[i]!==frames[index]))return i;
    return null;
  }
  function runs(frames){
    validate(frames);
    const out=[];
    frames.forEach((id,i)=>{
      const last=out[out.length-1];
      if(last&&last.id===id)last.end=i+1;
      else out.push({id,start:i+1,end:i+1});
    });
    return out;
  }
  function csv(frames){
    return ['Frame,Drawing,Role',...validate(frames).map((id,i)=>
      [i+1,id===null?'':('D'+(id+1)),id===null?'Blank':drawings[id].role].join(','))].join('\n');
  }
  function svg(frames,fps,parts){
    const sheet=validate(frames);
    if(!Number.isFinite(fps)||fps<=0||fps>120)throw Error('Invalid frame rate.');
    const keys=Array.from({length:sheet.length+1},(_,i)=>i/sheet.length).join(';');
    const groups=drawings.map((d,id)=>{
      const p=parts(id);
      const values=[...sheet.map(x=>x===id?'visible':'hidden'),sheet.at(-1)===id?'visible':'hidden'].join(';');
      return '<g visibility="hidden" transform="translate('+d.x+' '+d.y+') rotate('+d.angle+') scale(-0.8 0.8)">'+
        '<path d="'+p.body+'" fill="#42b9b0" stroke="#183c53" stroke-width="2"/>'+
        '<path d="'+p.tail+'" fill="#e7a85a" stroke="#183c53" stroke-width="2"/>'+
        '<circle cx="'+p.eye[0]+'" cy="'+p.eye[1]+'" r="3" fill="#102333"/>'+
        '<animate attributeName="visibility" values="'+values+'" keyTimes="'+keys+'" calcMode="discrete" dur="'+sheet.length/fps+'s" fill="freeze"/></g>';
    }).join('');
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 760 300">'+
      '<rect width="760" height="300" fill="#cce9f4"/><path d="M0 225H760V300H0Z" fill="#69b4cb"/>'+groups+'</svg>';
  }
  return {drawings,preset,validate,validatePoints,movePoint,project,readProject,neighbor,runs,csv,svg};
});
