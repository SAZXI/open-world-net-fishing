(function (root, factory) {
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.Reorder = api;
})(globalThis, function () {
  const initial = () => ['minnow', 'perch', 'ray', 'snapper'];
  function move(order, id, index) {
    if (!Array.isArray(order) || new Set(order).size !== order.length || !Number.isInteger(index) || index < 0 || index >= order.length) return order;
    const from = order.indexOf(id);
    if (from < 0 || from === index) return order;
    const next = [...order];
    next.splice(from, 1);
    next.splice(index, 0, id);
    return next;
  }
  return { initial, move };
});
