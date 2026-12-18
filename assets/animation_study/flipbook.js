(function(root,factory){
  const api=factory();
  if(typeof module==='object'&&module.exports)module.exports=api;else root.Flipbook=api;
})(globalThis,function(){
  'use strict';
  const width=640,height=360,count=12,colors=['#183344','#168b89','#d57a38','#b54c69'];
  const create=()=>({version:1,fps:12,cels:Array(count).fill(null)});
  function index(i){if(!Number.isInteger(i)||i<0||i>=count)throw Error('Invalid frame');return i;}
  function source(doc,i){for(let j=index(i);j>=0;j--)if(doc.cels[j]!==null)return j;return -1;}
  function clone(value){return JSON.parse(JSON.stringify(value));}
  function edit(doc,i,kind,stroke){
    index(i);const next=clone(doc),s=source(doc,i);
    if(kind==='hold'){next.cels[i]=null;return next;}
    if(kind==='blank'){next.cels[i]=[];return next;}
    if(kind==='duplicate'){next.cels[i]=s<0?[]:clone(doc.cels[s]);return next;}
    if(kind!=='stroke')throw Error('Invalid edit');
    validateStroke(stroke);
    if(next.cels[i]===null)next.cels[i]=s<0?[]:clone(doc.cels[s]);
    next.cels[i].push(clone(stroke));return next;
  }
  function validateStroke(s){
    if(!s||!colors.includes(s.color)||!Number.isFinite(s.size)||s.size<1||s.size>20||
      !Array.isArray(s.points)||!s.points.length||s.points.length>10000||
      !s.points.every(p=>Array.isArray(p)&&p.length===2&&p.every(Number.isFinite)&&
        p[0]>=0&&p[0]<=width&&p[1]>=0&&p[1]<=height))throw Error('Invalid stroke');
  }
  function validate(doc){
    if(!doc||doc.version!==1||![6,12,24].includes(doc.fps)||!Array.isArray(doc.cels)||
      doc.cels.length!==count||!doc.cels.every(c=>c===null||(Array.isArray(c)&&c.length<=1000)))
      throw Error('Invalid flipbook');
    doc.cels.forEach(c=>{if(c)c.forEach(validateStroke);});return clone(doc);
  }
  return {width,height,count,colors,create,source,edit,validate,clone};
});
