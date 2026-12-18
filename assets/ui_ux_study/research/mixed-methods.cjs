// Fictional study. Interviews deliberately sample a subset of participants.
const participants = [
  { id: 'P01', experience: 'new' }, { id: 'P02', experience: 'new' },
  { id: 'P03', experience: 'new' }, { id: 'P04', experience: 'new' },
  { id: 'P05', experience: 'new' }, { id: 'P06', experience: 'new' },
  { id: 'P07', experience: 'experienced' }, { id: 'P08', experience: 'experienced' },
  { id: 'P09', experience: 'experienced' }, { id: 'P10', experience: 'experienced' },
  { id: 'P11', experience: 'experienced' }, { id: 'P12', experience: 'experienced' },
];
const outcomes = ['independent', 'assisted', 'failed', 'unknown'];
const results = [
  ...['independent', 'assisted', 'failed', 'independent', 'unknown', 'assisted',
      'independent', 'independent', 'independent', 'independent', 'independent', 'independent']
    .map((outcome, i) => ({ id: participants[i].id, task: 'find-requirement', outcome })),
  ...['independent', 'independent', 'assisted', 'independent', 'failed', 'independent',
      'independent', 'independent', 'independent', 'independent', 'independent', 'unknown']
    .map((outcome, i) => ({ id: participants[i].id, task: 'explain-consumption', outcome })),
];
const interviews = [
  { id: 'P02', task: 'find-requirement', code: 'label ambiguity', quote: 'I thought the reward was the requirement.' },
  { id: 'P03', task: 'find-requirement', code: 'label ambiguity', quote: 'I needed help finding the count.' },
  { id: 'P04', task: 'find-requirement', code: 'guessing', quote: 'I clicked it, but I was guessing.' },
  { id: 'P06', task: 'explain-consumption', code: 'selection uncertainty', quote: 'I could see the count, but which fish would go?' },
  { id: 'P08', task: 'explain-consumption', code: 'selection uncertainty', quote: 'I think the cheapest fish goes, but I was not sure.' },
  { id: 'P10', task: 'find-requirement', code: 'familiar placement', quote: 'I knew where the count usually appears.' },
];
function jointDisplay(people, observations, notes) {
  const persons = new Map();
  for (const p of people) {
    if (!p.id || persons.has(p.id) || !p.experience) throw new Error('Invalid participant');
    persons.set(p.id, p);
  }
  const byKey = new Map(), groups = new Map();
  for (const r of observations) {
    const key = JSON.stringify([r.id, r.task]);
    if (!persons.has(r.id) || !r.task || !outcomes.includes(r.outcome) || byKey.has(key)) throw new Error('Invalid observation');
    byKey.set(key, r);
    const experience = persons.get(r.id).experience;
    const groupKey = JSON.stringify([r.task, experience]);
    if (!groups.has(groupKey)) groups.set(groupKey, { task: r.task, experience, counts: Object.fromEntries(outcomes.map(o => [o, 0])), notes: [] });
    groups.get(groupKey).counts[r.outcome]++;
  }
  for (const n of notes) {
    const r = byKey.get(JSON.stringify([n.id, n.task]));
    if (!r || !n.code || !n.quote) throw new Error('Unlinked interview');
    groups.get(JSON.stringify([n.task, persons.get(n.id).experience])).notes.push({ ...n, outcome: r.outcome });
  }
  return [...groups.values()].map(g => ({ ...g,
    enrolled: Object.values(g.counts).reduce((a, b) => a + b, 0),
    observed: g.counts.independent + g.counts.assisted + g.counts.failed }));
}
if (require.main === module) console.log(JSON.stringify(jointDisplay(participants, results, interviews), null, 2));
module.exports = { participants, results, interviews, jointDisplay };
