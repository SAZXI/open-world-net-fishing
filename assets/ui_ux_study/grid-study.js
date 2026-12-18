(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.GridStudy = api;
})(globalThis, function () {
  const initial = () => ({ values: [["Perch", "3"], ["Salmon", "5"], ["Cod", "2"]], row: 0, col: 0, editing: false });
  function move(row, col, key, control, rows, cols) {
    if (![row, col, rows, cols].every(Number.isSafeInteger) || rows < 1 || cols < 1 ||
        row < 0 || row >= rows || col < 0 || col >= cols) throw new RangeError("Invalid grid position.");
    if (key === "ArrowRight") col = Math.min(cols - 1, col + 1);
    else if (key === "ArrowLeft") col = Math.max(0, col - 1);
    else if (key === "ArrowDown") row = Math.min(rows - 1, row + 1);
    else if (key === "ArrowUp") row = Math.max(0, row - 1);
    else if (key === "Home") { col = 0; if (control) row = 0; }
    else if (key === "End") { col = cols - 1; if (control) row = rows - 1; }
    return { row, col };
  }
  function validQuantity(value) {
    return typeof value === "string" && /^\d{1,3}$/.test(value) && Number(value) <= 999;
  }
  return { initial, move, validQuantity };
});
