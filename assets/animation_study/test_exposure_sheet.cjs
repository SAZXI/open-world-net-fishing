const assert=require('node:assert/strict');
const S=require('./exposure_sheet.js'),F=require('./fish_drawings.js');
for(let hold=1;hold<=4;hold++){
  const frames=S.preset(hold);
  assert.equal(frames.length,8*hold);
  assert.equal(S.runs(frames).length,8);
  assert.deepEqual(S.runs(frames).map(r=>r.end-r.start+1),Array(8).fill(hold));
  assert.equal(S.neighbor(frames,0,-1),null);
  assert.equal(S.neighbor(frames,0,1),hold);
  assert.equal(S.csv(frames).split('\n').length,frames.length+1);
  const svg=S.svg(frames,24,id=>F.parts(F.drawing(id)));
  assert.equal((svg.match(/<animate /g)||[]).length,8);
  assert.ok(svg.includes('calcMode="discrete"'));
}
assert.equal(S.neighbor([0,null,1],0,1,false),null);
assert.equal(S.neighbor([0,null,1],0,1,true),2);
assert.deepEqual(S.runs([0,0,null,0]),[
  {id:0,start:1,end:2},{id:null,start:3,end:3},{id:0,start:4,end:4}]);
assert.throws(()=>S.validate([8]));
assert.throws(()=>S.validate(Array(3)));
assert.throws(()=>S.svg([0],0,id=>F.parts(F.drawing(id))));
assert.match(S.csv([0,null,2]),/2,,Blank/);
const poses=S.drawings.map((_,i)=>F.drawing(i));
const moved=S.movePoint(poses[0],2,999,-999);
assert.equal(moved[2][0],poses[0][3][0]-3);
assert.equal(moved[2][1],-90);
assert.notDeepEqual(moved,poses[0]);
const project=S.project(S.preset(2),poses,24);
assert.deepEqual(S.readProject(JSON.parse(JSON.stringify(project))),project);
assert.throws(()=>S.readProject({...project,version:2}));
assert.throws(()=>S.validatePoints([[0,0],[1,0],[2,0],[3,0],[4,0],[5,0]]));
console.log('Exposure sheet, onion-skin and export checks passed.');
