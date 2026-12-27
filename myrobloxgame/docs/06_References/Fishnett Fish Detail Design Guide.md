---
title: Fishnett Fish Detail Design Guide
status: active
area: references
updated: 2026-12-27
tags: [fish, low-poly, art-direction, blender]
---

# Fishnett fish detail design guide

> **Saved Rare batch:** Nine refined Rare heroes are installed in the authored place, but asset presence does not activate gameplay visuals. Keep the shaped mouth fronts and match existing model/rig conventions in future batches. See [[Fish_Roster]] and [[Current Build and Next Steps]].

Use this when planning a new fish or reviewing a model. Start with [[Cute Stylized Fantasy Fish Design Reference]], [[Low Poly Design Learning Workbook]] and [[Fish Animation and Locomotion Reference]]. Check the current species spec and generator before changing an existing model.

## Shape and detail order

1. Draw the side and top silhouettes. Choose a distinct head, body depth, tail cut and fin arrangement. Compare against neighboring species at the same size.
2. Shape the body through cross sections. Place the fullest mass deliberately, taper into a narrow tail base and keep transitions continuous. Spend sections where the profile changes direction.
3. Attach fins with visible roots and solid thickness. Shape the leading edge, trailing edge and tip separately. Sweep pectorals outward and back so they read from above. Check for gaps at the roots.
4. Place the eyes within the head surface. Use a dark pupil, a restrained iris rim and a small light catchlight. Keep the head and eyes rigid during bends. Shape the mouth and gill boundary to follow the head.
5. Add one main marking that follows the body flow. Use a few smaller accents near the feature they describe. Vary spacing or taper where the species calls for it. Check both sides and the top.
6. Assign a dark back, midtone flank, lighter belly, fin tone and small accent. Check in grayscale and under bright water lighting. Keep the accent readable when mutations tint the fish.

## Lessons from the current renders

The contact sheets below are Blender studies. The adjustments are options for future designs, pending review in Studio.

| Example | What reads in the render | What to carry forward |
| --- | --- | --- |
| Garfish | Long bill and slim body stand apart immediately. | Give elongated features a tapered base and enough thickness to survive distance. Inspect the bill from above. |
| LanternFish | Cyan flank points and dorsal tip frame a dark body. | Concentrate luminous color in a few landmarks. Check the spots against the body in motion and at small size. |
| SunCarp | Warm body, fan tail and barbels give a clear identity. | Attach barbels firmly and taper them. Check the front view for crossings and separation. |
| Grayling | Tall lobed dorsal fin defines the profile. | Vary the crest heights and valleys. Inspect the fin edge and its root from above. |
| Flounder and Sole | Eyes sit on the upper surface of a flattened body. | Design around the top view. Preserve the thin side profile and inspect the perimeter fins from below. |
| Cod | Three dorsal fins and a pale lateral line distinguish the body. | Follow the body curve with the line. Check that separate fins remain distinct at gameplay scale. |

Visual sources: `assets/blender/uncommon_fish/renders/uncommon_fish_contact_sheet.png`, `uncommon_fish_closeup_qa.png` in the same directory, and `assets/blender/unusual_fish/renders/unusual_fish_contact_sheet.png`.

## Modeling and export

