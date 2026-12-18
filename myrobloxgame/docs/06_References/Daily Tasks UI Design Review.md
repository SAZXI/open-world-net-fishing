# Daily Tasks UI Design Review

This review combines source inspection with a Studio Play Solo check of the Drift Isles daily and weekly task panel. No game scripts were changed and the place was not saved.

## Evidence and implications

| Source observation | Design question | Verification |
| --- | --- | --- |
| The modal is centered at 440 × 412 offset units. The Tasks pill has a right offset of 332 and a size of 122 × 36. | Can players reach the panel and pill on compact screens? | Measure actual rendered bounds against the safe area and neighboring HUD controls. |
| Claim is 96 × 30, Close is 28 × 28, and the tabs are 78 × 26 and 82 × 26. | Are targets comfortable to tap, especially after scaling? | Measure absolute hit regions and test with physical touch. The workspace mobile QA guide uses 44 × 44 rendered pixels as its project target. |
| Task titles truncate at the end. Progress and reward share a single 11-unit text line. | Can players understand long goals and distinguish progress from rewards? | Try “Catch 12 Fish in Challenge Mode” and large reward values at compact widths. |
| The pill shows daily completion while its dot reflects claimable daily and weekly rewards. | Does a player understand why the dot appears when daily tasks are complete or unchanged? | Test weekly-only rewards and ask what the dot means before opening the panel. |
| Claim sends a remote event. Reward results trigger a toast and refresh; the card handler has no local pending state. | Does repeated tapping feel responsive during a delayed response? | Observe rapid taps, delayed results and rejection. Review server validation separately before drawing security conclusions. |
| The tab selection is indicated by background color. | Can players identify the selected tab without relying on color alone? | Check visual and controller focus cues, including a low-color view. |

## Geometry estimates

The [viewport scaler](../../../src/StarterPlayer/StarterPlayerScripts/ResponsiveHud.client.luau) computes a scale from viewport width and height, with a floor of 0.55. At 666 × 374, its formula gives about 0.623. If applied uniformly to the panel, the 30-unit claim height becomes about 18.7 units and the close control becomes about 17.5 × 17.5. Without scaling, a centered 412-unit panel extends 19 units beyond each vertical edge of that viewport.

These are conditional estimates. The Studio measurements below confirm uniform size reduction in the two tested phone presets. Insets, other UI layers and device density can change the usable area. Run `node assets/ui_ux_study/research/daily-panel-layout.cjs` to compare assumptions.

## Studio observations

The desktop viewport was 1524 × 764. The panel measured 440 × 412 and Close measured 28 × 28. The Daily and Weekly tabs measured 78 × 26 and 82 × 26. The Weekly tab opened successfully with a mouse click.

| Device preset | Client viewport | Panel | Close | Task button in progress |
| --- | --- | --- | --- | --- |
| iPhone 7 | 666 × 374 | 274.3 × 256.8 | 17.5 × 17.5 | 59.8 × 18.7 |
| iPhone 17 Pro | 750 × 381 | 279.4 × 261.6 | 17.8 × 17.8 | 61.0 × 19.1 |

These values came from client AbsoluteSize during Play Solo. The panel and controls scaled in these presets. The task buttons measured here showed In Progress and were inactive. Claim uses the same source dimensions. The phone screenshots showed the whole panel on screen and small text. Physical touch comfort, screen-reader behavior, controller navigation and successful claims remain untested.

Studio reported memory-only persistence. The console showed no additional errors during the sampled play sessions. Play mode was stopped and the original device, reported graphics and memory values were checked after stopping simulation. No place save was performed.

## Proposed iteration

1. Measure the panel, pill, buttons and safe area in desktop and compact landscape Play Solo. Record screenshots and absolute bounds.
2. Sketch a panel that fits the available area and scrolls its task list when needed. Reserve space for a reachable Close control and visible tab selection. Allow titles to wrap and separate progress from reward when space is tight.
3. Show a pending claim state until the server responds. Preserve the task and allow recovery after a rejection or uncertain result. Keep reward authority on the server.
4. Test daily and weekly states, all claimed, a bonus available, long titles and a delayed response. Check touch, keyboard and controller navigation. Ask players to find and claim a weekly reward, recording first action, errors and recovery.

