---
title: Net Casting System
status: active
area: systems
updated: 2026-12-27
---

# Net Casting System

## 1. Overview & Launch Scope
Players fish by casting a net from a dock, shoreline, or boat rather than a traditional fishing rod. See [[Concept_Summary]], [[Net Progression and Shop]], [[Upgrades]], [[Fish_Roster]], [[Rarity_Tiers]], [[Fish Spawner System]], [[Boats and Travel]], [[Economy and Showcase System]], and [[RemoteEvent Contracts]].

The approved visual direction is documented in [Fishnett Approved HUD Interaction Concept](../06_References/Fishnett%20Approved%20HUD%20Interaction%20Concept.md).

- **Easy (AFK) Mode:** One-tap cast from dock or boat → auto-aim at nearby fish shadows (with open-water fallback) → soak and collect catches → auto-haul when full or when the soak timer expires → optional AFK auto-recast loop.
- **Challenge Mode (Active Timing):** Optional active-play cast (`mode = "Challenge"`) featuring a server-timed release window during `Casting` / `Soaking` for faster catch ticks, bonus luck, faster haul, and bonus catch rolls (~2.5x active pace vs. Easy Auto), while missed timings fall back seamlessly to normal Easy-mode rates (cozy, zero-punishment design).

---

## 2. State Machine

```mermaid
stateDiagram-v2
    [*] --> Idle
    Idle --> Casting : "RequestCast (valid origin & water)"
    Casting --> Soaking : "Splashdown (CastDuration ~0.5s)"
    Soaking --> Hauling : "caughtCount >= Capacity OR soakElapsed >= MaxSoakTime"
    Hauling --> Cooldown : "HaulDuration complete (commits catches)"
    Cooldown --> Casting : "autoCastEnabled == true & valid position"
    Cooldown --> Idle : "autoCastEnabled == false OR invalid position"

    Casting --> Idle : "Cancel / Tether break / Unequip / Death"
    Soaking --> Idle : "Cancel / Tether break / Unequip / Death"
    Hauling --> Idle : "Unequip / Death"
```

| State | Purpose | Typical Duration | Transitions Out |
|---|---|---|---|
| `Idle` | Net equipped; waiting for cast input or AFK toggle. | — | `Casting` on valid `RequestCast`. |
| `Casting` | Net arcs from player/boat to server-resolved water target. | `~0.5s` | `Soaking` on splashdown; `Idle` on cancel/tether break/unequip/death. |
| `Soaking` | Net rests in water; server ticks catches every `CatchInterval`. | Up to `MaxSoakTime` | `Hauling` when `caughtCount >= Capacity` or `soakElapsed >= MaxSoakTime`; `Idle` on cancel/failure. |
| `Hauling` | Net reels back to player/boat; catches commit to inventory on completion. | `1.2s–1.6s` (scales with `HaulSpeed`) | `Cooldown` on haul completion; `Idle` on unequip/death. |
| `Cooldown` | Short recovery window before next cast. | `~0.6s` | `Casting` if `autoCastEnabled` and still valid; otherwise `Idle`. |

---

## 3. Auto-Aim Targeting (Easy Mode)
1. **Server-Authoritative Origin:** Computed from the player's server-side `HumanoidRootPart` (dock/shore) or seated boat anchor (when driving/riding a boat). Client-submitted origin coordinates are never trusted.
2. **Reach Boundary:** Target search is bounded by the equipped net's `Reach` stat (in studs).
3. **Shadow Selection Priority:**
   - Gather active fish shadows sitting in valid water within `Reach`.
   - Prefer shadows whose rarity tier is at or below the equipped net's `RarityCap`.
   - Break ties by highest catchable rarity, then closest distance with a slight forward-facing bias (dot product against character/boat forward vector) so casts feel natural.
   - **Non-exclusive / cozy design:** Multiple players can cast onto the same shadow without hard-griefing each other; shadows track remaining stock or respawn when depleted.
4. **Open-Water Fallback:** If no shadows are within `Reach`, the server resolves the nearest valid water point in front of the player at roughly `65%` of `Reach`. Soaking still yields zone-appropriate catches (capped by effective `RarityCapRank`) at a slightly slower tick rate (`CatchInterval * 1.25`, `0.65` bite chance) so AFK play never stalls.
5. **Hint Verification:** The client may send optional `suggestedShadowId` and `aimDirection` hints for responsiveness, but the server always validates water surface hit, `distance <= Reach` (plus small latency tolerance), and shadow existence.

---

## 4. Haul Timer & Auto-Haul Logic
- **Auto-Haul Triggers** (whichever occurs first):
  1. **Capacity reached:** `caughtCount >= net.Capacity`
  2. **Timer expired:** `soakElapsed >= net.MaxSoakTime`
