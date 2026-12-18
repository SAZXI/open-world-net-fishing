# NPC quest dialog UX review

## Evidence and scope

This review combines source inspection of the [quest dialog controller](../../../src/StarterPlayer/StarterPlayerScripts/Economy/NpcQuestUiController.luau) and [viewport scaler](../../../src/StarterPlayer/StarterPlayerScripts/ResponsiveHud.client.luau) with desktop and two simulated phone Studio Play observations. It examines the path from discovering a quest to accepting, collecting and turning it in. No production files were changed. Physical touch behavior and player comprehension remain unverified.

## Desktop observation

In Play, navigate to Barnaby and press E. The available quest displayed its title, dialogue, 0 / 3 Perch progress, rewards and Accept Quest action. The screenshot showed the dialog over the world. Runtime AbsoluteSize measured the close button at 28 × 28 and the action at 158 × 36. The dialogue label measured 344 × 48 with TextBounds of 341 × 24. These bounds apply to this text and session only.

An initial diagnostic attempted to open the controller through a separate command context and encountered an uninitialized local dialog. Normal prompt interaction then opened the dialog successfully. No quest was accepted or turned in. Studio returned to Edit mode without saving.

## Follow the task

| Stage | Current source behavior | Question for a study |
| --- | --- | --- |
| Discover | An overhead exclamation mark denotes availability. A question mark denotes an active quest, with color indicating readiness. | Can players distinguish collecting from ready to turn in without relying on color? |
| Review | The dialog shows the NPC, dialogue, objective, bag count and rewards. | Can players explain which fish will be consumed before accepting or turning in? |
| Collect | The action label reports remaining fish when the quest is not ready. | Does the player understand why turn-in is unavailable? |
| Turn in | A ready quest offers Turn In. A successful response shows a completion summary and rewards. | Can players identify the awarded amount and the next action? |
| Recover | A too-far response closes the dialog and shows a move-closer message. Missing fish produces a toast. | Can players recover after the toast disappears? |

## Acceptance and recovery observation

In a separate desktop Play session, clicking Accept Quest changed the action to “Need 3 more Perch” and the count to “Perch in Bag: 0 / 3”. A toast named the accepted quest. Clicking the unavailable action left the count and action unchanged. Closing and reopening the dialog retained the collecting state during that session. The overhead indicator set contained a question mark for the active quest and an exclamation mark for the other available quest.

This checks the collecting state and a return path. It does not establish how people interpret the indicator or whether a completed turn-in succeeds. The Studio console reported memory-only persistence. Play was stopped and the place remained unsaved.
## Simulated phone observations

| Studio viewport | Scale | Close AbsoluteSize | Action AbsoluteSize |
| --- | --- | --- | --- |
| iPhone 17 Pro, 750 × 381 | 0.635 | 17.78 × 17.78 | 100.33 × 22.86 |
| iPhone 7, 666 × 374 | 0.6233 | 17.45 × 17.45 | 98.49 × 22.44 |

The available dialog rendered on both simulated phones. Its subtitle and protection note appeared small in the captures. The prompt was activated with keyboard input, so these observations do not establish touch usability. Other quest states, localization, gamepad focus and participant comprehension need separate checks.

The simulator returned to its default device. The reported edit and play quality values matched their starting values. Studio was in Edit mode after testing and the place was not saved.
## Size and layout risks

The close button has a declared size of 28 × 28 offset units. The action button is 158 × 36. The shared scaler includes NpcQuestHUD and uses the smaller of viewport width / 1020 and height / 600, capped between 0.55 and 1 except near full size. The following estimates assume the declared offsets scale uniformly and use illustrative camera viewport dimensions.

| Viewport | Scale | Close size | Action height |
| --- | --- | --- | --- |
| 1280 × 720 | 1 | 28 × 28 | 36 |
| 750 × 381 | 0.635 | 17.8 × 17.8 | 22.9 |
| 666 × 374 | 0.623 | 17.5 × 17.5 | 22.4 |

The estimates and measured phone sizes fall below the workspace mobile QA target of 44 × 44 rendered pixels for the close and action controls. Physical hit behavior still needs testing. The dialog uses fixed heights for wrapped dialogue and small text, so long dialogue and localization deserve separate checks. The controller sets IgnoreGuiInset to false and does not explicitly set ScreenInsets.

## Compare alternatives

Start with a larger close hit area and a taller primary action. At scale 0.635, a 44-unit rendered dimension needs approximately 69.3 offset units before scaling. Enlarging every element by that factor can crowd the dialog. Consider a compact layout with a scrollable dialogue region, a persistent action area and clear labels for readiness. Check that expanded hit areas do not overlap adjacent controls.

The dialog displays a note about which matching fish are used. Test whether participants notice and understand that note. If they need to protect a particular fish, evaluate a preview of the items consumed before committing. Confirm that the preview matches server selection rules and current inventory.

## Compare a reflowing dialog

Open the [quest dialog study](../../../assets/ui_ux_study/quest-dialog-study.html). Switch between proportional scaling and reflow, then try the phone presets, 200% text and long dialogue. The proportional view is a schematic based on the controller dimensions. Its scale uses the available study width and the selected viewport height. Browser CSS pixels and Studio units have different rendering contexts.

The reflow version keeps the close control at least 44 CSS pixels wide and tall and lets content grow. Accept the quest, simulate three catches, review the consequence and confirm. Use Escape to close and reopen to check that progress remains. The browser prototype uses fictional state and has no Roblox connection.

Chrome showed the reflow and proportional views and keyboard focus returning to the open button after Escape. The automated interface test also checks reopening. The study’s measured close control was 44 × 44 CSS pixels in reflow and about 17.8 × 17.8 in the modern phone proportional view. These observations do not establish physical touch usability or screen-reader support. Test with relevant players and assistive technology before implementation.

Run `node --test assets/ui_ux_study/quest-dialog-study.test.cjs` for state transitions, scale calculations and interface behavior checks.
## Verification plan

Desktop and two simulated phones were checked for the available state. Collecting was checked on desktop. Open ready and completed states. Measure visible controls and inspect long dialogue, safe insets and overlap with other HUDs. Exercise touch, mouse and gamepad separately. Observe whether participants can accept a quest, explain the requirement, turn it in and recover after moving away. Record observed behavior separately from source-based predictions. Exit Play mode after testing and leave the place unsaved unless asked.
