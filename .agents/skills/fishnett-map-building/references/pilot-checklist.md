# Sunny Island pilot checklist

## Read-only desk check

- [ ] Survey a wider shore-to-inland section for approval. Record waterline, market, docks, spawn, casting area, paths, swim exits and all 12 plot pads. Do not infer live geometry from a concept.
- [ ] Compare the [dated baseline](../../../../assets/map_design_study/studio_baseline_2026-12-18.json) and [blockout plan](../../../../myrobloxgame/docs/05_Production/Horizon%20Studio%20Blockout%20Plan.md) with current evidence. December 18 recorded ten plot origins. A later read-only live survey confirmed twelve distinct 80 × 80 pads using pad centers, with no named PlotOrigin instances found. Recheck ownership and anchors before changes.
- [ ] Use the [terrain reference](terrain.md) to mark the low cove, shallow path dip, unequal banks and offset inland rise. Record endpoint grades, cross-slopes and tie-ins. Protect collision, water and ray behavior. Review neutral bare shapes and the independent shallow shelf before dressing.
- [ ] Treat the 15 × 40 strip as a past seam experiment. The wider exact bounds remain unsurveyed and unapproved.
- [ ] List uncertain clearances and anchors for later verification. No geometry or test session is needed for this desk check.

## Approval gates

1. Review the proposed wider bounds, protected anchors, baseline evidence and rollback plan with the user. Prefer a separate local Blender shape study. Obtain explicit approval before creating or modifying a reversible Studio copy.
2. Review land and seabed independently. After approval of the bare shapes, propose sparse grass, low fences, a golden tree and a representative timber shopfront. Preserve existing interaction behavior.
3. Obtain explicit permission for any Play Solo, device test, asset upload, sync, save or publish. Each is a separate action. Stop before any unapproved action.
4. Review results before extending to other islands. If routes or performance regress, discard the candidate copy or restore the recorded original layers and properties. Preserve unrelated edits and unsaved work.

## Authorized comparison

| Variant | Land | Seabed |
| --- | --- | --- |
| Baseline | Existing | Existing |
| Land only | Candidate | Existing |
| Seabed only | Existing | Candidate |
| Both | Candidate | Candidate |

- Match device, graphics level, resolution, time of day, weather, route, camera and sample duration. Record streaming state and allow it to settle. Repeat runs and return to baseline. Keep vegetation unchanged for geometry comparisons, then test dressing separately.
- Capture overhead, avatar, boat and underwater views. Check paths, all 12 plots and showcases, shop and dock prompts, casting and fish visibility, boat draft and turning clearance, and swim exits. Check collision and query behavior independently.
- Record client frame times and 95th percentile, hitches, memory, visible triangles and draw calls. Use MicroProfiler to distinguish rendering, CPU and script costs. Measure Studio editor responsiveness separately, including selection and viewport interaction. Report client and server results separately. Fewer polygons alone do not establish a speedup.
- Repeat on representative physical mobile hardware when authorized. Record uncertainty from streaming, frame caps and short samples. A desktop Studio result cannot establish mobile performance.

## Dry-run result for this request

The prior live survey confirmed twelve distinct pads and sampled the near-pier strip. It did not survey a wider shore-to-inland section. The old strip cannot demonstrate the path dip, unequal banks and broad inland rise. Propose new bounds and verify current anchors and clearances before shaping. The four variants and rollback can be planned. Stop before implementation when scope is unapproved.
