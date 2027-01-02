# Fishnett Fine-tier fish v5

The Fine roster fills the Bamboo tier between Unusual and Rare. These are visual designs for existing species IDs, not gameplay changes. Keep catch tables, shadow families and existing model buckets unchanged.

| Species | Design cue |
| --- | --- |
| Pike (approved pilot) | Long wedge head, olive flank with pale spots, rear-set fins, shallow recessed mouth |
| Salmon | Deep silver body, blue-gray dorsal shading, dark shoulder flecks and a small adipose fin |
| Walleye | Squarer gold-olive head, pale glassy eye, two distinct dorsals, ivory lower tail tip |
| Clownfish | Round tangerine body, three cream bands with thin dark edges, low rounded fins |
| Angelfish | Tall narrow diamond, warm cream face, charcoal bars and trailing pelvic fins |
| ReefRay | Wide teal kite, cream underside and pale blue flecks; short tapered tail and ventral mouth |
| KelpEel | Slender olive ribbon, uninterrupted low fin, broad moss bands and a small distinct face |
| Pufferfish | Squat puffed silhouette, few rounded spine clusters, cream belly and small fins |
| Barracuda | Narrow silver blade, longer lower jaw, dark cheek band, separated dorsal fins |


## Handoff

- All nine species have an editable Blender file, an FBX with baked colors, a GLB, a fallback palette, and a front-quarter mouth review. The kit ZIP groups all nine FBXs in one folder.
- Blender 5.3.1 FBX round-trip checks geometry, vertex colors, and the four-bone chain. GLB readback checks vertex colors, skin weights, and the same bones. No animation clips are baked into the exports. These files have not been imported or playtested in Studio.
- Regenerate Pike with build_pike.py; use build_fine_roster.py for the other eight. Pass the absolute asset folder after --, followed by the exact species ID for the batch script. The two helper scripts are copies of Mir's prior geometry and export workflow.
- Validate meshes in a local Studio preview before registering production mappings. Keep the existing catch tables, fish IDs and shadow systems unchanged.
## V3 closed mouths

All nine fish have continuous, curved snout surfaces. The lip mark is a subtle color change on the closed skin, not a cavity or a flat front cap. Reef Ray has a flush seam underneath. V1 and V2 remain separate. Blender export checks are included; nothing was imported into Studio.

## V4 smoother shading

The torso, cheeks, and closed snout blend shading across polygon edges. Fin creases and tiny markings stay defined. The mesh, baked colors, UVs, weights, rig, and triangle counts match v3. Studio has not been changed or playtested.

## V5 closed lip lines

The muzzle is blended into the front of the head. The thin lip line is baked into the continuous closed surface, not a slot, flat end, or separate piece. Reef Ray keeps its mark underneath. Colors, geometry, and fin treatments outside the muzzle are unchanged from v4. No Studio import was performed.
