# V13 native rain comparison

V13 retains V12's stationary world-space origins, gravity, direction, rhythm and weather controller. The only changes are in the rain layer.

| Layer | Nominal rate/sec | Size | Midlife transparency |
|---|---:|---:|---|
| Near | 95 | 0.18 | 0.40–0.47 |
| Middle | 245 | 0.32 | 0.30–0.37 |
| Distant | 260 | 0.40 | 0.30–0.37 |

The client read approximately 600/sec across 18 native emitters. Native rendered particle count is not exposed by this check. The default and alternate views still showed most clearly in the upper view, with limited rain contrast over water. The geometry alternative was tested because that depth cue remained weak.

See the [matched comparison and recordings](../v13_geometry/README.md). V12 and V13 source remain available for rollback.
