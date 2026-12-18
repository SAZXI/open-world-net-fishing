// Optional local Edge integration test. Requires Node 22+ and Edge.
const { spawn } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { pathToFileURL } = require('node:url');
const assert = require('node:assert/strict');
const delay = ms => new Promise(r => setTimeout(r, ms));

async function main() {
  const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'animation-lab-test-'));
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
    console.log('Opening motion lab');
    let ready=false;
    for(let i=0;i<200&&!ready;i++){
      await delay(100);
      if(i===30||i===80){
        // Edge can open a blank page before processing the command-line URL.
        try { await navigate('index.html'); }
        catch(error) { if(!/context|Timed out/.test(String(error)))throw error; }
      }
      try { ready=await evaluate("document.querySelector('#notes')?.textContent.length > 0"); }
      catch(error) { if(!String(error).includes('context')) throw error; }
    }
    assert.ok(ready, 'Lab did not load: '+await evaluate('location.href'));
    for(const mode of ['bounce','ease','ik','wave','arc','overlap','gait','face','camera','curve','spring','retarget','sprite','skin','path','contact','blend','matching','compress','filter']) {
      assert.equal(await evaluate(`el('mode').value='${mode}';el('mode').dispatchEvent(new Event('change'));el('time').value=375;el('time').dispatchEvent(new Event('input'));el('clock').textContent`),'38%');
      assert.ok(await evaluate("el('notes').textContent.length > 20"));
    }
    await evaluate("el('play').click(); true"); await delay(250);
    assert.equal(await evaluate("el('play').textContent"),'Pause');
    await evaluate("el('play').click(); el('reset').click(); true");
    assert.equal(await evaluate("el('clock').textContent"),'0%');
    console.log('Checking fast motion preview');
    await navigate('fast_motion_preview.html');
    let fastReady=false;
    for(let i=0;i<150&&!fastReady;i++){
      await delay(100);
      try { fastReady=await evaluate("document.querySelector('#status')?.textContent.includes('nominal exposure') === true"); }
      catch(error) { if(!String(error).includes('context')) throw error; }
    }
    assert.ok(fastReady,'Fast motion preview did not load');
    await evaluate("document.querySelector('#fps').value=12;document.querySelector('#fps').dispatchEvent(new Event('change'));document.querySelector('#frame').value=3;document.querySelector('#frame').dispatchEvent(new Event('input'));true");
    assert.equal(await evaluate("document.querySelector('#fv').value"),'4 / 7');
    await evaluate("document.querySelector('#play').click();true");
    assert.equal(await evaluate("document.querySelector('#play').textContent"),'Pause');
    await evaluate("document.querySelector('#play').click();true");
    console.log('Checking quadruped preview');
    await navigate('quadruped_preview.html');
    let quadReady=false;
    for(let i=0;i<150&&!quadReady;i++){
      await delay(100);
      try { quadReady=await evaluate("document.querySelector('#status')?.textContent.includes('planted feet') === true"); }
      catch(error) { if(!String(error).includes('context')) throw error; }
    }
    assert.ok(quadReady,'Quadruped preview did not load: '+await evaluate('location.href')+' '+JSON.stringify(errors));
    await evaluate("document.querySelector('#gait').value='gallop';document.querySelector('#gait').dispatchEvent(new Event('input'));document.querySelector('#speed').value=3.5;document.querySelector('#speed').dispatchEvent(new Event('input'));true");
    assert.equal(await evaluate("document.querySelector('#speedValue').value"),'3.50 units/s');
    console.log('Checking dual-quaternion preview');
    await navigate('dual_quaternion_preview.html');
    let dualReady=false;
    for(let i=0;i<150&&!dualReady;i++){
      await delay(100);
      try { dualReady=await evaluate("document.querySelector('#status')?.textContent.includes('radius ratio') === true"); }
      catch(error) { if(!String(error).includes('context')) throw error; }
    }
    assert.ok(dualReady,'Dual-quaternion preview did not load');
    await evaluate("document.querySelector('#angle').value=0;document.querySelector('#angle').dispatchEvent(new Event('input'));true");
    assert.ok((await evaluate("document.querySelector('#status').textContent")).includes('1.000'));
    console.log('Checking dialogue alignment editor');
    await navigate('dialogue_alignment_preview.html');
    let alignReady=false;
    for(let i=0;i<150&&!alignReady;i++){
      await delay(100);
      try { alignReady=await evaluate("document.querySelector('#shape')?.textContent.includes('Mouth weights') === true"); }
      catch(error) { if(!String(error).includes('context')) throw error; }
    }
    assert.ok(alignReady,'Dialogue alignment editor did not load');
    await evaluate("document.querySelector('#cue').value=1;document.querySelector('#cue').dispatchEvent(new Event('change'));document.querySelector('#later').click();true");
    assert.ok((await evaluate("document.querySelector('#change').textContent")).includes('+5.1 ms'));
    await evaluate("document.querySelector('#reset').click();true");
    console.log('Checking camera reduced motion');
    await call('Emulation.setEmulatedMedia',{features:[{name:'prefers-reduced-motion',value:'reduce'}]});
    await navigate('camera_shake_preview.html');
    let shakeReady=false;
    for(let i=0;i<150&&!shakeReady;i++){
      await delay(100);
      try { shakeReady=await evaluate("document.querySelector('#status')?.textContent.includes('Camera offset') === true"); }
      catch(error) { if(!String(error).includes('context')) throw error; }
    }
    assert.ok(shakeReady,'Camera preview did not load');
    assert.equal(await evaluate("document.querySelector('#reduced').checked"),true);
    await evaluate("document.querySelector('#time').value=.58;document.querySelector('#time').dispatchEvent(new Event('input'));true");
    assert.ok((await evaluate("document.querySelector('#status').textContent")).includes('0.00 px'));
    await call('Emulation.setEmulatedMedia',{features:[]});
    console.log('Checking root motion collision');
    await navigate('root_motion_runtime_preview.html');
    let rootReady=false;
    for(let i=0;i<150&&!rootReady;i++){
      await delay(100);
      try { rootReady=await evaluate("document.querySelector('#status')?.textContent.includes('clipped distance') === true"); }
      catch(error) { if(!String(error).includes('context')) throw error; }
    }
    assert.ok(rootReady,'Root motion preview did not load');
    await evaluate("document.querySelector('#time').value=2.625;document.querySelector('#time').dispatchEvent(new Event('input'));true");
    assert.ok((await evaluate("document.querySelector('#status').textContent")).includes('-1.320'));
    await evaluate("document.querySelector('#wall').checked=false;document.querySelector('#wall').dispatchEvent(new Event('input'));true");
    assert.ok((await evaluate("document.querySelector('#status').textContent")).includes('distance 0.000'));
    console.log('Checking recorded foot locking');
    await navigate('walk_foot_lock_preview.html');
    let recordedFootReady=false;
    for(let i=0;i<150&&!recordedFootReady;i++){
      await delay(100);
      try { recordedFootReady=await evaluate("document.querySelector('#status')?.textContent.includes('Max locked drift') === true"); }
      catch(error) { if(!String(error).includes('context')) throw error; }
    }
    assert.ok(recordedFootReady,'Foot locking preview did not load');
    assert.ok((await evaluate("document.querySelector('#status').textContent")).includes('0.402'));
    await evaluate("document.querySelector('#release').checked=true;document.querySelector('#release').dispatchEvent(new Event('input'));document.querySelector('#limits').checked=true;document.querySelector('#limits').dispatchEvent(new Event('input'));true");
    assert.ok((await evaluate("document.querySelector('#status').textContent")).includes('release jump 0.007'));
    await evaluate("document.querySelector('#wall').checked=false;document.querySelector('#wall').dispatchEvent(new Event('input'));true");
    assert.ok((await evaluate("document.querySelector('#status').textContent")).includes('0.060'));
    console.log('Opening walking preview');
    await navigate('gait_preview.html');
    let gaitReady=false;
    for(let i=0;i<150&&!gaitReady;i++){
      await delay(100);
      try { gaitReady=await evaluate("document.querySelector('#status')?.textContent.includes('IK error') === true"); }
      catch(error) { if(!String(error).includes('context')) throw error; }
    }
    assert.ok(gaitReady,'Walking preview did not load');
    await evaluate("document.querySelector('#play').click();document.querySelector('#moving').checked=true;document.querySelector('#time').value=1.25;document.querySelector('#time').dispatchEvent(new Event('input'));true");
    assert.ok((await evaluate("document.querySelector('#status').textContent")).includes('1.25'));
    assert.equal(await evaluate("document.querySelector('#play').textContent"),'Play');
    await evaluate("document.querySelector('#mode').value='run';document.querySelector('#mode').dispatchEvent(new Event('change'));document.querySelector('#time').value=0.36;document.querySelector('#time').dispatchEvent(new Event('input'));true");
    assert.ok((await evaluate("document.querySelector('#status').textContent")).includes('Flight'));
    assert.equal(await evaluate("document.querySelector('#value').textContent"),'2.10 units/s');
    console.log('Opening layer preview');
    await navigate('layer_preview.html');
    let layerReady=false;
    for(let i=0;i<150&&!layerReady;i++){
      await delay(100);
      try { layerReady=await evaluate("document.querySelector('#status')?.textContent.includes('Base × delta') === true"); }
      catch(error) { if(!String(error).includes('context')) throw error; }
    }
    assert.ok(layerReady,'Layer preview did not load');
    await evaluate("document.querySelector('#play').click();document.querySelector('#reverse').checked=true;new Promise(r=>requestAnimationFrame(()=>r(true)))");
    assert.ok((await evaluate("document.querySelector('#status').textContent")).includes('Delta × base'));
    console.log('Opening interface motion preview');
    await navigate('ui_preview.html');
    let uiReady=false;
    for(let i=0;i<150&&!uiReady;i++){
      await delay(100);
      try { uiReady=await evaluate("document.querySelector('#readout')?.textContent.includes('progress') === true"); }
      catch(error) { if(!String(error).includes('context')) throw error; }
    }
    assert.ok(uiReady,'Interface preview did not load');
    const uiResult=await evaluate(`(()=>{
      const e=id=>document.getElementById(id);
      e('pref').value='reduce';e('pref').dispatchEvent(new Event('change'));
      e('toggle').click();e('close').focus();e('close').click();
      return {hidden:e('panel').hidden,inert:e('panel').inert,expanded:e('toggle').getAttribute('aria-expanded'),focus:document.activeElement.id};
    })()`);
    assert.deepEqual(uiResult,{hidden:true,inert:true,expanded:'false',focus:'toggle'});
    console.log('Opening splash preview');
    await navigate('splash_preview.html');
    let splashReady=false;
    for(let i=0;i<150&&!splashReady;i++){
      await delay(100);
      try { splashReady=await evaluate("document.querySelector('#status')?.textContent.includes('drops') === true"); }
      catch(error) { if(!String(error).includes('context')) throw error; }
    }
    assert.ok(splashReady,'Splash preview did not load');
    const splashStatus=await evaluate(`(()=>{
      const e=id=>document.getElementById(id);
      e('play').click();e('seed').click();e('time').value=.5;e('time').dispatchEvent(new Event('input'));
      return e('status').textContent;
    })()`);
    assert.ok(splashStatus.includes('seed 43')&&splashStatus.includes('0.500'));
    if(process.env.SPLASH_SCREENSHOT){
      await evaluate("document.querySelector('#time').value=.18;document.querySelector('#time').dispatchEvent(new Event('input'));true");
      const shot=await call('Page.captureScreenshot',{format:'png'});
      fs.writeFileSync(process.env.SPLASH_SCREENSHOT,Buffer.from(shot.data,'base64'));
    }
    console.log('Opening shutter preview');
    await navigate('exposure_preview.html');
    let exposureReady=false;
    for(let i=0;i<150&&!exposureReady;i++){
      await delay(100);
      try { exposureReady=await evaluate("document.querySelector('#status')?.textContent.includes('exposure') === true"); }
      catch(error) { if(!String(error).includes('context')) throw error; }
    }
    assert.ok(exposureReady,'Shutter preview did not load');
    const exposureStatus=await evaluate(`(()=>{
      const e=id=>document.getElementById(id);
      e('play').click();e('angle').value=360;e('angle').dispatchEvent(new Event('input'));
      return e('status').textContent;
    })()`);
    assert.ok(exposureStatus.includes('360°'));
    console.log('Opening rigid-body preview');
    await navigate('spin_preview.html');
    let spinReady=false;
    for(let i=0;i<150&&!spinReady;i++){
      await delay(100);
      try { spinReady=await evaluate("document.querySelector('#status')?.textContent.includes('initial ω') === true"); }
      catch(error) { if(!String(error).includes('context')) throw error; }
    }
    assert.ok(spinReady,'Rigid-body preview did not load');
    const spinStatus=await evaluate(`(()=>{
      const e=id=>document.getElementById(id);e('play').click();e('flip').click();
      return e('status').textContent;
    })()`);
    assert.ok(spinStatus.includes('0.1, 5, 0'));
    if(process.env.SPIN_SCREENSHOT){
      await evaluate("document.querySelector('#reset').click();document.querySelector('#time').value=1.1;document.querySelector('#time').dispatchEvent(new Event('input'));true");
      const shot=await call('Page.captureScreenshot',{format:'png'});
      fs.writeFileSync(process.env.SPIN_SCREENSHOT,Buffer.from(shot.data,'base64'));
    }
    console.log('Opening 2D fish drawings');
    await navigate('fish_drawings_preview.html');
    let drawingReady=false;
    for(let i=0;i<150&&!drawingReady;i++){
      await delay(100);
      try { drawingReady=await evaluate("document.querySelector('#status')?.textContent.includes('authored drawing') === true"); }
      catch(error) { if(!String(error).includes('context')) throw error; }
    }
    assert.ok(drawingReady,'Fish drawing preview did not load');
    const drawingStatus=await evaluate(`(()=>{
      const e=id=>document.getElementById(id);e('play').click();e('mode').value='ones';e('mode').dispatchEvent(new Event('change'));
      e('time').value=7;e('time').dispatchEvent(new Event('input'));return e('status').textContent;
    })()`);
    assert.ok(drawingStatus.includes('Frame 8 / 16'));
    if(process.env.DRAWING_SCREENSHOT){
      const shot=await call('Page.captureScreenshot',{format:'png'});
      fs.writeFileSync(process.env.DRAWING_SCREENSHOT,Buffer.from(shot.data,'base64'));
    }
    console.log('Opening sprite preview');
    await navigate('float_sprite_preview.html');
    let spriteReady=false;
    for(let i=0;i<150&&!spriteReady;i++){
      await delay(100);
      try { spriteReady=await evaluate("typeof image !== 'undefined' && image.complete && image.naturalWidth === 1024"); }
      catch(error) { if(!String(error).includes('context')) throw error; }
    }
    assert.ok(spriteReady,'Sprite sheet did not load');
    if(process.env.SPRITE_SCREENSHOT) {
      const shot=await call('Page.captureScreenshot',{format:'png'});
      fs.writeFileSync(process.env.SPRITE_SCREENSHOT,Buffer.from(shot.data,'base64'));
    }
    if(process.env.SPRITE_PNG) {
      const svg=fs.readFileSync(path.join(__dirname,'float_sprite.svg')).toString('base64');
      const png=await evaluate(`(async()=>{
        const img=new Image();img.src='data:image/svg+xml;base64,${svg}';await img.decode();
        const canvas=document.createElement('canvas');canvas.width=img.naturalWidth;canvas.height=img.naturalHeight;
        canvas.getContext('2d').drawImage(img,0,0);return canvas.toDataURL('image/png').split(',')[1];
      })()`);
      fs.writeFileSync(process.env.SPRITE_PNG,Buffer.from(png,'base64'));
    }
    await evaluate("document.querySelector('#time').value=100;document.querySelector('#time').dispatchEvent(new Event('input'));true");
    assert.equal(await evaluate("document.querySelector('#frame').textContent"),'Drawing 2');
    await evaluate("document.querySelector('#play').click();true");
    assert.equal(await evaluate("document.querySelector('#play').textContent"),'Pause');
    await evaluate("document.querySelector('#play').click();true");
    console.log('Opening dialogue preview');
    await navigate('dialogue_preview.html');
    let audioReady=false;
    for(let i=0;i<150&&!audioReady;i++){
      await delay(100);
      try {audioReady=await evaluate("document.querySelector('#audio')?.readyState >= 2 && document.querySelector('#cue')?.textContent.length > 0")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(audioReady,'Dialogue audio did not load');
    await evaluate("document.querySelector('#time').value=160;document.querySelector('#time').dispatchEvent(new Event('input'));true");
    assert.match(await evaluate("document.querySelector('#cue').textContent"),/Viseme 21/);
    await evaluate("document.querySelector('#emotion').value='happy';document.querySelector('#emotion').dispatchEvent(new Event('change'));true");
    await evaluate("document.querySelector('#audio').play().then(()=>true)");
    await delay(150);
    assert.ok(await evaluate("document.querySelector('#audio').currentTime > .16"));
    await evaluate("document.querySelector('#audio').pause();true");
    await navigate('cloth_preview.html');
    let clothReady=false;
    for(let i=0;i<150&&!clothReady;i++){
      await delay(100);
      try {clothReady=await evaluate("typeof cache !== 'undefined' && cache !== null && document.querySelector('#stats').textContent.length > 0")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(clothReady,'Cloth bake did not load');
    await evaluate("document.querySelector('#time').value=30;document.querySelector('#time').dispatchEvent(new Event('input'));true");
    assert.match(await evaluate("document.querySelector('#frame').textContent"),/^30 \/ 90$/);
    await evaluate("document.querySelector('#collision').checked=false;document.querySelector('#bake').click();true");
    assert.equal(await evaluate("cache.collision"),false);
    await navigate('root_warp_preview.html');
    let warpReady=false;
    for(let i=0;i<150&&!warpReady;i++){
      await delay(100);
      try {warpReady=await evaluate("document.querySelector('#status')?.textContent.includes('Contact') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(warpReady,'Root warp preview did not load');
    await evaluate("document.querySelector('#time').value=1;document.querySelector('#x').value=4;document.querySelector('#x').dispatchEvent(new Event('input'));true");
    assert.match(await evaluate("document.querySelector('#status').textContent"),/out of reach/);
    await navigate('joint_limits_preview.html');
    let jointReady=false;
    for(let i=0;i<150&&!jointReady;i++){
      await delay(100);
      try {jointReady=await evaluate("document.querySelector('#status')?.textContent.includes('Limits applied') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(jointReady,'Joint limits preview did not load');
    await evaluate("document.querySelector('#swing').value=180;document.querySelector('#swing').dispatchEvent(new Event('input'));true");
    assert.match(await evaluate("document.querySelector('#status').textContent"),/singularity/);
    await navigate('balance_preview.html');
    let balanceReady=false;
    for(let i=0;i<150&&!balanceReady;i++){
      await delay(100);
      try {balanceReady=await evaluate("document.querySelector('#status')?.textContent.includes('Capture margin') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(balanceReady,'Balance preview did not load');
    const stepped=await evaluate("document.querySelector('#status').textContent");
    await evaluate("document.querySelector('#step').checked=false;document.querySelector('#step').dispatchEvent(new Event('input'));true");
    assert.notEqual(await evaluate("document.querySelector('#status').textContent"),stepped);
    await navigate('lod_preview.html');
    let lodReady=false;
    for(let i=0;i<150&&!lodReady;i++){
      await delay(100);
      try {lodReady=await evaluate("document.querySelector('#status')?.textContent.includes('Update rate') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(lodReady,'Animation LOD preview did not load');
    await evaluate("document.querySelector('#depth').value=90;document.querySelector('#depth').dispatchEvent(new Event('input'));true");
    assert.match(await evaluate("document.querySelector('#status').textContent"),/Update rate 5 Hz/);
    await navigate('assessment.html');
    let assessmentReady=false;
    for(let i=0;i<150&&!assessmentReady;i++){
      await delay(100);
      try {assessmentReady=await evaluate("document.querySelector('#check')?.disabled === true && document.querySelector('#area')?.options.length === 9")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(assessmentReady,'Assessment did not load');
    await evaluate("document.querySelector('#area').value='0';document.querySelector('#restart').click();true");
    await evaluate(`(()=>{for(let i=0;i<4;i++){
      const input=document.querySelector('input[value="1"]');input.click();
      document.querySelector('#check').click();document.querySelector('#next').click();
    }return true})()`);
    assert.match(await evaluate("document.querySelector('#round').textContent"),/0 of 4 correct/);
    await evaluate("document.querySelector('#results button').click();true");
    assert.match(await evaluate("document.querySelector('#round').textContent"),/Question 1 of 4/);
    await navigate('ensemble_preview.html');
    let ensembleReady=false;
    for(let i=0;i<150&&!ensembleReady;i++){
      await delay(100);
      try {ensembleReady=await evaluate("document.querySelector('#status')?.textContent.includes('Minimum sampled separation') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(ensembleReady,'Ensemble preview did not load');
    await evaluate("document.querySelector('#lanes').checked=false;document.querySelector('#delay').value=0;document.querySelector('#delay').dispatchEvent(new Event('input'));true");
    assert.match(await evaluate("document.querySelector('#status').textContent"),/Minimum sampled separation 0.000/);
    await navigate('foot_roll_preview.html');
    let footReady=false;
    for(let i=0;i<150&&!footReady;i++){
      await delay(100);
      try {footReady=await evaluate("document.querySelector('#status')?.textContent.includes('Phase toe') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(footReady,'Foot roll preview did not load');
    await evaluate("document.querySelector('#time').value=.8;document.querySelector('#time').dispatchEvent(new Event('input'));true");
    assert.match(await evaluate("document.querySelector('#status').textContent"),/Phase swing/);
    await navigate('cutout_preview.html');
    let cutoutReady=false;
    for(let i=0;i<150&&!cutoutReady;i++){
      await delay(100);
      try {cutoutReady=await evaluate("document.querySelector('#status')?.textContent.includes('Offset pivot gap') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(cutoutReady,'Cutout preview did not load');
    await evaluate("document.querySelector('#time').value=.5;document.querySelector('#time').dispatchEvent(new Event('input'));true");
    assert.match(await evaluate("document.querySelector('#status').textContent"),/Hand drawing open/);
    await navigate('frame_rates_preview.html');
    let rateReady=false;
    for(let i=0;i<150&&!rateReady;i++){
      await delay(100);
      try {rateReady=await evaluate("document.querySelector('#status')?.textContent.includes('apparent speed') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(rateReady,'Frame rate preview did not load');
    await evaluate("document.querySelector('#speed').value=2;document.querySelector('#spokes').value=12;document.querySelector('#output').value=30;document.querySelector('#output').dispatchEvent(new Event('input'));true");
    assert.match(await evaluate("document.querySelector('#status').textContent"),/-0.50 rev\/s/);
    await navigate('learning_path.html');
    let pathReady=false;
    for(let i=0;i<150&&!pathReady;i++){
      await delay(100);
      try {pathReady=await evaluate("document.querySelector('#module')?.options.length === 12 && document.querySelectorAll('#checks article').length === 3")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(pathReady,'Learning path did not load');
    await evaluate(`(()=>{const card=document.querySelector('#checks article');
      const note=card.querySelector('textarea'),state=card.querySelector('select');
      note.value='Observed the contact frame.';note.dispatchEvent(new Event('change'));
      state.value='demonstrated';state.dispatchEvent(new Event('change'));return true})()`);
    assert.match(await evaluate("document.querySelector('#counts').textContent"),/1 of 36 demonstrated/);
    await evaluate("document.querySelector('#next').click();true");
    assert.match(await evaluate("document.querySelector('#title').textContent"),/Drawing and stop motion/);
    await evaluate("document.querySelector('#previous').click();true");
    assert.equal(await evaluate("document.querySelector('#checks textarea').value"),'Observed the contact frame.');
    await navigate('prediction_preview.html');
    let predictionReady=false;
    for(let i=0;i<150&&!predictionReady;i++){
      await delay(100);
      try {predictionReady=await evaluate("document.querySelector('#client')?.textContent.includes('Tick') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(predictionReady,'Prediction preview did not load');
    await evaluate("document.querySelector('#tick').value=20;document.querySelector('#tick').dispatchEvent(new Event('input'));true");
    assert.match(await evaluate("document.querySelector('#ledger').textContent"),/rejected/);
    await evaluate("document.querySelector('#deny').checked=false;document.querySelector('#deny').dispatchEvent(new Event('input'));true");
    assert.match(await evaluate("document.querySelector('#ledger').textContent"),/confirmed/);
    await navigate('kinetic_type_preview.html');
    let typeReady=false;
    for(let i=0;i<150&&!typeReady;i++){
      await delay(100);
      try {typeReady=await evaluate("document.querySelector('#status')?.textContent.includes('Fully visible') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(typeReady,'Typography preview did not load');
    await evaluate("document.querySelector('#reduced').checked=true;document.querySelector('#reduced').dispatchEvent(new Event('input'));true");
    assert.match(await evaluate("document.querySelector('#status').textContent"),/Fully visible 3.00 s/);
    await evaluate("document.querySelector('#text').value='Two words';document.querySelector('#text').dispatchEvent(new Event('input'));true");
    assert.equal(await evaluate("document.querySelectorAll('#stage span').length"),2);
    await navigate('exposure_sheet.html');
    let sheetReady=false;
    for(let i=0;i<150&&!sheetReady;i++){
      await delay(100);
      try {sheetReady=await evaluate("document.querySelectorAll('#rows tr').length === 24")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(sheetReady,'Exposure sheet did not load');
    await evaluate("document.querySelector('#hold').value=2;document.querySelector('#preset').click();true");
    assert.equal(await evaluate("document.querySelectorAll('#rows tr').length"),16);
    await evaluate("document.querySelector('#next').click();document.querySelector('#remove').click();true");
    assert.equal(await evaluate("document.querySelectorAll('#rows tr').length"),15);
    await evaluate("document.querySelector('#edit').checked=true;document.querySelector('#edit').dispatchEvent(new Event('change'));true");
    assert.equal(await evaluate("document.querySelectorAll('#handles circle').length"),6);
    await evaluate("document.querySelector('#point').value=2;document.querySelector('#point').dispatchEvent(new Event('change'));document.querySelector('#pointY').value=42;document.querySelector('#pointY').dispatchEvent(new Event('change'));true");
    assert.equal(await evaluate("document.querySelector('#pointY').value"),'42');
    await evaluate("document.querySelector('#resetDrawing').click();true");
    assert.notEqual(await evaluate("document.querySelector('#pointY').value"),'42');
    assert.equal(await evaluate(`(()=>{const svg=ExposureSheet.svg(ExposureSheet.preset(2),24,id=>FishDrawings.parts(FishDrawings.drawing(id)));
      return new DOMParser().parseFromString(svg,'image/svg+xml').querySelectorAll('parsererror').length})()`),0);
    await navigate('face_blend_preview.html');
    let faceReady=false;
    for(let i=0;i<150&&!faceReady;i++){
      await delay(100);
      try {faceReady=await evaluate("document.querySelector('#controls')?.children.length === 7")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(faceReady,'Face blend preview did not load');
    await evaluate("document.querySelector('#combined').click();true");
    assert.match(await evaluate("document.querySelector('#status').textContent"),/Left correction weight 1.00/);
    assert.equal(await evaluate("document.querySelector('#linear').innerHTML === document.querySelector('#corrected').innerHTML"),false);
    if(process.env.ANIMATION_FACE_SCREENSHOT){
      await call('Emulation.setDeviceMetricsOverride',{width:1000,height:1050,deviceScaleFactor:1,mobile:false});
      const shot=await call('Page.captureScreenshot',{format:'png'});
      fs.writeFileSync(process.env.ANIMATION_FACE_SCREENSHOT,Buffer.from(shot.data,'base64'));
    }
    await navigate('time_remap_preview.html');
    let remapReady=false;
    for(let i=0;i<150&&!remapReady;i++){
      await delay(100);
      try {remapReady=await evaluate("document.querySelector('#events')?.children.length === 2")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(remapReady,'Time remap preview did not load');
    await evaluate("document.querySelector('#ramp').click();true");
    assert.match(await evaluate("document.querySelector('#status').textContent"),/Instantaneous speed/);
    await evaluate("document.querySelector('#hold').click();true");
    assert.equal(await evaluate("document.querySelector('#events').children.length"),2);
    await navigate('alpha_composite_preview.html');
    let alphaReady=false;
    for(let i=0;i<150&&!alphaReady;i++){
      await delay(100);
      try {alphaReady=await evaluate("document.querySelector('#linear')?.toDataURL().length > 1000")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(alphaReady,'Alpha preview did not load');
    assert.equal(await evaluate(`(()=>{const c=document.querySelector('#linear'),before=c.toDataURL();
      const m=document.querySelector('#matte');m.value='pink';m.dispatchEvent(new Event('input'));
      return before===c.toDataURL()})()`),true);
    if(process.env.ANIMATION_ALPHA_SCREENSHOT){
      await call('Emulation.setDeviceMetricsOverride',{width:1100,height:850,deviceScaleFactor:1,mobile:false});
      const shot=await call('Page.captureScreenshot',{format:'png'});
      fs.writeFileSync(process.env.ANIMATION_ALPHA_SCREENSHOT,Buffer.from(shot.data,'base64'));
    }
    await navigate('schooling_preview.html');
    let schoolReady=false;
    for(let i=0;i<150&&!schoolReady;i++){
      await delay(100);
      try {schoolReady=await evaluate("document.querySelector('#status')?.textContent.includes('Polarization') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(schoolReady,'Schooling preview did not load');
    await evaluate("document.querySelector('#step').click();true");
    assert.match(await evaluate("document.querySelector('#status').textContent"),/Time 0.02 s/);
    await evaluate("document.querySelector('#search').value='brute';document.querySelector('#step').click();true");
    assert.match(await evaluate("document.querySelector('#status').textContent"),/Time 0.03 s/);
    if(process.env.ANIMATION_SCHOOL_SCREENSHOT){
      await evaluate("document.querySelector('#search').value='grid';for(let i=0;i<90;i++)document.querySelector('#step').click();true");
      await call('Emulation.setDeviceMetricsOverride',{width:1000,height:900,deviceScaleFactor:1,mobile:false});
      const shot=await call('Page.captureScreenshot',{format:'png'});
      fs.writeFileSync(process.env.ANIMATION_SCHOOL_SCREENSHOT,Buffer.from(shot.data,'base64'));
    }
    await navigate('cmu_walk_preview.html');
    let cmuReady=false;
    for(let i=0;i<150&&!cmuReady;i++){
      await delay(100);
      try {cmuReady=await evaluate("document.querySelector('#status')?.textContent.includes('peak over clip') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(cmuReady,'Recorded walk preview did not load');
    await evaluate("document.querySelector('#radius').value='0';document.querySelector('#radius').dispatchEvent(new Event('input'));true");
    assert.match(await evaluate("document.querySelector('#status').textContent"),/peak over clip 0.00 units/);
    await evaluate("document.querySelector('#view').value='top';document.querySelector('#view').dispatchEvent(new Event('change'));document.querySelector('#frame').value='100';document.querySelector('#frame').dispatchEvent(new Event('input'));true");
    assert.match(await evaluate("document.querySelector('#clock').textContent"),/101 \/ 316/);
    if(process.env.ANIMATION_CMU_SCREENSHOT){
      await evaluate("document.querySelector('#radius').value='4';document.querySelector('#radius').dispatchEvent(new Event('input'));document.querySelector('#view').value='side';document.querySelector('#view').dispatchEvent(new Event('change'));true");
      await call('Emulation.setDeviceMetricsOverride',{width:1100,height:850,deviceScaleFactor:1,mobile:false});
      const shot=await call('Page.captureScreenshot',{format:'png'});
      fs.writeFileSync(process.env.ANIMATION_CMU_SCREENSHOT,Buffer.from(shot.data,'base64'));
    }
    await navigate('rotation_gimbal_preview.html');
    let rotationReady=false;
    for(let i=0;i<150&&!rotationReady;i++){
      await delay(100);
      try {rotationReady=await evaluate("document.querySelector('#summary')?.textContent.includes('axis alignment') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(rotationReady,'Rotation preview did not load');
    assert.match(await evaluate("document.querySelector('#summary').textContent"),/alignment 1.0000/);
    await evaluate("document.querySelector('#example').value='spin';document.querySelector('#example').dispatchEvent(new Event('input'));true");
    assert.match(await evaluate("document.querySelector('#summary').textContent"),/path difference 180.00/);
    await navigate('curve_editor_preview.html');
    let curveReady=false;
    for(let i=0;i<150&&!curveReady;i++){
      await delay(100);
      try {curveReady=await evaluate("document.querySelector('#stat')?.textContent.includes('overshoot') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(curveReady,'Curve editor did not load');
    await evaluate("document.querySelector('#clamped').click();true");
    assert.match(await evaluate("document.querySelector('#stat').textContent"),/overshoot 0.000 m/);
    await evaluate("document.querySelector('#mode').value='linear';document.querySelector('#mode').dispatchEvent(new Event('change'));true");
    assert.match(await evaluate("document.querySelector('#stat').textContent"),/velocity/);
    await navigate('acting_choices_preview.html');
    let actingReady=false;
    for(let i=0;i<150&&!actingReady;i++){
      await delay(100);
      try {actingReady=await evaluate("document.querySelector('#eagerStat')?.textContent.includes('Gaze') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(actingReady,'Acting comparison did not load');
    await evaluate("document.querySelectorAll('#beats button')[3].click();document.querySelector('#ghost').checked=true;document.querySelector('#ghost').dispatchEvent(new Event('change'));true");
    assert.match(await evaluate("document.querySelector('#eagerStat').textContent"),/transferred/);
    assert.match(await evaluate("document.querySelector('#clock').textContent"),/2.00 s/);
    await navigate('sole_contact_preview.html');
    let soleReady=false;
    for(let i=0;i<150&&!soleReady;i++){
      await delay(100);
      try {soleReady=await evaluate("document.querySelector('#phase')?.textContent.includes('pitch') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(soleReady,'Sole-contact preview did not load');
    await evaluate("document.querySelector('#view').value='world';document.querySelector('#view').dispatchEvent(new Event('change'));document.querySelector('#side').value='1';document.querySelector('#side').dispatchEvent(new Event('change'));document.querySelector('#time').value='120';document.querySelector('#time').dispatchEvent(new Event('input'));true");
    assert.match(await evaluate("document.querySelector('#clock').textContent"),/1.00 s/);
    assert.match(await evaluate("document.querySelector('#correctedStat').textContent"),/Lowest sole/);
    await navigate('blend_contact_preview.html');
    let contactReady=false;
    for(let i=0;i<150&&!contactReady;i++){
      await delay(100);
      try {contactReady=await evaluate("document.querySelector('#summary')?.textContent.includes('Full-lock') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(contactReady,'Contact-lock preview did not load');
    await evaluate("document.querySelector('#space').value='world';document.querySelector('#space').dispatchEvent(new Event('change'));document.querySelector('#time').value='120';document.querySelector('#time').dispatchEvent(new Event('input'));true");
    assert.match(await evaluate("document.querySelector('#clock').textContent"),/1.00 s/);
    assert.match(await evaluate("document.querySelector('#correctedStat').textContent"),/lock/);
    await navigate('blend_space_preview.html');
    let blendReady=false;
    for(let i=0;i<150&&!blendReady;i++){
      await delay(100);
      try {blendReady=await evaluate("document.querySelector('#aStat')?.textContent.includes('stance disagreement') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(blendReady,'Blend-space preview did not load');
    await evaluate("document.querySelector('#time').value='123';document.querySelector('#time').dispatchEvent(new Event('input'));document.querySelector('#vx').value='.8';document.querySelector('#vx').dispatchEvent(new Event('input'));document.querySelector('#stride').checked=true;document.querySelector('#stride').dispatchEvent(new Event('change'));true");
    assert.match(await evaluate("document.querySelector('#velocity').textContent"),/0.80/);
    if(process.env.ANIMATION_BLEND_SCREENSHOT){
      await call('Emulation.setDeviceMetricsOverride',{width:1100,height:1000,deviceScaleFactor:1,mobile:false});
      const shot=await call('Page.captureScreenshot',{format:'png'});
      fs.writeFileSync(process.env.ANIMATION_BLEND_SCREENSHOT,Buffer.from(shot.data,'base64'));
    }
    await navigate('rope_preview.html');
    let ropeReady=false;
    for(let i=0;i<150&&!ropeReady;i++){
      await delay(100);
      try {ropeReady=await evaluate("document.querySelector('#refStat')?.textContent.includes('Stretch') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(ropeReady,'Rope preview did not load');
    assert.equal(await evaluate(`(()=>{
      document.querySelector('#sub').value='4';
      document.querySelector('#iter').value='12';
      document.querySelector('#iter').dispatchEvent(new Event('change'));
      const time=document.querySelector('#time');time.value='20';time.dispatchEvent(new Event('input'));
      return document.querySelector('#refStat').textContent===document.querySelector('#selStat').textContent;
    })()`),true);
    await evaluate("document.querySelector('#reset').click();true");
    assert.match(await evaluate("document.querySelector('#clock').textContent"),/0.33 s/);
    await navigate('diagnostic.html');
    let diagnosticReady=false;
    for(let i=0;i<150&&!diagnosticReady;i++){
      await delay(100);
      try {diagnosticReady=await evaluate("document.querySelector('#area')?.options.length === 13 || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(diagnosticReady,'Applied diagnostic did not load');
    assert.equal(await evaluate(`(()=>{
      document.querySelector('#area').value='0';document.querySelector('#start').click();
      for(let i=0;i<3;i++){
        const q=AnimationDiagnostic.questions.find(q=>q.prompt===document.querySelector('#prompt').textContent);
        const inputs=[...document.querySelectorAll('#answer input')];
        if(q.kind==='number')inputs[0].value=i===0?'999':String(q.answer);
        else inputs.find(x=>i===0?x.value!==q.answer:x.value===q.answer).checked=true;
        document.querySelector('#check').click();document.querySelector('#next').click();
      }
      return document.querySelector('#score').textContent;
    })()`),'2 of 3 correct.');
    await evaluate("document.querySelector('#retry').click();true");
    assert.match(await evaluate("document.querySelector('#progressText').textContent"),/1 of 1/);
    await navigate('flipbook_preview.html');
    let flipReady=false;
    for(let i=0;i<150&&!flipReady;i++){
      await delay(100);
      try {flipReady=await evaluate("document.querySelector('#frames')?.children.length === 12 || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(flipReady,'Flipbook did not load');
    const rect=await evaluate("(()=>{const r=document.querySelector('#canvas').getBoundingClientRect();return {x:r.x+30,y:r.y+30}})()");
    await call('Input.dispatchMouseEvent',{type:'mousePressed',...rect,button:'left',clickCount:1});
    await call('Input.dispatchMouseEvent',{type:'mouseMoved',x:rect.x+40,y:rect.y+20,button:'left',buttons:1});
    await call('Input.dispatchMouseEvent',{type:'mouseReleased',x:rect.x+40,y:rect.y+20,button:'left',clickCount:1});
    assert.equal(await evaluate("doc.cels[0]?.length"),1);
    assert.equal(await evaluate("(()=>{document.querySelectorAll('#frames button')[2].click();return Flipbook.source(doc,2)})()"),0);
    assert.equal(await evaluate("(()=>{document.querySelector('#duplicate').click();return doc.cels[2].length})()"),1);
    assert.equal(await evaluate("(()=>{document.querySelector('#blank').click();return doc.cels[2].length})()"),0);
    assert.equal(await evaluate("(()=>{document.querySelector('#undo').click();return doc.cels[2].length})()"),1);
    assert.deepEqual(await evaluate(`(async()=>{
      const original=download;
      try{
        let resolve;const result=new Promise(r=>resolve=r);
        download=(blob,name)=>resolve({blob,name});
        document.querySelector('#sheet').click();
        const {blob,name}=await result,bitmap=await createImageBitmap(blob);
        const dimensions=[bitmap.width,bitmap.height];bitmap.close();
        return [name,blob.type,...dimensions];
      }finally{download=original;}
    })()`),['flipbook-sheet.png','image/png',1920,1440]);
    assert.deepEqual(await evaluate(`(async()=>{
      const original=download;
      try{
        let saved;download=blob=>saved=blob;
        document.querySelector('#save').click();
        const project=Flipbook.validate(JSON.parse(await saved.text()));
        return [project.fps,project.cels[0].length,project.cels[2].length];
      }finally{download=original;}
    })()`),[12,1,1]);
    await navigate('path_orientation_preview.html');
    let orientationReady=false;
    for(let i=0;i<150&&!orientationReady;i++){
      await delay(100);
      try {orientationReady=await evaluate("document.querySelector('#rightStat')?.textContent.includes('0.00') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(orientationReady,'Path orientation preview did not load');
    assert.match(await evaluate("document.querySelector('#leftStat').textContent"),/Loop up-axis difference/);
    assert.equal(await evaluate(`(()=>{
      const p=document.querySelector('#path');p.value='vertical';p.dispatchEvent(new Event('change'));
      const m=document.querySelector('#method');m.value='transport';m.dispatchEvent(new Event('input'));
      const t=document.querySelector('#time');t.value='240';t.dispatchEvent(new Event('input'));
      return document.querySelector('#leftTitle').textContent;
    })()`),'Raw transport');
    await navigate('inertial_transition_preview.html');
    let inertialReady=false;
    for(let i=0;i<150&&!inertialReady;i++){
      await delay(100);
      try {inertialReady=await evaluate("document.querySelector('#status')?.textContent.includes('translational speed') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(inertialReady,'Inertial transition preview did not load');
    assert.match(await evaluate(`(()=>{
      const t=document.querySelector('#time');t.value='1';t.dispatchEvent(new Event('input'));
      const r=document.querySelector('#rate');r.value='18';r.dispatchEvent(new Event('input'));
      return document.querySelector('#status').textContent;
    })()`),/Time 1.000 s · decay rate 18/);
    await navigate('rotation_inertia_preview.html');
    let rotationInertiaReady=false;
    for(let i=0;i<150&&!rotationInertiaReady;i++){
      await delay(100);
      try {rotationInertiaReady=await evaluate("document.querySelector('#status')?.textContent.includes('angular velocity jump') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(rotationInertiaReady,'Rotation inertia preview did not load');
    assert.match(await evaluate(`(()=>{
      const r=document.querySelector('#rate');r.value='18';r.dispatchEvent(new Event('input'));
      const y=document.querySelector('#yaw');y.value='90';y.dispatchEvent(new Event('input'));
      return document.querySelector('#status').textContent;
    })()`),/corrected 0.00 rad\/s/);
    await navigate('spacetime_edit_preview.html');
    let spacetimeReady=false;
    for(let i=0;i<150&&!spacetimeReady;i++){
      await delay(100);
      try {spacetimeReady=await evaluate("document.querySelector('#status')?.textContent.includes('ground penetration') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(spacetimeReady,'Spacetime editor did not load');
    assert.match(await evaluate(`(()=>{
      const m=document.querySelector('#moving');m.checked=true;m.dispatchEvent(new Event('input'));
      const t=document.querySelector('#time');t.value='30';t.dispatchEvent(new Event('input'));
      return document.querySelector('#status').textContent;
    })()`),/Frame 31 \/ 61/);
    await navigate('motion_matching_preview.html');
    let matchingReady=false;
    for(let i=0;i<150&&!matchingReady;i++){
      await delay(100);
      try {matchingReady=await evaluate("document.querySelector('#readout')?.textContent.includes('Selected') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(matchingReady,'Motion matching preview did not load');
    assert.match(await evaluate(`(()=>{
      for(const [id,value] of [['speed','3.5'],['pw','0'],['cw','0'],['sw','0'],['ct','0']]){
        const e=document.getElementById(id);e.value=value;e.dispatchEvent(new Event('input'));
      }
      document.querySelector('#reset').click();
      return document.querySelector('#readout').textContent;
    })()`),/Selected run/);
    await evaluate("document.querySelector('#step').click();document.querySelector('#play').click();true");
    await delay(150);
    await evaluate("document.querySelector('#play').click();true");
    await navigate('match_transition_preview.html');
    let transitionReady=false;
    for(let i=0;i<150&&!transitionReady;i++){
      await delay(100);
      try {transitionReady=await evaluate("document.querySelector('#status')?.textContent.includes('Planted interval') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(transitionReady,'Contact transition preview did not load');
    assert.match(await evaluate(`(()=>{
      const m=document.querySelector('#moving');m.checked=true;m.dispatchEvent(new Event('input'));
      const t=document.querySelector('#time');t.value='.35';t.dispatchEvent(new Event('input'));
      return document.querySelector('#status').textContent;
    })()`),/Contact releases/);
    await navigate('double_support_preview.html');
    let doubleReady=false;
    for(let i=0;i<150&&!doubleReady;i++){
      await delay(100);
      try {doubleReady=await evaluate("document.querySelector('#status')?.textContent.includes('Both contacts feasible') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(doubleReady,'Double support preview did not load');
    assert.match(await evaluate(`(()=>{
      const s=document.querySelector('#sep');s.value='2.5';s.dispatchEvent(new Event('input'));
      const a=document.querySelector('#stretch');a.checked=true;a.dispatchEvent(new Event('input'));
      return document.querySelector('#status').textContent;
    })()`),/Contacts conflict.*Original reach violation/s);
    await navigate('knee_limited_support_preview.html');
    let kneeReady=false;
    for(let i=0;i<150&&!kneeReady;i++){
      await delay(100);
      try {kneeReady=await evaluate("document.querySelector('#status')?.textContent.includes('Knee-limited flexion') || false")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(kneeReady,'Knee-limited preview did not load');
    assert.match(await evaluate(`(()=>{
      const s=document.querySelector('#sep');s.value='2.5';s.dispatchEvent(new Event('input'));
      return document.querySelector('#status').textContent;
    })()`),/No pelvis position satisfies/);
    await navigate('fish_lure_performance.html');
    let lureReady=false;
    for(let i=0;i<150&&!lureReady;i++){
      await delay(100);
      try {lureReady=await evaluate("document.querySelectorAll('#rows tr').length===13")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(lureReady,'Fish acting study did not load');
    assert.match(await evaluate(`(()=>{
      document.querySelector('#onion').checked=true;
      document.querySelector('#frame').value='29';
      document.querySelector('#frame').dispatchEvent(new Event('input'));
      return document.querySelector('#rBeat').textContent;
    })()`),/Drawing/);
    assert.equal(await evaluate(`(()=>{
      document.querySelector('[aria-label="Drawing 1 add one frame"]').click();
      return document.querySelector('#message').textContent;
    })()`),'Exposure updated.');
    assert.equal(await evaluate(`(()=>{
      document.querySelector('#undo').click();
      return document.querySelector('#message').textContent;
    })()`),'Undone.');
    assert.equal(await evaluate(`(()=>{
      document.querySelector('#redo').click();
      return document.querySelector('#message').textContent;
    })()`),'Redone.');
    assert.equal(await evaluate("document.querySelectorAll('#custom svg').length"),1);
    assert.equal(await evaluate(`(()=>{
      const xml=M.animatedSvg(timing,'<review> & notes');
      const parsed=new DOMParser().parseFromString(xml,'image/svg+xml');
      if(parsed.querySelector('parsererror'))return 'Invalid XML';
      const svg=document.importNode(parsed.documentElement,true);
      document.body.append(svg);svg.pauseAnimations();
      let error='';
      for(let f=1;f<=48;f++){
        svg.setCurrentTime((f-.5)/24);
        const visible=[...svg.querySelectorAll('[data-drawing]')].filter(g=>getComputedStyle(g).visibility==='visible');
        if(visible.length!==1||+visible[0].dataset.drawing!==M.drawing(f,timing)){error='Frame '+f;break;}
      }
      svg.remove();return error||'All frames match';
    })()`),'All frames match');
    await evaluate("document.querySelector('#play').click();true");
    await delay(150);
    await evaluate("document.querySelector('#play').click();true");
    await navigate('fish_lure_sound_review.html');
    let soundReady=false;
    for(let i=0;i<150&&!soundReady;i++){
      await delay(100);
      try {soundReady=await evaluate("document.querySelector('#picture')?.readyState>=2 && document.querySelectorAll('#cues tr').length===4")}
      catch(error){if(!String(error).includes('context'))throw error}
    }
    assert.ok(soundReady,'Sound review video did not load');
    assert.match(await evaluate(`(()=>{
      document.querySelector('#late').click();
      return document.querySelector('#status').textContent;
    })()`),/100 ms late/);
    assert.equal(await evaluate(`(()=>{
      document.querySelector('#early').click();
      return document.querySelector('#cues tr td:nth-child(3)').textContent;
    })()`),'0.692 s');
    await evaluate("document.querySelector('#sync').click();document.querySelector('#cues button').click();true");
    assert.equal(await evaluate("document.querySelector('#frame').value"),'20');
    assert.deepEqual(errors,[]);
    console.log('Browser checks passed for twenty experiments and sprite, dialogue and cloth previews');
  } finally {
    if(socket && socket.readyState===WebSocket.OPEN){
      try {socket.send(JSON.stringify({id:999999,method:'Browser.close'}));} catch {}
      await delay(400);
    }
    if(socket) socket.close();
    browser.kill();
    await delay(800);
    // The directory is created above under the OS temporary directory.
    if(path.dirname(profile)===os.tmpdir() && path.basename(profile).startsWith('animation-lab-test-')) {
      try { fs.rmSync(profile,{recursive:true,force:true,maxRetries:3,retryDelay:200}); } catch {}
    }
  }
}
main().catch(error => { console.error(error); process.exitCode=1; });
