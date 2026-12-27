---
title: Story System
status: active
area: systems
updated: 2026-12-27
---

# Story System — Season 1 (*Nori's List*, Eps 1–24)

> **Release scope:** Player-facing dialogue, banners and Fish Book Journal/Replay are off (`STORY_ENABLED = false`). Backend episodes and saved progress remain in place. The content below is retained for future work; see [[Current Build and Next Steps]].

Server-authoritative narrative episode progression, optional non-blocking dialogue playback, and replay Journal integrated inside [[Fish Book]] (*Nori's List*).

See [[Story_Bible]], [[Lore_and_Concept]], [[Season 1 Mechanics Plan]], [[RemoteEvent Contracts]], and [[DataStore Persistence]].

---

## 1. Architecture & Code Modules
- **`ReplicatedStorage/Shared/StoryEpisodesConfig.luau`** — Read-only (`table.freeze`) config holding Season 1 Chapters 1–7 and Episodes `S1_E01`–`S1_E24`, trigger definitions, unlock hint summaries, spoken dialogue lines (canonical cast names, 18–19 close platonic friendship tone), and `VO_S1_E##_##` string placeholders (audio playback deferred).
- **`ServerScriptService/Story/StoryService.luau`** — Server-authoritative trigger evaluator, chronological catch-up sweep engine, and remote handler (`RequestStorySync`, `CompleteStoryEpisode`, `ReplayStoryEpisode` → `StoryStateChanged`). Also exposes `NotifyHaulCompleted(...)` and `NotifyWorldEvent(playerOrAll, hookId)` (wired to `WorldEventService`'s `GlowtideSurge` hooks).
- **`ServerScriptService/Economy/PlayerInventoryService.luau`** — Kept thin: persists `PlayerProfile_v1.story` (`unlockedIds`, `completedIds`), provides minimal read/write accessors, and emits lightweight lifecycle notifications via `SetStoryEventSink`.
- **`StarterPlayerScripts/Story/StoryUiController.luau` & `StoryClient.client.luau`** — Renders `StoryHUD` (`StoryUnlockBanner` + `StoryDialogueModal`) and publishes live story state to `FishBookUiController`.
- **`StarterPlayerScripts/Economy/FishBookUiController.luau`** — Hosts the **`Fish List | Journal (X/24)`** tab switcher inside `FishBookModal` and lights `FishBookPill`'s gold `NotifyDot` whenever rewards OR unwatched episodes (`#pendingIds > 0`) are available.

---

## 2. Unlock, Catch-Up Sweep & Completion Rules
- **Non-blocking Unlock Flow:** Unlocking an episode pops a bottom-center `StoryUnlockBanner` with **Watch** and **Later**.
  - **Watch** opens `StoryDialogueModal` (`440 × 176`, click text / **Next** / `Return` to advance, **Skip** to finish). All banner/modal controls set `Active = true` so clicks never leak to cast nets or Challenge taps; `Escape` and `Space` are intentionally unbound.
  - **Later** dismisses the banner while leaving the episode in `pendingIds` (keeping `FishBookPill`'s gold `NotifyDot` and the `Journal` tab's unwatched badge lit).
- **Catch-Up & Rare-Fish Safety (`S1_E01`–`S1_E23`):** Prerequisites require the previous episode to be **unlocked** rather than watched, and `StoryService` sweeps persistent profile state (`fishBook.entries`, `ownedNets`, `ownedBoats`, `showcase`, `license.level`, `records.totalHauls`) on profile load, milestone updates, live hauls, and episode completions. Clicking **Later** never stalls future unlocks or forces players to re-catch a rare species.
  - *Exception — `S1_E21` (Welcome Back):* Does not auto-trigger from an old Chapter 1 Sardine; unlocks when returning for a haul in `SunnyIsland` or `LanternHarbor` after `S1_E20`, or upon reaching 45 Fish Book species.
- **Season 1 Finale Gate (`S1_E24` — *Torn Net*):** Strictly gated on completing (`completedIds`) Episode 23 (`S1_E23` — *The Glowtide*) so the final cliffhanger always follows Nori's Glowtide celebration.

---

## 3. Season 1 Episode Trigger Map (Eps 1–24)

| Chapter | Ep | Title | Target Zone / Hook | Trigger Condition |
|---|---|---|---|---|
| 1. Sunny Island | `S1_E01` | Driftwood | `SunnyIsland` | Catch `Perch` or complete 1st haul |
| 1. Sunny Island | `S1_E02` | The List | `SunnyIsland` | Catch `Sunfish` or place a Showcase fish |
| 1. Sunny Island | `S1_E03` | Not Past the Pier | `SunnyIsland` | Catch `Bass` or buy `Rope` Net |
| 2. Lantern Harbor | `S1_E04` | The Boat | `LanternHarbor` | Catch `Mackerel`, own any boat, or haul in `LanternHarbor` |
| 2. Lantern Harbor | `S1_E05` | Harbor Lights | `LanternHarbor` | Catch `LanternFish` or Dusk/Night haul in `LanternHarbor` |
| 3. Willowbend River | `S1_E06` | Slow Water | `Driftshore` *(M6 sub-zone)* | Catch `Whitefish` or License Lv. 6+ |
| 3. Willowbend River | `S1_E07` | Rain Day | `Driftshore` *(M6 sub-zone)* | Catch `Crappie` or `LightRain`/`Squall` haul in `Driftshore` |
| 4. Driftshore | `S1_E08` | Open Water | `Driftshore` | Catch `Sole` or haul in `Driftshore` |
| 4. Driftshore | `S1_E09` | The One That Got Away | `Driftshore` | Catch `Pike` or Challenge haul in `Driftshore` |
| 5. Coral & Kelpwood | `S1_E10` | Color | `Driftshore` *(M6 sub-zone)* | Catch `Clownfish` |
| 5. Coral & Kelpwood | `S1_E11` | Nori's Corner | `Driftshore` *(M6 sub-zone)* | Catch `Angelfish` or discover 20 Fish Book species |
| 5. Coral & Kelpwood | `S1_E12` | Lost in Green | `Driftshore` *(M6 sub-zone)* | Catch `KelpEel` |
| 6. Bluewide & Straits | `S1_E13` | The Big Blue | `Bluewide` | Catch `Tuna` |
| 6. Bluewide & Straits | `S1_E14` | Moonlit | `Bluewide` *(M6 sub-zone)* | Catch `MoonCarp` or Night haul in `Bluewide` (License Lv. 15+) |
| 6. Bluewide & Straits | `S1_E15` | Cold Shoulder | `Bluewide` *(M6 sub-zone)* | Catch `ArcticChar` |
| 6. Bluewide & Straits | `S1_E16` | Thaw | `Bluewide` *(M6 sub-zone)* | Catch `Sturgeon` |
| 7. Deep Reef & Glowtide | `S1_E17` | Braving the Storm | `DeepReef` *(M6 sub-zone)* | Catch `Marlin` or `Squall` haul in `DeepReef` |
| 7. Deep Reef & Glowtide | `S1_E18` | Captain Nori | `DeepReef` *(M6 sub-zone)* | Catch `StormEel` |
| 7. Deep Reef & Glowtide | `S1_E19` | The Old Cove | `DeepReef` *(M6 sub-zone)* | Catch `PearlShark` |
| 7. Deep Reef & Glowtide | `S1_E20` | Sable's Night | `DeepReef` *(M6 sub-zone)* | Catch `GiantGrouper` or Night haul in `DeepReef` |
| 7. Deep Reef & Glowtide | `S1_E21` | Welcome Back | `LanternHarbor` | Return haul in `SunnyIsland`/`LanternHarbor`, or 45 Fish Book species |
| 7. Deep Reef & Glowtide | `S1_E22` | The Hum | `SunkenReach` *(M4 Glowtide)* | Catch `MolaMola`, Night haul in `SunkenReach`, or `GlowtideStart` |
| 7. Deep Reef & Glowtide | `S1_E23` | The Glowtide | `SunkenReach` *(M4 Glowtide)* | Catch `Coelacanth` or `GlowtideClimax` |
| 7. Deep Reef & Glowtide | `S1_E24` | Torn Net | `SunkenReach` *(M4 Glowtide)* | Complete `S1_E23` (`The Glowtide`) or `GlowtideAftermath` |

---

## 4. Studio Debug Chat Commands
When `RunService:IsStudio()` is true:
- `/story unlock <1..24|all>` — Unlocks up to Episode `n` (or all 24) and surfaces the unlock banner.
- `/story play <1..24>` — Ensures Episode `n` is unlocked and immediately plays it in `StoryDialogueModal`.
- `/story reset` — Clears saved Story progress (`unlockedIds` & `completedIds`).

## 5. Playtest UI Finding (2026-12-13)
- During the fresh-profile progression run, `StoryDialogueModal` for Chapter 1 Episode 1 covered the Fish Market `Sell All` action, and `StoryUnlockBanner` instances for Episodes 4 and 6 overlapped `BoatDockModal` Fast Travel and lower MarketModal cards. This was observed on desktop Studio and is a UI layering issue; no fix was applied during the progression test. Track and verify it separately from the Device Simulator mobile overlap findings. See [[Phase 2 Fresh-Profile 45-Minute Progression Report]] and [[Sprint Board]].
