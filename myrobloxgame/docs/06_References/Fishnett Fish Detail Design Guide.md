---
title: Fishnett Fish Detail Design Guide
status: active
area: references
updated: 2026-12-19
tags: [fish, low-poly, art-direction, blender]
---

# Fishnett fish detail design guide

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

- Use flat shading with intentional facets. Inspect normals and remove unintended open edges, loose vertices and coplanar overlaps. Check the underside and the back of each fin.
- Use enough body sections to bend cleanly. Bind fins to the same spine weight field as nearby body vertices. Keep eyes and rigid head details on `Spine_Head`. Inspect swim and flop poses for pinching or separation.
- Follow the current batch specification for axis, scale, pivot, bone names and triangle budget. The Common spec targets 488–544 triangles with a cap below 900. More complex forms need their own budget and review.
- Preserve the project palette atlas and color mapping. Check the exported model in Studio for orientation, scale, color and pivot. A Blender render alone cannot establish the imported appearance.

## Review a future release

Capture side, top, front three-quarter and underside views under neutral lighting. Compare the silhouette in grayscale and at the intended screen size. Inspect a bent swim pose and a catch pose. In Studio, review the underwater view, net haul, inventory and showcase. Record triangle and material counts and check repeated fish in the same scene. Revise the clearest problem first, then compare the before and after views.

For each new species, record its reference, distinguishing silhouette, main marking, palette, geometry budget and review findings. Record any views or runtime checks still outstanding.
