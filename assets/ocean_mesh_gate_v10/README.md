# Isolated V10 water lab

This is an offline, unpublished candidate. It does not modify the saved prototype or Fishnett. The generated place is a separate lab, not an update to the original.

## Rebuild and check

From the repository root run

    node assets/ocean_mesh_gate_v10/equivalence.cjs
    node assets/ocean_mesh_gate_v10/build.cjs

The JavaScript check mirrors the V9C equations and packed evaluator using a deterministic substitute for Roblox noise. It checks algebra, not Luau execution, rendering or engine behavior.

## Studio review

Open **Fishnett-Water-V10-Optimization-Lab.rbxlx** as a separate local place. Confirm the filename before Play. Do not save over the original prototype. The lab regenerates its scene, mesh, UVs and flat PBR maps at runtime.

1. Press Play in this lab. The panel starts in V10. Select V7, V9C, V10 or Art. V10 is intended to match V9C; Art adds 20% to the finest analytic normal component only. No independent texture scrolling is used.
2. Select Pier, Overhead, Grazing and Offshore. Use Freeze 12 for matched phase images. Use Play for normal-speed motion. Compare the same view and phase across modes, including the distant fade and shoreline. V7 remains the visual reference.
3. Select Native, then Fail and Retry V10 to check fallback and recovery. Fail is an injected failure, not proof of real memory pressure.
4. With fixed Studio graphics and viewport, select Bench. It runs two rounds of V7, V9C, V10 and Art, with three seconds of warm-up and thirty seconds of collection per mode. Allow roughly five minutes plus mesh construction. Inspect Output for OceanV10Bench JSON rows. Repeat at low and high graphics and in mobile emulation if available.
5. Compare field, position write, normal write and total update p50/p95/peak independently. Frame intervals include scheduling and rendering, not isolated GPU time. Heap deltas are noisy global Lua heap indicators, not per-call allocation or GC pause attribution. Use MicroProfiler captures for GC and GPU investigation. Repeat on actual target devices before accepting performance.
6. Ask Felix to review matched stills and normal-speed motion. Reject Art if it looks less natural than V7/V9C. A save/reopen test needs a separately named local copy and explicit verification that Play regenerates after reopening; the original remains untouched.
