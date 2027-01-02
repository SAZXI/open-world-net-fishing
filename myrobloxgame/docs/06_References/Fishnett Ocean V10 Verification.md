# Fishnett Ocean V10 Verification

## Result

V10 is running in memory in the verified local `FISHNETT WATER PROTOTYPE.rbxl` Play session. The original file was not saved. V7 remains the approved visual baseline. V10 is a performance candidate and Art remains an unapproved visual experiment.

## Evidence

| Check | Result |
| --- | --- |
| Source | Separate [lab source](../../../assets/ocean_mesh_gate_v10/README.md). V10 reuses buffers and packs active terms. Art adds 20% to the finest analytic normal contribution. |
| Offline | 75,000 mirrored JS comparisons passed with zero observed difference. Roblox noise was substituted in the mirror. This does not execute Luau. |
| Build | Separate [place package](../../../assets/ocean_mesh_gate_v10/Fishnett-Water-V10-Optimization-Lab.rbxlx) rebuilt successfully. The initial Studio syntax error was corrected in the disk source and temporary renderer. |
| Studio runtime | Passed. V10 surface and controls appeared in the prototype. Native, injected failure and retry returned to the expected modes. |
| Visual | Fixed-phase pier, grazing, overhead and offshore comparisons captured. V10 tracks V9C closely. Art slightly strengthens highlights without a clear demonstrated visual gain. Felix review is pending. |
| Motion | A normal-speed V10 recording completed without capture warnings. Recording path appears below. |
| Save/reopen | Not run. No save or publish was issued. Temporary Edit instances remain in the current session to support the preview. |
| Devices | Low/high graphics, emulator and physical devices not tested. No GPU timings were collected. |

## Controlled timing

Two rounds, 30 seconds per mode per round, three seconds warm-up. Fixed pier view, 10 Hz target and deterministic phase progression. Values are milliseconds per update, rounded from Studio Output.

| Mode | Round | Update p50 / p95 / peak | Field p50 | Position / normal write p50 |
| --- | --- | --- | --- | --- |
| V7 | 1 | 11.52 / 13.26 / 15.93 | 11.08 | 0.23 / 0.22 |
| V9C | 1 | 12.83 / 14.42 / 19.89 | 12.38 | 0.23 / 0.22 |
| V10 | 1 | 10.72 / 12.13 / 14.59 | 10.40 | 0.16 / 0.15 |
| Art | 1 | 10.76 / 15.59 / 21.58 | 10.45 | 0.16 / 0.15 |
| V7 | 2 | 12.62 / 16.77 / 20.38 | 12.14 | 0.24 / 0.23 |
| V9C | 2 | 16.06 / 22.30 / 25.37 | 15.39 | 0.27 / 0.25 |
| V10 | 2 | 13.32 / 18.27 / 20.08 | 12.96 | 0.18 / 0.17 |
| Art | 2 | 12.80 / 16.24 / 19.69 | 12.40 | 0.17 / 0.16 |

V10 median update duration was about 16–17% lower than V9C in these rounds. V7 was faster than V10 in round 2. Frame interval medians were approximately 16.2–16.4 ms across modes. These are scheduling-inclusive intervals, not GPU measurements. Heap deltas were about 283 KiB for controls and 0 KiB for optimized modes in the sampled windows. Global heap deltas cannot isolate allocations or GC pauses.

## Matched captures

![V9C pier](../../../assets/ocean_mesh_gate_v10/Pier-V9C.jpg)
![V10 pier](../../../assets/ocean_mesh_gate_v10/Pier-V10.jpg)
![V10 grazing](../../../assets/ocean_mesh_gate_v10/Grazing-V10.jpg)
![Art grazing](../../../assets/ocean_mesh_gate_v10/Grazing-Art.jpg)

Recording `wob-26324000015` is in `C:/Users/Felix/AppData/Local/Roblox/tmp-capture-storage/mcp/42059694-ABC3-4822-AC1B-55D58FB80515/`. Temporary capture storage may expire.

## Session and next gate

The verified prototype was initially in Edit. Temporary `OceanV10Temporary` instances were added in memory and the prior V9C renderer was disabled with its state recorded on the temporary folder. The session is now in Play with V10 at the pier, running normally. No original V7 script was replaced. To discard the experiment, stop Play and remove only the two temporary instances, restoring the prior renderer's enabled state from the folder's `PriorEnabled` attribute. Do not save over the original.

Keep V10 for Felix's visual review. Reject Art unless Felix prefers it in motion. Run graphics-quality and device profiling and a separately authorized local save/reopen check before any rollout. No production, Argon, publishing or upload changes were made.
