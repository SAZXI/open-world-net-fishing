---
tags: [reference, world-design, art-style, pipeline, blender, studio]
status: active
related:
  - "[[Island Blockout and Map Spec]]"
  - "[[Common Fish Blender Batch Spec]]"
---

# Hybrid World Art & Asset Pipeline Reference

Reference guide capturing our **Cozy Stylized Low-Poly + Painterly Landmark Hybrid** visual direction, Batch 1 modular terrain rules, and our token-efficient Blender + Obsidian + Studio pipeline.

---

## 1. Visual Direction: Cozy Low-Poly + Painterly Landmark Hybrid

- **Core Gameplay Zones (Docks, Coves & Casting Water):** Keep playable coves, piers, market pads, and boat lanes in **clean, readable stylized low-poly** (`SmoothPlastic`, warm timber, sandy shores, cozy lanterns) so underwater fish shadows, aim rings, and sailing paths are never visually cluttered.
- **Outer Islands, Cliffs & Ruins:** Layer in **sculpted/faceted painterly landmarks**—stepped sandstone/slate cliff faces, ancient stone arches, tiered bonsai-style coastal trees, glowing braziers, and cascading waterfall ribbons—especially on outer/deep zones (*Driftshore*, *Bluewide*, *DeepReef*, *SunkenReach*) and upper island ridges.
- **Modular Meshes Over Micro-Parts:** Build cliffs, arches, rocks, and foliage as reusable modular `MeshPart` pieces that can be rotated and snapped rather than dense micro-part clusters, keeping mobile draw calls and memory low.

---

## 2. Batch 1 Modular Reference (Terrain, Cliffs, Waterfall & Twin Arches)

Reference pieces established for island art passes:
- **Modular Cliffs & Stepped Terraces:** Faceted sandstone/slate cliff rocks (`#5E6B7A – #7B8794`) and stepped grass/sand tiers (`#4E9E56 – #6DBE63`) that wrap around existing blockout cylinders/pads without altering dock heights or `probeWaterPoint` clearances.
- **Cove Water & Stepped Waterfall:** Flat turquoise cove water aligned strictly at `Y = 0`, paired with stepped waterfall ribbons, foam splash rings, and plunge pools (`CanQuery = false`, `CanCollide = false`).
- **Twin Stone Arches & Foliage:** Ridge stone arches/pillars, curved dirt path segments, stepping stones, coastal palms, and layered shrubs.

---

## 3. Non-Negotiable Technical & Workflow Guardrails

1. **Water & Collision Rules:**
   - Keep all castable water planes aligned at `Y = 0` (`SmoothPlastic`, never `Enum.Material.Water` on `Part`s).
   - Keep `OceanBackdrop` slightly below `Y = 0` (`-0.15`) to prevent Z-fighting.
   - Set all decorative/visual emitters, waterfall foam, and surface ripples to `CanQuery = false` and `CanCollide = false`.
2. **Obsidian + Blender + Studio Pipeline:**
   - **Zero Binaries in Vault:** Keep all `.blend`, `.fbx`, `.png`, and `.rbxl` files in Studio/Git asset folders (`assets/blender/...`), never inside `myrobloxgame/`.
   - **Headless `bpy` + Contact Sheets:** Generate assets in archetype/zone batches with automated QA manifests (0 manifold errors, outward normals, `1 BU = 1 stud`, `-Z` forward / `+Y` up) and render multi-angle contact sheets before Studio import.
   - **Safe Studio Discipline:** Keep `PlayerInventoryService.luau` thin, preserve `PlayerProfile_v1` save compatibility, verify `.Source` parity in Edit mode, and never run Play Solo or `save_place` unless explicitly requested.

## Takeaways for Our Game
- Use Batch 1's modular cliff/arch/waterfall approach when transitioning from blockout to 3D world art on *Sunny Island*, *Lantern Harbor*, and outer islands, while keeping `Y = 0` casting water and dock anchors completely unobstructed.
