---
title: Fishnett UI and HUD Design Plan
status: approved-refinement-planned
area: production
updated: 2026-12-27
---

# Fishnett UI and HUD Design Plan

> **Current visual direction:** Harbor Signal with Playful Modern icons supersedes the earlier brass-heavy mockup below. Keep coral for Cast, mint for active states, and the 1–5 desktop shortcuts. Explore, World Status, shop, and rarity feedback work do not imply every Figma state or device has been signed off. See [[Current Build and Next Steps]].

## Approved interaction concept

The user approved the [Explore, Aim and Soak reference](../06_References/Fishnett%20Approved%20HUD%20Interaction%20Concept.md). Apply its restrained maritime appearance and state changes to the live HUD. The reference shows a wide desktop composition, so adapt spacing and controls to real devices.

### Implementation stages

1. **Visual foundation** — Refine `NauticalUi` and `HarborIllustration` with dark petrol surfaces, warm text, subtle brass edges and teal active states. Keep labels legible and icons recognizable at actual size.
2. **Explore layout** — Update `NauticalNavigation` and the existing status HUDs. Keep location and balance at the top edges, a compact navigation rail on desktop, and an expandable Explore panel on phones. Keep movement and camera areas clear. Show only one route to each feature.
3. **Fishing states** — Update `NetHudController`, `NetAimPreview` and their input integration. Place the equipped net and capacity near the lower edge, show Cast Net when available, and highlight the evaluated water target with a ring and concise validity feedback. During soaking, show server-reported progress and Cancel. Show the timing indicator only for the optional Challenge window.
4. **Interaction feedback** — Add subtle focus, press and selection feedback. Honor reduced motion, give invalid targets a reason, and restore controls after cancellation, failure or interruption. Update hints when preferred input changes.
5. **Responsive integration** — Check safe insets, touch controls, gamepad focus and overlapping modals. Keep existing fishing, inventory and reward authority on the server. No remote schema changes are planned.
6. **Verification** — When authorized for Play Solo, inspect desktop and compact phone layouts, exercise valid and invalid aims, cast, soak, cancel, Challenge and haul, and check console output and focus restoration. Record remaining physical-device checks. Leave the place unsaved unless explicitly requested.

### Acceptance

- The world and target remain visible during each fishing state.
- The HUD resembles the approved reference at gameplay distance, with restrained decoration and clear interactive states.
- Controls stay readable and reachable across supported input modes.
- Existing fishing behavior and server-confirmed outcomes remain intact.

## Previous direction

The following sections record the earlier implementation. The approved interaction concept above guides the next refinement where the styles differ.

Build a lively, illustrated nautical adventure interface. Give the HUD collectible-game energy through expressive icons, sculpted brass frames, rich ocean enamel and satisfying feedback. Keep the fishing target readable while making the surrounding controls feel like part of the world of Horizon.

The approved direction preserves the fishing-first loop and optional Challenge mode. The client implementation is in `src/StarterPlayer/StarterPlayerScripts/`. Server authority and remote payloads remain unchanged.

## Implementation and verification

- Shared nautical colors, vector ornaments, enamel panels and button treatments are in `NauticalUi` and `NauticalTheme`.
- `NauticalNavigation` provides the zone banner, illustrated shortcuts, compact navigation, a read-only fleet guide and session-only HUD motion settings.
- The fishing HUD includes a prominent cast control, water-selection guidance, controller center aiming and an illustrated catch announcement with available weight and estimated value.
- Fish Book cards use discovery and rarity seals. Existing market, progression, boat and story panels receive the shared styling.
- The illustrations are lightweight native UI shapes. The concept image remains the reference for a future bespoke illustration pass.
- Luau syntax was checked in Studio. Temporary desktop Play Solo sessions verified the idle HUD, Fish Book, net comparison, fleet guide, settings toggle, cast guidance, cancellation, a completed haul and its catch announcement. Story banners hide while a modal is open and return afterward.
- The review caught and corrected overlapping HUD controls, a cramped desktop Fish Book and story feedback conflicts. The console showed no script errors during those checks. Studio reported memory-only persistence. Mobile and controller layouts and performance remain unverified. Studio was returned to Edit mode without saving or publishing.

