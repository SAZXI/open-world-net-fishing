---
title: Fish Book
status: active
area: systems
updated: 2026-12-03
---

# Fish Book (*Nori's List*)

## 1. Overview & Launch Scope
**Nori's List** (`Fish Book`) is Nori's weathered driftwood plank covered in fish sketches and margin notes—an always-accessible collection log covering all **65 launch species** in `FishConfig.Order` across all 7 active rarity tiers (`Common` through `Super Rare`) and all 6 active zones (**Sunny Island**, **Lantern Harbor**, **Driftshore**, **Bluewide**, **Deep Reef**, **Sunken Reach**). It tracks discovered species, total catch counts, heaviest weight records, and discovered mutations across the full **10-mutation pool** (`Gold`, `Bubble`, `Moss`, `Frost`, `Lantern`, `Coral`, `Storm`, `Star`, `Shadow`, `Rainbow`), hosts the optional Season 1 **Journal** tab ([[Story System]]), feeds live **Career Record Board** `%` completion (`RecordBoardService`), and rewards discovery progress with Coins, License XP, and **Drift Isles harbor lights & Glowtide** visual milestones.

See [[Story_Bible]], [[Concept_Summary]], [[Story System]], [[Fish_Roster]], [[Rarity_Tiers]], [[Fishing License]], [[DataStore Persistence]], [[RemoteEvent Contracts]], and [[Roadmap]].

---

## 2. Tracking Rules (`PlayerInventoryService.AddCatches`)
Every species entry is keyed by its canonical `fishId` (`entries[fishId]`) and stores:
- **`count` (`number >= 1`):** Total number of times the player has caught that species.
- **`bestWeight` (`number`):** Heaviest weight ever recorded for that species (rounded to 2 decimal places).
- **`mutations` (`string[]`):** Deduplicated list of discovered mutations for that species across the 10-mutation pool (`Gold`, `Bubble`, `Moss`, `Frost`, `Lantern`, `Coral`, `Storm`, `Star`, `Shadow`, `Rainbow`).
- **`rewardClaimed` (`boolean`):** Whether the first-discovery Coin reward for that species has been claimed.

### Recording & Backfill
- **Live Catch Recording:** Whenever `PlayerInventoryService.AddCatches` commits a haul, each catch updates `entries[fishId]` (`count += 1`, `bestWeight = math.max(bestWeight, weight)`, and any newly discovered mutations appended), marks `profile.dirty = true`, and includes `fishBook` in `EconomyStateChanged`.
- **Bag & Showcase Backfill:** During `hydrateProfile`, any fish already present in a player's `fishBag` or `showcaseSlots` is reconciled into `fishBook.entries` so existing progress before the Fish Book update is immediately credited.

---

## 3. Discovery Rewards & Harbor Light / Glowtide Milestones (Server-Authoritative)
Players can claim Nori's List rewards from anywhere on the map (no dock or NPC proximity requirement). First-discovery **License XP** (`+15 XP` Common up to `+500 XP` Super Rare, see [[Fishing License]]) is awarded automatically on catch, while **Coins** and milestone XP (`+100 / +150 / +300 XP`) are validated server-side on claim and mirrored to `leaderstats.Coins`. Claiming milestones also triggers persistent client-side harbor light & Lighthouse visuals in `WorldEnvironmentController`.

### First-Discovery Species Rewards (`claimType = "Species"`)
- **Common (10):** `125 C` each
- **Uncommon (10):** `350 C` each
- **Unusual (9):** `900 C` each
- **Fine (9):** `2,200 C` each
- **Rare (9):** `5,500 C` each
- **Double Rare (9):** `14,000 C` each
- **Super Rare (9):** `32,000 C` each

### Collection Milestones (`claimType = "Milestone"`)
| Milestone ID | Label | Requirement | Reward | Harbor Light / Glowtide Moment |
|---|---|---|---|---|
| `SunnyIsland` | Sunny Island Explorer | Discover all `13` Sunny Island species (`7` Common, `6` Uncommon) | `2,000 C` | Sunny Island's `MainDock` lantern burns brighter (`PointLight` brightness & range boost + warm golden shimmer motes) and dusk/night ambient warmth on Sunny Island subtly increases. |
| `LanternHarbor` | Lantern Harbor Explorer | Discover all `11` Lantern Harbor species (`5` Common, `6` Uncommon) | `3,000 C` | `HarborLighthouse`'s beacon flares stronger (particle sparks + brightness boost) and sweeps smoothly across the Drift Isles harbor waters. |
| `AllStarter` | Starter Master | Discover all `20` launch starter species | `6,000 C` | The `HarborLighthouse` beam reaches toward the open horizon, calling out across the Drift Isles toward the distant Glowtide. |

