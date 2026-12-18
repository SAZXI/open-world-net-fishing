---
name: mobile-ui-qa
description: >-
  Use this skill when designing, editing, or verifying Roblox HUDs, modals,
  touch controls, responsive scaling, or UI z-order across desktop and mobile
  viewports in the Open-World Net Fishing project.
---

# Mobile & Responsive UI QA

Follow this workflow whenever adding, modifying, or testing UI in `src/StarterPlayer/StarterPlayerScripts/` (including `ResponsiveHud.client.luau`, `NetHudController.luau`, `BoatUiController.luau`, `StoryUiController.luau`, `PhotoModeController.luau`, and Economy modals).

## Hard UI Invariants

1. **Safe Insets:** Use `Enum.ScreenInsets.DeviceSafeInsets` on HUD/modal `ScreenGui`s (not `CoreUISafeInsets`) so notches, home indicators, and rounded corners never clip controls.
2. **Minimum Touch Target Size:** Every interactive button on touch devices must be at least **`44×44 px`** (rendered absolute size after `UIScale`).
3. **TouchGui Clearance:** Keep bottom-right HUD pills (`ShopPill`, `PhotoPill`, cast/haul buttons) clear of Roblox's `TouchGui.JumpButton` and thumbstick zones in landscape phone viewports.
4. **Modal Z-Order & Non-Overlap:**
   - Top HUD pills must not overlap modal headers or close (`X`) buttons (e.g., `FishBookModal`, `MarketModal`, `BoatDockModal`).
   - Transient banners/dialogue (`StoryUnlockBanner`, `StoryDialogueModal`, haul toasts) must never occlude active modal action buttons (`Sell All`, `Fast Travel`, purchase cards).
5. **Input-Aware Hints:** Hide desktop keybind hints (`[E]`, `[F]`, `[Tab]`, `[Ctrl]`, etc.) when `UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled`.

## Verification Steps

1. **Inspect UI scripts on disk (`src/`)**
   - Verify `ScreenInsets`, `DisplayOrder` / `ZIndex` hierarchy, `ResponsiveHud` scaling hooks, and touch-device keybind hiding.
2. **Test in Studio across 3 viewports**
   - Use the `studio-playtest` skill and verify:
     - **Desktop** (standard 16:9 viewport)
     - **Modern Landscape Phone** (`iPhone 17 Pro`, `750×381`)
     - **Compact Landscape Phone** (`iPhone 7`, `666×374`)
3. **Run programmatic overlap & size check**
   - During Play Solo, inspect visible `GuiObject` `AbsolutePosition` / `AbsoluteSize` via `execute_luau` to catch:
     - Interactive buttons `< 44px` tall/wide on touch viewports
     - Bounding-box overlaps against `TouchGui.JumpButton` or open modal headers/action buttons
4. **Capture screenshots and exit Play mode**
   - Take `screen_capture` evidence for HUD idle, open `MarketModal`, open `FishBookModal`, open `BoatDockModal`, and active `StoryUnlockBanner` / `StoryDialogueModal`.
   - Exit Play mode cleanly (`start_stop_play` with `is_start: false`) and never call `save_place` unless requested.
