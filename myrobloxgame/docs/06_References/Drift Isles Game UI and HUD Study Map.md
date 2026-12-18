# Drift Isles game UI and HUD study map

Use this map to study interfaces for play in Drift Isles. Start with the player's current activity, the information needed to act and the consequences of missing it. The [learning guide](UI%20and%20UX%20Design%20Learning%20Guide.md) supplies supporting methods and concepts. Use the [study index](../../../assets/ui_ux_study/index.html) for standalone exercises.

## Study areas

| Area | Apply it to the game | Practice and evidence |
| --- | --- | --- |
| HUD hierarchy | Separate immediate cast and haul feedback from ongoing world status and optional progression detail. | [World status review](World%20Status%20HUD%20UI%20Review.md) and [License decision](License%20HUD%20Design%20Decision%20Memo.md) |
| Interaction and game feel | Make aiming, casting, soaking, hauling and cancellation legible. Identify what input is available in each state. | [Net input](../../../src/StarterPlayer/StarterPlayerScripts/NetCasting/NetInputController.luau), [challenge timing study](../../../assets/ui_ux_study/net-timing.html) and guide section 129 |
| Results and feedback | Review catch identification, rarity, timing, interruption and recovery through the collection. | [Catch reveal source and runtime](UI%20and%20UX%20Design%20Learning%20Guide.md#126-compare-catch-reveal-source-and-runtime-evidence) and [result comparison](../../../assets/ui_ux_study/catch-reveal.html) |
| Navigation and information | Find fish, compare market choices, inspect gear and return to play. Keep frequently used information easy to find. | [Fish book](Fish%20Book%20UX%20Case%20Study.md), [market review](Market%20UI%20Design%20Review.md) and [cross-interface review](Cross-Interface%20UI%20Consistency%20Review.md) |
| Quests and progression | Explain requirements, consumed items, rewards and reset consequences before commitment. | [NPC quest review](NPC%20Quest%20Dialog%20UX%20Review.md), [daily tasks review](Daily%20Tasks%20UI%20Design%20Review.md) and [License decision](License%20HUD%20Design%20Decision%20Memo.md) |
| Spatial and contextual UI | Place prompts near relevant world objects while preserving sightlines and distinguishing interaction range. | [Boat course study](Boat%20Course%20UX%20Case%20Study.md) and guide sections 40, 43, 120 |
| Input and accessibility | Review touch targets, safe areas, controller focus, keyboard prompts, contrast, text size and motion preferences. | [Mobile UI QA skill](../../../.agents/skills/mobile-ui-qa/SKILL.md), [fishing HUD layout comparison](../../../assets/ui_ux_study/net-hud-layout.html), [quest dialog review](NPC%20Quest%20Dialog%20UX%20Review.md) |
| Controller input | Trace held actions, menu ownership and focus return during a cast. | [Fishing controller exercise](../../../assets/ui_ux_study/fishing-pad.html), guide section 133 |
| Spatial aim feedback | Compare the evaluated target, rendered ring and server result across water boundaries. | [Aim feedback exercise](../../../assets/ui_ux_study/aim-feedback.html), guide section 134 |
| Panel scaling | Inspect panel fit and close targets against assumed safe areas. | [Panel scaling comparison](../../../assets/ui_ux_study/responsive-panels.html), guide section 135 |
| Platform accessibility | Review text size, transparency and reduced motion against Roblox guidance. | [Roblox UI accessibility guidance review](Roblox%20UI%20Accessibility%20Guidance%20Review.md), guide section 136 |
| Catch typography | Compare scaled text with flexible-height results for actual fish names. | Guide section 137 and [text comparison sheet](../../../assets/ui_ux_study/research/catch-text-comparison.png) |
| Menu ownership | Trace shortcuts across menus, photo mode and fishing. | [Menu ownership exercise](../../../assets/ui_ux_study/menu-ownership.html), guide section 138 |
| Live menu overlap | Compare the model with the desktop Play Solo observation. | Guide section 139 |
| Phone panel geometry | Compare rendered sizes and coordinate origins on two simulated phones. | Guide section 140 and [panel comparison](../../../assets/ui_ux_study/responsive-panels.html) |
| Market and dock | Compare tab resizing, ownership guidance, scrolling and return to play. | Guide section 141 and [market review](Market%20UI%20Design%20Review.md) |
| Compact market and dock | Compare measured controls with a layout that reserves larger targets and scrolling space. | Guide section 142 and [layout study](../../../assets/ui_ux_study/market-dock-layout.html) |
| Story and fishing | Trace the unlock banner and dialogue against active fishing controls and menus. | Guide section 143 and [overlap study](../../../assets/ui_ux_study/story-hud-overlap.html) |
| Compact story | Compare live dialogue bounds, input hints and touch targets on a simulated phone. | Guide section 144 |
| Story and menu ownership | Inspect hidden dialogue advances with the market and dock open. | Guide section 145 and [ownership comparison](../../../assets/ui_ux_study/story-hud-overlap.html) |
| Visual language | Establish consistent type, spacing, icon meaning, rarity cues and color roles across bright water and dark panels. | [Layout workshop](UI%20Layout%20and%20Component%20Workshop.md), learning guide sections 41, 78, 104, 108, 109 |
| State and recovery | Trace loading, empty, rejected and unknown outcomes for sales and purchases. Keep server-confirmed results distinct from pending input. | [Market review](Market%20UI%20Design%20Review.md), guide sections 45, 66, 105 and the [transaction exercise](../../../assets/ui_ux_study/transaction.html) |
| Shared components | Trace close controls, layer ownership, focus return, resizing and notifications across panels. | [Cross-interface review](Cross-Interface%20UI%20Consistency%20Review.md) and [component workshop](UI%20Layout%20and%20Component%20Workshop.md) |
| Evaluation | Observe new and experienced players completing real tasks. Record errors, assistance, input, device and missing outcomes. | Guide sections 58, 63, 83, 84, 117, 122 and 123 |

## Practice sequence

1. Trace one fishing session from finding a shadow through casting, hauling and checking the catch. List the information and available actions at each step.
2. Sketch the HUD in grayscale at desktop and compact landscape sizes. Mark the world area, touch controls and competing notices.
3. Compare two layouts with a neutral task. Record what players notice and understand, including missed feedback.
4. Review the same interaction with keyboard, touch and controller. Check focus, dismissal, repeated input and interruption.
5. Inspect actual Studio rendering and record the viewport, input and state. Review physical devices and accessibility needs with relevant players when available.
6. Revise the design based on observations. Keep source estimates, simulated behavior and player evidence distinct.

## Evidence boundaries

The linked reviews contain source observations, prototypes and selected Studio measurements. They do not establish that every game screen works on every device. A complete review includes live input, long text, simultaneous HUD elements and player comprehension. Production changes require separate implementation and verification.
