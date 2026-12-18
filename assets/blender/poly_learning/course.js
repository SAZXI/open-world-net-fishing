'use strict';

const lessons = [
  ['Rock silhouettes','rock_lesson.png','rock_lesson.blend',[
    'Add an icosphere with two subdivisions. Duplicate it and scale the copies into tall and wide forms.',
    'Apply scale. In Edit Mode flatten the base and move a few vertices to break symmetry. Shade Flat.',
    'Stack two flattened forms for a layered rock. Inspect all three from the side and above.'
  ],'What changes the outline most directly?',['A different light','Moving the mesh vertices','A brighter material'],1,'Vertex positions define the silhouette. Lighting changes how the surface reads.'],
  ['Hard-surface crate','crate_lesson.png','crate_lesson.blend',[
    'Make a plank from a cube. Set its dimensions to 2.06 × 0.10 × 0.26 and apply scale.',
    'Add a one-segment Bevel modifier with width 0.018. Duplicate planks into walls and add corner posts.',
    'Add a rim and diagonal brace. Compare a dark wall color with a lighter frame.'
  ],'Why apply nonuniform scale before beveling?',['To make bevel widths consistent','To add more materials','To unwrap automatically'],0,'Nonuniform object scale can stretch the bevel width along different axes.'],
  ['Curved buoy','buoy_lesson.png','buoy_lesson.blend',[
    'Add a 12-vertex circle. Fill it and extrude successive sections upward, scaling each section.',
    'Widen the float in the middle and narrow it at the top. Add a collar, mast and daymark.',
    'Use a contrasting stripe. Compare a six-sided copy from above with the 12-sided version.'
  ],'Where do extra radial segments help most?',['On a flat cap','Along the curved outline','Inside an invisible surface'],1,'Segments around the curve affect its visible outline.'],
  ['Organic palm','palm_lesson.png','palm_lesson.blend',[
    'Extrude a circular trunk upward in sections. Taper and shift each section to make a gradual bend.',
    'Build a curved leaf with a raised center ridge. Add thickness and inspect its underside.',
    'Duplicate the leaf around the crown. Vary rotation and scale, then inspect the skyline.'
  ],'How do you make a gentle trunk bend?',['Move only the top vertex','Shift successive cross sections','Smooth every face'],1,'A sequence of shifted sections gives you control over the curve.'],
  ['Shoreline composition','cove_clear.png','cove_composition.blend',[
    'Compare the clear and crowded layouts by toggling the two route collections.',
    'Move the rocks to frame a route from water to crate. Keep the palm readable as a landmark.',
    'Orbit to player height. Explain which overlaps help or obscure the route.'
  ],'What is negative space useful for?',['Keeping a route readable','Increasing triangle count','Hiding all landmarks'],0,'Open areas give focal points and routes room to read.'],
  ['Rigged fish','fish_lesson.png','fish_lesson.blend',[
    'Sketch a fish from the side and top. Build body sections that taper toward the tail.',
    'Add solid fins and layered eyes. Assign distinct back, flank and belly colors.',
    'Inspect the three spine bones in Pose Mode. Bend the tail and check for pinching.'
  ],'Where should rigid eye vertices be weighted?',['Across the tail bones','Fully to the head bone','Equally to every bone'],1,'A full head-bone weight keeps the eye rigid as the body bends.'],
  ['Lighting and value','lighting_balanced.png','lighting_lesson.blend',[
    'Render the balanced buoy, then rotate the Sun and compare the facets and shadows.',
    'Restore the light. Bring the buoy and background to similar lightness and compare readability.',
    'Use a grayscale comparison to judge value separation. Change one variable at a time.'
  ],'Two colors can disappear into each other in grayscale when they have…',['Similar values','Different hues','Different names'],0,'Hue contrast alone may not separate shapes when their lightness is similar.'],
  ['Procedural net','net_comparison.png','net_lesson.blend',[
    'Arrange circular rows from a small raised center to a wide rim. Offset alternating rows.',
    'Connect points to neighboring points on the next row. Give the strands thickness and add rim weights.',
    'Compare the two studies. Change sector and band counts in a copy of the generator and measure triangles.'
  ],'What raises the net’s geometry cost quickly?',['More strands and tube sides','A different object name','Moving the camera'],0,'Repeated strands multiply the cost of each tube segment.'],
  ['Hollow rowboat','rowboat_lesson.png','rowboat_lesson.blend',[
    'Sketch bow, stern, keel and rim in top and side views. Build successive U-shaped hull sections.',
    'Connect inner and outer surfaces at the rim and ends. Add a transom, rails and seats.',
    'Inspect the cockpit from above and below. Consider how simple colliders could preserve its opening.'
  ],'Why inspect collision for a hollow boat?',['A convex collider can fill the opening','Color determines buoyancy','A bevel sets steering'],0,'A convex representation can close the cockpit even when the visual mesh is hollow.'],
  ['Swimming animation','fish_swim_poses.png','fish_swim_lesson.blend',[
    'Play the 32-frame loop and inspect the keys on the three spine bones.',
    'Compare frames 1, 9, 17 and 25. Notice how the tail follows the middle with a delay.',
    'In a copy change the tail amplitude. Check the closing key at frame 33 against frame 1.'
  ],'Why is the closing key at frame 33?',['To repeat frame 1 during playback','To close a 32-frame loop','To add a bone'],1,'Playback ends at 32, so the matching key at 33 closes the loop without duplicating the first frame.'],
  ['Modular dock','dock_kit.png','dock_kit_lesson.blend',[
    'Switch to the Dock kit pieces scene. Inspect the straight, corner and end footprints.',
    'Use Alt+D to create linked duplicates. Rotate by 90 degrees and align them to the grid.',
    'Inspect the seams and underside. Extend the assembled dock with one straight piece.'
  ],'What does a linked duplicate share?',['Mesh data','Every object transform','The camera position'],0,'Linked duplicates share geometry while each object can have its own transform.'],
  ['Palette UVs','buoy_palette_render.png','buoy_palette_lesson.blend',[
    'Inspect the packed palette image and select a face in Edit Mode. Open the UV Editor.',
    'Observe how all corners of the face map to one swatch center. Move them to another swatch in a copy.',
    'Compare this with a normal unwrap. Use UV islands with area for painted details and gradients.'
  ],'When is a single UV point per face useful?',['For a flat palette color','For a painted gradient','For changing the silhouette'],0,'A collapsed UV point samples one swatch and cannot describe a painted surface area.'],
  ['Normal baking','plank_bake_comparison.png','plank_bake_lesson.blend',[
    'Inspect the High detail source scene and the two low-poly planks in the main scene.',
    'In a copy unwrap the low mesh, add a Non-Color image node and bake Normal with Selected to Active in Cycles.',
    'Connect the image through a Normal Map node. Inspect seams and compare the outline with the plain plank.'
  ],'What can a normal map change?',['The outer silhouette','The lighting response','The collision shape'],1,'Normal maps change shading. Silhouette and collision require appropriate geometry.'],
  ['Export and review','buoy_lesson.png','buoy_lesson.blend',[
    'Select only the buoy pieces and check scale, origin and face orientation.',
    'Export selected meshes as FBX with forward -Z and up Y for the study. Compare the reimport with the source.',
    'In a separate Studio test place, check size, facing, color and collision against a known-size Part.'
  ],'What proves the Studio import looks correct?',['A Blender render alone','Inspecting the imported mesh in Studio','A successful file save'],1,'A local export check cannot establish the target engine’s appearance or collision.']
];

