# Motion Lab 06 — shoreward orientation correction

The isolated FISHNETT WATER PROTOTYPE session is in Play with the Shoreline Side view running. Lab 04 stays at (0, 8, 0), and the separate shore patch stays at (200, 8, 0). Lab 05 source and captures remain on disk unchanged. Its temporary Studio LocalScript is disabled while Lab 06 runs. No place was saved or published.

## Correction

The land edge moves to local z = +80. Offshore distance is d = 80 − z. The envelope is smoothstep(clamp(d / 48, 0, 1)), and its z derivative is negative in the transition. Both the analytic query and optimized render tangents use that derivative. The original five-wave field, material, amplitudes and time remain unchanged.

For phase k D·q − ωt, phase fronts advance along +D at ω/k. The five direction projections onto shoreward +Z are 0.23337, 0.94386, 0.63059, 0.09950 and 0.87622. All are positive. These describe individual phase fronts in material coordinates. Parcels still follow local orbital motion, and interference can make individual composite peaks appear to drift differently. There is no imposed net water inflow.

## Runtime evidence

StudioValidation.json records the client-side checks. All passed across 39,366 grid/time samples. The minimum sampled horizontal Jacobian was 0.64149. The maximum offshore position difference was 0.000000060 studs, with zero measured offshore normal, velocity and acceleration differences. The render/reference position error was at most 0.00000854 studs. Finite-difference checks include the envelope gradient.

At distances 0, 12, 24, 36, 48 and 72 studs, measured displacement ratios were approximately 0, 0.156251, 0.500001, 0.843750, 1 and 1. All 25 tracers matched their attenuated reference positions in a paused sample. Trace, pause/play and switches between Five-Wave and Shoreline were exercised.

MarkedSide.jpg shows the shore at the left and offshore at the right. Shoreward-Side-Play.mp4 is the 8.58-second normal-speed side capture. The manifest reports zero observed capture drops. Sampled video frames show changing crests, but the composite motion is subtle from this angle. Felix still needs to judge whether the direction reads clearly in motion.

## Limits

The Jacobian check is sampled, not a proof over every point and time. No physical shoaling, breaking, device test, save/reopen or production test was performed. The preview is temporary. To return to Lab 05, stop Play in the verified prototype, disable FluidShorelineMotion06 and re-enable FluidShorelineMotion05 in StarterPlayerScripts. The Lab 06 folder can remain unused. Do not save over the original prototype.
