const fs=require('node:fs'),path=require('node:path');
const b=fs.readFileSync(path.join(__dirname,'dialogue_take.wav'));
if(b.toString('ascii',0,4)!=='RIFF'||b.toString('ascii',8,12)!=='WAVE')throw Error('Expected WAV');
let format,data;
for(let p=12;p+8<=b.length;){
  const id=b.toString('ascii',p,p+4),n=b.readUInt32LE(p+4),start=p+8;
  if(start+n>b.length)throw Error('Truncated WAV');
  if(id==='fmt ')format={code:b.readUInt16LE(start),channels:b.readUInt16LE(start+2),
    rate:b.readUInt32LE(start+4),bits:b.readUInt16LE(start+14)};
  if(id==='data')data=b.subarray(start,start+n);
  p=start+n+(n%2);
}
if(!format||!data||format.code!==1||format.channels!==1||format.bits!==16||!format.rate)
  throw Error('Expected mono 16-bit PCM');
const count=Math.floor(data.length/2),duration=count/format.rate*1000,binMs=10,peaks=[],rms=[];
for(let start=0;start<count;){
  const end=Math.min(count,Math.max(start+1,Math.floor((peaks.length+1)*format.rate*binMs/1000)));
  let peak=0,sum=0;
  for(let i=start;i<end;i++){const v=data.readInt16LE(2*i)/32768;peak=Math.max(peak,Math.abs(v));sum+=v*v;}
  peaks.push(+peak.toFixed(5));rms.push(+Math.sqrt(sum/(end-start)).toFixed(5));start=end;
}
const wave={durationMs:duration,binMs,rate:format.rate,peaks,rms};
fs.writeFileSync(path.join(__dirname,'dialogue_waveform.js'),'globalThis.DialogueWaveform = '+JSON.stringify(wave)+';\n');
console.log('Waveform bins',peaks.length,'duration ms',duration);
