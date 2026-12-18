const data = require("./navigation-data.json");

function cooccurrence(study) {
  const cards = study.cards;
  const counts = [];
  const people = new Set();
  for (const sort of study.sorts) {
    const flat = sort.groups.flat();
    if (people.has(sort.participant) || flat.length !== cards.length ||
        new Set(flat).size !== cards.length || flat.some(card => !cards.includes(card))) {
      throw new Error("Each participant must sort each card once");
    }
    people.add(sort.participant);
  }
  for (let i = 0; i < cards.length; i++) {
    for (let j = i + 1; j < cards.length; j++) {
      const together = study.sorts.filter(sort =>
        sort.groups.some(group => group.includes(cards[i]) && group.includes(cards[j]))).length;
      counts.push({ pair: [cards[i], cards[j]], together, total: people.size });
    }
  }
  return counts;
}
function treeResults(study) {
  const results = {};
  const seen = new Set();
  for (const attempt of study.attempts) {
    const { participant, tree, task, first, final } = attempt;
    const branches = study.trees[tree];
    const target = study.targets[task];
    const key = JSON.stringify([participant, tree, task]);
    const targetBranch = branches && Object.keys(branches).find(b => branches[b].includes(target));
    if (seen.has(key) || !target || !targetBranch || !Object.hasOwn(branches, first) ||
        (final !== null && !Object.values(branches).flat().includes(final))) {
      throw new Error("Invalid tree attempt");
    }
    seen.add(key);
    const group = results[tree] ??= {};
    const counts = group[task] ??= { attempts: 0, correctFinal: 0, correctFirst: 0, noFinal: 0 };
    counts.attempts++;
    if (final === target) counts.correctFinal++;
    if (first === targetBranch) counts.correctFirst++;
    if (final === null) counts.noFinal++;
  }
  return results;
}
if (require.main === module) {
  console.log("Fictional card-sort pairs grouped together by every participant");
  console.log(cooccurrence(data).filter(p => p.together === p.total));
  console.log("Fictional tree-test counts");
  console.log(JSON.stringify(treeResults(data), null, 2));
}
module.exports = { cooccurrence, treeResults };
