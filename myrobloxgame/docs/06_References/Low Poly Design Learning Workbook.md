---
title: Low Poly Design Learning Workbook
status: active
area: references
updated: 2026-12-17
tags: [reference, low-poly, blender, learning]
---

# Low-poly design learning workbook

For a browsable version with previews, practice notes and knowledge checks, open the [interactive course](../../../assets/blender/poly_learning/course.html). Progress is stored locally in the browser when storage is available. The checkboxes record your own practice status.

Practice in a separate Blender file. Use a small object from Drift Isles for each exercise. Save versions as you go and inspect every model from the front, side, top and a three-quarter view. Keep the original reference beside the viewport.

## 1. Shapes and visual design

Low-poly design combines simplified geometry with intentional shape, color and lighting. A polygon is a face. A mesh is made of vertices, edges and faces. A quad has four corners and a triangle has three. Game renderers ultimately draw triangles, so count triangles as well as faces. Topology describes how the faces connect.

Start with a silhouette that identifies the object when filled entirely black. Large masses establish the object, medium forms describe its parts, and small details provide accents. Compare height, width and depth against the reference. Rounded forms feel soft, angular forms feel sharp, and rectangular forms suggest construction. Use these deliberately and consistently.

Exercise: sketch three different dock rocks as black silhouettes. Make one tall, one wide and one layered. Model each with a different outline. Check that each reads without color.

## 2. Blender navigation and editing

Use the middle mouse button to orbit, Shift+middle mouse to pan and the wheel to zoom. Numpad 1, 3 and 7 show front, side and top. Numpad 5 toggles perspective and orthographic views. Home frames the scene. The numpad shortcuts can also be found in the View menu.

Tab switches Object and Edit Mode. In Edit Mode use 1, 2 and 3 on the number row for vertex, edge and face selection. G moves, R rotates and S scales. Press X, Y or Z after a transform to constrain it, then type a number and Enter. E extrudes, I insets, Ctrl+R cuts a loop and Ctrl+B bevels. F fills a suitable boundary. M opens merge options. Use F3 to search for commands.

Exercise: add a cube with F3, enter Edit Mode, select its top face, inset it and extrude it upward. Scale the top smaller. Orbit around it and identify the original face and the new side faces. Undo and repeat without looking at the instructions.

## 3. Build a rock

Add an icosphere with F3. Immediately open Adjust Last Operation with F9 and set subdivisions to 1 or 2. Scale it wider on X and flatter on Z. Apply scale with Ctrl+A → Scale in Object Mode. In Edit Mode move a few vertices to break symmetry. Select the bottom vertices in an orthographic view with X-ray enabled and flatten them with S, Z, 0. Disable X-ray. Use Shade Flat and give it a muted material.

Duplicate the rock, change its shape in Edit Mode and rotate it. Arrange a large anchor rock, two medium rocks and a small accent. Inspect the cluster at the intended viewing distance. Check for floating pieces and obvious repetition.

### Worked example

Open [rock_lesson.blend](../../../assets/blender/poly_learning/rock_lesson.blend) and compare it with the [render](../../../assets/blender/poly_learning/rock_lesson.png). The tall and wide rocks use the same starting topology. Changing the width and height changes their silhouettes. The layered example uses two intersecting flattened forms with a slight tilt and a lighter upper color. Each form has 80 triangles. These are study meshes, and the layered pieces remain separate shells.

Try this manually on a new file. Add an icosphere with subdivisions set to 2. In Object Mode scale it with S, Z, 2, then Enter. Duplicate with Shift+D and move the copy along X. On the copy, scale Z by 0.4 and X by 1.5. Apply scale on each object. In Edit Mode use X-ray and box-select the bottom vertices, then S, Z, 0 to flatten them. Move the object up until its base meets the grid. Use Shade Flat and orbit both models.

Compare your result with the example. Are the silhouettes distinct from the front and side? Does either rock balance on a point? Does the facet pattern distract from the overall shape? Move a few selected vertices in Edit Mode to answer the last question. The [generator](../../../assets/blender/poly_learning/build_rock_lesson.py) shows one reproducible way to build the examples.

## 4. Topology and shading

