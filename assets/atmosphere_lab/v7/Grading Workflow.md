# Atmospheric grading workflow

Use the same camera, geometry, clock, exposure and weather parameters for each comparison. Capture the Original and each candidate after the five-second transition settles.

## 1. Correct first

Inspect the ungraded dock, water, sky and lamp. Check shadow detail, highlight detail and unwanted color casts. Use the grayscale view and fixed-region luminance samples to distinguish value changes from hue changes. The Original Storm in this pass retained dock detail and showed a cool cast. Exposure and time were left fixed as requested.

## 2. Grade second

Choose the intended relationship between sky, water and foreground. Slate Storm used muted teal-gray water and slate cloud colors. The candidate retained some blue in the rendered sky and water.

## 3. Shape luminance and depth

Compare dock, midwater, sky, horizon and island regions from the same view. Check the buoy separately. Slate recovered dock and midwater luminance relative to V6 Bold. The island remained soft with modest separation from the horizon. See the measurements in the [V7 report](README.md).

## 4. Split tones

Inspect diffuse surfaces and shadows alongside local lights. Keep the lamp's existing warm illumination as the focal accent. Slate used cooler diffuse colors and a near-neutral correction tint.

## 5. Keep it restrained

Compare all three captures in color and grayscale. Look for excessive saturation, crushed detail, bright clipping and a uniform cast. Check more than one region before accepting a grade. If the fixed exposure or time prevents the desired result, flag that as a separate decision.

The screenshot analysis uses linearized sRGB luminance. It cannot establish the renderer's HDR clipping behavior. The script and sampled regions are recorded in [GradeLuminance.ps1](evidence/GradeLuminance.ps1).
