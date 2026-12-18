// Render the exposure sheet in Edge, then encode the frames in Blender.
const fs=require('node:fs'),os=require('node:os'),path=require('node:path');
const {spawn,spawnSync}=require('node:child_process');
const M=require('./fish_lure_performance.js');
const delay=ms=>new Promise(resolve=>setTimeout(resolve,ms));
async function main(){
  const args=process.argv.slice(2),force=args.includes('--force');
  const input=args.find(x=>!x.startsWith('--'));
  const doc=input?M.readTimingDocument(JSON.parse(fs.readFileSync(input,'utf8'))):
    M.timingDocument(M.schedules.revised);
  const dir=path.resolve(__dirname,'../blender/animation_study');
  const stem=input?'fish_lure_custom':'fish_lure_revised';
  const output=path.join(dir,stem+'.mp4'),sidecar=path.join(dir,stem+'_timing.json');
  if((fs.existsSync(output)||fs.existsSync(sidecar))&&!force)
    throw Error('Output exists. Use --force to replace the study video and timing.');
  const edge=process.env.EDGE_PATH||'C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe';
  const blender=process.env.BLENDER_PATH||'C:\\Program Files (x86)\\Steam\\steamapps\\common\\Blender\\blender.exe';
  const tmp=fs.mkdtempSync(path.join(os.tmpdir(),'fish-lure-render-'));
  const profile=path.join(tmp,'profile');
  let browser,socket;
  try{
    browser=spawn(edge,['--headless','--disable-gpu','--no-first-run','--disable-extensions',
      '--disable-background-networking','--remote-debugging-port=0','--user-data-dir='+profile,'about:blank'],
      {stdio:'ignore',windowsHide:true});
    let launchError;browser.on('error',e=>{launchError=e;});
    const portFile=path.join(profile,'DevToolsActivePort');
    for(let i=0;i<200&&!fs.existsSync(portFile)&&!launchError;i++)await delay(100);
    if(launchError)throw launchError;
    if(!fs.existsSync(portFile))throw Error('Edge debugging port unavailable');
    const port=fs.readFileSync(portFile,'utf8').split(/\r?\n/)[0];
    const targets=await (await fetch('http://127.0.0.1:'+port+'/json/list',{signal:AbortSignal.timeout(5000)})).json();
    socket=new WebSocket(targets.find(t=>t.type==='page').webSocketDebuggerUrl);
    await new Promise((resolve,reject)=>{
      const timeout=setTimeout(()=>reject(Error('Edge socket timeout')),5000);
      socket.onopen=()=>{clearTimeout(timeout);resolve();};
      socket.onerror=e=>{clearTimeout(timeout);reject(e);};
    });
    let id=0;const pending=new Map();
    socket.onmessage=e=>{
      const m=JSON.parse(e.data);if(!pending.has(m.id))return;
      const [resolve,reject,timer]=pending.get(m.id);pending.delete(m.id);clearTimeout(timer);
      m.error?reject(Error(m.error.message)):resolve(m.result);
    };
    const call=(method,params={})=>new Promise((resolve,reject)=>{
      const n=++id,timer=setTimeout(()=>{pending.delete(n);reject(Error('Timed out: '+method));},20000);
      pending.set(n,[resolve,reject,timer]);socket.send(JSON.stringify({id:n,method,params}));
    });
    await call('Page.enable');await call('Runtime.enable');
    await call('Emulation.setDeviceMetricsOverride',{width:640,height:360,deviceScaleFactor:1,mobile:false});
    for(let i=0;i<M.poses.length;i++){
      const html='<style>html,body{margin:0;width:640px;height:360px;overflow:hidden}svg{display:block;width:640px;height:360px}</style>'+M.svg(i);
      const expression='document.body.innerHTML='+JSON.stringify(html)+';new Promise(r=>setTimeout(()=>r(true),100))';
      const evaluated=await call('Runtime.evaluate',{expression,awaitPromise:true,returnByValue:true});
      if(evaluated.exceptionDetails)throw Error(evaluated.exceptionDetails.text);
      const shot=await call('Page.captureScreenshot',{format:'png',captureBeyondViewport:false});
      const png=Buffer.from(shot.data,'base64');
      if(png.readUInt32BE(16)!==640||png.readUInt32BE(20)!==360)throw Error('Unexpected screenshot dimensions');
      fs.writeFileSync(path.join(tmp,'drawing_'+i+'.png'),png);
    }
    for(let frame=1;frame<=48;frame++){
      const drawing=M.drawing(frame,doc.timing);
      fs.copyFileSync(path.join(tmp,'drawing_'+drawing+'.png'),path.join(tmp,'frame_'+String(frame).padStart(3,'0')+'.png'));
    }
    const result=spawnSync(blender,['--background','--factory-startup','--python-exit-code','1',
      '--python',path.join(dir,'encode_fish_lure.py'),'--',tmp,output],
      {encoding:'utf8',windowsHide:true,timeout:180000,maxBuffer:12000000});
    if(result.error||result.status!==0)throw Error(result.error?.message||(result.stderr+'\n'+result.stdout).slice(-3000));
    if(!fs.existsSync(output))throw Error('Blender produced no video');
    fs.writeFileSync(sidecar,JSON.stringify(doc,null,2)+'\n');
    console.log('Encoded '+output);
  }finally{
    if(socket?.readyState===WebSocket.OPEN){try{socket.send(JSON.stringify({id:999999,method:'Browser.close'}));}catch{}}
    if(browser){await delay(500);browser.kill();}
    if(socket)socket.close();
    await delay(500);
    if(path.dirname(tmp)===os.tmpdir()&&path.basename(tmp).startsWith('fish-lure-render-')){
      try{fs.rmSync(tmp,{recursive:true,force:true,maxRetries:3,retryDelay:200});}catch{}
    }
  }
}
main().catch(e=>{console.error(e);process.exitCode=1;});
