# Story Dialogue Accessibility Case Study

## Review scope

The [story interface](../../../src/StarterPlayer/StarterPlayerScripts/Story/StoryUiController.luau) presents one dialogue line at a time. The [episode configuration](../../../src/ReplicatedStorage/Shared/StoryEpisodesConfig.luau) supplies the text, speaker and role. The initial review used source inspection. Later Studio measurements appear below. No participant study was conducted.

## Read the layout

The modal is 440 × 176 offset units before responsive scaling. The dialogue button is 72 units high, with 8 units of padding at the top and bottom. It uses wrapped text at size 13. The Next button is 88 × 28 and Skip is 54 × 22. A source scan found 96 dialogue text entries, with the longest at 135 characters. Character count alone cannot establish how many lines fit.

The [viewport scaler](../../../src/StarterPlayer/StarterPlayerScripts/ResponsiveHud.client.luau) scales managed interfaces between 0.55 and 1. At the minimum scale, the nominal 13-unit text becomes approximately 7.15 units. Actual displayed text, clipping and hit areas need measurement in Studio and on devices.

The speaker name grows horizontally from a fixed position while the role starts at another fixed position. Test the longest speaker and role combination for overlap. The episode header truncates, so the player may lose part of the title. The hint names keyboard Enter and clicking. The visible Next action provides another path. The source binds Return while the modal is visible and ignores processed input.

## Estimate text fit

Run `& './assets/ui_ux_study/research/measure-story-dialogue.ps1' -FontSize 13` from the workspace root. Repeat with 16 and 20. The script uses Windows drawing metrics with Arial to estimate the height of all 96 source lines. It compares each estimate with the 56-unit inner height of the current dialogue button.

| Text size | Width 388 | Width 320 | Width 260 |
| --- | --- | --- | --- |
| 13 | 0 | 0 | 2 |
| 16 | 46 | 84 | 94 |
| 20 | 87 | 94 | 96 |

Counts are estimated overflows from the local run. Width 388 subtracts the source frame margins and horizontal padding. The smaller widths are hypothetical reading areas. At 13, the two lines flagged at width 260 were `VO_S1_E14_03` and `VO_S1_E15_04`.

Arial and Windows drawing metrics differ from Roblox Gotham and the engine’s wrapping and padding. The estimate also holds the available height fixed when text grows. Measure actual `TextBounds` and `AbsoluteSize` in Studio with the intended font, scale and text settings before deciding which lines clip.

### Studio verification

On 18 December 2026, a Play Solo client at 1524 × 764 measured all 96 lines with `TextService:GetTextBoundsAsync`, using the dialogue button’s `FontFace`, width 388 and a height threshold of 56. All measurements succeeded.

| Text size | Estimated bounds above 56 |
| --- | --- |
| 13 | 0 of 96 |
| 16 | 0 of 96 |
| 20 | 75 of 96 |

A temporary client-only clone showed the last line of episode 15 at size 20. In the original 408 × 72 button the enlarged text was visibly cut off. Expanding the cloned panel to 560 × 240 and the button to 528 × 128 displayed the full line. The expanded button reported text bounds of 480 × 60. The clone was removed and Play mode ended. The console reported memory-only Studio persistence.

These measurements cover one desktop viewport and the current font. They do not establish mobile, controller, localization or player comprehension results. The Windows estimates above differ from the engine measurements and should be used for rough planning only.

## Compare two proposals

1. Keep the compact panel on large displays. On narrow displays, use a wider proportion of the safe area, stack the speaker and role when needed, and let the body grow. Give long dialogue a scrollable reading area with Next and Skip outside it.
2. Use a dedicated reading panel across devices. Give the text more room and keep progress visible. This can obscure more of the world, so test whether players understand how to return to fishing.

For either proposal, preserve the current line when the viewport changes. Use input-appropriate instructions and a visible focus indicator. Define how focus returns to play after Finish or Skip. The current Skip action sends a completion request with a skipped flag when the episode is not a replay. Confirm that behavior with the narrative team before changing its meaning.

![Concept comparison of compact and wider dialogue panels](../../../assets/ui_ux_study/research/story-reading-concept.png)

The illustration uses the final line of episode 15. Panel A is a compact redesign and panel B gives the text more space. Both are concepts at the same scene scale. Regenerate the illustration with `& './assets/ui_ux_study/research/render-story-reading.ps1'` from the workspace root.

## Decision after the compact playtest

The [live menu review](UI%20and%20UX%20Design%20Learning%20Guide.md#145-check-compact-story-and-menu-ownership) found that opening the dock or market could cover dialogue while Next remained usable. In both tested cases, clicking Next advanced the line with the menu still open. The risk is losing the opportunity to read a line. The test establishes the interaction in one simulated viewport.

### Proposed behavior

Give the active menu ownership of input. Suspend the story presentation when a menu opens and retain the episode ID and current line locally. Restore the dialogue and its focus when the menu closes. Keep pending unlocks available through the Fish Book story list, which already exposes Watch for pending episodes in the [source](../../../src/StarterPlayer/StarterPlayerScripts/Economy/FishBookUiController.luau).

For an active fishing challenge, keep the timing feedback and its input available. Queue the story notice until the challenge ends. If the player leaves the session, define whether reading resumes at the first line or a saved line. Current source keeps the active line in client memory.

### Acceptance checks

1. Open the dock or market during a story line. No story text or Next action should be exposed beneath the menu.
2. Attempt Next and Return while the menu owns input. The story line should remain unchanged.
3. Close the menu. The same line should appear with a clear focus destination.
4. Unlock an episode while a menu is open. Close the menu and confirm the notice or a discoverable pending entry remains.
5. Repeat with touch and controller, enlarged text and an active challenge. Record actual input dispatch, focus, reading bounds and any unintended advances.

This is a design proposal. The [interactive comparison](../../../assets/ui_ux_study/story-hud-overlap.html) models the ownership rule and line restoration. Production behavior has not been changed.

## Test the reading task

### Plan the available space

Run `node assets/ui_ux_study/research/story-layout.cjs` to compare sample safe areas. The [layout exercise](../../../assets/ui_ux_study/research/story-layout.cjs) first calculates the text width, then accepts a measured text height at that width. It reserves space for the header and actions, stacks actions when their labels need more width, and selects body or panel scrolling when height is limited.

The exercise uses proposed 44-unit targets and assumes single-line button labels. Supply actual safe-area dimensions, measured label widths and header height for each input and locale. Check that the scroll area can receive focus and that all actions remain reachable. The exercise does not reproduce Roblox scaling or establish touch usability.

Open the [reading prototype](../../../assets/ui_ux_study/story-reading.html) to compare compact and wider panels using episode 15 dialogue. Change text size halfway through the episode, go back, and try skipping and replaying. The preview preserves the current line when settings change. It uses a scrollable page for enlarged content and does not simulate Roblox input or game progression.

Use the longest lines, a long episode title and a speaker change. At each supported viewport, record the rendered text bounds, any clipped characters, button hit areas and overlap. Repeat with touch, keyboard and controller input. Check whether a player can read at their own pace, advance one line, skip intentionally and replay an episode. Ask what Skip means before activating it.

Record the build, device, viewport, scale, input, line and observed outcome. Check text with assistive technology where supported. Compare the two proposals with equivalent episodes and record assistance and unintended advances. Keep observations separate from predictions until the tests have run.
