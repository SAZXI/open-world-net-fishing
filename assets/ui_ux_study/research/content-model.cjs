// Fictional destination catalog. Stable IDs identify content across entry paths.
const records = [
  { id: 'reef', title: 'Coral Reef', areas: ['coast'], activities: ['fishing', 'exploring'], terms: ['coral garden'] },
  { id: 'bay', title: 'Harbor Bay', areas: ['coast'], activities: ['trading', 'fishing'], terms: ['market harbor'] },
  { id: 'lake', title: 'Pine Lake', areas: ['inland'], activities: ['fishing', 'exploring'], terms: ['forest lake'] },
  { id: 'port', title: 'Mountain Port', areas: ['inland'], activities: ['trading'], terms: ['hill market'] },
];
const categories = {
  coast: { label: 'Coastal places', ids: ['reef', 'bay'] },
  inland: { label: 'Inland places', ids: ['lake', 'port'] },
  fishing: { label: 'Fishing spots', ids: ['reef', 'bay', 'lake'] },
  trading: { label: 'Trading places', ids: ['bay', 'port'] },
};
const allowed = { areas: ['coast', 'inland'], activities: ['fishing', 'exploring', 'trading'] };
const normalize = s => s.toLowerCase().trim().replace(/\s+/g, ' ');
function browse({ category = null, areas = [], activities = [], query = '' } = {}) {
  if (category !== null && !Object.hasOwn(categories, category)) throw new Error('Unknown category');
  for (const [key, values] of Object.entries({ areas, activities })) {
    if (!Array.isArray(values) || values.some(v => !allowed[key].includes(v))) throw new Error('Unknown facet');
  }
  if (typeof query !== 'string') throw new Error('Invalid query');
  const words = normalize(query).split(' ').filter(Boolean);
  return records.filter(r => {
    if (category && !categories[category].ids.includes(r.id)) return false;
    if (areas.length && !areas.some(a => r.areas.includes(a))) return false;
    if (activities.length && !activities.some(a => r.activities.includes(a))) return false;
    const searchable = normalize([r.title, ...r.terms].join(' '));
    return words.every(w => searchable.includes(w));
  });
}
function breadcrumb(id, entryCategory = null) {
  const record = records.find(r => r.id === id);
  if (!record) throw new Error('Unknown destination');
  if (entryCategory !== null && (!Object.hasOwn(categories, entryCategory) || !categories[entryCategory].ids.includes(id))) {
    throw new Error('Invalid entry path');
  }
  return ['Destinations', ...(entryCategory ? [categories[entryCategory].label] : []), record.title];
}
if (require.main === module) {
  console.log('Coastal fishing:', browse({ areas: ['coast'], activities: ['fishing'] }).map(r => r.title));
  console.log('Shared destination:', breadcrumb('bay', 'trading'), breadcrumb('bay', 'coast'));
  console.log('Alias search:', browse({ query: 'market harbor' }).map(r => r.title));
}
module.exports = { browse, breadcrumb };
