# Net Design Collection

The approved collection uses individual silhouettes and structural weaves with
the refined palettes in `assets/blender/net_designs_color/`. Rope retains its
blue cord and warm wood fittings. The other nets use their own themed forms.

| Net | Structural direction |
| --- | --- |
| Twine | Simple diagonal weave |
| Rope | Blue rim, six wooden spools and an open paired-cord braid |
| Reed | Gathered fan of stems |
| Bamboo | Square trellis with node wraps |
| Iron | Heavy square grid and octagonal rim |
| Steel | Nested angular chevrons |
| Silver | Radial spokes and concentric rings |
| Lantern | Raised hexagonal ribs |
| Night | Spiral ribs |
| Tide | Flowing curved strands |
| Bubble | Hexagonal cells |
| Magnet | Reinforced U-shaped frame |
| Storm | Zigzag strands |
| Chain | Linked hexagons |
| Golden | Octagonal rings and radial braces |

## Runtime

`NetVisualGeometry.luau` contains unit-radius cord paths and colors extracted
from the approved Blender scene. `NetNetModel.luau` builds and caches native
Roblox parts for the client-side cast, soak and haul visuals. Equipped net
skins can override their colors while retaining the weave.

To regenerate the paths after an approved art change, run
`assets/blender/net_designs_color/export_runtime_paths.py` with Blender 5.3.
The runtime uses cylindrical segments to approximate the Blender surfaces.
No uploaded mesh assets are required.

The revised Rope source and review render are in
`assets/blender/net_designs_rope_rework/`. After regenerating the collection
paths, run `update_runtime.py` in that folder to restore the revised Rope
paths. To rebuild the Blender source and path data, run `build_rope.py` with
Blender 5.3 first.

The server continues to own casting validation, catches and inventory.
