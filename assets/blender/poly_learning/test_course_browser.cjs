// Optional real-browser check. Set EDGE_PATH to override the Edge executable.
const {spawn} = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const {pathToFileURL} = require('node:url');
const assert = require('node:assert/strict');
const delay = ms => new Promise(resolve => setTimeout(resolve, ms));

async function main() {
  const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'poly-course-test-'));
  const executable = process.env.EDGE_PATH || 'C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe';
  const browser = spawn(executable, ['--headless','--disable-gpu','--no-first-run',
    '--disable-background-networking','--remote-debugging-port=0',`--user-data-dir=${profile}`,'about:blank'], {stdio:'ignore'});
  let socket;
  try {
    const portFile = path.join(profile, 'DevToolsActivePort');
    for (let i=0; i<150 && !fs.existsSync(portFile); i++) await delay(100);
    assert(fs.existsSync(portFile), 'Browser debugging port unavailable');
    const port = fs.readFileSync(portFile,'utf8').split(/\r?\n/)[0];
    const targets = await (await fetch(`http://127.0.0.1:${port}/json/list`)).json();
    socket = new WebSocket(targets.find(t => t.type === 'page').webSocketDebuggerUrl);
    await new Promise((resolve,reject) => { socket.onopen=resolve; socket.onerror=reject; });
    let seq=0; const pending=new Map(); const errors=[];
    socket.onmessage = event => {
      const msg=JSON.parse(event.data);
      if (msg.id && pending.has(msg.id)) { const [resolve,reject]=pending.get(msg.id); pending.delete(msg.id); msg.error ? reject(Error(msg.error.message)) : resolve(msg.result); }
      if (msg.method==='Runtime.exceptionThrown') errors.push(msg.params.exceptionDetails.text);
    };
    const call = (method,params={}) => new Promise((resolve,reject) => { const id=++seq; pending.set(id,[resolve,reject]); socket.send(JSON.stringify({id,method,params})); });
    const evaluate = async expression => {
      const result=await call('Runtime.evaluate',{expression,returnByValue:true,awaitPromise:true});
      if (result.exceptionDetails) throw Error(result.exceptionDetails.text);
      return result.result.value;
    };
    await call('Runtime.enable'); await call('Page.enable');
    await call('Page.navigate',{url:pathToFileURL(path.join(__dirname,'course.html')).href});
    let ready=false;
    for (let i=0;i<100&&!ready;i++) { await delay(100); ready=await evaluate("document.querySelectorAll('#nav button').length === 14 && document.querySelector('.hero')?.naturalWidth > 0"); }
    assert(ready,'Course did not load with its preview');
    await evaluate("document.querySelectorAll('.answers button')[1].click(); document.querySelector('input[type=checkbox]').click(); const note=document.querySelector('textarea'); note.value='Browser test'; note.dispatchEvent(new Event('input')); true");
    assert.equal(await evaluate("document.querySelector('#progressText').textContent"),'1 of 14 checked');
    await evaluate("location.hash='14'; true"); await delay(250);
    assert.equal(await evaluate("document.querySelector('#lesson h2').textContent"),'Export and review');
    await evaluate('location.reload(); true'); await delay(500);
    assert.equal(await evaluate("document.querySelector('#progressText').textContent"),'1 of 14 checked');
    await evaluate("location.hash='1'; true"); await delay(250);
    assert.equal(await evaluate("document.querySelector('textarea').value"),'Browser test');
    for (let lesson=1; lesson<=14; lesson++) {
      await evaluate(`location.hash='${lesson}'; true`);
      let imageReady=false;
      for (let i=0;i<50&&!imageReady;i++) {
        await delay(100);
        imageReady=await evaluate(`document.querySelector('#lesson .eyebrow')?.textContent === 'Lesson ${lesson} of 14' && document.querySelector('.hero')?.naturalWidth > 0`);
      }
      assert(imageReady, `Lesson ${lesson} preview failed`);
    }
    await call('Emulation.setDeviceMetricsOverride',{width:390,height:844,deviceScaleFactor:1,mobile:true});
    await delay(250);
    assert(await evaluate('document.documentElement.scrollWidth <= window.innerWidth'), 'Mobile horizontal overflow');
    assert.deepEqual(errors,[]);
    console.log('Browser passed: all 14 previews, quiz, progress, navigation, notes, reload and mobile width.');
  } finally {
    if (socket) socket.close();
    browser.kill();
    await delay(500);
    // Only remove the unique profile created directly under the OS temporary directory.
    if (path.dirname(profile)===os.tmpdir() && path.basename(profile).startsWith('poly-course-test-')) {
      try { fs.rmSync(profile,{recursive:true,force:true,maxRetries:3,retryDelay:200}); } catch (_) {}
    }
  }
}
main().catch(error => { console.error(error); process.exitCode=1; });