Prefer clean connected surfaces. Use quads where they help editing and bending. Triangles are useful on flat or intentionally faceted surfaces. An n-gon has more than four sides and may triangulate unpredictably when nonplanar. Inspect it before export. For a bending mesh, add loops around joints and test the deformation.

Face orientation matters. Enable Face Orientation in viewport overlays and inspect unexpected backfaces. In Edit Mode select all and use Shift+N to recalculate outside on suitable closed meshes. Use Select Non-Manifold to find open boundaries on meshes intended to be closed. Flat shading displays face planes. Smooth shading interpolates normals across faces and can make coarse forms appear rounded.

Exercise: duplicate a rock and compare flat and smooth shading. Add a bevel to a crate and compare its highlight with an unbeveled copy. Inspect at game distance.

## 5. Hard-surface modeling

Build a fishing crate from a cube. Scale it to the desired proportions and apply scale. In Edit Mode inset the top and extrude inward to create a recess. Add separate rim boards using cubes. Bevel exposed edges with Ctrl+B or a Bevel modifier. Keep the bevel width small relative to each board. Use a few contrasting boards to suggest construction.

Modifiers change geometry procedurally. Mirror builds symmetric halves around the origin. Array repeats a part. Solidify adds thickness to a surface. Bevel creates chamfers. Decimate reduces geometry and can change the silhouette. Inspect the result and retain an editable source before applying modifiers.

Exercise: make a dock post with a beveled cap and two rope bands. Duplicate it into a short dock section. Check the spacing and proportions from player height.

## 6. Organic modeling

For a fish, start with a side reference and a top reference. Build a series of cross sections from head to tail, using face extrusion and scaling. Keep the widest body region forward of the tail. Pinch the tail base and flare the tail fin. Give fins thickness and sweep paired fins outward. Add eyes as small layered forms and a mouth crease or recess.

For a palm, shape a tapered trunk from successive rings. Bend the trunk gradually. Build a frond from a central ridge and angled leaf sections, then duplicate and vary the fronds around the crown. Check the outline from below and from the side.

Exercise: make a fish silhouette using only the body and tail. Add fins and eyes after the silhouette reads. View it from above to check its width.

### Worked example — fishing supply crate

Open the [editable crate](../../../assets/blender/poly_learning/crate_lesson.blend) and [preview](../../../assets/blender/poly_learning/crate_lesson.png). Select a plank and inspect its Bevel modifier. Each board remains editable. The frame is lighter than the wall boards so the construction reads at a glance. The diagonal brace breaks up the repeated horizontal lines. The opening makes the object recognizable as a container.

Build a simpler version in a new file.

1. Add a cube. In the N panel set Dimensions to X 2.06, Y 0.10, Z 0.26. Apply Scale with Ctrl+A in Object Mode. Move it to Y -0.72 and Z 0.24.
2. Add a Bevel modifier. Set Amount to 0.018 and Segments to 1. Toggle the modifier to compare the edge highlight. Check that the chamfer stays narrow.
3. Duplicate the plank upward by 0.31 on Z three times. Duplicate the four planks across to Y 0.72. Keep a small gap between rows.
4. Add four posts with dimensions 0.18 × 0.18 × 1.44. Place them at X ±1.10, Y ±0.70, Z 0.72. Apply scale before beveling each post or duplicate a finished post.
5. Add the end walls, bottom boards and upper rim. Add a diagonal front board by rotating a long thin cube around Y. Adjust its ends to meet the posts.
6. Assign a darker wood color to the walls and a lighter color to the frame. Orbit the model and inspect the joints.

The dimensions are Blender study units. The example has 1,320 evaluated triangles across all boards, including bevels. For an optimization exercise, duplicate the file, remove bevels on hidden edges or simplify the base, then compare the outline and triangle count. The [generator](../../../assets/blender/poly_learning/build_crate_lesson.py) and [mesh checker](../../../assets/blender/poly_learning/check_lesson_meshes.py) are available for inspection. Separate boards intentionally intersect at joints.

Self-check — Why apply scale before beveling? Nonuniform object scale can distort the apparent bevel width. Why use one bevel segment? It produces a single visible chamfer with a small geometry cost. Why leave gaps between planks? They help distinguish the boards at the intended viewing distance.

### Worked example — rowboat hull

