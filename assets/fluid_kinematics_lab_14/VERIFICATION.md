# Motion Lab 14 — large open-ocean comparison

## Review state

The separate Lab 14 experiment is running in the isolated **FISHNETT WATER PROTOTYPE** Studio session. Lab 13 shoreline and Lab 04 offshore controls remain available. The preview is set to 1.5×, low camera, playback on. Visual approval is pending Felix. No place was saved or published.

I recommend reviewing 1.5× first. In the matched views it has rounder, less exaggerated peaks than 2×. The 2× view has more pronounced diagonal highlight patches. These are observations of the lab preview, not a match to the reference clips. The finite test patch and its edges remain visible in wide views.

## Evidence

![Matched reset-time low, side, and overhead comparisons](Matched-T0.png)

Rows are low, side and overhead. Columns are Lab 13, Lab 14 at 1.5×, and Lab 14 at 2×. Captures use matching reset time and camera per row. Capture manifests report dropped capture frames, so the videos cannot establish exact motion smoothness or game FPS.

| View | Control | 1.5× | 2× |
| --- | --- | --- | --- |
| Low | [Lab 13](OceanLow-Lab13.mp4) | [1.5×](OceanLow-Lab14-1p5x.mp4) | [2×](OceanLow-Lab14-2x.mp4) |
| Side | [Lab 13](OceanSide-Lab13.mp4) | [1.5×](OceanSide-Lab14-1p5x.mp4) | [2×](OceanSide-Lab14-2x.mp4) |
| Overhead | [Lab 13](OceanTop-Lab13.mp4) | [1.5×](OceanTop-Lab14-1p5x.mp4) | [2×](OceanTop-Lab14-2x.mp4) |

[Material tracers at 1.5×](OceanLow-Lab14-1p5x-Tracers.mp4) show parcel motion separately from crest travel. Each capture has a matching manifest and presentation timestamps. `BeforeGrid-*` files preserve earlier diagnostic captures before the Lab 14 reference grid was lowered out of the troughs.

## Mechanics and choices

The five existing carrier wavelengths are 64, 42, 26, 16 and 12 studs. The longer components provide rolling shape; shorter components add variation through superposition. Material labels follow horizontal and vertical orbital displacement. Crests propagate through these parcels. The effective gravity is 32 studs/s² and the reference depth is 80 studs. Neither changes Roblox Workspace gravity.

For each carrier, `k = 2π/λ`, `ω² = g k tanh(kh)`, and phase speed is `ω/k`. The offshore approximation for group speed is `ω/(2k)`. The group modulation travels independently of the carrier phase. Approximate speeds and periods below are in studs and seconds.

| λ | Period | Crest speed | Group speed |
| ---: | ---: | ---: | ---: |
| 64 | 3.54 | 18.05 | 9.03 |
| 42 | 2.87 | 14.63 | 7.31 |
| 26 | 2.26 | 11.51 | 5.75 |
| 16 | 1.77 | 9.03 | 4.51 |
| 12 | 1.53 | 7.82 | 3.91 |

Wind is represented by a slowly varying deterministic direction and its projection onto each carrier, changing energy weights smoothly. It is an artistic forcing approximation, not a wind-wave growth solver. Carrier directions remain fixed. Two long carriers have a traveling amplitude envelope; its speed is the deep-water group approximation. Analytic position, spatial derivatives, velocity and acceleration include the time-varying weights. Both horizontal and vertical displacement scale with the selected height profile.

The finite-depth relation predicts lower phase speed and shorter wavelength at fixed frequency as depth decreases. This experiment retains the accepted Lab 13 stylized shore/swash at local `z ≥ 32` and blends into it over `z = -32..32`; it does not solve physical shoaling, refraction or breaking. The offshore depth is a model parameter, not surveyed bathymetry.

Reference direction supplied by Felix and Mir was broad rounded swells and layered, variable peaks and troughs. The three clips were not independently watched in this pass. The local [Ocean Wave Animation and Performance Study](../../myrobloxgame/docs/06_References/Ocean%20Wave%20Animation%20and%20Performance%20Study.md) was consulted. The separately named Roblox Ocean Wave Mechanics Guide could not be located in the checkout.

- [Illegal Surfing reference](https://www.tiktok.com/@illegalsurfing_rblx/video/7725261752392305934)
- [Pirate Company reference 1](https://www.tiktok.com/@genuinelytwin/video/7725651142314708245)
- [Pirate Company reference 2](https://www.tiktok.com/@genuinelytwin/video/7725288129598393620)
- [MIT surface gravity waves](https://ocw.mit.edu/courses/12-802-wave-motion-in-the-ocean-and-the-atmosphere-spring-2008/fca533a5edb5f5d3e975ec4c2e63019f_MIT12_802S08_lec03.pdf)

## Runtime checks

[StudioValidation.json](StudioValidation.json) records the native Studio Luau validation. The offshore RMS sample covers `x=-80..80`, `z=-240..-32` at 8-stud intervals, `t=0..60` at 1-second intervals, 34,587 samples. RMS height is measured from mean water level.

| Profile | RMS (studs) | RMS / Lab 13 | Peak absolute height (studs) |
| --- | ---: | ---: | ---: |
| Lab 13 | 1.0895 | 1 | 2.8491 |
| 1.5× | 1.6337 | 1.4995 | 4.3709 |
| 2× | 2.1782 | 1.9993 | 5.8278 |

The conservative offshore carrier steepness bound including wind/group weights is 0.8452. The minimum sampled horizontal Jacobian is 0.3722 and minimum sampled triangle determinant is 1.475. These are sampled checks, not a global proof for all blended geometry. Shore position and angle differences and the tested tile seam were zero. Maximum render/field position discrepancy was 0.0000153 studs; normal discrepancy was 0.0000112°. Velocity and acceleration finite-difference discrepancies were 0.00160 and 0.00128 respectively. Tracers were checked against the material field. Waterline residual was below 0.000001 studs.

## Desktop cost

[UpdateBenchmark.json](UpdateBenchmark.json) reports one sequential Studio run, 100 measured updates per profile after 10 warmup updates. This is CPU field evaluation plus mesh writes, not GPU time or frame rate. Differences between the two candidate timings can reflect run variance.

| Profile | Median | p95 | Peak |
| --- | ---: | ---: | ---: |
| Lab 13 | 15.68 ms | 18.92 ms | 22.98 ms |
| 1.5× | 30.56 ms | 35.34 ms | 41.52 ms |
| 2× | 28.75 ms | 33.35 ms | 44.39 ms |

The candidate costs roughly twice the baseline per measured update. No GPU, mobile or device-performance conclusion follows from this run. One grazing 2× capture showed a transient comb-like transparency artifact; a temporary opaque diagnostic removed it and the original transparency was restored. The numeric seam checks do not rule out rendering artifacts.

## Files and scope

`OceanField.luau` owns the analytic field, `OceanRender.luau` the cached mesh evaluation, `Validation.luau` the numerical checks, and `Controller.client.luau` the preview controls. The generator and preview scripts are `build-controller.cjs` and `make-preview.ps1`. Existing lab modules are dependencies. No production scripts, source sync, gameplay, atmosphere, textures, foam or boat physics were changed. No place save or publish was performed. The preview remains reversible in the isolated Studio session.
