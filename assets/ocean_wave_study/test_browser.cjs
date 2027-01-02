// Optional local Edge integration test. Requires Node 22+ and Edge.
const { spawn } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { pathToFileURL } = require('node:url');
const assert = require('node:assert/strict');
const delay = ms => new Promise(r => setTimeout(r, ms));

async function main() {
  const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'wave-lab-test-'));
  const edge = process.env.EDGE_PATH || 'C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe';
  const browser = spawn(edge, ['--headless', '--disable-gpu', '--no-first-run', '--disable-extensions',
    '--disable-background-networking', '--remote-debugging-port=0', `--user-data-dir=${profile}`,
    pathToFileURL(path.join(__dirname,'index.html')).href],
    { stdio: 'ignore', windowsHide: true });
  let socket;
  try {
    const portFile = path.join(profile, 'DevToolsActivePort');
    for (let i=0; i<150 && !fs.existsSync(portFile); i++) await delay(100);
    assert.ok(fs.existsSync(portFile), 'Browser debugging port unavailable');
    const port = fs.readFileSync(portFile, 'utf8').split(/\r?\n/)[0];
    const targets = await (await fetch(`http://127.0.0.1:${port}/json/list`, {signal:AbortSignal.timeout(5000)})).json();
    socket = new WebSocket(targets.find(t => t.type === 'page').webSocketDebuggerUrl);
    await new Promise((resolve,reject) => {
      const timer=setTimeout(()=>reject(Error('Browser socket timed out')),5000);
      socket.onopen=()=>{clearTimeout(timer);resolve()};
      socket.onerror=e=>{clearTimeout(timer);reject(e)};
    });
    let seq=0;
    const pending=new Map(), errors=[];
    socket.onmessage = event => {
      const msg=JSON.parse(event.data);
      if (msg.id && pending.has(msg.id)) {
        const [resolve,reject]=pending.get(msg.id); pending.delete(msg.id);
        msg.error ? reject(Error(msg.error.message)) : resolve(msg.result);
      }
      if (msg.method==='Runtime.exceptionThrown') errors.push(msg.params.exceptionDetails.exception?.description||msg.params.exceptionDetails.text);
    };
    const call = (method,params={}) => new Promise((resolve,reject) => {
      const id=++seq;
      const timer=setTimeout(()=>{pending.delete(id);reject(Error(`Timed out: ${method}`))},20000);
      pending.set(id,[v=>{clearTimeout(timer);resolve(v)},e=>{clearTimeout(timer);reject(e)}]);
      socket.send(JSON.stringify({id,method,params}));
    });
    const evaluate = async expression => {
      const result=await call('Runtime.evaluate',{expression,returnByValue:true,awaitPromise:true,userGesture:true});
      if(result.exceptionDetails) throw Error(result.exceptionDetails.text);
      return result.result.value;
    };
    await call('Runtime.enable'); await call('Page.enable');
    // The browser was launched with index.html already. Avoid racing its initial navigation.
    const navigate=async file=>{
      const url=pathToFileURL(path.join(__dirname,file)).href;
      try {await evaluate(`location.href=${JSON.stringify(url)};true`)}
      catch(error){if(!String(error).includes('context'))throw error}
    };
    let ready=false;
    for(let i=0;i<100&&!ready;i++){
      await delay(100);
      try{ready=await evaluate("document.querySelector('#error')?.textContent.includes('Maximum sampled')")}
      catch(error){if(!String(error).includes('context'))throw error;}
    }
    assert.ok(ready,'Wave lab did not initialize');
    assert.match(await evaluate("document.querySelector('#cost').textContent"),/4,800/);
    await evaluate("document.querySelector('#storm').click();true");
    assert.equal(await evaluate("document.querySelector('#a').value"),'3');
    await evaluate("document.querySelector('#grid').value='24';document.querySelector('#hz').value='30';document.querySelector('#grid').dispatchEvent(new Event('input'));true");
    assert.match(await evaluate("document.querySelector('#cost').textContent"),/51,840/);
    await evaluate("document.querySelector('#play').click();true"); await delay(300);
    await evaluate("document.querySelector('#play').click();true");
    assert.ok(+(await evaluate("document.querySelector('#t').value"))>0);
    assert.deepEqual(errors,[]);
    console.log('Wave lab browser controls and rendering initialized successfully.');
  } finally {
    if(socket && socket.readyState===WebSocket.OPEN){
      try{socket.send(JSON.stringify({id:999999,method:'Browser.close'}));}catch{}
      await delay(400);
    }
    if(socket)socket.close();
    browser.kill();
    await delay(800);
    if(path.dirname(profile)===os.tmpdir() && path.basename(profile).startsWith('wave-lab-test-')){
      try{fs.rmSync(profile,{recursive:true,force:true,maxRetries:3,retryDelay:200});}catch{}
    }
  }
}
main().catch(error=>{console.error(error);process.exitCode=1;});

