# Roblox UI accessibility guidance review

Reviewed 18 December 2026. Use the [game UI and HUD study map](Drift%20Isles%20Game%20UI%20and%20HUD%20Study%20Map.md) alongside this review.

## Platform guidance

The [Roblox accessibility guide](https://create.roblox.com/docs/production/publishing/accessibility) recommends sufficient text contrast, distinctions beyond color and sound, and support for player preferences. The guide identifies these properties on GuiService.

| Preference | Roblox guidance | Drift Isles review |
| --- | --- | --- |
| Background transparency | Multiply a background's intended transparency by PreferredTransparency. A value of zero makes it opaque. | Inspect HUD pills and modal panels over bright water. Preserve intentional transparent containers and apply the preference to readable surfaces. |
| Text size | PreferredTextSize affects the engine's text rendering. TextScaled text does not follow it, and text constraints can limit the result. | Check fixed-size labels at the largest setting. The catch reveal uses TextScaled. Check long fish names and mutation lines for clipping. |
| Reduced motion | ReducedMotionEnabled indicates a preference for reduced or removed UI motion. | Review the catch reveal's scale tween and glints. Preserve the result and its readable duration when reducing motion. |

The client scripts under StarterPlayerScripts were searched for the three preference names on the review date. No explicit references were found. Engine behavior may still affect individual labels. This search does not establish the rendered result or accessibility of the full game.

## Apply the guidance

The [catch reveal](../../../src/StarterPlayer/StarterPlayerScripts/NetCasting/FishingVfx.luau) creates a TextScaled label and a scale tween. Compare the default and largest text settings with long names and multiple mutations. With reduced motion enabled, verify that the result remains easy to identify and that motion does not carry unique information.

The [License HUD](../../../src/StarterPlayer/StarterPlayerScripts/Economy/LicenseUiController.luau) uses a partly transparent pill. Check it against bright and dark scenes with the background transparency preference at both ends. Test focus, text contrast and the open popover as well.

The [Roblox UI sizing guide](https://create.roblox.com/docs/ui/size-modifiers) describes UIScale on a GuiObject. The [shared scaler](../../../src/StarterPlayer/StarterPlayerScripts/ResponsiveHud.client.luau) parents UIScale to ScreenGui. Verify the effect on actual AbsoluteSize for each relevant hierarchy. The panel comparison in guide section 135 assumes uniform scaling and cannot establish the engine behavior of that placement.

## Related platform guidance

The [gamepad guide](https://create.roblox.com/docs/input/gamepad) recommends responding to PreferredInput and testing with a connected controller or the Studio Controller Emulator. The [Input Action System guide](https://create.roblox.com/docs/input/input-action-system) describes actions, bindings and contexts. Use these references when reviewing input ownership and prompt changes.

The [in-game UI guide](https://create.roblox.com/docs/ui/in-experience-containers) distinguishes camera-facing BillboardGui from face-bound SurfaceGui. Interactive descendants require the appropriate PlayerGui parenting. SurfaceGui interaction also requires the part's CanQuery property. Test occlusion and distance visibility in the scene.

The [localization guide](https://create.roblox.com/docs/production/localization) describes automatic, manual and image translation options. Check translated strings and text embedded in images when reviewing game menus.

## Evidence still needed

Record viewport, input type, setting, screen and observed result for each test. Check the actual game at default and extreme settings, including simultaneous notices and repeated catches. Include players with relevant access needs in evaluation. No production UI was changed during this source review.
