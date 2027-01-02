# Motion Lab 02 — coverage only

## Result

The approved 160 × 160 stud material domain is running in the local `FISHNETT WATER PROTOTYPE.rbxl` Play session. It is centered at the origin with 2-stud spacing, 81 × 81 vertices and 12,800 triangles. One continuous mesh shares vertices across every cell. The boundary moves with the same parcel displacement as the interior.

Lab 02 reuses the unchanged [Lab 01 parcel field](../fluid_kinematics_lab_01/ParcelField.luau). Wavelengths, amplitudes, horizontal displacement, directions, phases, gravity, depth, material, water level and the 25 reference parcel labels remain unchanged. The reference grid extends to the new domain at the same 8-stud interval. The trace toggle and time/view controls remain available. The source defaults to 160; an 80-stud attribute setting was used only for the instrumented control.

## Studio verification

The native bridge identified the local prototype as place ID 0. Only its explicit Studio ID was used. Lab 01 source and recordings remain intact. Its temporary renderer is disabled while Lab 02 runs. No save, publish, upload, Argon change or production edit was issued.

The running client checked 5,043 overlap samples at three times. Maximum difference across position, normal, velocity and acceleration was zero. This checks coordinate indexing against the shared field. The full-domain sampled minimum horizontal Jacobian determinant was 0.68654. The unchanged analytic steepness bound is 0.34414, below the fold threshold of 1. The 2,890 derivative and temporal checks passed. There are no internal tile joins because the mesh is shared.

Pause/reset, play, trace off/on and all three camera controls were exercised. Trace transparency read 1 when off and 0 when on. At the fixed grazing view the near patch edge no longer dominates the foreground. The finite far boundary remains visible. The motion itself is unchanged, including its broad wave shape.

![80-stud control at t=0](Pinned80-Grazing.jpg)
![160-stud candidate at t=0](Pinned160-Grazing.jpg)
![160-stud side](Pinned160-Side.jpg)
![160-stud overhead](Pinned160-Overhead.jpg)

[80-stud normal-speed recording](Control80-Grazing-Play.mp4) · [160-stud normal-speed recording](Approved160-Grazing-Play.mp4)

Both recordings completed without capture warnings. They start from the same reset phase and grazing camera. Earlier preliminary captures in this folder were superseded because the Studio command bridge reset the camera. The pinned captures and linked recordings are the comparison evidence.

## Measured cost

The instrumented 80 and 160 controls used the same viewport and unchanged graphics settings. The observed viewport was 931 × 764; saved quality reported Level10 and rendering quality Level21 at the end of the comparison. Each measurement collected 120 render updates, with tracing on.

| Domain | Vertices / triangles | Script update p50 / p95 / peak | Frame interval p50 / p95 / peak |
| --- | --- | --- | --- |
| 80 × 80 | 1,681 / 3,200 | 2.39 / 3.15 / 3.71 ms | 16.65 / 17.92 / 18.21 ms |
| 160 × 160 | 6,561 / 12,800 | 8.92 / 10.83 / 12.38 ms | 16.66 / 19.42 / 21.05 ms |

Area increased 4×. Vertex count increased 3.90×, and median measured script update duration increased about 3.73×. Frame intervals include scheduling and rendering. These short samples do not establish GPU cost or a 4× FPS change.

## Source and restore

`MotionLab.client.luau` is the separate Lab 02 source. Its Studio-only instance is `StarterPlayer.StarterPlayerScripts.FluidKinematicsMotion02`. It requires the unchanged `ReplicatedStorage.FluidKinematicsLab01.ParcelField`. To return to Lab 01, stop Play, remove only the Lab 02 temporary script, and re-enable `FluidKinematicsMotion01`. Do not save over the original place.

No device, GPU, persistence, production or visual approval test was performed. The supplied original reference video was not re-viewed during this coverage-only pass.
