---
tags: [reference, art-direction, fish, character-design, blender]
status: active
related:
  - "[[Common Fish Blender Batch Spec]]"
  - "[[Fish_Roster]]"
---

# Cute Stylized Fantasy Low-Poly Fish Design Reference

Visual and technical guidelines for modeling all 65 launch fish species so players immediately love catching, collecting, and displaying them—while keeping every species readable both as a `Y = 0` underwater shadow and under all 10 mutations.

---

## 1. Silhouette-First Readability (Underwater Shadow + Showcase)

Every fish is seen first from above/angled as a dark silhouette beneath `Y = 0` and later up close in Showcase pools and net hauls. Differentiate species inside the same rarity tier using three bold structural landmarks:
1. **Snout & Head Profile:** Contrast stubby, rounded faces (*Goby*, *Pufferfish*, *Sunfish*) against exaggerated elongated bills, rostrums, and flat hammers (*Swordfish*, *Marlin*, *Garfish*, *Sawfish*, *Hammerhead*).
2. **Caudal Tail Cut:** Give each species an unmistakable tail silhouette—broad rounded paddle (*Goby*, *Carp*), deep crescent (*Tuna*, *Mako*), dramatic elongated scythe (*Thresher Shark*), or trailing ribbon (*Oarfish*).
3. **Sculpted Static Fin Signatures:** Even without extra fin bones, bold solid-thickness crests—twin spiky dorsals (*Perch*, *Lionfish*), huge sail crests (*Sailfish*), or wide wing/fan pectorals (*Goby*, *Stingray*, *Manta Ray*)—separate species at a glance.
- **Mesh Hygiene:** Zero single-sided planes (which backface-cull in Roblox), zero coplanar overlapping faces (which render black), and clean outward normals (`250–650` tris for standard hero fish; up to `1,000–1,500` tris max for complex Super Rare/boss fish).

---

## 2. Cute Chibi Creature Proportions (Making Even Predators Endearing)

Apply **chibi creature design** rather than shrunk anatomical realism so even top predators (*Great White*, *Anglerfish*, *Hammerhead*) feel charming and collectible:
- **Rounded 2-to-3-Head Proportions:** Compress body length relative to head volume—use rounder, chunkier torsos and shorter, softer muzzles that read as friendly and toy-like. Oversize iconic predator landmarks (chunky *Hammerhead* brow, chubby *Whale Shark* snout) so silhouettes stay iconic while looking adorable.
- **Lower-Set Glossy Eyes with Catchlights:** Place facial features slightly **below the horizontal midline** of the head with oversized dark glossy eyes and crisp off-white catchlight highlights—giving caught and Showcase fish instant personality.
- **Exaggerated Rounded Fins:** Slightly oversize pectoral, dorsal, and caudal fins with softly beveled low-poly corners so `Swim_Loop` and `Flop_Loop` silhouettes pop in hand and in Showcase pools.

---

## 3. Cozy Fantasy Palettes & Survival Under 10 Mutations

- **5-Role Palette Discipline:** Limit each species' base palette to ~5 intentional color roles:
  1. **Dark Anchor Hue** (so pastels never wash out)
  2. **Mid-Tone Surface Color**
  3. **Light Belly / Highlight Tone** (strong counter-shading keeps silhouettes legible)
  4. **1–2 Bright Glow / Focal Accents** reserved strictly for small details (lures, gill flaps, fin tips, whisker barbels, moon crests) rather than full-body neon fills.
- **Survival Under Dual Mutations:** Because players can roll up to 2 of our 10 mutations (*Moss*, *Bubble*, *Frost*, *Coral*, *Lantern*, *Gold*, *Storm*, *Star*, *Shadow*, *Rainbow*) and `ShowcaseVisualController` applies outline/tint accents, strong light-belly-to-dark-back value contrast and crisp white eye catchlights keep every species recognizable even under dark *Shadow* or vivid *Rainbow* overlays.

---

## 4. Blender `bpy` Color & Export Rules

- **Palette-Atlas UV PNG (Preferred):** Map UV islands with inset padding onto a shared `512×256` or `1024×1024` flat swatch atlas embedded in `.fbx` so an entire rarity tier shares 1 material / 1 draw call.
- **Vertex Colors (`Mesh.color_attributes`):** When writing `Col` in Blender 3.4+ via `bpy`, always assign `.color_srgb` (not linear `.color`) so colors aren't double-gamma-darkened, set `render_color_index` / `active_color`, and keep `MeshPart.Color = Color3.new(1, 1, 1)` + `SmoothPlastic` in Studio (since Roblox multiplies `Color × TextureID × VertexColor`).

## Takeaways for Our Game
- Apply these chibi proportions, lower-set catchlight eyes, and 5-role palettes when generating the remaining **Uncommon through Super Rare** species batches (55 remaining species).
- Keep `MeshPart.Color = (1, 1, 1)` and `Material = SmoothPlastic` standardized in `FishVisualRigUtil.luau`.