- Keep low-poly silhouettes, but blend shading over the head and torso on new hero fish. Retain deliberate fin edges and leave older flat-shaded assets alone unless revising them is in scope. Inspect normals, fin roots and thin surfaces from both sides. The [Blender shading guide](https://docs.blender.org/manual/en/latest/scene_layout/object/editing/shading.html) explains why this can be done without adding geometry.
- Use enough body sections to bend cleanly. Bind fins to the same spine weight field as nearby body vertices. Keep eyes and rigid head details on `Spine_Head`. Inspect swim and flop poses for pinching or separation.
- Follow the current batch specification for axis, scale, pivot, bone names and triangle budget. The Common spec targets 488–544 triangles with a cap below 900. More complex forms need their own budget and review.
- Preserve the project palette atlas and color mapping. Check the exported model in Studio for orientation, scale, color and pivot. A Blender render alone cannot establish the imported appearance.

## Review a future release

Capture side, top, front three-quarter and underside views under neutral lighting. Compare the silhouette in grayscale and at the intended screen size. Inspect a bent swim pose and a catch pose. In Studio, review the underwater view, net haul, inventory and showcase. Record triangle and material counts and check repeated fish in the same scene. Revise the clearest problem first, then compare the before and after views.

For each new species, record its reference, distinguishing silhouette, main marking, palette, geometry budget and review findings. Record any views or runtime checks still outstanding.

## Rare-tier continuity gate

The baseline is the 29 existing Common, Uncommon and Unusual fish. Use the **original in-game models shown in the left column** of the [29-fish Studio comparison](../../../tools/fish_color_pilot/VisualQA.md) as the compatibility target. Use the right-column approved FBX studies for examples of clearer gills, eyes and markings, not as proof of Roblox import parity or a replacement target for the 29. The middle-column nearest-surface color-transfer clones failed all 29 visual checks; do not use that transfer for the new tier.

| Baseline family | Reference species | Carry forward |
| --- | --- | --- |
| Slim schooling fish | Anchovy, Herring, Minnow, Sardine, Smelt, Mullet, Mackerel, Whitefish, Shad | Tapered body and visible tail cut. Distinguish close silhouettes with dorsal placement and crisp flank markings instead of new eye styles. |
| Deep and rounded fish | Bluegill, Carp, Sunfish, Perch, Bass, Snapper, Butterfish, Sun Carp, Tilapia, Crappie | Faceted full body, clear separation between belly and flank, readable fin shape. Vary depth, head angle and tail shape; do not just recolor one body. |
| Distinct profiles | Goby, Trout, Catfish, Garfish, Lantern Fish, Grayling, Pickerel, Cod | Use profile landmarks: Garfish bill, Catfish barbels, Grayling dorsal, Cod dorsal breaks. Keep eyes and gills in the same visual language across profiles. Keep marks crisp, as with Trout spots and Pickerel diamonds. |
| Flatfish | Flounder, Sole | Approve the marked top and unmarked/light underside separately. Use both eyes on the upper side; the edge-on view alone is not enough. |

### New-model acceptance

- **Same style, stronger species identity:** low-poly silhouettes with controlled smooth shading, a narrow tail base where anatomically appropriate, fins with real thickness and readable roots, dark pupil with a restrained rim, and a simple gill break. No realistic scale noise, heavy gloss, huge eyes, or universal neon rarity treatment. Let rarity show through the species silhouette and markings; leave rarity effects to the catch UI/VFX.
- **One visual landmark and one primary marking:** design the silhouette without color first. Use a controlled back/flank/belly palette with one accent family, then place distinct spots, stripes or patches precisely. Do not let marks blur together or depend on Blender shaders to appear.
- **Compare like for like:** show every new fish next to its nearest existing counterpart in one neutral-light sheet at the same screen size, plus an actual in-game-scale view. Keep orientation, camera and material comparable. Check side, three-quarter, top and underside where useful. Keep triangle counts and material use within the approved budget for the asset.
- **Preserve the actual exported look:** build the UVs and markings on the new mesh. Use crisp face/corner colors where geometry supports them; use a UV texture when spots or eye/gill lines need finer placement. Verify the exact export in a reviewed Roblox preview. A Blender match is not a Studio pass.
- **Mahi Mahi is the first Rare gate:** compare body length and tail against Mackerel, dorsal impact against Grayling, and accent restraint against Snapper. The forehead and long dorsal should read before the gold/teal color. Next, use Flounder and Sole to review Halibut; use Trout for Arctic Char's spots; use Garfish to check Swordfish's bill. Do not start the other eight until the pilot is approved.
- When runtime testing is separately authorized, compare Fish Book thumbnail, underwater view, catch reveal and aquarium; inspect swim bends and fin/eye stability. Do not replace the 29 models or change fish IDs, prices, rarity or rates as part of this art pass.

### Mouth and snout quality gate

- **Closed at rest:** continue the last body sections into a rounded, species-specific snout. A flush, tapered lip line can define the meeting of upper and lower jaw once the actual profile is right. Reject flat front caps, dark recesses that read as openings, and a protruding knob at the tip. Put the line at the mouth, not at the bill tip; check rays and other ventral mouths from below.
- **One variable at a time:** the Fine batch first corrected the geometry, then softened the shading, then made the lip line more legible without reopening the mouth. For a mouth-only revision, compare geometry and baked colors away from the head; for shading-only, verify identical topology, palette, rig, weights and triangle count. Keep a versioned previous export.
- **Review at two scales:** a close front-quarter view catches bad lips, nostrils and eye placement. A small catch-card or aquarium view shows whether the mouth looks like a hole, a sticker, or a natural seam. Show both before repeating a new treatment across a tier.

## What to carry into the next fish batch

- **Paint should follow the skin.** When a stripe bridges several curved faces, bake it into the new mesh's color or UVs instead of projecting a floating raised patch. Early Marlin flank strips clipped in the render; the delivered model uses color integrated into body faces. On a pilot, prefer curved or tapering paint over rigid evenly spaced blocks unless the species calls for that pattern. Keep marks readable without gloss, emission or mutation VFX.
- **Spend triangles on what identifies the fish.** Oarfish kept its crest and long fin ribbon by removing some small flank accents. Build fin thickness and strong fin roots first. Keep the current hero budget under 900 triangles unless measured evidence and an explicit art decision justify an exception. This budget is not a device-performance claim.
- **Separate the three checks:** inspect the original blend, re-import the exact exported FBX in a clean scene, then verify appearance, scale and motion in Studio if authorized. A Blender pass is not Studio verification. Use the [Roblox mesh specifications](https://create.roblox.com/docs/art/modeling/specifications) and [Studio importer reference](https://create.roblox.com/docs/studio/importer) for current format and import controls; confirm vertex colors are not ignored in the preview. Keep asset upload, save, publishing, and gameplay mapping out of an art-only pass.
- **Ask before scaling a design decision.** Show one pilot and one contrasting silhouette when a new look would affect the whole tier. If two good art directions remain, ask Felix one specific question and give a recommendation. Keep drafting reversible decisions while waiting; do not block technical checks on a taste question.
- **Batch references:** Fine v4 is the verified smooth-shading reference; Fine v5 is the verified closed-lip-line reference; Double Rare supplies the current higher-tier silhouette reference. These are art/export baselines, not proof of gameplay or Studio approval.

### Super Rare pilot candidates

| Fish | Useful anatomy reference | Fishnett interpretation to try |
| --- | --- | --- |
| Whale Shark | [Florida Museum species profile](https://www.floridamuseum.ufl.edu/discover-fish/species-profiles/whale-shark/) | **Recommended first.** Let the broad, gently rounded head and wide closed seam read before the painted spot pattern. Check the head from front-quarter and above, against Pearl Shark. |
| Mola Mola | [Monterey Bay Aquarium](https://www.montereybayaquarium.org/animals-the-ocean/animals-a-to-z/ocean-sunfish) | Tall disc-like silhouette, long opposing fins, and short scalloped rear rather than a generic tail. Tiny closed mouth, not an exaggerated opening. |
| Sawfish | [Florida Museum species profile](https://www.floridamuseum.ufl.edu/discover-fish/species-profiles/smalltooth-sawfish/) | Let the wide flat rostrum and tooth spacing carry the silhouette; the closed jaw stays underneath. Use an overhead frame to show the flat head and a three-quarter frame to check the face. |

Recommended style for the pilot: recognizable anatomy with one restrained Fishnett accent. Compare shark silhouettes in grayscale before choosing markings so the five sharks in the tier don't differ by color alone. These are proposals, not decisions or finished models.
