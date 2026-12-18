const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const P = require('./learning_path.js');
const sections = P.modules.flatMap(m => m.sections).sort((a,b) => a-b);
assert.deepEqual(sections, Array.from({length:133}, (_,i) => i+1));
assert.equal(new Set(P.modules.map(m => m.id)).size, P.modules.length);
for (const m of P.modules) {
  assert.ok(fs.existsSync(path.join(__dirname, m.link)), m.link);
  assert.equal(m.checks.length, 3);
}
let j = P.create();
assert.deepEqual(P.summary(j), {unreviewed:36, revise:0, demonstrated:0, total:36});
assert.throws(() => P.review(j,'m1',0,'demonstrated','  '));
assert.throws(() => P.review(j,'m99',0,'revise','note'));
assert.throws(() => P.normalize({version:2,reviews:{}}));
j = P.review(j,'m1',0,'demonstrated','Compared the two clips at contact.');
j = P.review(j,'m2',1,'revise','Adjust the wrist registration.');
assert.deepEqual(P.normalize(JSON.parse(JSON.stringify(j))), j);
assert.deepEqual(P.summary(j), {unreviewed:34, revise:1, demonstrated:1, total:36});
assert.equal(P.normalize({version:1,reviews:{'m1:0':{state:'demonstrated',note:''}}}).reviews['m1:0'].state,'unreviewed');
console.log('Learning path checks passed.');
