const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { shapes, WIDTH, HEIGHT } = require('./net-hud-sheet.cjs');

test('sheet geometry stays inside the canvas and generated data matches', () => {
  const drawing = shapes();
  assert.deepEqual(JSON.parse(fs.readFileSync(path.join(__dirname, 'net-hud-sheet.json'), 'utf8')), drawing);
  for (const shape of drawing) {
    assert.ok(shape.x >= 0 && shape.y >= 0 && shape.x < WIDTH && shape.y < HEIGHT);
    if (shape.type !== 'text') {
      assert.ok(shape.x + shape.w <= WIDTH && shape.y + shape.h <= HEIGHT);
    }
  }
});
test('rendered comparison is a PNG at the intended size', () => {
  const png = fs.readFileSync(path.join(__dirname, 'net-hud-sheet.png'));
  assert.equal(png.subarray(0, 8).toString('hex'), '89504e470d0a1a0a');
  assert.equal(png.readUInt32BE(16), WIDTH);
  assert.equal(png.readUInt32BE(20), HEIGHT);
});

test('stability comparison geometry and PNG match the intended canvas', () => {
  const sheet = require('./net-hud-stability-sheet.cjs');
  const drawing = sheet.shapes();
  assert.deepEqual(JSON.parse(fs.readFileSync(path.join(__dirname, 'net-hud-stability-sheet.json'), 'utf8')), drawing);
  for (const shape of drawing) {
    assert.ok(shape.x >= 0 && shape.y >= 0 && shape.x < sheet.WIDTH && shape.y < sheet.HEIGHT);
    if (shape.type !== 'text') assert.ok(shape.x + shape.w <= sheet.WIDTH && shape.y + shape.h <= sheet.HEIGHT);
  }
  const png = fs.readFileSync(path.join(__dirname, 'net-hud-stability-sheet.png'));
  assert.equal(png.subarray(0, 8).toString('hex'), '89504e470d0a1a0a');
  assert.equal(png.readUInt32BE(16), sheet.WIDTH);
  assert.equal(png.readUInt32BE(20), sheet.HEIGHT);
});