Open the [rowboat study](../../../assets/blender/poly_learning/rowboat_lesson.blend) and [preview](../../../assets/blender/poly_learning/rowboat_lesson.png). The hull uses seven cross sections with a wider middle and narrower bow. Its outer and inner surfaces connect at the rim and ends to give the sides thickness. A separate transom closes the stern. Seats and supports remain separate objects. The study totals 520 evaluated triangles.

Sketch a top view and side view first. Mark the bow, widest point, stern, keel and upper rim. In Blender, build a cross section with an outer U-shaped path and a matching inner path. Duplicate and reshape sections along the length, connecting corresponding edges. Close the ends and inspect face orientation. Add the stern panel, rim rails and seats. Check the hull from above and below.

The [generator](../../../assets/blender/poly_learning/build_rowboat_lesson.py) demonstrates the station coordinates and material assignments. The hull is hollow above the floor. For gameplay, inspect collision in Studio and test entering the boat. A single convex hull collider can fill the cockpit opening. The study has no buoyancy, steering or Studio collision test.

### Worked example — rigged reef fish

Open the [fish study](../../../assets/blender/poly_learning/fish_lesson.blend) and [rest preview](../../../assets/blender/poly_learning/fish_lesson.png). This generic study has 744 triangles. It uses 16 body sections, layered eyes, thick fins and a three-bone spine. It is independent of the production fish rigs.

1. Sketch the side silhouette, then draw a top view showing body width. Mark the widest point and the narrow tail base.
2. Build successive cross sections along the body. Widen toward the head, taper toward the tail and inspect the top view. Add a recessed mouth and small layered eyes.
3. Build the dorsal, tail and paired fins as thick shapes. Angle paired fins outward. Check that their roots meet the body.
4. In the study, select the armature and enter Pose Mode. Rotate the middle and tail bones around their local Z axes. Inspect the bend from above and the side.
5. Compare the [bent preview](../../../assets/blender/poly_learning/fish_bend.png) with the rest pose. Look for pinching, detached fins and eye movement. Clear the pose with Alt+R on the selected bones.

The [generator](../../../assets/blender/poly_learning/build_fish_lesson.py) builds the mesh and weights. The [pose check](../../../assets/blender/poly_learning/check_fish_pose.py) verifies normalized weights and rigid head attachment for the eyes, then renders a bent pose without changing the saved file. The study has no authored animation or Roblox import validation.

## 7. Color, materials and UVs

### Worked example — fishing marker buoy

Open the [buoy study](../../../assets/blender/poly_learning/buoy_lesson.blend) and its [preview](../../../assets/blender/poly_learning/buoy_lesson.png). The broad float is the main mass, the mast and daymark form the secondary silhouette, and the cream stripe is an accent. The model uses 12 sides around the float and 8 around the mast. Its origin is at the waterline. The four closed pieces total 320 triangles.

Build a version by hand in a new file.

1. Add a circle and set its vertex count to 12 in the last-operation panel. Enter Edit Mode, scale to radius 0.12 and move it to Z -0.55. Fill with F.
2. Extrude upward in short steps. Scale each new top face to widen the float toward radius 0.62, then narrow it toward radius 0.17 at the top. Use the side view to judge the profile. Keep the original bottom closed.
3. Add a short dark collar and an 8-sided mast. Place a wider daymark on top. Give each part real thickness and check face orientation.
4. Assign orange to the body, cream to one band and dark teal to the collar and mast. Inspect in grayscale and from a distance. Does the daymark still read?
5. Duplicate the model and compare a 6-sided float with the 12-sided version. Look at the outline from above and decide where the extra sides help.

The [generator](../../../assets/blender/poly_learning/build_buoy_lesson.py) constructs rings from height and radius values. The preview uses Blender material swatches. For Roblox, prepare supported vertex colors or a palette texture and verify the imported appearance in Studio. The study has not been imported into Studio.

Choose a small palette with a dominant color, a supporting color and a limited accent. Vary lightness to separate adjacent forms. Test in grayscale to see whether the important shapes remain readable. Reserve the brightest accents for focal details.