![Engaging nautical HUD concept](../../../assets/ui_ux_design_plan/horizon-engaging-hud-concept-v2.png)

The concept illustrates visual style and placement. It combines example HUD elements for presentation. Actual controls must change with the fishing state. The scene and UI are generated concept art, and the image does not establish Roblox safe areas or final control sizes. The earlier [placement schematic](../../../assets/ui_ux_design_plan/horizon-hud-layout.svg) remains available for comparison.

## Visual direction and interaction energy

Use the concept image as the reference for the proposed feel. Preserve chunky shapes, warm highlights, illustrated objects and dimensional borders. Keep decoration outside text and hit areas.

- **Location banner** gives Sunny Island a sun emblem, curved nameplate and a small weather or tide badge. Other zones use distinct emblems and accent colors.
- **Currency and level** use a sculpted coin, rank crest and luminous XP fill. Animate confirmed changes with a short count or fill transition.
- **Navigation** uses illustrated Fish Book, Nets, Boats and Tasks buttons. Give each a unique silhouette and readable caption. Test the vertical rail on desktop and a labeled expandable dock on phones.
- **Fishing status** uses a woven-net emblem, equipped net name, catch count and a textured progress track. Change the panel between idle, casting, soaking and challenge states.
- **Primary action** uses a large sea-glass Cast Net button with a net illustration, clear hover, press and disabled states. During soaking, replace it with the available contextual action. Keep Auto and Challenge distinct and optional.
- **Targeting** uses a segmented luminous ring that follows the evaluated water point. Add a brief ripple on accepted casts. Invalid targets change shape and show a short reason.
- **Catch reveal** uses the fish silhouette or illustration, rarity seal and concise value. Give rare catches a brief flourish and keep the result available in Fish Book.
- **Menus** carry the same brass and enamel language into illustrated cards, tab plaques, selected frames and readable stat comparisons.

Motion should communicate state. Use short button presses, progress transitions and a restrained reward flourish. Offer reduced motion, preserve feedback with static cues and avoid looping effects behind text.

## Why this direction

The [concept summary](../01_Vision/Concept_Summary.md) defines casting from a dock or boat, automatic hauling, selling or showcasing, upgrading and traveling. Easy casting is a relaxed path and Challenge adds optional timing. The early world is cozy and later waters become more adventurous.

