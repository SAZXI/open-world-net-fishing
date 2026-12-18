(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.ImportModel = api;
})(globalThis, function () {
  const fields = ["code", "name", "quantity"];
  function parseDetailed(text) {
    if (typeof text !== "string" || text.length > 100000) throw Error("Use up to 100,000 characters.");
    let start = text.startsWith("\uFEFF") ? 1 : 0;
    const rows = [], ranges = [];
    let row = [], cell = "", quoted = false, closed = false;
    function endCell() {
      if (row.length >= 50) throw Error("Use at most 50 columns.");
      row.push(cell); cell = ""; closed = false;
    }
    function endRow(end) {
      if (rows.length >= 501) throw Error("Use at most 500 data records.");
      endCell(); rows.push(row); ranges.push({ start, end }); row = [];
    }
    for (let i = start; i < text.length; i++) {
      const c = text[i];
      if (quoted) {
        if (c === '"' && text[i + 1] === '"') { cell += '"'; i++; }
        else if (c === '"') { quoted = false; closed = true; }
        else cell += c;
      } else if (c === ",") endCell();
      else if (c === "\n" || c === "\r") {
        endRow(i);
        if (c === "\r" && text[i + 1] === "\n") i++;
        start = i + 1;
      } else if (c === '"' && !cell && !closed) quoted = true;
      else if (closed || c === '"') throw Error("Unexpected text or quote in CSV.");
      else cell += c;
    }
    if (quoted) throw Error("A quoted field is not closed.");
    if (cell || row.length || closed) endRow(text.length);
    if (rows.length < 2 || rows.length > 501) throw Error("Use a header and 1–500 data records.");
    return { rows, ranges };
  }
  function parseCSV(text) { return parseDetailed(text).rows; }
  function recordRange(text, record) {
    const range = parseDetailed(text).ranges[record - 1];
    if (!Number.isInteger(record) || !range) throw Error("Record not found.");
    return range;
  }
  function preview(text, mapping, inventory) {
    const [header, ...rows] = parseCSV(text);
    if (!mapping || !fields.every(f => Number.isInteger(mapping[f]) &&
        mapping[f] >= 0 && mapping[f] < header.length) ||
        new Set(fields.map(f => mapping[f])).size !== fields.length)
      throw Error("Map each required field to a different column.");
    const used = new Set(inventory.map(item => item.code));
    const errors = [], items = [];
    rows.forEach((row, i) => {
      const record = i + 2;
      if (row.length !== header.length) { errors.push({ record, message: "Column count differs from header." }); return; }
      const code = row[mapping.code].trim().toUpperCase();
      const name = row[mapping.name].trim(), raw = row[mapping.quantity].trim();
      const quantity = Number(raw);
      if (!/^[A-Z0-9-]{1,32}$/.test(code)) errors.push({ record, message: "Use 1–32 letters, digits or hyphens for the code." });
      else if (used.has(code)) errors.push({ record, message: "Code already exists or is repeated." });
      else used.add(code);
      if (!name || name.length > 100) errors.push({ record, message: "Name must contain 1–100 characters." });
      if (!/^\d+$/.test(raw) || !Number.isSafeInteger(quantity) || quantity > 100000)
        errors.push({ record, message: "Quantity must be a whole number from 0 to 100,000." });
      items.push({ record, code, name, quantity, rawQuantity: raw });
    });
    return { header, recordCount: rows.length, items, errors };
  }
  function create() {
    return { inventory: [{ code: "BOX-1", name: "Archive box", quantity: 12 }],
      revision: 0, review: null, receipt: null, screen: "edit" };
  }
  function transition(s, a) {
    if (a.type === "review" && s.screen === "edit") {
      try {
        const result = preview(a.text, a.mapping, s.inventory);
        return { ...s, review: { ...result, revision: s.revision }, screen: "review", message: "" };
      } catch (e) { return { ...s, message: e.message }; }
    }
    if (a.type === "edit" && s.screen === "review") return { ...s, screen: "edit", message: "" };
    if (a.type === "commit" && s.screen === "review" && !s.review.errors.length) {
      if (s.review.revision !== s.revision)
        return { ...s, screen: "edit", message: "Inventory changed. Review the import again." };
      const items = s.review.items.map(({ code, name, quantity }) => ({ code, name, quantity }));
      return { ...s, inventory: [...s.inventory, ...items], revision: s.revision + 1,
        receipt: { items, revision: s.revision + 1 }, screen: "done", message: "" };
    }
    if (a.type === "external_change")
      return { ...s, revision: s.revision + 1 };
    if (a.type === "undo" && s.screen === "done" && s.receipt) {
      if (s.receipt.revision !== s.revision)
        return { ...s, message: "Inventory changed. Undo is unavailable; review the records manually." };
      const codes = new Set(s.receipt.items.map(i => i.code));
      return { ...s, inventory: s.inventory.filter(i => !codes.has(i.code)),
        revision: s.revision + 1, receipt: null, screen: "undone", message: "" };
    }
    if (a.type === "new" && ["done", "undone"].includes(s.screen))
      return { ...s, screen: "edit", review: null, receipt: null, message: "" };
    return s;
  }
  return { fields, parseCSV, recordRange, preview, create, transition };
});
