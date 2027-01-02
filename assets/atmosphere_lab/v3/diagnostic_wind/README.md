# Native cloud wind diagnostic

Place1 was held on Coastal Mist with the fixed V3 camera. Client GlobalWind was set to +X values 8, 40 and 80. Each hold settled for 5 seconds, followed by approximately 25 seconds of recording. Lighting, cloud appearance and scene remained fixed.

| Wind | Best sky shift | Correlation | Zero-shift correlation | Evidence |
|---|---:|---:|---:|---|
| 8 | +5 px | 0.603 | 0.563 | [Clip](Wind8.mp4) |
| 40 | +31 px | 0.597 | 0.200 | [Clip](Wind40.mp4) |
| 80 | +63 px | 0.461 | 0.095 | [Clip](Wind80.mp4) |

Positive shift means rightward in the fixed view. [CompareSky.ps1](CompareSky.ps1) compares high-pass luminance in the sky, excluding the panel and foreground. The result is an approximate image displacement, with changing cloud shapes, JPEG compression and limited sky coverage affecting the fit. It does not measure world-space cloud speed.

Start and end frames are beside each clip. The 8 hold showed little clear motion. The 40 hold showed a modest rightward movement and is the slowest candidate with a clear shift in this comparison. The 80 hold moved farther and its cloud shapes correlated less closely.

The client-side values produced proportional visible feature shifts, so a server-side assignment was unnecessary. Server and Edit wind were left at zero. After restoring the baseline value 8, the live client was temporarily set to 40 for Felix to review. The V3 preset endpoints and five-second controller remain unchanged. Switching presets returns to their configured values.