- **Catch Ticks & Multi-System Modifiers:** During `Soaking`, the server evaluates a catch roll every `CatchInterval` (faster when targeting a shadow than during open-water fallback). Each roll selects a species, `sizeTier` (`Small`–`Colossal`), and `oddsDenom` (`1 in X`) from the active zone pool (`SunnyIsland` → `SunkenReach`), constrained by effective `RarityCapRank` (side nets inherit the player's highest owned main-ladder cap) and scaled across **rarity, mutation, and size odds** by unified **Luck** (net `Luck` + Net Luck upgrades + boat `Cabin` & signature perks + License & Rebirth luck + Bait/Chum + Weather/Tide/`GlowtideSurge` + Hotspots/Trophies + `EnchantsConfig` + Co-op Crew/Shared Nets) and **Fair-Odds Pity**.
- **Pity Floor & Auto-Sell Weave:** If `MaxSoakTime` expires with `0` catches, the server awards `1` Normal baseline-rarity fish from the current zone (`usedPity = true`). When a net carries the `AutoSellWeave` enchant, unmutated `Common`/`Uncommon` catches are converted directly into Coins on haul completion (advancing `SellCount`/`SellCoins` Daily & Weekly tasks) while keeping all mutated catches and `Unusual+` fish safe in the bag (respecting bag capacity on chain pulls). Haul banners display total Coin value (`+N fish • X C`) alongside standout size/odds highlights (e.g., `[Colossal • 1 in 2.4K]`).
- **Inventory Commit:** Catches are held in the active server session during `Soaking` and committed to `PlayerInventoryService` only when `Hauling` completes cleanly.
- **AFK Auto-Recast:** Players can toggle `SetAutoCast` (`true`/`false`). While enabled and the player remains in a valid casting position, `Cooldown` automatically transitions back to `Casting`. Overall AFK income pacing targets ~40% of active Challenge play (per [[Concept_Summary]]).

---

## 5. Challenge Mode (Aim & Timing Window)
- **Trigger & Auto-Cast Rule:** Activated via `RequestCast { mode = "Challenge" }` (`[Q]` key or bottom HUD `Challenge` button). Automatically disables `autoCastEnabled` for that cast since Challenge Mode is active play.
- **Server-Validated Timing Window:** At cast launch, the server starts a `1.4s` sweep timer with a per-cast randomized sweet-spot center in `[0.48, 0.78]` and broadcasts `challengeWindow` to the owner. When `SubmitChallengeTiming { cycleId }` arrives, the server grades elapsed time against `workspace:GetServerTimeNow()` (`±0.08` `Perfect`, `±0.19` `Good`, `120ms` network grace at expiry; late/unsubmitted casts resolve cleanly to `Miss`).
- **Cozy Reward Scaling:**
  - **Perfect:** `0.75x` catch interval, `0.90x` haul duration, `+0.30` bonus luck, `+2` guaranteed bonus catch rolls, and boosted **Dual-Mutation** roll odds (`rollMutations`, capped at 2 distinct mutations).
  - **Good:** `0.86x` catch interval, `0.94x` haul duration, `+0.15` bonus luck, and `+1` guaranteed bonus catch roll.
  - **Miss:** `1.0x` normal Easy-mode catch interval, haul speed, and luck (`0` bonus rolls) — no lost cast or punishment.
- **Resisting Fish Challenges:** Shadows spawned from aggressive predator species (`IsResisting = true` across `12` species: `Pike`, `Barracuda`, `Swordfish`, `Marlin`, `PearlShark`, `Hammerhead`, `GreatWhite`, `WhaleShark`, `TigerShark`, `MakoShark`, `ThresherShark`, and `Sawfish`) tighten the `Perfect`/`Good` timing window by `20%` (`0.80x` width), emit `isResisting = true` in `CastStateChanged` (showing a `"Resisting!"` prompt on the timing bar), and award `+1` extra bonus catch roll plus `+0.25x` extra luck on `Good`/`Perfect` grades (`PredatorChum` bait raises resisting species spawn weights `2.0x`).

---

## 5b. Co-op Crew Aura & Shared Net Casting Synergy (D3 — Same-Boat Only)
- **Same-Boat Requirement:** Both Crew Aura and Shared Net Casting require you and qualifying allies to be seated on the **same `ActiveBoats` vessel** (`DriverSeat` or `PassengerSeat`). There is zero co-op bonus on foot, on docks, or across separate boats.
- **Co-op Crew Aura (`NetCastingService`):** Counts unique boatmates on your vessel currently in an active fishing state (`Casting`, `Soaking`, `Hauling`, `Cooldown`; never idle/AFK):
  - **Same Boat (`ActiveBoats` seat sharing):** **`+12%` luck** and **`-6%` catch interval** per active boatmate.
  - **Crew Caps:** **`+36%` bonus luck** (`+0.36`) and **`-18%` catch interval reduction** (`0.82x` floor multiplier, still honoring the `0.65s` global interval floor).
- **Shared Net Casting Synergy:** Counts unique boatmates on your same vessel currently `Soaking` whose landed net either sits inside the **same active D2 Hotspot** or within **`14` studs XZ** of yours:
  - Grants **`+12%` luck** (`+0.24` cap) and **`+15%` mutation chance** (`1.30x` cap) per shared soaking boatmate across shadow catches, open-water catches, and Challenge bonus rolls.
- **Live Status Sync:** The server sends refreshed co-op status when a player starts casting, enters soaking, begins hauling, changes seats, or returns to idle. This clears Shared Net status as soon as a boatmate leaves `Soaking` while preserving Crew Aura for other active fishing states.
- **Minimal HUD & Studio Debug Helper:** Reuses `CastStateChanged.coop` to show a non-blocking `CoopPill` inside the bottom HUD cluster only while seated with active boatmates (`sameBoatAllies > 0` or `sharedAllies > 0`). In Studio (`RunService:IsStudio()`), `/coop mock <0..3>` *(or `/coop mock boat <0..3>`)* simulates boatmates solo while you are seated on a boat.

---

## 5c. Interactive Fish Pull-Out (Hold Fish in Hand)
- **How Players Use It:** Tap any fish row in **Fish Bag** (`HudBagPanel`) to equip it into your hand (closing the Bag to show it immediately), or use the compact **`Hold Fish` / `Tap to put away`** HUD pill (`HeldFishHUD`, bottom-left on Desktop, top-left clear of the thumbstick on Touch) to pull out or stow your last-held / latest catch in one tap.
- **Server Replication (`HeldFishService` + `SetHeldFish`):** Validates species, size tier, weight bounds, and mutations (`0.20s` debounce) and replicates via `Player` attributes (`HeldFishUid`, `HeldFishId`, `HeldFishSizeTier`, `HeldFishWeight`, `HeldFishMutations`) so all players—including late-joiners—see the exact fish in your hand.
- **3D Visuals & R15 Pose (`HeldFishController`):** Renders the live rigged species model via `FishVisualRigUtil.CloneHeroFish` scaled by `SizeClass × SizeTier.VisualScale` (`Small 0.80x` → `Colossal 1.85x`, capped `1.55`), applies mutation highlights/particles/Rainbow shimmer, runs a `0.24s` ease-out R15 arm-raise pose (automatically switching to a **two-handed cradle** for `Huge`/`Colossal` fish), and stays visible in Photo Mode while auto-stowing on cast, boat seat, death/respawn, or selling/moving the fish.

---

## 6. Net Ladder & Special Side Nets
See [[Net Progression and Shop]] for the single-source-of-truth stats across all **7 main ladder nets** (`Twine` → `Silver`) and **8 active side nets** (`LanternNet`, `NightNet`, `TideNet`, `BubbleNet`, `MagnetNet`, `StormNet`, `ChainNet`, `GoldenNet`), plus [[Upgrades]] for per-net upgrades and Enchant Slots (`1`–`3`).

---

## 7. Edge Cases & Failure Handling

| Scenario | Expected Behavior |
|---|---|
| **No water in range (inland tap)** | Reject with `NO_WATER_IN_RANGE`, stay `Idle`, show subtle UI feedback, and disable Auto-Cast if active. |
| **Walks away / tether break (`dist > Reach * 1.5`)** | During `Casting` or `Soaking`, cancel cleanly to `Idle`, clear net visuals, award `0` fish, and pause/disable Auto-Cast. |
| **Fish shadow despawns mid-cast** | Net still splashes down at the resolved target coordinates and seamlessly falls back to open-water soaking. |
| **Enters or exits boat seat / Boat despawns mid-cast** | Cancels active `Casting` / `Soaking` / `Hauling` session cleanly to `Idle` (`BoatDespawned` / `FastTravel` also clears seat welds safely for drivers and passengers). |
| **Profile still hydrating (`not IsProfileLoaded`)** | Early `RequestCast` packets before DataStore hydration completes return cleanly to `Idle` without stuck UI locks; client suppresses casts during `PhotoModeActive`. |
| **Boat moving too fast (`> 6 studs/s`)** | Reject new casts with `BOAT_MOVING_TOO_FAST`. Accelerating past speed/tether limits mid-soak cancels to `Idle`. |
| **Unequips or swaps net mid-cast** | Immediately cancel session, clean up timers/visuals, and return to `Idle`. |
| **Death, respawn, or disconnect (`Humanoid.Died` / `PlayerRemoving`)** | Server immediately aborts active casting tasks/timers and clears session state to prevent leaks or phantom rewards. |
| **Double-tap / spam clicking** | Server enforces `state == "Idle"` plus a `0.3s` per-player debounce; extra requests are ignored or rejected with `BUSY`. |
| **Inventory full (bag capacity reached)** | Reject new casts and AFK Auto-Cast toggles immediately with `INVENTORY_FULL`, and pause an active AFK loop cleanly right after a bag-filling haul without spamming failed recasts. |
| **High latency / client desync** | Server owns all timers and RNG; clients interpolate animations from server-sent `duration` and `targetPos` values. |

---

## Phase 2 Play Solo & Mobile UI Verification (2026-12-12)

- **Fishing Modes & Validation (PASS in Play Solo):** Verified `Easy` manual cast, `Auto-Cast` (2 consecutive cycles + clean disable), `Challenge` (`Perfect` `+2` bonus rolls, `Good` `+1`, `Miss`, and `Timeout` with zero penalty), `PlayerCancel`, `NO_WATER_IN_RANGE`, `TETHER_BROKEN`, `BOAT_MOVING_TOO_FAST` (`> 6 studs/s`), `INVENTORY_FULL`, `SetForcePity`, `NaN`/malformed payload safety, and authoritative reach clamping.
- **All 15 Nets & All 6 Zones (PASS in Play Solo):** Purchased, equipped, and validated all 7 main + 8 special side nets across all 6 `NetShopAnchor`s (`SellingNpcPad`, `HarborGearStallPad`, and 4 outer supply rafts), rejected unknown/unowned/wrong-zone/too-far remotes, verified `NetUpgrades`, `Bait`, `Enchants`, and caught zone-compliant fish across all 6 zones (`56` active shadows replicated).
- **Mobile UI Fixes Applied & Retested:** Added `ResponsiveHud.client.luau` (`UIScale` on viewports `< 1020x600`, floor `0.55`), added a touch-accessible `CancelButton` during `Casting`/`Soaking` in `NetHudController.luau`, and hid keyboard-only hints (`[Q]`, `[P]`, `[H]`, `(WASD)`) on touch-only devices. Retest confirmed `12/12` `ScreenGui`s scaled with `0` overlaps, `0` clipping, and `0` oversized modals on `844x390` (`iPhone 14`) and `667x375` (`iPhone SE`).
- **Follow-Up Status:** The two-player Server & Clients run and co-op status-sync retest passed as recorded below. Physical/emulated phone touch-gesture playtest remains open.

## Phase 2 Server & Clients Verification (2026-12-13)

- **Test environment:** Roblox Studio Server & Clients, `2` players, `GameId = 0` / `PlaceId = 0` (memory-only disposable profiles). No cloud DataStore validation was performed in this run.
- **A — Separate profiles and simultaneous casts: PASS.** Both clients cast concurrently; catches, XP, and profile summaries remained separate.
- **B — Same-boat crew aura: PASS on retest.** Both clients symmetrically reported `crewAllies = 1`, `sameBoatAllies = 1`, `sharedAllies = 0`, `bonusLuckPct = 12`, `intervalReductionPct = 6`, and `mutChanceBonusPct = 0` when targets were more than `14` studs XZ apart and during Hauling transitions; results passed in both cast orders.
- **C — Shared-net synergy: PASS on retest.** Both clients symmetrically reported `sharedAllies = 1`, `bonusLuckPct = 24`, `intervalReductionPct = 6`, and `mutChanceBonusPct = 15` for close Soaking targets (`6.0` studs); Shared Net cleared to `0` on both clients when one player entered Hauling.
- **D — Seating and player-leave cleanup: PASS.** Player2 left during a cast; their cast/profile session and passenger seat cleared while Player1's boat remained. The boat despawned after its owner left.
- **E — Profile isolation and Career Record Board: PASS.** The two memory-only player records remained attributed to the correct players; the board removed the departed player's standing. Co-op boundary checks also passed: `13.5` studs XZ shared, `14.5` did not; idle, unseated/on-foot, and separate-boat players received no co-op bonus.
- **Follow-up fix:** `NetCastingService` refreshes `CastStateChanged.coop` on cast start and Hauling transition and refreshes boatmates at those transitions. Retest confirmed symmetry in both cast orders.
- **Test limit:** Seats were established directly for test setup, so ordinary player seat-entry UX was not established by this run. Server source matched disk byte-for-byte (`62,699` bytes; blob `5dce85e`). `GameId = 0`, `PlaceId = 0`, `memoryOnlyMode = true`; no cloud DataStore write, place save, or publish was performed.