The [responsive task-panel prototype](../../../assets/ui_ux_study/task-panel.html) explores this iteration with fictional data. It wraps titles, scrolls the task list when space is limited, marks the active period and shows pending and failed claims. Use the lost-response control to see why an unknown outcome needs a status check before another claim. The simulation reuses the [daily practice model](../../../assets/ui_ux_study/daily-practice.js). Its web target sizes and layout are study choices. A Roblox implementation needs platform-specific sizing and a new playtest.

## Visual study

![Task panel layout concepts](../../../assets/ui_ux_study/research/task-panel-study.png)

The illustration compares a wider panel with a compact layout. The compact list shows a partial next row and a scroll indicator. The header and claim action remain visible. The active period uses a label, a distinct background and an underline.

Regenerate the drawing with `& ./assets/ui_ux_study/research/render-task-panel-study.ps1` from the workspace root on Windows. It is a concept illustration with fictional data. It does not show the rendered web prototype or a Studio screenshot.

## Layout feasibility exercise

Run `node assets/ui_ux_study/research/task-panel-layout.cjs` to compare proposed panel bounds at desktop, phone and very small viewport sizes. The model reserves 44 units for controls, accounts for supplied safe insets and switches to a scrolling list or a scrolling panel when space is limited.

The caller supplies measured text heights for the chosen width and font. The sample heights are illustrative. A real implementation must measure text and rendered hit regions, confirm the coordinate units and test navigation through the scrolling content. At very small sizes the model reports unsupported bounds so the design can use a different presentation.

### Roblox text measurements

The [measurement snapshot](../../../assets/ui_ux_study/research/task-title-measurements.json) uses Studio’s TextService for all 28 distinct titles in the current daily and weekly configurations. At the proposed 420-unit text width, all titles fit one line at GothamBold sizes 16, 18 and 20. At 240 units, 4 titles wrap at size 16, 11 at size 18 and 14 at size 20. The measured two-line height at size 20 is 40 units.

Run `node assets/ui_ux_study/research/task-title-review.cjs` to feed the measured heights into the layout exercise. The snapshot test detects changes to the title set. Other widths, fonts and translations need fresh measurements. The service measurements still need a rendered UI check with the chosen label settings.

### Live desktop interaction check

In a later Play Solo session, clicking the Tasks pill opened Daily Tasks. Clicking Weekly changed the title, selected tab, countdown and task rows. Both views showed three task cards and the period bonus. The fresh profile had no ready rewards, so the screenshot did not exercise claiming or a claim-all action.

The desktop capture showed compact progress and reward text beneath each title. The selected tab used a brighter blue background. The close control remained visible in the panel header. These are visual observations from one viewport. Readability at physical viewing distance, keyboard or controller focus, touch targets and the ready-reward state remain unverified in this check. Studio returned to Edit mode afterward. The place was not saved.

### Temporary Studio layout check

A temporary client GUI in Play Solo placed the proposed panel inside a 666 × 374 frame. The screenshot showed the header and footer while the task list exceeded the visible area. The initial mock exposed a missing right margin around row buttons, so the model now reserves an eight-unit scrollbar gutter and includes row padding in its text width. The footer action is also narrower and right aligned. The refreshed 420- and 240-unit measurements above reflect the spacing change.

A second temporary rendering showed the revised row margins, scrollbar and footer alignment. Its three sample title boxes matched their measured text bounds. The visual check covered the compact frame on a desktop viewport.

The mock was created only in the client and disappeared when Play mode stopped. It did not test physical touch, controller navigation, translations or the final revised layout. The place was not saved.

## Sources

- [Daily Tasks UI controller](../../../src/StarterPlayer/StarterPlayerScripts/Economy/DailyTasksUiController.luau)
- [Daily task configuration](../../../src/ReplicatedStorage/Shared/DailyTasksConfig.luau)
- [Weekly task configuration](../../../src/ReplicatedStorage/Shared/WeeklyTasksConfig.luau)
- [Economy state store](../../../src/StarterPlayer/StarterPlayerScripts/Economy/EconomyStateStore.luau)