if (typeof module !== 'undefined' && module.exports) module.exports = lessons;

if (typeof document !== 'undefined') {
  const key = 'drift-isles-poly-course-v1';
  let state = {done:{}, quiz:{}, notes:{}};
  let storageAvailable = true;
  try { const saved = JSON.parse(localStorage.getItem(key) || 'null'); if (saved) state = {...state, ...saved}; }
  catch (_) { storageAvailable = false; }
  let current = 0;
  const el = (tag, text, cls) => { const n = document.createElement(tag); if (text) n.textContent = text; if (cls) n.className = cls; return n; };
  const save = () => { try { localStorage.setItem(key, JSON.stringify(state)); } catch (_) { storageAvailable = false; } };
  const link = (label, path) => { const a = el('a', label); a.href = path; return a; };
  const completed = i => Boolean(state.done[i] && state.quiz[i]);
  function navigation() {
    const nav = document.getElementById('nav'); nav.replaceChildren();
    lessons.forEach((lesson, i) => {
      const b = el('button', `${completed(i) ? '✓ ' : ''}${i+1}. ${lesson[0]}`);
      b.setAttribute('aria-current', String(i === current));
      b.onclick = () => { location.hash = String(i+1); };
      nav.append(b);
    });
    const count = lessons.filter((_, i) => completed(i)).length;
    document.getElementById('progress').max = lessons.length;
    document.getElementById('progress').value = count;
    document.getElementById('progressText').textContent = `${count} of ${lessons.length} checked${storageAvailable ? '' : ' · storage unavailable'}`;
  }
  function show() {
    navigation();
    const root = document.getElementById('lesson'); root.replaceChildren();
    const [title, image, blend, steps, question, options, answer, why] = lessons[current];
    root.append(el('div', `Lesson ${current+1} of ${lessons.length}`, 'eyebrow'), el('h2', title));
    const img = el('img', '', 'hero'); img.src = image; img.alt = `${title} study preview`; root.append(img);
    const links = el('div', '', 'links'); links.append(link('Blender study file', blend), link('Full workbook', '../../../myrobloxgame/docs/06_References/Low Poly Design Learning Workbook.md')); root.append(links);
    root.append(el('p', 'Open the study file from Blender using File → Open.', 'muted'));
    const task = el('section', '', 'panel'); task.append(el('h3', 'Build and inspect'));
    const list = el('ol'); steps.forEach(s => list.append(el('li', s))); task.append(list);
    const check = el('input'); check.type = 'checkbox'; check.checked = Boolean(state.done[current]);
    const label = el('label'); label.append(check, document.createTextNode(' I completed the practical exercise.'));
    check.onchange = () => { state.done[current] = check.checked; save(); navigation(); }; task.append(label); root.append(task);
    const quiz = el('section', '', 'panel'); quiz.append(el('h3', 'Knowledge check'), el('p', question));
    const answers = el('div', '', 'answers'); const feedback = el('p', state.quiz[current] ? why : '', 'feedback');
    options.forEach((option, i) => {
      const b = el('button', option); if (state.quiz[current] && i === answer) b.classList.add('correct');
      b.onclick = () => {
        answers.querySelectorAll('button').forEach(x => x.classList.remove('correct','wrong'));
        b.classList.add(i === answer ? 'correct' : 'wrong');
        feedback.textContent = i === answer ? why : 'Try again. Consider the modeling step described above.';
        if (i === answer) { state.quiz[current] = true; save(); navigation(); }
      }; answers.append(b);
    });
    quiz.append(answers, feedback); root.append(quiz);
    const notes = el('section', '', 'panel'); notes.append(el('h3', 'Practice notes'));
    const area = el('textarea'); area.placeholder = 'What did you change? What did you notice?'; area.value = state.notes[current] || '';
    area.setAttribute('aria-label', 'Practice notes'); area.oninput = () => { state.notes[current] = area.value; save(); }; notes.append(area); root.append(notes);
    if (current === lessons.length-1) {
      const capstone = el('section', '', 'panel');
      capstone.append(el('h3', 'Capstone · Design a fishing cove'));
      capstone.append(el('p', 'Choose your own reference and build a shoreline with a clear route, a landmark, three rock silhouettes, a modular dock and a fish.'));
      const rubric = el('ul');
      ['Review silhouette and route from player height and above.',
       'Check closed geometry, dock seams, color values and fish deformation.',
       'Record triangle counts and explain one simplification.',
       'Compare an exported prop in Studio with a known-size Part.'].forEach(s => rubric.append(el('li', s)));
      capstone.append(rubric, el('p', 'Score each area in the workbook from 0 to 2 using your own evidence. Save a before-and-after view.'));
      capstone.append(link('Read the full capstone rubric', '../../../myrobloxgame/docs/06_References/Low Poly Design Learning Workbook.md'));
      root.append(capstone);
    }
    const controls = el('div', '', 'controls');
    const prev = el('button', 'Previous'); prev.disabled = current === 0; prev.onclick = () => { location.hash = String(current); };
    const next = el('button', 'Next lesson'); next.disabled = current === lessons.length-1; next.onclick = () => { location.hash = String(current+2); };
    controls.append(prev, next); root.append(controls);
  }
  function route() { const n = Number(location.hash.slice(1)); current = Number.isInteger(n) && n >= 1 && n <= lessons.length ? n-1 : 0; show(); }
  window.addEventListener('hashchange', route); route();
}
