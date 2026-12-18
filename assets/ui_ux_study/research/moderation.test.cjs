const { test } = require('node:test');
const assert = require('node:assert/strict');
const { scenarios, create, step, summary } = require('./moderation.cjs');
test('neutral path preserves independent task evidence', () => {
  let state = create('sale');
  for (const choice of ['a', 'a', 'a', 'a']) state = step(state, choice);
  assert.equal(summary(state), 'Outcome observed without task assistance');
  assert.equal(state.log.length, 4);
});
test('task hints and leading prompts are recorded separately', () => {
  let state = create('helm');
  for (const choice of ['b', 'a', 'b']) state = step(state, choice);
  assert.equal(summary(state), 'Outcome observed with assistance or leading input');
  assert.equal(state.prompted, true);
  assert.equal(state.log[0].kind, 'hint');
});
test('leading debrief does not retroactively change task completion', () => {
  let state = create('helm');
  for (const choice of ['a', 'a', 'b']) state = step(state, choice);
  assert.equal(summary(state), 'Outcome observed without task assistance');
  assert.equal(state.prompted, true);
});
test('withdrawal ends the session and preserves observed outcomes', () => {
  const early = step(create(), 'd');
  assert.equal(summary(early), 'Stopped before outcome observation');
  let late = step(create('helm'), 'a');
  late = step(late, 'a');
  late = step(late, 'c');
  assert.equal(summary(late), 'Outcome observed; debrief stopped');
  assert.throws(() => step(late, 'a'), /ended/);
});
test('all configured branches terminate and reference existing nodes', () => {
  function visit(state, seen) {
    if (!state.node) return;
    assert.ok(!seen.has(state.node));
    const node = scenarios[state.scenario].nodes[state.node];
    assert.ok(node);
    for (const choice of Object.keys(node.choices)) visit(step(state, choice), new Set([...seen, state.node]));
  }
  for (const scenario of Object.keys(scenarios)) visit(create(scenario), new Set());
  assert.throws(() => create('unknown'), RangeError);
  assert.throws(() => step(create(), 'unknown'), RangeError);
});