The [Livecounts Roblox chart](https://livecounts.nl/roblox-charts/) displayed a snapshot at 06:11 UTC during research on 18 December 2026. Fisch ranked 10 with 102,812 concurrent players and Fish It! ranked 14 with 86,857. Blox Fruits ranked 4 with 316,621 and Adopt Me! ranked 3 with 335,222. These are third-party readings of the Roblox top-playing list. Counts and ranks change frequently. The [official Roblox charts](https://www.roblox.com/charts) are the primary place to refresh the list.

| Reference | Design direction to investigate | Application |
| --- | --- | --- |
| Fisch and Fish It! | Fishing actions, inventory and catch feedback | Make the cast target and result easy to find. Use a fish collection view. |
| Blox Fruits | RPG equipment and progression hierarchy | Put net and boat stats in comparison panels. Keep progression out of the aiming area. |
| Adopt Me! | Friendly illustrated menus and recognizable actions | Use approachable icons and clear labels for shops and collection. |
| Pet Simulator 99 | Collection icon consistency, from a [community portfolio](https://www.artstation.com/artwork/AZNZJX) | Give fish cards distinct silhouettes and consistent rarity treatment. |

Popularity measures audience size, not interface quality. Fishing UI searches surfaced gameplay and navigation tutorials, but the current screens of every reference were not independently verified. The applications above are proposed interpretations. See the [reference atlas](../06_References/Roblox%20Game%20UI%20and%20HUD%20Reference%20Atlas.md) for more examples. Borrow interaction principles and create original art.

## Visual system

| Role | Proposed value | Use |
| --- | --- | --- |
| Surface | `#183749` | Panels and HUD backing |
| Deep surface | `#102938` | Inset tracks, dark text on actions |
| Main text | `#F4F1DF` | Titles and labels |
| Secondary text | `#B8CCD2` | Supporting information |
| Action | `#53D6C1` | Primary action and valid target |
| Highlight | `#FFD27A` | Rewards and selected highlights |
| Warning | `#FF8E88` | Errors and destructive confirmation |

On the solid surface, calculated contrast ratios for main text, secondary text, action, highlight and warning are approximately 11.00, 7.50, 6.99, 8.77 and 5.64 to 1. Deep text on the action color is 8.42 to 1. Recheck actual rendered opacity, background, gradients and disabled states.

Use a readable sans serif for controls and numerals, with a modestly expressive heading face only if it remains legible. Start with body text around 16–18 rendered units and headings around 22–28 on desktop. Treat these as prototype targets and check compact screens and player text preferences. Use a small spacing scale of 4, 8, 12, 16 and 24 units. Shape panels like crafted enamel plaques with layered edges, curved corners, brass fasteners and subtle wave engraving. Give major actions a thicker rim and dimensional pressed state. Give cards a consistent fish illustration area, title, rarity label and value row.

Use text and shape alongside rarity color. Preserve the game's actual tier names and mutations. Avoid rainbow borders on every item. Use explicit Coins and Robux labels at purchase commitment.

## HUD placement and priority

| Region | Default | During play |
| --- | --- | --- |
| Upper left | Compact world status | Day, weather and tide on demand, with active event and timer prioritized |
| Upper right | Coins and menu access | Collection, tasks and progression available through a labeled menu on compact screens |
| Center | Clear world and target | Aim ring and brief contextual feedback near the evaluated water position |
| Lower center | Quiet | Net capacity, soak progress and challenge timing when relevant |
| Lower right | Contextual actions | Cast mode, Auto and Cancel according to state, clear of jump controls |
| Lower left | Movement space | Keep clear of persistent panels and touch thumbstick |

Check placement against Roblox core controls, safe insets, camera movement and boat controls. On desktop, expose useful shortcuts beside actions. On touch, use large labeled targets and remove keyboard hints. On gamepad, define focus order and return focus to the opener.

## Fishing states

| State | Display | Interaction and feedback |
| --- | --- | --- |
| Idle | Net name, capacity and Easy/Challenge choice | Show the available cast action and current input hint. Auto has a clear on/off state. |
| Aim | Ring at evaluated target | Show valid and invalid states using shape and text where useful. Keep fish shadows visible. |
| Casting | Short acknowledgment | Prevent duplicate requests. Show cancellation if available. |
| Soaking | Count, capacity and time progress | Show Cancel and explain automatic haul. Keep Challenge optional. |
| Challenge timing | Moving cursor and labeled timing window | Show a single clear input action. Keep server grading authoritative. |
| Haul result | Fish name, rarity, size or mutation and value | Brief reveal with a persistent Fish Book entry. Group ordinary catches and reserve emphasis for rare ones. |
| Rejected or interrupted | Specific reason and current state | Restore available actions. Do not show unconfirmed rewards. |

The existing [input controller](../../../src/StarterPlayer/StarterPlayerScripts/NetCasting/NetInputController.luau) maps Q to Challenge, F to Auto and X to Cancel on keyboard. Confirm current bindings during implementation. Existing [HUD controller](../../../src/StarterPlayer/StarterPlayerScripts/NetCasting/NetHudController.luau) and server contracts remain the starting point.

## Screen specifications

### Fish Book

Show discovery count, searchable or filterable collection, and selected fish details. Use a grid on wide screens and a scrollable list or grid with a separate detail view on compact screens. Show unknown species as undiscovered with a clear unlock hint where appropriate. Detail view includes best size, value and mutation discoveries. Preserve selection when returning.

### Fishmonger and selling

Show fish name, quantity and exact value. Make Sell Selected and Sell All distinct. Preview the total and explain what will be sold. Show a receipt after server confirmation. Empty bags and rejected requests need clear next actions. Keep selected items when safe to do so.

### Nets, upgrades and bait

Use item illustrations and a comparison between equipped and candidate stats. Show capacity, reach, haul speed, luck, price and requirements where applicable. Distinguish owned, equipped, affordable and locked. Explain side-net benefits without suggesting a mandatory purchase. Confirm expensive actions with exact prices.

### Boats and travel

During steering, show control mode, destination and relevant speed or route information. Set-Course needs a clear start, cancel and arrival state. Dock menus show boat ownership, upgrade comparison and travel cost or requirements. Preserve the horizon and route view.

### License, tasks and quests

Keep level and a compact progress indicator available. Place rank explanations, rebirth requirements, daily resets and seasonal details in panels. Show quest requirements and consumed items before turn-in. Distinguish locked, active, claimable and claimed rewards. Avoid multiple competing progress pills.

### World status and story

Show active events and countdowns in a compact status control. Put modifiers in the expanded view. Queue optional story banners while a modal owns input. Watch and Later remain available, and deferred dialogue has a discoverable return path. Keep story text readable and allow explicit advance and skip.

### Cosmetics and settings

Separate cosmetic preview from purchase. Show ownership, currency and equipped state. Explain pending and failed purchases, and refresh authoritative state before retrying an unknown outcome. Provide appropriate audio, motion and input settings where supported.

## Illustrated menu treatments

- **Fish Book** uses a nautical field journal. Show a featured fish illustration on the detail page, a grid of illustrated specimens, rarity seals and a discovery stamp. Give undiscovered entries a distinctive silhouette and legible label.
- **Net shop** presents woven-net portraits on display plaques. Compare current and candidate stats with aligned rows and clear gains or losses. Give equipped nets a stitched badge and affordable purchases a bright action.
- **Boat dock** uses side-profile boat illustrations, a harbor-colored header and route cards. Keep ownership, destination and travel requirements legible.
- **Tasks and quests** use parchment-like cards with illustrated reward icons and progress stamps. Highlight claimable rewards with a short pulse and a visible Claim label.
- **Catch reveal** presents the fish as the hero, with a shaped rarity crest, size and coin value. Use a short reveal for unusual catches and a persistent result history.

Use teal, coral, gold and ocean blue as accent colors. Reserve each accent for a consistent role. Keep ornament density highest on major panels and rewards, with simpler borders around small controls. Check legibility against sunlit water and night scenes.
## Component and interaction rules

- Define reusable buttons, pills, progress bars, item cards, tabs, dialogs, toasts and world prompts with consistent spacing and states.
- Use one primary action per panel. Give close and back controls visible labels or familiar icons with accessible names where supported.
- Show focused, selected, pressed, disabled, loading and error states. Keep focus visible on gamepad and keyboard.
- Give one modal input ownership. Suspend competing story input and restore the previous focus and selection on close.
- Keep critical information available after a toast disappears. Avoid flashing, camera shake and decorative motion that competes with timing cues.
- Treat 44 rendered units as the project's initial touch target minimum. Verify actual physical comfort and spacing on devices.

## Responsive behavior

Use Roblox safe insets and account for built-in controls. Anchor to available space and use layout objects, padding, scrolling and constraints. Reflow panels when space is limited. Avoid shrinking an entire desktop layout until labels and controls become tiny.

Test desktop, compact landscape phone, larger phone, tablet and controller navigation. Check long labels, enlarged text, bright water, night scenes and simultaneous overlays. Test input switching during a session. The [compact story review](../06_References/UI%20and%20UX%20Design%20Learning%20Guide.md#145-check-compact-story-and-menu-ownership) records prior overlap observations worth retesting.

## Implementation sequence

| Stage | Deliverable | Exit check |
| --- | --- | --- |
| 1 | Review current source and create desktop and compact wireframes | Agree on hierarchy, control ownership and visual tokens |
| 2 | Prototype fishing HUD and aim feedback | Players can identify valid targets, active state and cancellation |
| 3 | Build shared components and Fish Book | Long names, scrolling, selection and focus work at target sizes |
| 4 | Apply to market, nets and boats | Players can compare costs and understand pending or rejected actions |
| 5 | Apply to progression, world status and story | Notices do not cover actions and deferred story can be resumed |
| 6 | Review cosmetics, settings and polish | Purchase states and accessibility settings remain clear |

Work in `src/` for synced scripts and preserve server authority over currency, inventory, timing and rewards. Review existing controllers before introducing shared components. Update RemoteEvent Contracts if a payload changes. Do not save the Studio place without an explicit request.

## Evaluation

Prototype the illustrated fishing HUD and one Fish Book screen first. Compare a rich desktop navigation rail with a compact expandable mobile dock. Compare the proposed nautical direction with the current layout using the same tasks. Ask new players to cast, cancel, find a catch, compare a net and return to play. Record independent completion, misclicks, assistance and misunderstood feedback by device. Include experienced players for repeated fishing tasks.

Review rendered screenshots and actual input behavior. Test overlapping story and market panels, long fish names, low funds, delayed responses, controller focus and safe areas. Profile frame time during fishing and while menus are open. Physical touch comfort and player comprehension require direct testing.

## Avoid

- Filling the screen with currencies, badges and permanent event banners.
- Copying a popular game's assets or assuming its layout suits this world.
- Using rarity color alone, ambiguous currency abbreviations or tiny close targets.
- Hiding server failures behind a success animation or allowing repeated purchases while pending.
- Making Challenge necessary for basic progression or obscuring the cast target with panels.

## Implementation notes

- The interface uses a restrained nautical palette, original scalable illustrations for equipment and navigation, and native text and controls.
- The Fish Book reserves empty specimen image areas. Fish artwork is intentionally deferred until approved artwork is available.
- Desktop navigation keeps Fish Book visible and groups secondary shortcuts under More. Compact layouts use Explore.
- The Fish Book reflows its filters and rewards on short screens. Fishing progress labels and compact catch summaries provide feedback without blocking the world.
- Net and boat cards show equipment comparisons. Existing server-owned purchases, inventory and rewards remain unchanged.
- Temporary Studio checks covered the desktop HUD, Fish Book and Tasks, plus the Fish Book and HUD in the iPhone 17 Pro landscape simulator. The project uses Sensor orientation. The simulator was returned to its original default device and quality settings.
- Physical touch comfort, controller navigation, live catch reveals and full performance profiling remain to be verified.

## Fishing HUD follow-up

- Aim uses a segmented sea-glass ring, coral invalid feedback and short reasons for water or range failures. Touch players press Cast Net, then hold and release on water. Mouse users can click water directly. Controller casting uses the center reticle.
- The compact net plaque shows soak and haul time. Touch controls reflow at native size, with a visible Cancel action. Catch results show the featured species, rarity and available weight without fish artwork. Rare results use a brief outline ripple when reduced motion is off.
- Studio checks covered a complete desktop and iPhone 7 landscape fishing loop, mobile cancellation, touch control bounds, a simulated rare result and reduced-motion feedback. A programmatic selection check confirmed the focus outline. Physical touch, actual controller navigation and performance profiling remain unverified.

## Compact HUD follow-up

- The compact Explore panel scrolls through navigation, cosmetics, photo mode and shop travel shortcuts. It respects the top bar inset and resets its scroll position when opened.
- Fishing controls use larger targets on short touch-capable viewports even when Studio reports keyboard input as preferred. The cast action sits above the jump area.
- Cosmetic Shop and Photo Mode use native-sized controls. Fish Book and the shop respect the core UI inset.
- Studio landscape checks used iPhone 7 and iPhone 17 Pro presets. The compact panel, Fish Book, cosmetics and Photo Mode were visually checked on iPhone 7. The larger phone layout was inspected, although Studio’s simulated click did not reliably activate the navigation toggle. Physical touch and portrait behavior remain unverified.
- Play Solo was stopped and the simulator returned to its default device and original quality settings. The place was not saved or published.

## Approved Explore, Aim and Soak HUD

- The navigation rail opens Boats, Fish Bag and World Map. Explore contains the remaining shortcuts, including the optional fishing tools.
- Original native line glyphs, hover and selection feedback, and animated panel transitions share the nautical palette. Reduced motion is respected by the HUD transitions.
- The equipped net plaque, currency, location, valid-target feedback, cast action, soak progress and cancellation use the approved concept as their visual guide.
- Fish Bag and World Map are read-only views of existing client state and zone definitions. The landing ring is local to the casting player.
- Aim evaluation is limited to 30 Hz while the ring interpolates each frame. Fishing outcomes and remote payloads remain server-owned.
- The project builds with Argon and the synced HUD scripts compile in Studio. The current Play session was left running at the user's request. The new HUD has not been visually verified in a fresh session or profiled on devices.