### One-Click Claim All (`claimType = "All"`)
- Atomically claims every unlocked, unclaimed species discovery reward and unlocked, unclaimed milestone in a single request and returns the combined Coin payout.

---

## 4. DataStore Persistence (`PlayerProfile_v1`)
- Extends `PlayerProfile_v1` with an additive `fishBook` object (`entries`, `claimedMilestones`) while keeping `schemaVersion = 1` backwards-compatible for existing profiles (empty defaults when absent).
- Legacy prototype fish IDs in saved `fishBook.entries` are resolved and merged via `FishConfig.ResolveId` on load (`count` summed, `bestWeight` maxed, `mutations` unioned, `rewardClaimed` OR'd), marking `profile.dirty = true` to persist migrated keys.
- See [[DataStore Persistence]] for the exact field schema and reconciliation rules.

---

## 5. Minimal UI (`FishBookModal` & HUD Pill)
Designed to match the dark frosted pill aesthetic of `EconomyUiController` and `BoatUiController`:
- **HUD Trigger Pill:** Top-right dark frosted pill (`List • X/65`, keyboard shortcut `B`, dynamically bound to `#FishConfig.Order`) positioned alongside the Coins/Bag pill, showing a small gold notification dot whenever unclaimed rewards `> 0`.
- **Modal Shell (`FishBookModal`):** Closes via `×` button or `Esc` key.
  - **Header:** `"Nori's List"`, overall discovery counter (`X / 65 Discovered`, dynamically bound to `#FishConfig.Order`), and a one-click **`Claim All (+N C)`** button when total claimable coins `> 0`.
  - **Filter Bar:** Zone filter pills (`All` | `Sunny` | `Harbor` | `Drift` | `Bluewide` | `Deep Reef` | `Sunken`) and Rarity filter pills (`All` | `Common` | `Uncommon` | `Unusual` | `Fine` | `Rare` | `2x Rare` | `Super`).
  - **Milestone Strip:** 3 compact starter progress cards (`Sunny Island` 13/13, `Lantern Harbor` 11/11, `Starter Master` 20/20) showing `current / target`, harbor light hint (`CardHint`) or flavor quote (`LanternFlavor`), and inline `Claim +2,000/3,000/6,000 C` or `Lit • Claimed` state. Claiming a milestone also fires a warm gold toast featuring its title and flavor line.
  - **Species List / Grid:**
    - **Undiscovered:** Muted silhouette card (`"???"`) displaying zone and rarity hints plus a spoiler-free prompt (`"Catch this fish to sketch it on Nori's List."`).
    - **Discovered:** Species name, zone & rarity tags, `Caught: N`, `Best: X.XX kg`, the species' 1-line `Flavor` description from `FishConfig`, 10 mutation indicator pips, and a contextual `Claim +N C` button or `Claimed` badge.

---

## 6. Implementation Summary
1. `ReplicatedStorage/Shared/EconomyConstants`: `ClaimFishBookReward` / `FishBookRewardResult` remote names, discovery reward amounts, and milestone definitions with `LanternTitle`, `LanternFlavor`, and `CardHint`.
2. `ServerScriptService/NetCasting/NetCastingServer`: Creates and passes the economy remotes under `ReplicatedStorage/Remotes/Economy`.
3. `ServerScriptService/Economy/PlayerInventoryService`: `fishBook` state, catch tracking, load reconciliation/backfill, and server-side claim logic.
4. `ServerScriptService/Economy/EconomyService`: Validates `ClaimFishBookReward` (`0.3s` debounce, payload sanity, alive player) and emits `FishBookRewardResult`.
5. `StarterPlayerScripts/Economy/EconomyStateStore` & `WorldEnvironmentController`: Mirror `fishBook` from `EconomyStateChanged` and drive persistent client-side Lantern/Lighthouse relighting VFX as milestones are claimed.
6. `StarterPlayerScripts/Economy/FishBookUiController` + `EconomyClient`: Render the dynamic `List • X/65` HUD pill, `B` shortcut, `FishBookModal` (`Nori's List`) filters/milestones/species cards, harbor light milestone flavor text, and reward toasts.
