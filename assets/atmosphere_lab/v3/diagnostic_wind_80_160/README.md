# Wind 80 and 160 comparison

Both holds used Coastal Mist, the fixed V3 camera and unchanged scene values. Client wind was set along +X, settled for 5 seconds and recorded for approximately 25 seconds.

| Wind | Estimated rightward sky shift | Best correlation | Zero-shift correlation |
|---|---:|---:|---:|
| [80](Wind80.mp4) | 73 px | 0.606 | 0.365 |
| [160](Wind160.mp4) | 104 px | 0.464 | 0.381 |
| [Prior 40](../diagnostic_wind/Wind40.mp4) | 28 px | 0.716 | 0.521 |

The earlier narrower sky sample estimated 31 px for wind 40. The same high-pass luminance comparison was repeated over a wider sky area for this table. [CompareSky.ps1](CompareSky.ps1) excludes the control panel and foreground. Positive shifts indicate rightward movement. Cloud shape evolution and repeating features make the 160 estimate especially uncertain.

Start and end frames are alongside the labeled, normal-speed clips. Wind 80 shows clearer coherent drift than 40. Wind 160 looks plausible as a brisk moving sky, with more visible shape evolution and a weaker feature match. It is a candidate for Felix's review.

Place1 was left in Play with a temporary client wind of 160. The V3 endpoints and five-second controller remain unchanged. Selecting another preset and returning to Mist restores its configured wind of 8. No additional speed trials were run.