A material controls surface appearance. A texture is an image sampled by a material. UV coordinates map mesh corners onto the image. Mark seams and use U → Unwrap on suitable selected geometry. Inspect the UV Editor for stretching and overlaps. For a flat-color atlas, place UVs within padded color swatches and check for bleeding at a distance. Roblox material and texture rendering can differ from Blender, so verify the imported result.

Exercise: color the same crate in two palettes. Render both under identical light and select the version that reads best against a sandy background.

### Worked example — tropical palm

Open the [palm study](../../../assets/blender/poly_learning/palm_lesson.blend) and [preview](../../../assets/blender/poly_learning/palm_lesson.png). The trunk bends gradually across 13 cross sections. Each frond follows an arcing centerline with a raised ridge and a closed underside. Seven fronds vary slightly in length. The trunk and leaves total 732 triangles.

Practice the trunk first.

1. Add a 10-vertex circle, fill it and enter Edit Mode. Scale it to a radius of about 0.27.
2. Extrude upward in several steps. Scale each new top face a little smaller and move it slightly along X. Increase the sideways movement near the top for a gradual bend.
3. Add a few shallow ridges by varying the radius on successive sections. Keep the base on the ground and check the side view.
4. Make one leaf from a narrow strip of faces. Bend the strip upward near its base and downward near its tip. Widen the middle and taper the tip. Raise the center edge to form a ridge.
5. Add thickness with Solidify, inspect the normals and duplicate the leaf around the crown. Vary its rotation and scale. Inspect the tree from below.

The [generator](../../../assets/blender/poly_learning/build_palm_lesson.py) uses closed cross sections for the leaves. A manual Solidify workflow can produce a different topology. Compare the silhouette and check the resulting mesh before export.

Checkpoint: change only the trunk bend in a duplicate. Explain how the curve affects the direction of the crown and how the tree reads against the sky.

## 8. Lighting and presentation

### Worked comparison — one buoy, four looks

The [lighting study](../../../assets/blender/poly_learning/lighting_lesson.blend) keeps the buoy and camera fixed. Compare [balanced colors](../../../assets/blender/poly_learning/lighting_balanced.png), [low contrast](../../../assets/blender/poly_learning/lighting_low_contrast.png), [gray materials](../../../assets/blender/poly_learning/lighting_grayscale.png) and [warm side light](../../../assets/blender/poly_learning/lighting_warm_side.png).

The low-contrast version brings the buoy and background closer in value. The gray-material version converts the material colors to luminance values under the original lighting, which still has a slight cool tint. The warm side-light version changes the sun direction and color. These are Blender renders, and the lighting response in Studio will differ.

### Worked example — palette UVs

Open the [palette-mapped buoy](../../../assets/blender/poly_learning/buoy_palette_lesson.blend), [palette PNG](../../../assets/blender/poly_learning/buoy_palette.png) and [render](../../../assets/blender/poly_learning/buoy_palette_render.png). The image contains four broad swatches, with three used on the buoy. Each face's UV corners sit on the center of one swatch. The image is packed into the Blender file as well as saved separately.

In Edit Mode select a face and inspect it in the UV Editor with the palette image visible. Its UV corners overlap at a single point. To practice, select a group of faces, scale their UVs to zero around the selection median and move the point to the center of a swatch. Repeat for another color. Use the Image Texture node with the palette image and Closest interpolation in Blender. Check the result in a material preview.

This method suits flat swatch colors. For painted details or gradients, unwrap surfaces into islands with usable area and padding. Inspect the imported texture in Studio at a distance for color bleeding. The [palette generator](../../../assets/blender/poly_learning/build_palette_lesson.py) and saved file were checked for three UV centers and a packed 256 × 256 image. Studio import remains untested.

Practice in a copy of the lighting study. Render the original, rotate the Sun, and render again. Restore the sun rotation before changing a material. Change the body and floor to similar values, then compare the outline. Change one variable at a time so you can identify the cause of each difference. The [generator](../../../assets/blender/poly_learning/build_lighting_lesson.py) produces the comparisons.

Use a broad fill and a directional key light to reveal planes. Inspect the lit side and shadow side. Use a neutral background for shape review, then test against the intended game environment. Rotate the light and watch which bevels and planes catch it. A Blender render is a preview of the asset under those settings.

Exercise: make three views of one asset under the same light. Check whether the silhouette remains clear against the background.

