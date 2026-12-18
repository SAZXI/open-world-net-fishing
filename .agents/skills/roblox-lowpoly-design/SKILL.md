---
name: roblox-lowpoly-design
description: >-
  Use this skill when designing, critiquing, modeling, coloring, lighting, or
  optimizing stylized low-poly 3D assets (props, boats, nets, buildings,
  landmarks, or modular environment pieces) for Roblox Studio and Blender.
---

# Stylized Low-Poly Design for Roblox

Low-poly is an intentional art style—not a decimate button. Every facet, silhouette break, and color block does the visual work that high-res textures normally do.

## 1. Silhouette & Form Hierarchy

- **Big → Medium → Small:** Block the primary mass first, add 2–4 medium structural breaks (trim, roofs, ribs, rims, arches), and place small accents last. Never sculpt micro-detail before the primary silhouette reads cleanly.
- **Blackout Test:** Judge every asset as a solid dark silhouette against a bright background from gameplay camera distance. If it isn't recognizable from its outline alone, exaggerate key proportions (thicker rims, bolder overhangs, tapered hulls, chunkier posts) and cut visual noise.
- **Silhouette > Surface:** Spend triangles where the outline bends or steps; keep flat surfaces as single quads or minimal clean triangles.
- **Consistent Scale of Abstraction:** Keep facet density uniform across a scene—never place a hyper-smooth 64-segment mesh next to an 8-sided chunky prop.

## 2. Faceting & Shading Discipline

- **Pick One Shading Language:** Use deliberate **flat shading** (crisp graphic facets) or **faceted + chamfered hard edges** (`bevel_weight_edge` + `sharp_edge`) consistently. Avoid accidental smooth shading on sparse geometry, which looks muddy and blobby.
- **Intentional Segment Counts:**
  - Small/distant props, ropes, rivets, posts: **`6–8` sides**
  - Medium props, barrels, lanterns, dock pilings, boat hulls: **`10–16` sides**
  - Hero landmarks, large arches, focal structures: **`16–24` sides**
- **Solid, Watertight Forms:** Give thin parts (planks, sails, roofs, collars, trim) real thickness with subtle chamfers. Zero single-sided planes, zero non-manifold edges, zero flipped normals, zero loose vertices.

## 3. Color, Value & Palette Craft

- **Shared Palette Harmony:** Pull asset colors from a unified palette (16–64 curated swatches) so every prop, boat, and building feels part of the same world.
- **3–5 Color Roles per Asset:**
  1. **Primary Body** (dominant readable tone, medium saturation)
  2. **Secondary / Trim** (structural separation—beams, hulls, rims)
  3. **Dark Recess / Shadow** (crevices, undersides, interior hollows)
  4. **Warm or Cool Accent** (lanterns, flags, bindings, focal trim)
  5. **Highlight / Focal** (sparingly used to draw the player's eye)
- **Value Contrast First:** Check the asset in grayscale/neutral daylight (`SmoothPlastic`, no Blender gloss or fake emission). Adjacent parts must separate by value (light vs. dark), not just hue.
- **Mip-Safe Coloring (No Bleeding):** Either use **Vertex Colors** (`BYTE_COLOR` on `CORNER` domain via `.color_srgb`) for zero-texture flat shading, OR use a **padded palette PNG** (at least `8×8 px` per color cell, high-contrast colors separated, UV islands snapped to cell centers with margin, `Closest` interpolation). See [references/roblox-optimization-and-shading.md](references/roblox-optimization-and-shading.md).

## 4. Roblox Triangle & Mobile Performance Budgets

Roblox's hard import cap is `20,000` tris (`10,000` for generated meshes), but mobile-smooth stylized games stay far lower:

| Asset Class | Target Triangles | Texture / Palette | `RenderFidelity` | `CollisionFidelity` |
| --- | :---: | :---: | :---: | :---: |
| **Small Props** (crates, rocks, lanterns, tools) | `100–500` | Vertex Color or `256×256` palette | `Automatic` | `Box` (or `CanCollide = false`) |
| **Medium Props / Boats / Stalls** | `500–2,500` | Shared `256×256`–`512×512` palette | `Automatic` | `Hull` / `Box` |
| **Hero Buildings / Landmarks** | `1,500–6,000` | Shared `512×512`–`1024×1024` palette | `Automatic` | `Hull` or simple invisible collider Parts |
| **Modular Kit Pieces** (planks, arches, cliffs) | `200–1,200` | Shared world palette | `Automatic` | `Box` / `Hull` |

- **Instancing:** Reuse the same `MeshId` rotated/scaled for repeated rocks, posts, planks, and foliage so Roblox batches draw calls.
- **Physics & Shadow Hygiene:** Set decorative/non-walkable props to `CanCollide = false`, `CanTouch = false`, `CanQuery = false`, and `CastShadow = false` on tiny scattered clutter. Never use `PreciseConvexDecomposition` on repeated scenery.

## 5. Composition, Lighting & Visual Rest

- **Odd-Numbered Clusters + Breathing Room:** Group decorative props in asymmetric clusters (1 large anchor + 2 medium + small accents) with open, quiet "rest" areas between clusters so gameplay silhouettes and navigation stay unmistakable.
- **Directional Light Drives Facets:** Low-to-mid sun angles make flat facets catch distinct light intensities; ground objects where they meet surfaces with subtle dark base collars, ambient occlusion, or contact shadows so nothing looks floating.
- **Pivots & Orientation:** `1 BU = 1 stud`, `-Z` forward / `+Y` up, applied transforms (`scale = (1, 1, 1)`), origin at bottom-center or waterline for grounded/floating assets.

## Related Skills & Deep Reference
- Deep shading, mipmap-bleeding prevention, FBX export, and Roblox `MeshPart` settings: [references/roblox-optimization-and-shading.md](references/roblox-optimization-and-shading.md)
- Blender 5.3 API/RNA verification: [blender5-rna-check](../blender5-rna-check/SKILL.md)
- Headless QA & neutral-light renders: [blender-roblox-qa](../blender-roblox-qa/SKILL.md)
- Studio import & inspection: [blender-to-roblox](../blender-to-roblox/SKILL.md)
