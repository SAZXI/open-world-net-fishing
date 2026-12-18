# Adaptive List Detail Practice

## Choose the pattern

The [Android canonical layout guidance](https://developer.android.com/develop/ui/views/layout/canonical-layouts) describes a list-detail layout for entries with independently meaningful details. A supporting pane serves content that depends on the primary content, such as editing tools alongside a document. A feed presents a collection of comparable items.

For a fish collection, a species detail can be understood on its own. Use a list-detail pattern when comparing a list with one selected species helps the task. A gallery may be more useful when visual browsing dominates.

## Try the prototype

Open the [adaptive collection](../../../assets/ui_ux_study/list-detail.html). Select a fish at a narrow width, widen the window, then narrow it again. The selected species remains visible. Use Back to return to the list and check that focus returns to the selected entry. Try opening a species link directly and using browser Back and Forward.

The prototype uses a 720 CSS pixel breakpoint as a study choice. Android window size classes use platform-specific units and thresholds. Choose a production breakpoint by measuring content fit, including translated labels and enlarged text.

| Situation | Proposed behavior |
| --- | --- |
| Wide, no selection | Show the list and an instruction in the detail pane. |
| Wide, selected | Show both panes and mark the selected entry in the list. |
| Narrow, no selection | Show the list. |
| Narrow, selected | Show the detail and a Back action. |
| Resize | Preserve selection and move focus if its pane disappears. |
| Back | Return to the list and restore focus to the previous entry. |

## Evaluate

Ask a participant to find a species from a named zone and return to browse another. Observe selection, understanding of Back and recovery after resizing. Repeat with keyboard and touch. Check long names, zoom and screen-reader announcements. The state tests cover selection and resize logic. Rendered behavior and assistive technology still need evaluation.
