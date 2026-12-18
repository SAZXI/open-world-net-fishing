const { test } = require('node:test');
const assert = require('node:assert/strict');
const { browse, breadcrumb } = require('./content-model.cjs');
const ids = options => browse(options).map(r => r.id);

test('facets combine with OR within and AND across', () => {
  assert.deepEqual(ids({ areas: ['coast', 'inland'], activities: ['trading'] }), ['bay', 'port']);
  assert.deepEqual(ids({ areas: ['coast'], activities: ['fishing'] }), ['reef', 'bay']);
  assert.deepEqual(ids({ category: 'coast', activities: ['trading'] }), ['bay']);
});
test('aliases and titles resolve to the same canonical record', () => {
  assert.deepEqual(ids({ query: '  MARKET   harbor ' }), ['bay']);
  assert.deepEqual(ids({ query: 'Harbor Bay' }), ['bay']);
});
test('entry paths preserve context for a shared destination', () => {
  assert.deepEqual(breadcrumb('bay', 'coast'), ['Destinations', 'Coastal places', 'Harbor Bay']);
  assert.deepEqual(breadcrumb('bay', 'trading'), ['Destinations', 'Trading places', 'Harbor Bay']);
  assert.deepEqual(breadcrumb('bay'), ['Destinations', 'Harbor Bay']);
  assert.throws(() => breadcrumb('reef', 'trading'), /Invalid entry path/);
});
test('empty results differ from invalid inputs', () => {
  assert.deepEqual(ids({ areas: ['inland'], category: 'coast' }), []);
  assert.deepEqual(ids({ query: 'unknown' }), []);
  assert.throws(() => browse({ areas: ['ocean'] }), /Unknown facet/);
  assert.throws(() => browse({ category: 'missing' }), /Unknown category/);
  assert.throws(() => breadcrumb('missing'), /Unknown destination/);
});