## 9. Environment composition

Block out terrain with broad slopes and a few distinct ledges. Place landmarks first, then supporting clusters. Vary spacing and orientation. Keep navigation routes clear and use quiet areas around focal points. Check the scene at player height, from above and along the intended approach.

Exercise: assemble a small shoreline from three rock variants, a palm and a dock. Make two layouts with the same assets. Compare the route visibility and landmark readability.

### Worked example — shoreline composition

Open the [cove composition study](../../../assets/blender/poly_learning/cove_composition.blend). In the Outliner, toggle the two route collections so only one is visible at a time. The [clear layout](../../../assets/blender/poly_learning/cove_clear.png) and [crowded layout](../../../assets/blender/poly_learning/cove_crowded.png) use the same six placed assets. Only the three rocks move. The study is an abstract shoreline and has no gameplay collision or route validation.

The palm supplies a tall landmark, the crate provides a smaller destination and the buoy marks the water. In the clear layout the rocks frame the sides. In the crowded layout they interrupt the center approach. Compare both from the camera, then orbit down toward player height. Notice how objects overlap more at low angles.

Practice: duplicate the clear layout, move one rock at a time and inspect the view after each move. Draw a path from the water to the crate. Check whether the route and landmark remain visible. Test another arrangement with the same objects and explain your preferred placement. In a playable scene, verify the route with the actual character and collision settings.

The [composition generator](../../../assets/blender/poly_learning/build_cove_composition_lesson.py) reuses the earlier source assets as collection instances. The terrain is a closed study mesh. The water is a solid-color slab for visual comparison.

### Worked example — modular dock kit

Open the [dock kit](../../../assets/blender/poly_learning/dock_kit_lesson.blend) and [assembly preview](../../../assets/blender/poly_learning/dock_kit.png). Switch to the `Dock kit pieces` scene to inspect the straight, corner and end pieces. The assembled scene uses five objects sharing three mesh datablocks. Straight pieces cover 3.2 × 1.6 study units and the corner and end cover 1.6 × 1.6.

Build a kit by setting a common deck height and width. Make a straight section from repeated planks and underside beams. Make a square corner with beams in both directions. Add posts to an end section. Place each origin at the center of its grid footprint. Duplicate linked mesh data with Alt+D, rotate the pieces in 90-degree steps and check the seams from above and below.

The [generator](../../../assets/blender/poly_learning/build_dock_kit_lesson.py) builds the pieces and links their meshes in the assembly. Try extending the dock by one straight section. Check for gaps, overlapping boards and unsupported spans. For a playable dock, test walking and collision in Studio. The study has no gameplay collision setup.

## 10. Animation and deformation

An armature contains bones. Skin weights determine how much each bone moves a vertex. Place bones along a fish spine and distribute weights across joint transitions. Keep rigid parts such as eyes attached to the head bone. Pose the rig at extreme bends and inspect the mesh for pinching. Animate with keyframes, then inspect the loop boundary and timing.

Exercise: animate a short tail sweep. Check the first and last frames for continuity and inspect the motion from above. Keep an unanimated source copy.

### Worked example — swimming loop

Open the [animated fish](../../../assets/blender/poly_learning/fish_swim_lesson.blend) and press Space in the timeline. The [four sampled poses](../../../assets/blender/poly_learning/fish_swim_poses.png) show frames 1, 9, 17 and 25. The loop plays frames 1–32 at 24 fps. Frame 33 matches frame 1 and supplies the closing key without repeating it during playback.

The head moves a little, the middle bends more and the tail bends most. The tail motion is delayed relative to the middle. This creates a traveling bend. Select the rig and inspect the keys in the Dope Sheet. In the Graph Editor, compare the rotation curves and their timing.

Practice in a copy. In Pose Mode, choose the tail bone and set a rotation at frame 1 with I to insert a key. Move to frame 17, rotate in the opposite direction and insert a key. At frame 33 copy the first pose and insert a key. Add a smaller, slightly earlier motion to the middle bone. Play frames 1–32 and inspect the loop from above. Adjust timing and amplitude if the body kinks.

The [animation generator](../../../assets/blender/poly_learning/build_swim_lesson.py) checks that the evaluated body matches at frames 1 and 33 and moves between samples. The saved animation was reopened successfully in Blender. Roblox animation import has not been tested.

