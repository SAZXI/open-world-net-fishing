(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.StoryReading = api;
})(globalThis, function () {
  // Episode 15 dialogue from StoryEpisodesConfig, used for layout practice.
  const lines = Object.freeze([
    { speaker: "Brisk", role: "Ice Fisher", text: "Whoa there—drift ice closes faster than pride around Icebreak Strait. Listen to your partner when he says veer port." },
    { speaker: "Nori", role: "Drifter", text: "I'm not waiting on another tide, Knots! If the Glowtide's thinning near the Deep Reef, playing safe just leaves us behind!" },
    { speaker: "Nori", role: "Drifter", text: "...Fine! Wrap your own rope around the cleat then. If you only care about staying safe, maybe I'll scout ahead alone!" },
    { speaker: "Brisk", role: "Ice Fisher", text: "Give the cold wind an hour to settle, lad. She rushes because she's scared of losing what's left—and you hold fast for the same reason." },
  ].map(Object.freeze));
  function create() { return { index: 0, phase: "reading", layout: "compact", size: "normal" }; }
  function transition(s, action) {
    switch (action.type) {
      case "layout":
        return ["compact", "reading"].includes(action.value) ? { ...s, layout: action.value } : s;
      case "size":
        return ["normal", "large", "larger"].includes(action.value) ? { ...s, size: action.value } : s;
      case "next":
        if (s.phase !== "reading") return s;
        return s.index < lines.length - 1 ? { ...s, index: s.index + 1 } : { ...s, phase: "complete" };
      case "previous":
        return s.phase === "reading" && s.index > 0 ? { ...s, index: s.index - 1 } : s;
      case "skip":
        return s.phase === "reading" ? { ...s, phase: "confirmSkip" } : s;
      case "cancel":
        return s.phase === "confirmSkip" ? { ...s, phase: "reading" } : s;
      case "confirmSkip":
        return s.phase === "confirmSkip" ? { ...s, phase: "skipped" } : s;
      case "replay":
        return ["complete", "skipped"].includes(s.phase) ? { ...s, index: 0, phase: "reading" } : s;
      default: return s;
    }
  }
  return { lines, create, transition };
});
