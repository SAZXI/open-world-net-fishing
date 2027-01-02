# V15 Breezy candidate

The separate candidate retains the V14 controller's five-second smoothstep and retargeting, the approved Clear/Mist/Slate Storm data, and the V13 Geometry rain module. It runs in the isolated Place1 lab. V14 remains disabled and available for rollback.

## Proposed changes

The Breezy cloud cover increases to 0.53 with density 0.35. The neutral-cool V14 grade remains. A shared ten-second sinusoid drives native +X wind (160–180), water wave size (0.085–0.115), wave speed (6.3–7.7), visual flow and audio filter targets. Native Terrain does not expose directional ripple alignment. The controller restores the original water wave properties outside Breezy.

WindField contains 24 pooled, depth-tested world-space wisps, two broad horizontal eddies and bounded lifetimes. Camera distance affects opacity only. The controller fades the field with the same transition intensity and destroys it on teardown. A visibility adjustment increased wisp width to 0.08–0.13 studs, length to 1.8–3.2 studs and opacity to 0.26–0.42, with ellipsoid geometry.

Ambience uses the project surf ID 9119677305 from AmbientLife.client.luau. Wind base and gust layers have no assigned asset and remain silent. SoundGroup and EqualizerSoundEffect targets follow the same phase. Surf loaded and reported playing in the client; audible quality and loop seams were not listened to. No external audio was uploaded.

## Verification status

The V14 and V15 Rain.luau hashes match. The initial automatic review rejected installing the V15 controller twice as outside the earlier V14 scope. After Felix explicitly confirmed the isolated V15 installation, the native edit succeeded. No approval control was bypassed.

The actual entry point ran with Coastal Mist as default. Runtime comparisons found no old preset field mismatches. Clear → Breezy and Breezy → Storm blends and a midpoint retarget to Mist were exercised. Storm restored water size 0.08 and speed 6 with wind 200 and rain 1; Breezy returned rain to 0. The midpoint retarget retained the displayed wind and intensity.

The client reported surf loaded and playing at volume 0.12 in Breezy and stopped at zero volume outside it. Wind layers remained unassigned and silent. EQ high gain followed the gust phase. The wind-field step averaged approximately 0.22–0.23 ms in this desktop session, excluding GPU and other systems. A camera sweep moved the camera about 25 studs while the wisps followed their own world trajectories. Cleanup restored wind 0 and water 0.08/6, and removed the local wind, rain and audio folders. No console messages were returned.

Matched screenshots, grayscale images, region luminance and the approximately 28-second fixed-view and camera-sweep recording are in evidence. V15 has more visible cloud cover than V14. The wisps remain subtle in the default stills; their visual contribution is difficult to judge there. Water motion is native and does not guarantee directional alignment. No custom shader or directional ripple implementation is claimed.

For rollback, stop Place1 Play, disable AtmospherePreviewV15 in StarterPlayerScripts and re-enable AtmospherePreviewV14. No place was saved or published. V15 is left in Breezy for review.
