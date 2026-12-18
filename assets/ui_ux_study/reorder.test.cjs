const { test } = require('node:test');
const assert = require('node:assert/strict');
const { initial, move } = require('./reorder.js');
test('moving to a position preserves all other items and the original order', () => {
  const order = initial();
  assert.deepEqual(move(order, 'ray', 0), ['ray', 'minnow', 'perch', 'snapper']);
  assert.deepEqual(move(order, 'minnow', 3), ['perch', 'ray', 'snapper', 'minnow']);
  assert.deepEqual(order, initial());
});
test('invalid and unchanged moves are ignored', () => {
  const order = initial();
  for (const [id, index] of [['unknown', 1], ['ray', -1], ['ray', 4], ['ray', 0.5], ['minnow', 0]]) {
    assert.equal(move(order, id, index), order);
  }
});
test('adjacent controls can reach every position', () => {
  for (const id of initial()) for (let target = 0; target < 4; target++) {
    let order = initial();
    while (order.indexOf(id) !== target) order = move(order, id, order.indexOf(id) + Math.sign(target - order.indexOf(id)));
    assert.equal(order[target], id);
    assert.deepEqual([...order].sort(), initial().sort());
  }
});
