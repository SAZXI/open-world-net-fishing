# Roblox Low-Poly Optimization, Shading & Palette Reference

Detailed technical reference supporting [SKILL.md](../SKILL.md) for Blender → Roblox Studio low-poly workflows.

---

## 1. Preventing Mipmap Color Bleeding (Palette Textures vs. Vertex Colors)

Roblox automatically compresses uploaded PNGs and generates mipmaps for distant LODs. Single-pixel palette strips or tightly packed UV islands will bleed neighboring colors across faces at a distance.

### Option A — Vertex Colors *(Best for Pure Flat-Shaded Low-Poly)*
- Store flat colors directly on mesh corners in Blender (`BYTE_COLOR` attribute on `CORNER` domain, written through `.color_srgb`).
- **Pros:** Zero texture memory, zero UV seams, **zero mipmap bleeding** at any distance, instant batching with `SmoothPlastic`.
- **Cons:** Color changes require editing/re-exporting the mesh rather than swapping a `TextureID`.

### Option B — Shared Palette PNG Atlas *(Best for Swappable Color Variants & Gradients)*
1. **Cell Size:** Make every swatch at least **`8×8 px`** (or `16×16 px` on a `256×256` / `512×256` atlas). Never use `1×1 px` strips.
2. **Color Separation:** Avoid placing stark opposites (e.g., pure white next to dark navy) adjacent without padding or intermediate hues.
3. **UV Center-Snapping:** Collapse/snap each flat-colored face's UVs to the **exact center pixel** of its swatch cell (leaving `>= 4 px` of same-color buffer in every direction for mip levels).
4. **UV Island Margins (for painted/gradient assets):** When unwrapping islands (`U` → Unwrap), pack with `Margin >= 0.01–0.03` and dilate/extend edge pixels `16–32 px` past UV borders.
5. **Blender Node Setup:** Set Image Texture interpolation to **`Closest`** (not `Linear`) so flat swatches never blur in previews.

---

## 2. Blender 5.3 FBX Export Settings for Roblox

- **Transforms:** Apply Rotation & Scale (`scale == (1, 1, 1)`).
- **Scale & Axes:** `1 BU = 1 stud`, `+Y` up, `-Z` forward.
- **Origin / Pivot:**
  - Walkable props, crates, buildings, NPC stalls: **bottom-center (`Y = 0`)**.
  - Boats & floating rafts: **waterline center (`Y = 0`)**.
  - Handheld tools / nets: **grip or attachment pivot**.
- **FBX Geometry Settings:**
  - Enable **Apply Modifiers** (for Bevel, Mirror, Weighted Normals, or Solidify).
  - Set **Smoothing** to **`Face`** (for crisp flat-shaded facets) or **`Edge`** (when preserving custom `sharp_edge` + bevel split normals).
  - Disable **Armature / Leaf Bones** for static props.

---

## 3. Roblox Studio `MeshPart` Property Checklist

| Property | Static Props / Clutter | Walkable Structures / Boats | Decorative Foliage / VFX |
| --- | --- | --- | --- |
| `Material` | `SmoothPlastic` | `SmoothPlastic` | `SmoothPlastic` |
| `RenderFidelity` | `Automatic` | `Automatic` | `Automatic` |
| `CollisionFidelity` | `Box` | `Hull` (or invisible `Part` colliders for interiors/arches) | `Box` |
| `CanCollide` | `true` (or `false` if tiny) | `true` | `false` |
| `CanTouch` | `false` | `false` (unless scripted trigger) | `false` |
| `CanQuery` | `false` (unless raycast target) | `true` (if walkable/cast-blocking) | `false` |
| `CastShadow` | `false` on small clutter, `true` on medium+ | `true` | `false` |

### Why Invisible `Part` Colliders Beat `PreciseConvexDecomposition`
- Hollow structures (arches, boat cabins, market stalls, doorways) cannot use `Hull` because `Hull` seals openings, and `PreciseConvexDecomposition` is expensive on mobile CPUs.
- Instead, set the visual `MeshPart` to `CanCollide = false` and parent 2–6 simple anchored transparent `Part` blocks (`Transparency = 1`, `CanCollide = true`) for crisp, zero-snag movement and minimal CPU cost.

---

## 4. Mobile Performance & World Readability Rules

- **Texture Budget:** `256×256` for small props, `512×512` for shared zone palettes, `1024×1024` max for hero assets. Avoid 4K textures on mobile.
- **Mesh Reuse:** Duplicate the same `MeshId` with varied rotation/scale/color tinting rather than uploading 10 unique rocks.
- **StreamingEnabled:** Keep `StreamingEnabled` friendly—avoid giant single-mesh islands that force mobile clients to stream huge vertex buffers at once; split large landmarks into modular chunks.
- **Gameplay Contrast:** Keep playable zones (water surface, docks, casting rings, fish shadows) visually quieter and lower-contrast than hero focal points and interactive NPCs/stalls.
