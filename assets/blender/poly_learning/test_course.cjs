// Run with: node test_course.cjs. Exercises course logic with a small DOM stub.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const lessons = require('./course.js');

for (const [title, image, blend, steps, question, options, answer, explanation] of lessons) {
  assert(fs.existsSync(path.join(__dirname, image)), title);
  assert(fs.existsSync(path.join(__dirname, blend)), title);
  assert(steps.length && question && explanation && answer >= 0 && answer < options.length, title);
}

class Element {
  constructor(tag) {
    this.tag = tag; this.children = []; this.attributes = {}; this.classes = new Set();
    this.classList = { add: x => this.classes.add(x), remove: (...xs) => xs.forEach(x => this.classes.delete(x)) };
  }
  append(...children) { this.children.push(...children); }
  replaceChildren(...children) { this.children = children; }
  setAttribute(k, v) { this.attributes[k] = v; }
  querySelectorAll(tag) { return this.children.flatMap(c => c instanceof Element ? [...(c.tag === tag ? [c] : []), ...c.querySelectorAll(tag)] : []); }
}
const elements = Object.fromEntries(['nav','lesson','progress','progressText'].map(id => [id, new Element(id)]));
const listeners = {}, storage = {}, location = {hash:''};
const document = {
  createElement: tag => new Element(tag), createTextNode: text => ({text}),
  getElementById: id => elements[id]
};
const localStorage = {getItem: k => storage[k], setItem: (k,v) => { storage[k] = v; }};
const window = {addEventListener: (event, fn) => { listeners[event] = fn; }};
vm.runInNewContext(fs.readFileSync(path.join(__dirname, 'course.js'), 'utf8'), {document,window,location,localStorage});
assert.equal(elements.nav.children.length, lessons.length);
let buttons = elements.lesson.querySelectorAll('button');
buttons[0].onclick(); // First lesson's wrong answer.
assert.equal(Object.keys(storage).length, 0);
buttons[lessons[0][6]].onclick();
const check = elements.lesson.querySelectorAll('input')[0];
check.checked = true; check.onchange();
assert.equal(elements.progress.value, 1);
const note = elements.lesson.querySelectorAll('textarea')[0];
note.value = 'Wider base'; note.oninput();
location.hash = '#14'; listeners.hashchange();
assert.equal(elements.nav.children[13].attributes['aria-current'], 'true');
assert.equal(elements.progress.value, 1);
assert(JSON.stringify(storage).includes('Wider base'));
console.log(`${lessons.length} lessons and assets verified; quiz, progress, notes and navigation passed.`);
