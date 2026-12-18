/* Local study curriculum and evidence journal. */
(function (root, factory) {
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.AnimationPath = api;
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  const modules = [
    ['Motion foundations', [1,2,3,15,20,25,26,43,72,79,120,123], 'time_remap_preview.html', 'Animate a bouncing object at two speeds and compare delivery rates. Retime the cast and locate its release. Compare fast-motion treatments and loop velocity.', ['Show readable anticipation and contact.', 'Explain spacing, arcs and rotation choices.', 'Compare playback rates and retimed cues.']],
    ['Drawing and stop motion', [4,13,23,45,49,70,77,81,115], 'fish_lure_performance.html', 'Time a fish leap on ones and twos. Compare the same beat across material techniques and revise a fish acting performance.', ['Keep pivots and attachments registered.', 'Use a breakdown to clarify the turn.', 'Review exposure and any drawing swaps.']],
    ['Rigs and deformation', [5,22,24,54,56,57,62,63,69,95,102,103,104,107,116,117,118,119,124], 'dual_quaternion_preview.html', 'Pose an IK limb and transfer a pose between different rest axes. Compare skinning, weight smoothing and angular velocity continuity. Inspect procedural fish rotation feedback and volume-preserving deformation.', ['Demonstrate joint limits and pole control.', 'Inspect weights and corrective deformation.', 'Verify contact after retargeting.']],
    ['Locomotion and balance', [14,27,38,39,53,55,64,76,84,90,91,92,112,113,114,122,129,130,131], 'walk_foot_lock_preview.html', 'Study a moving-platform walk, blend directional gaits, correct heel and toe contact and solve two planted feet with knee limits. Compare four-legged footfalls and blocked root motion. Bake the correction onto a rig.', ['Identify heel, flat and toe contact.', 'Show a stable root and weight transfer.', 'Explain conflicting reach and knee limits in double support.']],
    ['Acting and dialogue', [12,31,34,47,78,93,105,125], 'dialogue_alignment_preview.html', 'Stage a fishing cast with a clear intention and a short spoken beat. Compare two intentions for a net handoff and edit speech cues against a waveform.', ['Show a readable thought before the action.', 'Align key mouth shapes with audio.', 'Review expression and gesture together.']],
    ['Production pipeline', [6,10,30,32,33,35,68,80,85,86,94,96,127], 'curve_editor_preview.html', 'Prepare a short Blender clip, clean its keys and inspect an export. Compare curve tangents and recorded motion with the source. Extract and reapply a root trajectory.', ['Keep source and edited actions available.', 'Compare reduced motion against the source.', 'Check timing and transforms after export.']],
    ['Procedural animation', [8,16,28,29,40,46,52,58,67,74,106,109,110,111,128], 'root_motion_runtime_preview.html', 'Blend locomotion with a procedural offset, test velocity continuity, edit a planted foot path and compare motion database searches. Apply root motion against a wall.', ['Show transition continuity and event timing.', 'Check offsets against a fresh base pose.', 'Explain motion matching costs and contact reconciliation.']],
    ['Camera and staging', [9,37,50,60,75,83,98,121,126], 'camera_shake_preview.html', 'Block a scene with two subjects and cut between two views. Compare title timing, path orientation, hand visibility and reduced camera motion.', ['Keep the focal action readable.', 'Check screen direction and silhouettes.', 'Review parallax and continuity across the cut.']],
    ['Physics and effects', [21,36,42,44,71,87,89], 'rope_preview.html', 'Animate a splash and compare a simulated rebound with a hand-timed version. Inspect the liquid and rope studies.', ['Explain the effect of restitution on rebound.', 'Check secondary motion and settling.', 'Match the effect to the impact frame.']],
    ['Roblox runtime', [7,19,51,61,82,99,100,101,132,133], 'fish_drawings_preview.html', 'Inspect a Drift Isles fish clip in Studio and document playback behavior. Compare its skeleton with a separate Blender surface review. Test track blending, markers and stop fades.', ['Check bone motion in the intended rig.', 'Observe looping and runtime transitions.', 'Record ownership and performance considerations.']],
    ['Interface motion', [41], 'ui_preview.html', 'Animate a menu opening and closing with a reduced-motion option.', ['Keep interaction feedback immediate.', 'Provide a reduced-motion path.', 'Check interruption and final state.']],
    ['Complete shot and review', [11,17,18,48,59,65,66,73,88,97,108], 'flipbook_preview.html', 'Draw a short flipbook, then finish a fish leap shot with sound and audit the study materials.', ['Deliver a readable shot with synchronized sound.', 'Document a specific revision and its result.', 'Complete the assessment and identify the next study.']]
  ].map(([title, sections, link, task, checks], i) => ({id: 'm' + (i + 1), title, sections, link, task, checks}));
  const states = ['unreviewed', 'revise', 'demonstrated'];
  function create() { return {version: 1, reviews: {}}; }
  function normalize(value) {
    if (!value || value.version !== 1 || !value.reviews || typeof value.reviews !== 'object' || Array.isArray(value.reviews)) throw Error('Unsupported journal format.');
    const result = create();
    for (const m of modules) for (let i = 0; i < m.checks.length; i++) {
      const key = m.id + ':' + i, r = value.reviews[key];
      if (r && states.includes(r.state) && typeof r.note === 'string') {
        const note = r.note.slice(0, 4000);
        result.reviews[key] = {state: r.state === 'demonstrated' && !note.trim() ? 'unreviewed' : r.state, note};
      }
    }
    return result;
  }
  function review(journal, id, index, state, note) {
    const m = modules.find(x => x.id === id);
    if (!m || !Number.isInteger(index) || index < 0 || index >= m.checks.length || !states.includes(state) || typeof note !== 'string') throw Error('Invalid review.');
    if (state === 'demonstrated' && !note.trim()) throw Error('Record evidence before marking demonstrated.');
    const next = normalize(journal);
    next.reviews[id + ':' + index] = {state, note: note.slice(0, 4000)};
    return next;
  }
  function summary(journal) {
    const counts = {unreviewed: 0, revise: 0, demonstrated: 0, total: 0};
    const clean = normalize(journal);
    for (const m of modules) m.checks.forEach((_, i) => {
      const r = clean.reviews[m.id + ':' + i];
      counts[r ? r.state : 'unreviewed']++; counts.total++;
    });
    return counts;
  }
  return {modules, states, create, normalize, review, summary};
});
