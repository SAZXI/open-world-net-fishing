// In-memory two-device exercise. The server version represents a conditional write.
(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.SyncStudy = api;
})(globalThis, function () {
  const fields = ["title", "notes"];
  const copy = item => ({ ...item });
  function create() {
    const server = { version: 1, title: "Sunny Island", notes: "Fish near the pier." };
    return { server, base: copy(server), draft: copy(server), conflict: null, message: "Draft matches the server." };
  }
  function validate(input) {
    const errors = {};
    for (const key of fields) {
      const label = key === "title" ? "a title" : "notes";
      if (typeof input?.[key] !== "string" || !input[key].trim()) errors[key] = `Enter ${label}.`;
      else if (input[key].length > 160) errors[key] = `Keep ${label} to 160 characters or fewer.`;
    }
    return errors;
  }
  function values(input) {
    const errors = validate(input);
    if (Object.keys(errors).length) throw new RangeError(Object.values(errors)[0]);
    return Object.fromEntries(fields.map(key => [key, input[key].trim()]));
  }
  function saveLocal(state, input) {
    const next = values(input);
    return { ...state, draft: { ...state.draft, ...next }, conflict: null, message: "Draft saved on this device." };
  }
  function saveRemote(state, input) {
    const next = values(input);
    if (fields.every(key => state.server[key] === next[key])) return state;
    return { ...state, server: { ...next, version: state.server.version + 1 },
      message: state.conflict ? "The server changed again. Sync to review the latest changes." : "Other device saved a change." };
  }
  function commit(state, merged) {
    const changed = fields.some(key => merged[key] !== state.server[key]);
    const server = { ...merged, version: state.server.version + (changed ? 1 : 0) };
    return { server, base: copy(server), draft: copy(server), conflict: null, message: "Changes synchronized." };
  }
  function sync(state) {
    const merged = {}, conflicts = [];
    for (const key of fields) {
      const base = state.base[key], local = state.draft[key], remote = state.server[key];
      if (local === base) merged[key] = remote;
      else if (remote === base || local === remote) merged[key] = local;
      else { conflicts.push(key); merged[key] = local; }
    }
    if (!conflicts.length) return commit(state, merged);
    return { ...state, conflict: { version: state.server.version, fields: conflicts, merged, remote: copy(state.server) },
      message: "Both devices changed the same field. Choose which value to keep." };
  }
  function resolve(state, choices) {
    if (!state.conflict) return state;
    if (state.conflict.version !== state.server.version) {
      return { ...state, conflict: null, message: "The server changed again. Sync to review the latest changes." };
    }
    if (state.conflict.fields.some(key => !["local", "remote"].includes(choices?.[key]))) {
      throw new RangeError("Choose a value for each conflicting field.");
    }
    const merged = { ...state.conflict.merged };
    for (const key of state.conflict.fields) merged[key] = choices[key] === "local" ? state.draft[key] : state.server[key];
    return commit(state, merged);
  }
  return { fields, create, validate, saveLocal, saveRemote, sync, resolve };
});
