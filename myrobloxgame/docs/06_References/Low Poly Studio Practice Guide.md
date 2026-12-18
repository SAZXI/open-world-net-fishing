# Low Poly Studio Practice Guide

Use this alongside the [design workbook](Low%20Poly%20Design%20Learning%20Workbook.md). The temporary example lives in `Workspace > PolyDesign_StudioStudy` in the open Studio place. It sits near world position `(0, 1350, 0)` to keep it away from the existing map.

## Find and inspect the study

1. In Studio, open **View > Explorer** and **Properties**. Expand `PolyDesign_StudioStudy`.
2. Select the folder or a child and press **F** over the viewport to frame the selection. Orbit with the right mouse button and zoom with the wheel.
3. Expand each numbered folder. Select a piece and inspect **Size**, **CFrame**, **Color**, **Material**, **Anchored**, **CanCollide**, and **CanQuery**.
4. The study is temporary and unsaved. Delete only `PolyDesign_StudioStudy` when finished. To recreate it, review [BuildStudy.commandbar.txt](../../../assets/roblox/poly_studio_study/BuildStudy.commandbar.txt), then paste its contents into the Studio Command Bar in Edit mode. The command stops if the folder already exists. It does not save or upload.

## Practice in Studio

### 1. Shape and silhouette

Inspect `01_Water_and_Island > FacetedIsland`. The island uses triangular wedge pieces in layers. Its outline is irregular, and the colors separate rock from sand. The water is a flat visual reference and does not simulate swimming.

Create a small rock from a block and two wedges. Use **Home > Part** to insert a primitive, then **Model > Move** and **Rotate** to arrange it. Set **Anchored** on. View it from several angles. Rotate or resize one wedge until the outline reads as a rock at a distance. Use the same pieces to make three variations.

### 2. Color and material

Compare the dark stone, warm sand, brown wood and orange buoy. Select a part and change **Color** and **Material** in Properties. Try a light and dark version of the same hue. Keep the focal accent small. Restore the original color with Undo if you want to preserve the example.

### 3. Modular construction

Inspect `03_Modular_Dock`. Repeated planks, posts and under-beams establish the structure. Duplicate a plank with **Ctrl+D**, use move snapping, and keep a small gap between boards. Group a short section into a Model with **Ctrl+G**. Set its pivot using **Model > Edit Pivot** before placing copies. Keep copies in a separate practice folder.

### 4. Props and readable detail

Inspect `04_Props` and `05_Net_and_Fish`. The crate uses trim and a diagonal brace. The buoy uses a contrasting stripe and a small local light. The fish uses a body, tail, fins and eyes. The net uses a frame and visible cords.

Build a crate from a main body, edge trim and one brace. Check the silhouette first. Try fewer net cords and compare from a distance. Studio Parts are useful for studying construction. For a dense net or many repeated props, consider a custom mesh and compare rendering and collision costs.

### 5. Vegetation and composition

Inspect `02_Palm_and_Vegetation`. Trunk segments taper and the fronds spread around the crown. Rotate and vary a few fronds, keeping open space around the dock entrance. From a distance, check that the dock remains the main route and the buoy reads as an accent. Avoid filling every empty area.

### 6. Lighting

The buoy has a local PointLight. Select it and inspect **Brightness**, **Range**, and **Color**. Compare the light and dark sides of the rock under the place's current lighting. Global Lighting affects the whole place. Test changes in a separate practice place if you want to compare time of day, ambient light or atmosphere.

### 7. Custom meshes from Blender

Open the [buoy lesson](../../../assets/blender/poly_learning/buoy_lesson.blend) or [fish lesson](../../../assets/blender/poly_learning/fish_lesson.blend). Build the shape in Blender when wedges and blocks cannot express the silhouette cleanly.

1. Set the origin at the waterline for a buoy or boat, at the grip for a handheld net, or near the body center for a fish. Apply rotation and scale. Check normals and use flat shading where the facets should show.
2. Assign a small palette. For textured assets, unwrap UVs and leave padding around texture islands. The [palette lesson](../../../assets/blender/poly_learning/buoy_palette_lesson.blend) demonstrates a shared palette. The [bake lesson](../../../assets/blender/poly_learning/plank_bake_lesson.blend) demonstrates transferring surface detail to a normal map.
3. Export the chosen mesh as FBX or glTF. In Studio, use **File > Import** and inspect the preview for orientation, scale and hierarchy. Disable **Upload to Roblox** for a local preview if that option is available. Importing or uploading assets may require separate authorization.
4. After an authorized import, inspect the resulting MeshPart, textures, pivot and collision. Use simple collision for small props. For a hollow boat or doorway, test separate simple colliders so the opening remains usable.

### 8. Animation and performance

Inspect the static `06_Rowboat` Model. Its sides taper toward the bow, the seats sit inside the hull, and its pivot is at the waterline. Use **Model > Edit Pivot** to inspect the pivot. Duplicate the model in a separate practice area, rotate it around the pivot, and compare its outline from above. The boat has no physics or steering behavior.

The [fish swim lesson](../../../assets/blender/poly_learning/fish_swim_lesson.blend) shows a rig and swim poses. In Blender, place bones along the body and tail, weight nearby vertices, and test a short looping action. The temporary Studio fish is static. A rigged asset needs its own import and animation setup before it can be tested in the game.

Reuse meshes for repeated scenery, keep decorative parts noncollidable when appropriate, and avoid unnecessary shadows and touch events. Check the result at player distance. Use Studio's performance tools and target-device testing before deciding whether an optimization is needed.

## Self-check

- Can you make a recognizable rock using three pieces?
- Can you duplicate a dock section around a sensible pivot?
- Can you explain why the buoy accent stands out?
- Can you identify which parts of a fish need geometry for the silhouette?
- Can you explain when a Blender mesh, UV map or rig is useful?

The study was checked in the Edit viewport. Gameplay, touch controls, animation playback and device performance have not been tested.

