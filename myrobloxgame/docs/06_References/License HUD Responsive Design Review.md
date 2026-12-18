# License HUD responsive design review

## Scope

The [design decision memo](License%20HUD%20Design%20Decision%20Memo.md) connects this review to a comparative study plan.

This review examines the current [License UI source](../../../src/StarterPlayer/StarterPlayerScripts/Economy/LicenseUiController.luau) and one desktop Studio Play session. No game code or place file was changed. Phone layouts, touch input and gamepad navigation remain unverified.

## Findings

| Source evidence | Design concern | Confidence |
| --- | --- | --- |
| The rank label spans x=54–146 and the right-anchored XP label spans x=134–192 inside the pill. Both span y=6–24. | Their rectangles overlap by 12×18 offset units. Long ranks and large XP values may collide. | Geometry confirmed. Actual glyph overlap remains unverified. |
| The pill is 204×42 and the rebirth button is 238×28 offset units. | Both heights fall below the workspace's 44-pixel touch target before any scaling. | Declared sizes confirmed. Measure rendered hit areas on touch devices. |
| The popover is 266×336 at (18,64) and uses fixed text heights. Several labels truncate at the end. | Larger text or longer translations may hide requirements and rewards. | Source risk. Check actual text bounds and viewport clearance. |
| The first rebirth press changes the button to a reset warning. Closing the popover clears confirmation. | The warning needs enough space to explain the consequence before the second press. | Interaction specified in source. Comprehension remains untested. |
| The screen sets IgnoreGuiInset to false. | Device-safe coverage and overlap with other HUDs still need inspection. | No explicit DeviceSafeInsets assignment in this controller. |

Run `node assets/ui_ux_study/research/license-layout.cjs` to reproduce the offset measurements. Its tests characterize the current source and should be reviewed when the UI changes.

## Proposed alternatives

![Current license pill and two proposed layouts](../../../assets/ui_ux_study/research/license-hud-concepts.svg)

![Typography comparison with typical and long rank names](../../../assets/ui_ux_study/research/license-type-study.png)

The rendered comparison uses Segoe UI as a substitute font. At the drawing's fixed units, the current long rank truncates. The expanded alternative wraps onto another line and grows taller. The compact alternative hides the rank until the panel opens. These are schematic observations. Run `assets/ui_ux_study/research/render-license-type-study.ps1` to regenerate the board.

Try the [interactive License study](../../../assets/ui_ux_study/license-study.html). Switch between two-line and compact layouts, enable a long rank, and compare the reset confirmation with unmet requirements. The prototype uses fictional progress and performs no real reset.

For a review, ask a participant to find the next rank and explain the reset. Observe whether the compact layout makes rank information harder to discover. Check keyboard focus after cancellation and after a completed practice reset. Record the actual device and input method.

### Prototype revision

The confirmation now names the current coin balance and license level. After a simulated reset, the rank and next-rank information update with the level. The pill exposes its rank in the accessible name. The status message is updated after the dialog closes so it is available outside the modal.

Automated model and adapter checks cover cancellation, reset, focus calls and the revised warning. They use a simulated document. Native dialog focus, actual announcements and visual reflow still need browser and assistive-technology checks.

The pill can reserve separate columns for level and XP while placing the rank on a second line. This increases its height and may compete with adjacent HUD elements. A compact alternative shows level and XP in the pill and exposes the full rank in the popover. Test whether players need rank at a glance before choosing.

Group perks, records and rebirth under distinct headings. Let labels wrap and size the content from measured text. On short viewports, use a scrolling content area with a reachable close control. Keep the reset warning visible with the confirmation action. Use the project's 44-pixel rendered target as the touch design target and check adjacent controls for overlap.

## Verification plan

1. Inspect desktop and modern and compact landscape phone viewports in Play mode. Record the actual viewport, safe insets, scale and visible HUD elements.
2. Capture the closed pill, open popover and both rebirth confirmation states. Measure absolute rectangles and text bounds with long rank names and large XP values.
3. Check touch clearance against movement controls and neighboring HUDs. Check gamepad focus and return to the pill after closing.
4. Ask players to find their next rank and explain what rebirth resets before confirming. Record mistakes and assistance, then revise the layout if needed.

## Desktop observation

On 18 December 2026, the default Studio viewport reported 1524×764. The HUD reported CoreUISafeInsets and the License pill measured 204×42. Opening it displayed the perks, career records and rebirth section. The captured view showed no obvious collision between the default rank and XP text. The rank label measured 92×18 with text bounds 52×11, and XP measured 58×18 with text bounds 28×11. The overlapping rectangles alone therefore do not establish overlapping glyphs.

The rebirth button measured 238×28 in the initial, disabled state. The screenshot showed small secondary text, particularly the rebirth requirements. This is a readability concern to investigate at normal viewing distance. No confirmation was triggered. The console reported memory-only Studio persistence and no other message in the inspected output.

Studio was returned to Edit mode without saving. The desktop observation does not establish touch target size on phones, behavior with long strings, or player comprehension. Those remain open verification tasks.
