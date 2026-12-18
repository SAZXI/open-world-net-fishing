(function(root,factory){
  const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.FishLurePerformance=api;
})(globalThis,function(){
  'use strict';
  // Authored drawings in a 640 × 360 stage. Angles are clockwise degrees.
  const poses=[
    {x:135,y:218,angle:0,tail:0,eye:1,beat:'Cruise'},
    {x:166,y:218,angle:2,tail:18,eye:1,beat:'Cruise'},
    {x:203,y:213,angle:-5,tail:-15,eye:1,beat:'Notice'},
    {x:236,y:200,angle:-15,tail:8,eye:1.2,beat:'Look at lure'},
    {x:256,y:191,angle:-20,tail:-8,eye:1.2,beat:'Look at lure'},
    {x:252,y:192,angle:-17,tail:0,eye:1.2,beat:'Recognize'},
    {x:237,y:198,angle:-10,tail:38,eye:1.2,beat:'Anticipate'},
    {x:226,y:203,angle:8,tail:54,eye:1.2,beat:'Coil'},
    {x:211,y:214,angle:70,tail:32,eye:1.1,scale:.55,beat:'Turn breakdown'},
    {x:191,y:222,angle:151,tail:-44,eye:1,beat:'Turn away'},
    {x:124,y:238,angle:175,tail:18,eye:1,beat:'Dart'},
    {x:76,y:239,angle:184,tail:-18,eye:1,beat:'Brake'},
    {x:62,y:235,angle:179,tail:5,eye:1,beat:'Settle'}
  ];
  const schedules={
    uniform:[4,4,4,4,4,4,4,4,4,3,3,3,3],
    revised:[3,3,4,4,5,5,6,4,1,2,3,4,4]
  };
  function validateTiming(values){
    if(!Array.isArray(values)||values.length!==poses.length||
      !values.every(n=>Number.isInteger(n)&&n>=1&&n<=48)||
      values.reduce((a,b)=>a+b,0)!==48)throw Error('Timing must contain 13 positive frame counts totaling 48');
    return values.slice();
  }
  function transfer(values,from,to,amount=1){
    const next=validateTiming(values);
    if(!Number.isInteger(from)||!Number.isInteger(to)||from<0||to<0||from>=next.length||
      to>=next.length||from===to||!Number.isInteger(amount)||amount<1||next[from]<=amount)
      throw Error('The source drawing must retain at least one frame');
    next[from]-=amount;next[to]+=amount;
    return next;
  }
  function timingDocument(timing,note=''){
    if(typeof note!=='string'||note.length>4000)throw Error('Invalid revision note');
    return {version:1,fps:24,timing:validateTiming(timing),note};
  }
  function readTimingDocument(doc){
    if(!doc||doc.version!==1||doc.fps!==24||typeof doc.note!=='string')
      throw Error('Unsupported timing file');
    return timingDocument(doc.timing,doc.note);
  }
  function exposures(mode){
    if(!Array.isArray(mode)&&!Object.hasOwn(schedules,mode))throw Error('Unknown exposure schedule');
    const values=validateTiming(Array.isArray(mode)?mode:schedules[mode]);
    let start=1;
    return values.map((duration,index)=>{
      const row={index,start,end:start+duration-1,duration,beat:poses[index].beat};
      start+=duration;return row;
    });
  }
  function drawing(frame,mode='revised'){
    if(!Number.isInteger(frame)||frame<1||frame>48)throw Error('Frame outside shot');
    return exposures(mode).find(r=>frame<=r.end).index;
  }
  function art(index){
    const p=poses[index];
    if(!p)throw Error('Unknown drawing');
    return `<g transform="translate(${p.x} ${p.y}) rotate(${p.angle}) scale(${p.scale||1} 1)" stroke="#193747" stroke-width="2.5" stroke-linejoin="round">
      <g transform="translate(-31 0) rotate(${p.tail})">
        <path d="M 3 -5 L -23 -21 Q -17 0 -23 21 L 3 5 Z" fill="#e88a48"/>
      </g>
      <path d="M -18 -13 L -8 -25 L 12 -15 Z" fill="#e88a48"/>
      <path d="M -34 0 Q -16 -23 12 -17 Q 33 -13 37 0 Q 23 19 -1 17 Q -22 15 -34 0 Z" fill="#e9aa54"/>
      <path d="M -4 2 Q -19 13 -9 18 L 11 7 Z" fill="#d77438"/>
      <path d="M 28 6 Q 32 8 35 4" fill="none"/>
      <ellipse cx="21" cy="-5" rx="6" ry="${6*p.eye}" fill="#f8e4b5"/>
      <circle cx="23" cy="-5" r="2.7" fill="#193747" stroke="none"/>
    </g>`;
  }
  function stage(){
    return `<rect width="640" height="360" fill="#a9d9dc"/>
      <path d="M 0 310 Q 140 300 280 312 T 640 306 L 640 360 L 0 360 Z" fill="#79b6bc"/>
      <path d="M 287 0 L 287 151 Q 287 165 277 170" fill="none" stroke="#345565" stroke-width="2"/>
      <path d="M 277 168 Q 269 180 278 187 Q 288 178 277 168" fill="#d65d51" stroke="#345565" stroke-width="2"/>`;
  }
  function svg(index,previous=null){
    const onion=previous===null?'':`<g opacity=".25">${art(previous)}</g>`;
    return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 640 360">${stage()}${onion}${art(index)}</svg>`;
  }
  function animatedSvg(timing,note=''){
    const doc=timingDocument(timing,note),rows=exposures(doc.timing);
    const times=rows.map(r=>(r.start-1)/48).concat(1).join(';');
    const escape=s=>s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;');
    const frames=rows.map((r,i)=>{
      const values=rows.map((_,j)=>i===j?'visible':'hidden').concat(i===0?'visible':'hidden').join(';');
      return `<g data-drawing="${i}" visibility="${i===0?'visible':'hidden'}">
        <animate attributeName="visibility" calcMode="discrete" dur="2s" repeatCount="indefinite"
          keyTimes="${times}" values="${values}"/>${art(i)}</g>`;
    }).join('');
    return `<svg xmlns="http://www.w3.org/2000/svg" width="640" height="360" viewBox="0 0 640 360">
      <title>Fish notices a lure</title><metadata>${escape(JSON.stringify(doc))}</metadata>
      ${stage()}${frames}</svg>`;
  }
  function sheet(){
    const cells=poses.map((p,i)=>{
      const x=(i%3)*320,y=Math.floor(i/3)*205;
      return `<g transform="translate(${x} ${y})"><svg width="320" height="180" viewBox="0 0 640 360">${stage()}${art(i)}</svg>
        <text x="6" y="196" font-size="12" fill="#193747">${i+1}. ${p.beat}</text></g>`;
    }).join('');
    return `<svg xmlns="http://www.w3.org/2000/svg" width="960" height="1025" viewBox="0 0 960 1025">${cells}</svg>`;
  }
  return {poses,schedules,validateTiming,transfer,timingDocument,readTimingDocument,exposures,drawing,svg,animatedSvg,sheet};
});