### Worked example — procedural cast nets

Open the [net study](../../../assets/blender/poly_learning/net_lesson.blend) and [comparison](../../../assets/blender/poly_learning/net_comparison.png). Both nets share a dome profile and weighted rim. The left uses 8 sectors, 3 bands and 5-sided twine. The right uses 16 sectors, 6 bands and 6-sided twine. Their triangle counts are 1,536 and 6,848. The simplified version uses about 78% fewer triangles.

To construct a small version manually, place a circle at the rim and a smaller circle above its center. Add intermediate rings at gradually changing heights. Offset alternating rings by half a segment and connect each point to its two nearest neighbors on the next ring. Give the connecting paths thickness with a bevel or solid mesh tubes. Add a thicker rim and a few weights. Inspect the net from above and from the side.

The [generator](../../../assets/blender/poly_learning/build_net_lesson.py) calculates ring positions from radius and angle, then repeats the connections. Change the sector, band and tube-side counts in a copy and regenerate. Compare the outline and the size of the openings at the intended viewing distance.

For a moving cast net, study its silhouette in the held, open and landed poses. Test whether fine twine is visible in motion. A texture or simplified visual may be useful at distance. These study meshes have not been tested in Studio or animated.

## 11. Roblox preparation

Keep a source .blend and export a separate FBX. Confirm object scale, orientation, pivot, normals, material assignment and triangle count. Use Blender viewport statistics to inspect the selected mesh count. Budget depends on on-screen size and repetition. Test multiple copies in the target scene.

For static props, place the origin where placement should occur, such as the base of a post. Export selected objects using File → Export → FBX. In Studio, import with the 3D Importer and inspect size, facing direction, shading and textures. Check collision and whether small details are visible at player distance. Keep production placement separate until reviewed. For skinned assets, check the current project bone naming and animation requirements before exporting.

Exercise: export a practice crate and import it into a separate Studio test scene. Compare its dimensions and appearance to the Blender source. Record the export settings that worked.

### Worked export — buoy

The [study FBX](../../../assets/blender/poly_learning/buoy_export_study.fbx) was exported from a copy of the buoy scene by the [export and round-trip script](../../../assets/blender/poly_learning/export_buoy_study.py). The script joins the four buoy pieces, converts the swatches to corner vertex colors, exports the selected mesh and reimports it into a clean Blender scene. It checks bounds, triangle count and the three colors. The local round trip passed at 320 triangles. Studio appearance and scale still need a separate check.

Practice the export in a copy of the file.

1. Select only the buoy pieces. Exclude the floor and camera. Check that the origin is at the waterline and apply scale and rotation where needed.
2. Join the pieces if you want one static mesh. Preserve the color roles with a corner color attribute or a padded palette texture. Check the result after joining.
3. Export selected objects as FBX. For this study, use forward `-Z`, up `Y`, face smoothing and scale `1`. Include modifiers and omit the armature for this static prop.
4. Reimport the FBX into a clean Blender scene. Compare dimensions, orientation, triangles and colors against the source. Inspect the underside.
5. In a separate Studio test place, use the 3D Importer. Check the size against a known Part, facing direction, pivot and color. Set the MeshPart to Anchored for inspection. Test collision and rendering at gameplay distance. Check asset ownership before publishing.

If colors disappear, inspect the exported color attribute or texture and verify what the importer retained. If scale differs, compare the source dimensions and importer settings before rescaling. If a hollow prop blocks movement, inspect its collision representation and consider separate simple colliders.

## 12. Review and progression

### UV practice on the crate

1. Open a copy of the crate study. Select one plank and apply its scale. Enter Edit Mode and select all faces.
2. Mark seams along edges that would be hidden when the plank is placed. Select all faces and use U → Unwrap.
3. Open the UV Editor. Inspect the islands for stretching and overlap. Use the display of a checker texture to identify stretched areas.
4. Adjust seams and unwrap again. Compare the checker squares on the model. Export a test texture with generous padding around painted islands.
5. For flat colors, try the buoy's corner-color export workflow. Inspect the imported color data in Blender and verify the result in Studio separately.

### Review questions

