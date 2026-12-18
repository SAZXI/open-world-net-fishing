// Review declared cue content under a simulated set of available channels.
// This checks a design specification, not actual human perception.
function reviewCue(required, cues, available, deadlineMs) {
  if (!Array.isArray(required) || !required.length || !required.every(x => typeof x === "string") ||
      !Array.isArray(cues) || !Array.isArray(available) || !Number.isFinite(deadlineMs) || deadlineMs < 0) {
    throw new RangeError("Provide required information, cues, channels and a deadline.");
  }
  for (const cue of cues) {
    if (!cue || typeof cue.channel !== "string" || !Array.isArray(cue.information) ||
        !cue.information.every(x => typeof x === "string") || !Number.isFinite(cue.atMs) || cue.atMs < 0) {
      throw new RangeError("Each cue needs a channel, information and nonnegative time.");
    }
  }
  const usable = cues.filter(c => available.includes(c.channel) && c.atMs <= deadlineMs);
  const information = new Set(usable.flatMap(c => c.information));
  const missing = [...new Set(required)].filter(item => !information.has(item));
  return { missing, channels: [...new Set(usable.map(c => c.channel))],
    hapticOnly: usable.length > 0 && usable.every(c => c.channel === "haptic") };
}
const example = {
  required: ["net ready", "haul action"],
  cues: [
    { channel: "color", information: ["net ready"], atMs: 0 },
    { channel: "visual-text", information: ["net ready", "haul action"], atMs: 0 },
    { channel: "audio", information: ["net ready"], atMs: 30 },
    { channel: "haptic", information: ["net ready"], atMs: 30 },
    { channel: "narration", information: ["net ready", "haul action"], atMs: 400 },
  ],
};
if (require.main === module) {
  for (const [name, channels] of Object.entries({
    "sound off": ["visual-text", "color"],
    "no visual cues": ["audio", "narration"],
    "haptics only": ["haptic"],
  })) console.log(name, reviewCue(example.required, example.cues, channels, 1000));
}
module.exports = { reviewCue, example };
