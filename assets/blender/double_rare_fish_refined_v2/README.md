# Fishnett — Double Rare fish

All nine Double Rare hero fish for the Steel Net tier: Marlin, Sailfish, Manta Ray, Hammerhead, Oarfish, Storm Eel, Pearl Shark, Giant Grouper, and Anglerfish.

- Each fish has an editable Blender source and a skinned FBX and GLB with baked colors. Production names use the existing species IDs.
- The set uses smooth matte shading and closed, shaped mouths. Bills, manta lobes, hammerhead eyes, the tall sail, and the Anglerfish lure are meshes, not effects. The lure color is baked, not an added light or gameplay effect.
- Export checks: under 900 triangles per fish, no open topology, normalized skin weights, matching baked colors and four linked Fishnett bones on FBX re-import. No baked motion clips. Each model has a regular render and a mouth/detail render.
- Regenerate a model using Blender 5.3.1, in background mode, with build_double_rare.py and the absolute asset folder and species ID passed after --.
- Studio import, material appearance, scale, runtime rig motion and gameplay mapping are not tested. No existing fish, spawn rules, shadows or game balance were changed.

## V2 shape and finish pass

Hammerhead has a wider scalloped head, tipside eyes, a closed ventral mouth seam, and a swept dorsal. Anatomy reference: https://www.floridamuseum.ufl.edu/discover-fish/species-profiles/scalloped-hammerhead/ . Manta wings sweep upwards, Oarfish and Storm Eel have a gently curved body, the billfish have distinct dorsal profiles and more controlled markings, Pearl Shark has broader pectorals, Grouper markings are more integrated with the skin, and Anglerfish has a smoother lure stem and stronger jaw. No Studio work was performed.
