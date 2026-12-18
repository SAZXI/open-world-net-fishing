const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const D=require('./diagnostic.js');
const guide=fs.readFileSync(path.join(__dirname,'../../myrobloxgame/docs/06_References/Animation Study Guide.md'),'utf8');
const sections=new Set([...guide.matchAll(/^## (\d+)\./gm)].map(m=>+m[1]));
assert.equal(D.domains.length,12);assert.equal(D.questions.length,36);
for(let i=0;i<D.domains.length;i++)assert.equal(D.questions.filter(q=>q.domain===i).length,3);
for(const q of D.questions){
  assert.equal(D.questions[q.id],q);assert.ok(q.sections.length&&q.sections.every(s=>sections.has(s)));
  assert.ok(q.explanation.length>25);
  assert.equal(D.grade(q.id,q.answer),true);
  if(q.kind==='number'){
    assert.equal(D.grade(q.id,q.answer+q.tolerance+1),false);
    for(const invalid of [NaN,Infinity,'1',null])assert.throws(()=>D.grade(q.id,invalid));
  }else{
    assert.equal(new Set(q.options).size,4);
    for(const option of q.options)assert.equal(D.grade(q.id,option),option===q.answer);
    assert.throws(()=>D.grade(q.id,'unknown'));
  }
}
const answers=D.questions.map(q=>({id:q.id,response:q.answer}));
assert.deepEqual(D.summary(answers),D.domains.map(()=>({correct:3,total:3})));
assert.throws(()=>D.summary([answers[0],answers[0]]));
assert.throws(()=>D.grade(999,1));
assert.deepEqual(D.shuffle([1,2,3],()=>0),[2,3,1]);
console.log('Applied diagnostic checks passed for 36 questions and 12 areas.');
