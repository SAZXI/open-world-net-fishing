// Fictional tree-test paths. A submitted destination is a leaf, or null for abandonment.
const root = "/";
const trees = {
  A: { Billing: ["Invoices", "Payment methods"], Account: ["Profile"], Team: ["Access roles"] },
  B: { Settings: ["Profile", "Payment methods"], Workspace: ["Invoices", "Access roles"] },
};
const attempts = [
  { id: "A1", tree: "A", target: "Invoices", path: [root, "Billing", "Invoices"], submitted: "Invoices" },
  { id: "A2", tree: "A", target: "Invoices", path: [root, "Account", root, "Billing", "Invoices"], submitted: "Invoices" },
  { id: "A3", tree: "A", target: "Invoices", path: [root, "Billing", "Payment methods", "Billing"], submitted: null },
  { id: "B1", tree: "B", target: "Invoices", path: [root, "Workspace", "Invoices"], submitted: "Invoices" },
  { id: "B2", tree: "B", target: "Invoices", path: [root, "Workspace", "Access roles"], submitted: "Access roles" },
  { id: "B3", tree: "B", target: "Invoices", path: [root, "Workspace", "Access roles", "Workspace", "Invoices"], submitted: "Invoices" },
];
function classify(tree, attempt) {
  const parent = new Map();
  for (const [branch, leaves] of Object.entries(tree)) {
    if (branch === root || parent.has(branch)) throw new Error("Invalid branch");
    parent.set(branch, root);
    for (const leaf of leaves) {
      if (leaf === root || Object.hasOwn(tree, leaf) || parent.has(leaf)) throw new Error("Duplicate node");
      parent.set(leaf, branch);
    }
  }
  const { path, target, submitted } = attempt;
  if (!parent.has(target) || !parent.has(parent.get(target)) ||
      !Array.isArray(path) || path[0] !== root ||
      path.some(node => node !== root && !parent.has(node)) ||
      (submitted !== null && (path.at(-1) !== submitted || !parent.has(parent.get(submitted))))) {
    throw new Error("Invalid path or destination");
  }
  let backtracks = 0;
  for (let i = 1; i < path.length; i++) {
    const a = path[i - 1], b = path[i];
    if (parent.get(b) === a) continue;
    if (parent.get(a) === b) { backtracks++; continue; }
    throw new Error("Non-adjacent path step");
  }
  const success = submitted === target;
  return { success, direct: success && path.length === 3 && path[1] === parent.get(target),
    abandoned: submitted === null, backtracks, correctFirst: path[1] === parent.get(target) };
}
function summarize(treeMap, records) {
  const result = {};
  const ids = new Set();
  for (const record of records) {
    if (!record.id || ids.has(record.id) || !Object.hasOwn(treeMap, record.tree)) throw new Error("Invalid attempt");
    ids.add(record.id);
    const key = JSON.stringify([record.tree, record.target]);
    const counts = result[key] ??= { attempts: 0, success: 0, direct: 0, abandoned: 0, correctFirst: 0, backtracks: 0 };
    const c = classify(treeMap[record.tree], record);
    counts.attempts++;
    for (const field of ["success", "direct", "abandoned", "correctFirst"]) counts[field] += Number(c[field]);
    counts.backtracks += c.backtracks;
  }
  return result;
}
if (require.main === module) {
  console.log("Fictional tree paths. Direct means correct without any backtracking.");
  console.log(JSON.stringify(summarize(trees, attempts), null, 2));
}
module.exports = { classify, summarize, trees, attempts };
