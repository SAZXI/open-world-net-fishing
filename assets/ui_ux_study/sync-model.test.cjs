const test = require("node:test");
const assert = require("node:assert/strict");
const study = require("./sync-model.js");
const edit = (state, side, changes) => {
  const source = side === "local" ? state.draft : state.server;
  return (side === "local" ? study.saveLocal : study.saveRemote)(state, { ...source, ...changes });
};

test("independent field edits merge without losing either change", () => {
  let state = edit(study.create(), "local", { title: "Pier guide" });
  state = edit(state, "remote", { notes: "Fish at dawn." });
  state = study.sync(state);
  assert.equal(state.server.title, "Pier guide");
  assert.equal(state.server.notes, "Fish at dawn.");
  assert.equal(state.server.version, 3);
  assert.deepEqual(state.base, state.draft);
});

test("same-field changes require a choice and preserve nonconflicting edits", () => {
  let state = edit(study.create(), "local", { title: "Local title", notes: "Local notes" });
  state = edit(state, "remote", { title: "Remote title" });
  state = study.sync(state);
  assert.deepEqual(state.conflict.fields, ["title"]);
  assert.equal(state.server.title, "Remote title");
  assert.equal(state.draft.title, "Local title");
  assert.throws(() => study.resolve(state, {}), RangeError);
  const resolved = study.resolve(state, { title: "remote" });
  assert.equal(resolved.server.title, "Remote title");
  assert.equal(resolved.server.notes, "Local notes");
  assert.equal(resolved.conflict, null);
});

test("a newer server version cannot be overwritten by a stale choice", () => {
  let state = edit(study.create(), "local", { title: "Local title" });
  state = edit(state, "remote", { title: "Remote title" });
  state = study.sync(state);
  state = edit(state, "remote", { notes: "Newer notes" });
  const result = study.resolve(state, { title: "local" });
  assert.equal(result.server.title, "Remote title");
  assert.equal(result.server.notes, "Newer notes");
  assert.equal(result.draft.title, "Local title");
  assert.equal(result.conflict, null);
  assert.match(result.message, /Sync to review/);
  const reviewed = study.sync(result);
  assert.deepEqual(reviewed.conflict.fields, ["title"]);
  assert.equal(study.resolve(reviewed, { title: "local" }).server.notes, "Newer notes");
});

test("matching edits and no-op sync do not create extra versions", () => {
  let state = edit(study.create(), "local", { title: "Shared title" });
  state = edit(state, "remote", { title: "Shared title" });
  state = study.sync(state);
  assert.equal(state.server.version, 2);
  assert.equal(study.sync(state).server.version, 2);
});

test("invalid drafts are rejected", () => {
  assert.throws(() => study.saveLocal(study.create(), { title: " ", notes: "ok" }), RangeError);
  assert.throws(() => study.saveRemote(study.create(), { title: "ok", notes: "x".repeat(161) }), RangeError);
});

test("validation identifies each field and gives a correction", () => {
  assert.deepEqual(study.validate({ title: " ", notes: "x".repeat(161) }), {
    title: "Enter a title.", notes: "Keep notes to 160 characters or fewer.",
  });
  assert.deepEqual(study.validate({ title: "Pier", notes: "Fish here" }), {});
});
