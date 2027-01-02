# Atmosphere V4

V4 changes only the preset wind vectors to Clear (80, 0, 0), Coastal Mist (160, 0, 0) and Storm (200, 0, 0). The controller source is identical to V3. The bootstrap uses the V4 folder and GUI names. V3 remains intact and its LocalScript is disabled.

## Focused Play check

Mist started at 160. During the transition to Storm, the client read 181 at approximately 2.5 seconds and 200 at completion. Storm to Mist reached 160, Mist to Clear reached 80, and the preview returned to Mist at 160. The controller retained its five-second smoothstep and current-value retarget logic. The sampled wind steps were consistent with interpolation.

The fixed-camera recording includes the transition and approximately 22 seconds of steady Storm. The Storm cloud field appeared nearly static. A sky-only comparison found a best horizontal shift of -6 px with correlation 0.626, versus 0.621 at zero shift. This provides no convincing evidence of rightward drift despite the wind setting of 200.

[Recording](evidence/MistToStorm_StormHold.mp4) · [Storm start](evidence/V4_Storm_Start.jpg) · [Storm end](evidence/V4_Storm_End.jpg)

The final view is Coastal Mist in Play. The console was clear and one Clouds object was present. No cloud appearance, scene, water or lighting values were changed. No place was saved or published.
