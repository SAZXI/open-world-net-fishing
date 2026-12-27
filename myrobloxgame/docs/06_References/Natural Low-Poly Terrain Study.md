# Natural low-poly terrain study

## Direction

Fishnett's terrain should read as softly modeled land with a restrained low-poly silhouette. Use broad slopes and readable ridges, with occasional visible facets on exposed rock. Keep the ground colors close to the surrounding biome.

## Findings

- Roblox's terrain guide describes heightmaps for elevation and colormaps for material distribution. Shape the large landforms first, then place materials according to the surface and shoreline.
- Blender's Noise Texture documentation describes combining scales and controlling roughness. Use broad variation for landforms and a small amount of finer variation for irregularity. Excessive fine variation makes the ground lumpy.
- Blender's shading documentation distinguishes smooth shading from angle-based smoothing. Use gentle shading across rolling land and retain sharper changes along exposed rock edges.
- Roblox's materials guide distinguishes reusable tileable materials from mesh-specific surface appearances. Consistent materials help adjoining surfaces read together. A material change alone cannot repair a steep intersection.

## Application to Horizon

1. Follow the island's coast and existing land elevation when shaping broad ridges and shoulders.
2. Taper the rise gradually into the surrounding ground. Keep beach edges low and leave paths, plots and docks clear.
3. Use restrained color variation and check the same material on both sides of a terrain join.
4. Inspect from the player camera and above. Check for visible seams, floating props and intersections with paths.

The Sunny Island connected ridge is a visual study. It replaces one earlier ridge in Studio and preserves that ridge in ServerStorage under HorizonTerrainBackup_10_15/BeforeConnectedRidge. Its height is a procedural approximation. Other islands have not received this connected-ridge study.

## References

- [Roblox environmental terrain](https://create.roblox.com/docs/parts/terrain)
- [Roblox materials](https://create.roblox.com/docs/parts/materials)
- [Roblox environmental art asset library](https://create.roblox.com/docs/tutorials/curriculums/environmental-art/assemble-an-asset-library)
- [Blender Noise Texture](https://docs.blender.org/manual/en/latest/render/shader_nodes/textures/noise.html)
- [Blender shading](https://docs.blender.org/manual/en/latest/scene_layout/object/editing/shading.html)

## Sunken Reach rock formations

[Hoodoos](https://en.wikipedia.org/wiki/Hoodoo_(geology)) show how differential erosion can leave narrow, irregular columns. [Pinnacles National Park](https://en.wikipedia.org/wiki/Pinnacles_National_Park) offers examples of eroded volcanic spires. For Sunken Reach, use a dominant tapered summit, varied leaning fins and narrow tips. Merge their bases into the main rock and leave the dock and cave approaches clear.
