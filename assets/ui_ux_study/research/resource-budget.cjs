// Illustrative transfer model. Values are inputs, not measured energy or emissions.
function estimate({ sessions, assetBytes, cacheHitRate, updatesPerSession, bytesPerUpdate }) {
  for (const n of [sessions, assetBytes, updatesPerSession, bytesPerUpdate]) {
    if (!Number.isFinite(n) || n < 0) throw new RangeError("Counts and sizes must be finite and nonnegative.");
  }
  if (!Number.isFinite(cacheHitRate) || cacheHitRate < 0 || cacheHitRate > 1) throw new RangeError("Cache hit rate must be between 0 and 1.");
  const assets = sessions * (1 - cacheHitRate) * assetBytes;
  const updates = sessions * updatesPerSession * bytesPerUpdate;
  return { assets, updates, total: assets + updates };
}
if (require.main === module) {
  const common = { sessions: 1000, cacheHitRate: 0.75, bytesPerUpdate: 120 };
  for (const [name, inputs] of Object.entries({
    animated: { ...common, assetBytes: 500000, updatesPerSession: 600 },
    restrained: { ...common, assetBytes: 200000, updatesPerSession: 120 },
  })) console.log(name, estimate(inputs));
}
module.exports = { estimate };
