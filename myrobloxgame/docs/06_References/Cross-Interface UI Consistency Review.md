# Cross-Interface UI Consistency Review

This source review compares the Drift Isles market, boat dock and fish book. It identifies design questions for a playtest. No gameplay scripts or place file were changed.

## Shared conventions

| Element | Source observation | Design implication |
| --- | --- | --- |
| Close | Each modal creates a 28 × 28 offset TextButton with a × glyph, positioned 14 units from the right and 12 from the top. | The repeated placement supports recognition. Check actual hit regions and whether the glyph is understood on each device. |
| Typography | The close buttons use GothamBold at size 14 and the same background and text colors. | Preserve the shared visual role when revising size or labels. Check contrast over the rendered background. |
| Escape | Each controller listens to InputBegan, skips processed input and calls its close function on Escape. The economy controller closes both market and showcase. | Test Escape with Roblox menus and with multiple interfaces open. Define which surface owns dismissal. |
| Layering | The three ScreenGuis set DisplayOrder to 15. | Equal values alone do not prove simultaneous overlap. Test opening paths and notification placement. |

Source references · [Market](../../../src/StarterPlayer/StarterPlayerScripts/Economy/EconomyUiController.luau), [boat dock](../../../src/StarterPlayer/StarterPlayerScripts/Boats/BoatUiController.luau), [fish book](../../../src/StarterPlayer/StarterPlayerScripts/Economy/FishBookUiController.luau).

## Size and input

The [viewport scaler](../../../src/StarterPlayer/StarterPlayerScripts/ResponsiveHud.client.luau) computes a scale from viewport width and height and clamps it to 0.55–1. If a 0.623 scale applies uniformly, a 28-unit close control would appear about 17.4 units wide and high. Measure AbsoluteSize and the usable hit region in Studio and on physical touch devices before treating this estimate as a defect.

The reviewed files connect close buttons through MouseButton1Click. A search of the client scripts found no explicit SelectedObject or NextSelection direction assignments. Roblox can provide default navigation, so verify actual controller behavior before concluding that focus is unavailable.

## Proposed shared behavior

Define a consistent close control with a recognizable label or symbol, adequate rendered hit area, visible focus and a predictable return destination. Keep the close operation local to the active surface. A destructive action such as canceling a course needs its own label and consequences.

Review whether a shared component would reduce inconsistent fixes. Keep each modal’s open, close and distance rules with its owner. Decide how the active modal is tracked before changing input routing.

The [dialog stack exercise](../../../assets/ui_ux_study/modal-stack.js) explores a list refresh while a confirmation is open. It retains top-dialog focus and falls back to an available control if the previous target disappears. This is a model for discussion and has no connection to Roblox input.

## Verification

1. Open each modal with mouse, touch and controller input. Locate Close and return to play.
2. Measure the rendered control and check nearby targets at compact landscape sizes.
3. Open another eligible surface or notification. Test which one receives input and which closes on Escape.
4. Select an item and refresh the list. Check focus location, activation and return focus after dismissal.
5. Record the build, input device, viewport, screenshots and outcome. Revisit the design proposal after observing failures.

The [learning guide](UI%20and%20UX%20Design%20Learning%20Guide.md) covers shared components and focus. This review supplies source observations and test questions. It does not establish live game behavior.
