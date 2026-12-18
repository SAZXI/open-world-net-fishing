# Roblox verification

## Implementation

- Inspect existing controllers under `src/StarterPlayer/StarterPlayerScripts/` and shared config before adding components. Use strict Luau and existing project conventions.
- Use `ScreenGui` inset settings deliberately. Check `ScreenInsets`, `DisplayOrder`, `ZIndex`, `AnchorPoint`, `UIScale` and safe-area behavior together. Scale and offset combine relative and fixed dimensions.
- Use layout objects, padding and constraints for repeated items. Use scrolling for long collections and verify canvas size. Test wrapping and clipping with actual text.
- Use `GuiButton.Activated` for cross-input activation where appropriate. Manage gamepad selection and inspect preferred input. For world prompts, check `ProximityPrompt` behavior and server validation.
- Keep client presentation responsive while retaining server authority over inventory, currency, cooldowns and rewards. Clean up connections and timers when their owners are removed.

## Review

1. Inspect idle, active, loading, error, success and empty states relevant to the change.
2. Check desktop and compact landscape phone layouts, including safe insets, touch controls, long names and simultaneous overlays. Inspect controller focus where supported.
3. Compare visible screenshots with rendered bounds and actual hit behavior. A bounding-box intersection alone cannot prove input obstruction.
4. Test interruption, dismissal, reopening and repeated input. Check server-confirmed outcomes and input ownership.
5. Use Studio Play Solo when appropriate and stop it afterward. Do not save the place without an explicit request. Record physical-device and controller checks that remain untested.

## Avoid

- Editing synced scripts directly in Studio.
- Fixed layouts that fit only the designer's viewport.
- Tiny close buttons, hidden focus, color-only rarity, and hints for the wrong device.
- Multiple modal handlers accepting the same input.
- Per-frame updates for static labels or large hidden panels.
- Treating simulated viewport measurements as proof of physical-device usability.

## Platform references

- [Position and size](https://create.roblox.com/docs/en-us/ui/position-and-size)
- [HUD meters](https://create.roblox.com/docs/en-us/tutorials/use-case-tutorials/ui/create-hud-meters)
- [Proximity prompts](https://create.roblox.com/docs/en-us/ui/proximity-prompts)
- [UI styling](https://create.roblox.com/docs/en-us/ui/styling)
