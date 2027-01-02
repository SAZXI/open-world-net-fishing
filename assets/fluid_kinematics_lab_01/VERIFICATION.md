# Fluid kinematics lab 01

## Scope

Fresh motion-only experiment. No V7–V10 renderer, creator assets, texture scrolling, foam, boat physics, weather or gameplay. The local prototype was verified as `FISHNETT WATER PROTOTYPE.rbxl`, place ID 0, initially clean in Edit. The two source files were installed temporarily in its Edit DataModel and tested in Play. No save or publish was issued.

## Model

`ParcelField.luau` maps a fixed material label q = (u,v) to a moving position. For each component, phase = k D·q − ωt + φ, with k = 2π/λ and ω² = g k tanh(kh). Effective visual gravity is 32 studs/s² and depth is 80 studs. The horizontal displacement is b D cos(phase), and vertical displacement is a sin(phase). The time derivatives of that same map give velocity and acceleration. Spatial derivatives give normals and the horizontal Jacobian.

The three wavelengths are 42, 26 and 16 studs, with distinct directions and phases. The single-wave mode uses the first component. Horizontal amplitudes are chosen for this visual study. This superposition is a kinematic approximation, not a nonlinear fluid solver or a calibrated ocean simulation.

The sum of |b k| is 0.34414. Each horizontal Jacobian perturbation has norm at most |b k|, so the horizontal map remains positive definite under this bound. Tracers retain their original q and follow the displaced position. They are not samples taken at fixed world XZ.

## Runtime evidence

The dedicated Studio client reported 2,890 sampled checks passed across single and multi-wave modes, positions and times. Maximum velocity finite-difference error was 0.00279 studs/s. Maximum acceleration error was 0.00775 studs/s². Maximum spatial derivative errors were 0.000126 and 0.000125. Minimum sampled horizontal Jacobian determinant was 0.68964. The bounded temporal-step check reported zero excess.

Pause held a tracer at the same position across two reads. Play changed its position. Trace off set the marker transparency to 1. Single/side and multi/overhead views were captured. The preview was returned to multi-wave, grazing, tracing on and playing.

![Multi-wave grazing view](Multi-Grazing.jpg)

[Normal-speed multi-wave recording](MultiWave-Grazing-Play.mp4) completed without capture warnings. The still views show a deforming 3D outline and distinct surface slopes. The finite rectangular boundary is plainly visible. The recording was captured but not independently reviewed for frame pacing. This is a bounded motion study, not an open-ocean visual approval.

## Controls and files

- `ParcelField.luau` owns the wave equations and numerical checks.
- `MotionLab.client.luau` builds the local mesh, fixed reference grid, parcel markers and camera controls.
- Single and Multi select the wave set. Trace on/off toggles the material markers. Pause/play and Reset time control time. Side, Grazing and Overhead select fixed views.
- The Studio-only instances are `ReplicatedStorage.FluidKinematicsLab01` and `StarterPlayer.StarterPlayerScripts.FluidKinematicsMotion01`. Stop Play and remove only these temporary instances to discard the experiment. No place save is needed.

## Research basis

The supplied references distinguish wave propagation from parcel motion and motivate the dispersion relation and displaced geometry.

- [MIT surface gravity waves](https://ocw.mit.edu/courses/12-802-wave-motion-in-the-ocean-and-the-atmosphere-spring-2008/fca533a5edb5f5d3e975ec4c2e63019f_MIT12_802S08_lec03.pdf)
- [MIT parcel kinematics](https://ocw.mit.edu/courses/12-333-atmospheric-and-ocean-circulations-spring-2004/aa8f2eb1d6dc53b4d47142060a2881ff_ch2.pdf)
- [NOAA ocean waves](https://oceanservice.noaa.gov/facts/wavesinocean.html)
- [GPU Gems physical wave geometry](https://developer.nvidia.com/gpugems/gpugems/part-i-natural-effects/chapter-1-effective-water-simulation-physical-models)
- [Visual reference supplied by Felix](https://www.tiktok.com/@genuinelytwin/video/7725651142314708245)

The reference's broad rolling swells informed the goal. No creator assets were used. The clip was not independently re-viewed during this pass.

## Limitations

No real-device, GPU, frame-pacing, persistence or production testing was performed. The original file was not saved or independently hashed. Felix's visual review remains pending.
