# Photo Mode UX Case Study

## Task and evidence

Imagine a player composing a screenshot, adjusting the field of view, hiding controls and returning to play. This review uses the [Photo Mode controller](../../../src/StarterPlayer/StarterPlayerScripts/Economy/PhotoModeController.luau). It includes source review and a limited Studio simulation. No game code or place was saved or changed.

The Photo pill opens the toolbar. The toolbar offers FOV adjustment, a value button that restores the entry FOV, Hide Bar and Exit. P and Escape can exit on keyboard. When the bar is hidden, the input handler restores it on a touch or primary mouse press. The controller snapshots other ScreenGui and selected CoreGui visibility states and the camera FOV for restoration on exit.

## Layout and recovery

The source sets the bar to 420 × 40 offset units and its buttons to 28 units high. The five button widths and four gaps total 390 units. On a hypothetical 320-unit safe area, the bar exceeds the available width by 100 units. Actual clipping depends on the viewport, insets and scaling. The [layout calculator](../../../assets/ui_ux_study/research/photo-toolbar-layout.cjs) checks these source dimensions and explores a wrapping proposal.

The proposal uses 12-unit padding, 8-unit gaps and 44-unit control heights. Its assumed widths fit in one row at 640 units, two at 320 and three at 240. The corresponding heights are 68, 120 and 172 units. Measure the labels and actual hit areas in Studio before choosing dimensions. A tall toolbar can cover the scene, so also compare a compact FOV group with a separate exit control.

Try the [interactive photo study](../../../assets/ui_ux_study/photo-study.html). Switch between fixed and wrapping layouts, adjust the view, hide the bar and restore it. Narrow the window to compare scene coverage. The proposal moves the toolbar below the scene on narrow screens so that controls remain reachable. The study uses a static illustration with simulated zoom. Its external Restore controls button makes recovery available even when the toolbar is hidden. It does not reproduce Roblox camera input.

Use the simulated preferred-input selector to enter with keyboard hints, then switch to touch while the toolbar is open. The fixed-layout example retains its entry-time hint. The proposal updates its labels immediately. The simulation does not implement gamepad navigation.

The value button displays the current FOV. Test whether players discover that pressing it restores the entry value. Compare an explicitly labeled Reset action. On touch, test whether hiding the bar and tapping to restore it interferes with composing or moving the camera. Provide a discoverable way to restore controls and exit without a physical keyboard. Check gamepad selection and focus separately.

## Evaluation

### Studio observations

On 18 December 2026, Play Solo used the Device Simulator in landscape. The place has Sensor orientation. The following sizes came from the live client camera and GUI properties.

| Preset | Client viewport | Toolbar | Button height |
| --- | --- | --- | --- |
| iPhone 17 Pro | 750 × 381 | 266.7 × 25.4 | 17.8 |
| Samsung Galaxy A06 | 705 × 338 | 236.6 × 22.5 | 15.8 |

The screenshots showed a compact toolbar. The client reported both touch and keyboard enabled, with KeyboardAndMouse as PreferredInput. The displayed Exit and Hide Bar labels differed in their shortcut hints. The controller checks input capabilities at different times, which can leave labels stale when the preferred input changes. Compare prompts driven by PreferredInput and its change signal.

On the iPhone preset, H hid and restored the toolbar, and P exited with the camera FOV back at 70°. The test used keyboard input. Physical touch, controller navigation, scene composition and player comprehension remain unverified. The simulated viewport is scaled in Studio and these values do not measure physical target size.

Play was stopped and the simulator returned to the default device. The recorded orientation, graphics and performance values matched the starting state. The console reported memory-only persistence. No place was saved.

Ask players to frame a distant landmark, hide controls, restore them, reset the view and return to fishing. Avoid naming the controls in the task. Observe missed taps, unintended camera changes, help requests and successful restoration of the previous interface. Include narrow portrait and landscape views, touch, keyboard and controller.

Check entry during an active cast, respawn and opening another interface while Photo Mode is active. The source sends a cast cancellation request and tracks newly added ScreenGuis. Verify the actual server response and visibility restoration in play. Test whether other interfaces change their visibility while Photo Mode is open.

Run `node --test assets/ui_ux_study/research/photo-toolbar-layout.test.cjs` from the workspace root. These checks cover source dimensions and proposed geometry. They do not establish rendered fit, accessibility or player comprehension.
