const fs = require('fs'), zlib = require('zlib');
function readFBX(path) {
 const b=fs.readFileSync(path); const version=b.readUInt32LE(23); const wide=version>=7500; let pos=27;
 const u32=()=>{let x=b.readUInt32LE(pos);pos+=4;return x};
 const word=()=>{if(!wide)return u32();let x=Number(b.readBigUInt64LE(pos));pos+=8;return x};
 function prop(){
  const t=String.fromCharCode(b[pos++]);let x;
  if(t==='S'||t==='R'){let n=u32();x=b.subarray(pos,pos+n);pos+=n;return t==='S'?x.toString():x}
  const fmt={Y:['readInt16LE',2],C:['readUInt8',1],I:['readInt32LE',4],L:['readBigInt64LE',8],F:['readFloatLE',4],D:['readDoubleLE',8]};
  if(fmt[t]){let [f,n]=fmt[t];x=b[f](pos);pos+=n;return typeof x==='bigint'?x.toString():x}
  const arr={f:['readFloatLE',4],d:['readDoubleLE',8],i:['readInt32LE',4],l:['readBigInt64LE',8],b:['readUInt8',1],c:['readUInt8',1]};
  if(arr[t]){let n=u32(),enc=u32(),size=u32();let raw=b.subarray(pos,pos+size);pos+=size;if(enc)raw=zlib.inflateSync(raw);let [f,w]=arr[t];return Array.from({length:n},(_,i)=>{let v=raw[f](i*w);return typeof v==='bigint'?Number(v):v})}
  throw Error('Unknown '+t+' at '+pos);
 }
 function node(){
  const end=word(),n=word(),len=word(),nl=b[pos++];
  if(!end)return null;
  let name=b.subarray(pos,pos+nl).toString();pos+=nl;let props=[];for(let i=0;i<n;i++)props.push(prop());
  let children=[];while(pos<end){let c=node();if(!c)break;children.push(c)}
  pos=end;return {name,props,children};
 }
 let nodes=[];while(pos<b.length){let n=node();if(!n)break;nodes.push(n)}
 return {version,nodes};
}
module.exports = {readFBX};
if (require.main !== module) return;
const path=process.argv[2]; const f=readFBX(path);
const objects=f.nodes.find(n=>n.name==='Objects');
for(const o of objects.children.filter(n=>n.name==='Geometry')){
 console.log(JSON.stringify({name:o.props.slice(0,3),children:o.children.map(c=>({name:c.name,props:c.props.map(p=>Array.isArray(p)?['array',p.length,p.slice(0,6)]:p),children:c.children.map(d=>({name:d.name,props:d.props.map(p=>Array.isArray(p)?['array',p.length,p.slice(0,8)]:p)}))}))}));
}
