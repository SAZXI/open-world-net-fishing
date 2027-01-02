# Place1 atmosphere V14 — Breezy

Separate, reversible candidate for visual review. This is a lab preview, with no production integration. The native Place1 preview starts in Coastal Mist. Its four controls select Clear, Coastal Mist, Storm and Breezy.

## Baseline and settings

Clear and Coastal Mist use the approved V8 Grade fields. Storm uses the exact V7 Slate Storm fields and the unchanged V13 Geometry rain module. The V13 Geometry source and prior evidence remain available for rollback.

Breezy derives from GradedClear. Its sRGB colors are water (49,139,153), ambient (124,132,140), outdoor (160,174,187), top shift (8,12,16), atmosphere (195,220,235), decay (126,176,202), clouds (245,249,250), tint (246,250,252). Brightness is 2.4, density 0.22, offset 0.15, haze 0.9, glare 0.12, cloud cover 0.45, cloud density 0.35, saturation 0.02, contrast 0.04. The ambient, outdoor and shift values were chosen for neutral-cool daylight. Rain intensity is zero.

The +X wind is 170 + 10 sin(2π t / 10), using the continuous client clock. The resulting range is 160–180 studs/sec. The same single controller blends from the displayed values over five seconds with smoothstep and samples the wind's current phase. Selecting another target snapshots the current state. At rest only Breezy continues updating wind. Other presets retain their fixed wind endpoints.

## Grading review

The matched default-camera Clear and Breezy frames are in evidence. The grading sequence was neutral exposure and white balance, luminance and depth, restrained split tones, then a saturation and contrast check. The dock and buoy remain readable. Breezy appears cooler and has more visible wispy clouds than Clear, although the native clouds are sparse and irregular rather than continuous thin bands. The sea appears brighter and more cyan in the captured Breezy frame. Felix has not approved this candidate.

The grayscale images and Luminance.csv use linearized sRGB relative luminance in fixed pixel regions. Mean Y for Clear → Breezy is dock 0.179 → 0.201, midwater 0.362 → 0.432, sky 0.271 → 0.304, horizon 0.354 → 0.411, island 0.204 → 0.232. These regions include the visible scene and are not exposure measurements. Water and cloud animation can affect the comparison.

Breezy-CloudDrift.mp4 is the native approximately 25-second fixed-camera recording. Breezy.jpg and BreezyDriftEnd.jpg bracket approximately that interval, with capture overhead. SkyShift.ps1 compares high-pass sky features and finds a best shift of about +125 px horizontally, 0 vertically, with similarity 0.577 versus 0.127 at zero shift. Native cloud evolution and the weak features limit the precision of this estimate. It does not establish a uniform speed for all clouds.

## Runtime checks

The actual preview started in Coastal Mist with zero rain. All old preset fields compared equal to the V13 Geometry source in the client. The settled Breezy lighting, water, atmosphere, cloud and correction properties matched the candidate; wind was within its specified range. One Atmosphere, one Clouds and one ColorCorrectionEffect were present.

The test exercised Mist → Breezy, retargeted at the midpoint to Storm, then selected Breezy, Clear and Breezy. The midpoint and first retarget frame had essentially identical brightness, haze and wind. Storm settled at wind 200 and rain intensity 1. Clear settled at wind 80 and rain intensity 0. No console output was returned. The test used scripted selection, with no physical input or device QA.

## Files and rollback

Presets.luau contains the data, Controller.luau owns the blend and gust, Rain.luau retains the V13 Geometry implementation, and Preview.client.luau supplies the entry point and controls. In Place1 the V14 LocalScript is enabled and V13 Geometry is disabled. To roll back, stop the Place1 playtest, disable the V14 LocalScript and re-enable the V13 Geometry LocalScript in Edit. No place file was saved or published.
