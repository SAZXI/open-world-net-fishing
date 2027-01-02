# Cloud wind preview V3

V3 adds Workspace.GlobalWind to the existing five-second smoothstep controller. The same snapshot and interpolation path handles retargeting. The controller captures the original wind at startup and restores it on Stop. The original Edit wind was (0, 0, 0).

The candidate horizontal wind vectors are (4, 0, 0) for Clear, (8, 0, 0) for Coastal Mist and (24, 0, 0) for Storm. These are tuning inputs. All other preset values and scene settings remain unchanged.

## Installation

The V3 modules are in ReplicatedStorage/AtmospherePreviewV3. The V3 LocalScript is in StarterPlayer/StarterPlayerScripts. The V2 LocalScript is disabled and its source and captures remain intact. V3 starts on Coastal Mist.

## Evidence

- [Mist start](V3_Mist_Start.jpg)
- [Mist after a short hold](V3_Mist_Hold.jpg)
- [Clear](V3_Clear.jpg)
- [Clear to Storm midpoint](V3_Clear_Storm_Mid.jpg)
- [Mist after retarget](V3_Mist_After.jpg)
- [Fixed-camera recording](CloudWindReview.mp4)

Studio Play testing observed wind 4 at Clear, approximately 14.10 at the Clear-to-Storm midpoint, and exactly 8 after the five-second retarget to Mist. A 0.1-second sampling run observed a maximum wind change of approximately 0.70 between samples. The controller uses the current displayed vector for retargeting.

Clouds showed little clearly discernible movement in the comparable Mist frames. A simple horizontal image-shift comparison found negligible improvement over zero shift. The recording shows changes in cloud appearance during the preset blend, but does not establish visible wind-driven drift or a cloud speed. The Storm vector of 24 is configured; the midpoint-retarget run did not reach that endpoint.

The final Play view is Coastal Mist. The console was clear and the scene retained one Clouds, Atmosphere and ColorCorrectionEffect. The teardown restoration is implemented and was not separately exercised while leaving the preview running.

No rain, gusts, water changes, new moods, place saving or publishing were added.