1. A rock looks round in Blender despite having few faces. Which shading setting would you inspect first?
2. A plank bevel is wider on one side. Which object transform should you check?
3. A bright orange buoy disappears against a bright background. What can a grayscale comparison reveal?
4. A fish eye bends with the tail. Which vertex group should hold its vertices?
5. A dock looks good up close but hides the route at player height. Which view should guide the revision?

Suggested answers are flat versus smooth shading, nonuniform scale, similar values, the head bone at full weight, and the player-height approach view. Explain each answer in your own words and demonstrate it on a study model.

For each project record the reference, intended scale, silhouette, triangle count, material count, pivot, export result and one improvement. Inspect the asset from several angles and at intended distance. Ask whether each detail improves recognition. Remove or simplify details that only add noise.

Suggested order is rock, crate, dock post, buoy, palm, fishing net, rowboat, fish, then a small shoreline scene. Repeat an asset from memory before moving on. The final exercise is to create a coherent scene, import its assets into a test place and explain the choices behind shape, color, geometry and performance.

## 13. Further techniques to explore

- **Sculpting and retopology** — sculpt a detailed shape, then build a simpler mesh over it. Compare the silhouette before and after. Use this when direct modeling makes a complex form difficult.
- **Baking** — transfer details from a high-resolution source to textures on a simpler mesh. Test the result in the target engine. Normal maps affect lighting and cannot change the outline.
- **Procedural modeling** — use Geometry Nodes to distribute or instance repeated elements. Expose a few controls such as spacing and scale. Export the realized geometry when the destination cannot evaluate the node graph.
- **Decals and texture painting** — add selective markings such as fish stripes or painted signs. Test texture resolution and mipmaps at distance.
- **Level of detail** — make simpler versions for distant viewing when the runtime supports switching them. Compare silhouette and shading across versions. Check the engine's current mesh fidelity and streaming behavior before designing a custom switching system.
- **Collision** — use simple shapes or appropriate collision settings for physical interaction. Inspect the collision representation and test walking and casting around the asset.
- **Modularity** — use consistent dimensions and pivots for pieces that must connect. Test a row, corner and end piece for gaps.
- **Optimization** — evaluate the whole scene on the target device. Track visible triangles, materials, draw calls, transparency and physics cost. Reuse meshes where practical and profile before setting budgets.

Capstone: build a small fishing cove with a clear route, one landmark, three rock variants, a modular dock and a recognizable fish. Review at player height and from above. Record what you simplified, how you chose the palette and what changed after the import test.

### Worked example — baking plank detail

Open the [bake study](../../../assets/blender/poly_learning/plank_bake_lesson.blend), [comparison](../../../assets/blender/poly_learning/plank_bake_comparison.png) and [normal map](../../../assets/blender/poly_learning/plank_normal.png). The rear plank uses the baked normal map. The front plank uses the same low-poly shape and a plain material. The `High detail source` scene contains the grooved source mesh.

To repeat the bake in a copy, use Cycles. Align the high and low meshes, unwrap the low mesh and add a new Non-Color image to its material. Select the image node as the bake target. Select the high mesh, then make the low mesh active. In Bake settings choose Normal and Selected to Active. Start with a small cage extrusion and enough ray distance to reach the source. Bake, inspect the image and connect it through a Normal Map node to the shader's Normal input. Save or pack the image.

The [bake generator](../../../assets/blender/poly_learning/build_bake_lesson.py) uses a 512 × 512 map and 16-pixel margin. Inspect seams and edges for projection artifacts. Adjust the cage, source overlap or UV margins if needed. A normal map changes the lighting response. Keep geometry for features that must change the silhouette. Studio PBR import has not been tested for this study.

## 14. Choose a technique and diagnose problems

| Goal | Start with | Inspect |
|---|---|---|
| Angular rock | Icosphere or shaped low-resolution mesh | Outline, base contact, facet size |
| Plank or crate | Cubes, extrusion and bevels | Width of chamfers, joints, applied scale |
| Round marker | Successive circular sections | Profile and radial segment count |
| Palm or fish | Cross sections and shaped surfaces | Side and top views, thickness, transitions |
| Repeated net | Parameterized paths or Geometry Nodes | Repetition count and silhouette at distance |
| Animated creature | Armature and skin weights | Joint bends, rigid details, normalized weights |
| Shoreline | Large terrain forms and reusable instances | Player-height routes and landmark visibility |

