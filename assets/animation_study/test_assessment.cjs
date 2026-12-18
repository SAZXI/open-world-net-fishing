const assert=require('node:assert/strict'),A=require('./assessment');
assert.equal(A.domains.length,8);assert.equal(A.questions.length,32);
for(let i=0;i<A.domains.length;i++)assert.equal(A.questions.filter(q=>q.domain===i).length,4);
for(const q of A.questions){assert.equal(new Set(q.choices).size,4);assert.ok(q.explanation.length>20);}
assert.deepEqual(A.score(A.questions.map(q=>[q.id,0])),A.domains.map(()=>({correct:4,total:4})));
assert.deepEqual(A.score([[0,1],[4,0]]).slice(0,2),[{correct:0,total:1},{correct:1,total:1}]);
assert.deepEqual(A.shuffled([0,1,2,3],()=>0).sort(),[0,1,2,3]);
assert.throws(()=>A.score([[999,0]]));
console.log('Assessment bank and scoring tests passed.');
