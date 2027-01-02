# Fish color and texture visual QA

## Result

**0 visual passes, 29 visual failures** for the tested nearest-surface vertex-color transfer. Geometry, UVs, faces and skin weights survived for all 29, but the approved markings did not. Do not batch-apply this transfer.

## Method and limitations

Each Studio Edit comparison used isolated parts at the same lighting and material. Columns are **original live mesh and texture**, **color-transfer clone**, and **approved FBX reference**. Rows follow the species order in the table. The reference was reconstructed in Studio from the local approved FBX geometry, corner colors and normals. Polygon fans were used for non-triangular faces. Its color and coordinate conversion were calibrated against the separately imported Goby, but the other 28 were not imported through Studio's FBX importer. The reference tint used the imported Goby's tint. The comparison therefore does not verify the native importer for those 28.

The transfer projects the approved FBX colors onto the original vertices using normalized bounds and nearest-surface interpolation, then clears the original texture on the clone. Original textures are separate atlas images. All three IDs were readable in Studio at 512 × 256. All 29 original UV sets were present, within 0–1, and unchanged by the transfer. The approved FBXs contained one vertex-color layer, one UV layer and no embedded texture/video objects. The original atlas markings therefore do not automatically carry into the color-only result.

All 29 transfer checks reported zero position, face, UV and skin-weight mismatches. Visual failures are based on the captures, chiefly missing eye/gill outlines, blurred markings and flattened accents. They do not indicate broken geometry. The transfer uses in-memory EditableMesh content and is session-local. No persistence, published runtime or animation playback was tested here.

## Species review

The two rows in each sheet are listed in order. Flatfish marked-side captures are linked separately.

| Species | Visual result | Observed issue | Capture |
|---|---|---|---|
| Fish_Anchovy | Fail | The transfer loses the distinct eye and head/gill contrast visible in the approved reference. | [Sheet](review/qa_01.jpg) |
| Fish_Bluegill | Fail | The eye ring and gill boundary are washed out; the crown color spreads into the body. | [Sheet](review/qa_01.jpg) |
| Fish_Carp | Fail | The approved eye ring, gill line and fin-tip contrast are softened or missing. | [Sheet](review/qa_02.jpg) |
| Fish_Goby | Fail | The head and pectoral contrast is softer than the approved reference; the palette alone is close. | [Sheet](review/qa_02.jpg) |
| Fish_Herring | Fail | The approved head/gill edge and light flank separation are softened. | [Sheet](review/qa_03.jpg) |
| Fish_Minnow | Fail | The flank separation and eye detail lose definition against the approved reference. | [Sheet](review/qa_03.jpg) |
| Fish_Perch | Fail | The dark vertical bars become diffuse bands instead of crisp markings. | [Sheet](review/qa_04.jpg) |
| Fish_Sardine | Fail | The reference head/gill edge and small flank details lose definition. | [Sheet](review/qa_04.jpg) |
| Fish_Smelt | Fail | The approved gill outline and eye contrast are weaker in the transfer. | [Sheet](review/qa_05.jpg) |
| Fish_Sunfish | Fail | The fin and body accent blocks smear into broad patches. | [Sheet](review/qa_05.jpg) |
| Fish_Mullet | Fail | The dark flank bars blur and the gill outline is lost. | [Sheet](review/qa_06.jpg) |
| Fish_Trout | Fail | The approved spots disappear into a broad pink streak. | [Sheet](review/qa_06.jpg) |
| Fish_Mackerel | Fail | The alternating dark bars become diffuse patches. | [Sheet](review/qa_07.jpg) |
| Fish_Bass | Fail | The square flank markings blur into dark green smudges. | [Sheet](review/qa_07.jpg) |
| Fish_Snapper | Fail | The approved red and gold fin accents are muted and the eye ring softens. | [Sheet](review/qa_08.jpg) |
| Fish_Butterfish | Fail | The yellow flank accent spreads into a soft patch and the gill edge fades. | [Sheet](review/qa_08.jpg) |
| Fish_SunCarp | Fail | The gold fin-tip blocks and dark gill boundary lose definition. | [Sheet](review/qa_09.jpg) |
| Fish_Catfish | Fail | The approved gill/eye boundary is weaker and the face markings do not align cleanly. | [Sheet](review/qa_09.jpg) |
| Fish_Garfish | Fail | The sharp turquoise stripe and tail accents are flattened. | [Sheet](review/qa_10.jpg) |
| Fish_LanternFish | Fail | The small bright flank marks are absent or diffuse. | [Sheet](review/qa_10.jpg) |
| Fish_Tilapia | Fail | The dark vertical bars become soft smears and the eye loses contrast. | [Sheet](review/qa_11.jpg) |
| Fish_Crappie | Fail | The approved discrete flank spots blur into streaks. | [Sheet](review/qa_11.jpg) |
| Fish_Whitefish | Fail | The turquoise flank stripe and eye contrast are less distinct. | [Sheet](review/qa_12.jpg) |
| Fish_Grayling | Fail | The approved fin-tip blocks and flank accents lose their edges. | [Sheet](review/qa_12.jpg) |
| Fish_Pickerel | Fail | The diamond markings become a dark continuous smear. | [Sheet](review/qa_13.jpg) |
| Fish_Shad | Fail | The approved diamond and gill markings are weak or absent. | [Sheet](review/qa_13.jpg) |
| Fish_Flounder | Fail | On the marked side, eye rings and spots are softened or missing. | [Sheet](review/qa_14.jpg) |
| Fish_Cod | Fail | The gill/eye outline and pectoral accent are less distinct. | [Sheet](review/qa_14.jpg) |
| Fish_Sole | Fail | On the marked side, discrete red spots and eye outlines lose definition. | [Sheet](review/qa_15.jpg) |

[Flatfish marked side](review/qa_flat_marked_side.jpg) · [Flatfish underside](review/qa_flat_underside.jpg)

## Next direction

A UV-space bake onto the original atlas could retain higher-frequency markings than vertex-only projection. It needs explicit eye/gill alignment and a visual review against each approved source. Keeping the original texture unchanged also retains its old palette. No replacement texture was created or uploaded.

Temporary Studio comparison parts were removed. Active templates were not posed or changed. No place save, publish, upload or Argon change was performed.