When a mesh looks lumpy, inspect shading and normals before adding geometry. When a face disappears from one side, inspect face orientation and thickness. When a model looks flat, check the light direction and shape in a neutral material. When a scene feels busy, reduce competing detail and review the gameplay view. When an import looks different, compare scale, orientation, material data and collision separately.

## 15. Reference material

The official Roblox [modeling overview](https://create.roblox.com/docs/art/modeling), [general mesh specifications](https://create.roblox.com/docs/art/modeling/specifications), [texture specifications](https://create.roblox.com/docs/art/modeling/texture-specifications) and [rigging guide](https://create.roblox.com/docs/art/modeling/rigging) describe the current platform workflow. The general mesh specifications list a 20,000-triangle maximum per individual mesh and up to four bone influences per vertex. Specialized avatar and generated-mesh workflows can have different limits. Choose a much smaller practical budget for repeated mobile scenery and verify current requirements for the asset type before export.

The Blender manual covers [UV seams](https://docs.blender.org/manual/en/latest/modeling/meshes/uv/unwrapping/seams.html), the [Decimate modifier](https://docs.blender.org/manual/en/latest/modeling/modifiers/generate/decimate.html) and [baking](https://docs.blender.org/manual/en/latest/render/cycles/baking.html). Decimate's collapse ratio uses triangle counts in its calculation. Compare silhouettes after reduction. For selected-to-active baking, check ray distance or a cage if the source and target surfaces do not align.

## 16. Demonstrate your understanding

For each exercise, make a new version without copying the generator. Explain the reference, the primary shape, the geometry you chose to spend, the palette and the intended viewing distance. Record what you changed after reviewing it. For the capstone, import a static prop into a separate Studio test place and compare it to a known-size Part. Record the result and any unresolved issues. Review the fish in a bent pose and inspect the joints. These checks give you evidence of what you can make independently.

## 17. Capstone brief — build a fishing cove

Design a small shoreline with a clear approach from the water to a dock. Include a recognizable landmark, three distinct rock silhouettes, a modular dock and one fish. Choose your own reference and palette. Work in a new Blender file and use the studies as references when needed.

### Milestones

1. **Plan** — sketch top and side views. Mark the player route, landmark, dock footprint and intended viewing distance. Pick a scale using a reference figure or known-size object.
2. **Block out** — build the major shapes in a neutral material. View them from the approach and above. Move anything that blocks the route or hides the landmark.
3. **Model** — refine the rock silhouettes, build a straight and corner dock piece on a shared grid, and shape the fish from cross sections. Check thickness and face orientation. Keep editable source copies.
4. **Color** — choose a dominant tone, supporting trim and a limited accent. Compare in grayscale and under directional light. Adjust adjacent values if the shapes merge.
5. **Optimize** — record evaluated triangle counts and material counts. Reuse dock and rock meshes where practical. Compare a simplified copy at the intended distance and keep the version whose silhouette still reads.
6. **Review** — inspect the fish in a bent pose. Check the scene at player height and from above. Export one static prop and compare its size, orientation and appearance in a separate Studio test place. Inspect collision around the dock and record any remaining issues.

### Review rubric

For each row, record 0 if untested, 1 if it needs revision, or 2 if you can demonstrate it. Use the notes field to explain the evidence and your next change.

| Area | Evidence to inspect |
|---|---|
| Shape | Landmark, rocks and fish remain recognizable in a dark silhouette. |
| Composition | The route and destination remain visible from the approach. |
| Geometry | No unintended open edges or inverted faces on pieces intended to be closed. |
| Modularity | Dock pieces connect without visible gaps or overlapping boards. |
| Color | Important forms remain distinguishable in grayscale. |
| Efficiency | You can explain the triangle counts and the tradeoff in your simplified copy. |
| Motion | The fish bends without obvious pinching or detached fins. |
| Import | The test prop matches the intended scale, orientation and appearance in Studio. |

Revisit any row scored 0 or 1. Save a before-and-after view and explain one decision you changed after testing. A high score is a self-review and can benefit from a second person's visual feedback.
