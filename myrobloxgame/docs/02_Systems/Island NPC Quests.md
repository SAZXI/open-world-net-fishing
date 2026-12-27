---
title: Island NPC Quests
status: active
area: systems
updated: 2026-12-03
---

# Island NPC Quests

For proposed landmark and path placement around the Sunny Island hub, see [[Sunny Island Environment Reference]].

## 1. Overview & Cozy Design Goals
Simple fishing-first delivery quests from friendly island locals give players gentle goals across **Sunny Island** and **Lantern Harbor** without heavy quest logs, timers, or combat.

See [[Story_Bible]], [[Concept_Summary]], [[Fish_Roster]], [[Fishing License]], [[Sunny Island]], [[Lantern Harbor]], [[DataStore Persistence]], and [[RemoteEvent Contracts]].

---

## 2. Cozy Starter → Endgame Questlines (2 NPCs, 14 Sequential Quests)

Players can hold **up to 1 active quest per NPC concurrently** (2 active quests total across both islands). Completing an NPC's quest immediately unlocks that NPC's next quest in sequence across Starter waters and out into `Driftshore`, `Bluewide`, `DeepReef`, and `SunkenReach`.

Both NPCs also greet the player by their current [[Fishing License]] rank (`Deckhand` through `Open-Sea Hand`, 10 rank tiers) via `NpcQuestsConfig.GetNpcRankGreeting`.

### NPC 1 — `OldManBarnaby` ("Barnaby", Sunny Island Angler)
- **Location:** `Workspace.SunnyIsland.QuestNpcs.OldManBarnaby` on `GrassCrown` beside the `MainDock` approach (`(-10.2, 5.0, -21.9)`).

| Order | Quest ID | Title | Requirement | Rewards |
|---|---|---|---|---|
| 1 | `Sunny_Perch3` | First Haul on the Cove | Bring **3 Perch** (`Perch`, any) | **+3,250 Coins**, **+45 License XP** |
| 2 | `Sunny_Bass2` | Past the Pier Shadows | Bring **2 Bass** (`Bass`, any — encourages Rope Net) | **+7,500 Coins**, **+75 License XP** |
| 3 | `Sunny_Mutated1` | A Trace of the Glow | Bring **1 Mutated Fish** (any species, any mutation) | **+10,000 Coins**, **+100 License XP** |
| 4 | `Sunny_DriftshoreUnusual3` | Where the Land Fades | Bring **3 Unusual Driftshore Fish** (`ZoneId = "Driftshore"`, `Rarity = "Unusual"`) | **+37,500 Coins**, **+160 License XP** |
| 5 | `Sunny_BluewideTuna2` | Running the Big Blue | Bring **2 Tuna** (`Tuna`, `ZoneId = "Bluewide"`, `Rarity = "Rare"`) | **+140,000 Coins**, **+260 License XP** |
| 6 | `Sunny_DeepReefDoubleRare2` | Weight of the Deep Reef | Bring **2 Double Rare Deep Reef Fish** (`ZoneId = "DeepReef"`, `Rarity = "DoubleRare"`) | **+425,000 Coins**, **+420 License XP** |
| 7 | `Sunny_SunkenSuperRare1` | What the Trench Keeps | Bring **1 Super Rare Sunken Reach Fish** (`ZoneId = "SunkenReach"`, `Rarity = "SuperRare"`) | **+1,100,000 Coins**, **+700 License XP** |

### NPC 2 — `HarborKeeperMira` ("Mira", Lantern Harbor Keeper)
- **Location:** `Workspace.LanternHarbor.QuestNpcs.HarborKeeperMira` on `HarborStoneQuay` near the head of `HarborPier` (`(-11.8, 6.9, -511.9)`).

| Order | Quest ID | Title | Requirement | Rewards |
|---|---|---|---|---|
| 1 | `Harbor_Anchovy3` | Quay Side Welcome | Bring **3 Anchovies** (`Anchovy`, any) | **+4,250 Coins**, **+55 License XP** |
| 2 | `Harbor_LanternFish1` | The Harbor Lights | Bring **1 Lantern Fish** (`LanternFish`, any) | **+9,000 Coins**, **+90 License XP** |
| 3 | `Harbor_MutatedHarbor1` | Echo of the Beacon | Bring **1 Mutated Lantern Harbor Fish** (`ZoneId = "LanternHarbor"`, any mutation) | **+15,000 Coins**, **+130 License XP** |
| 4 | `Harbor_DriftshoreCod3` | Supplies for the Outer Run | Bring **3 Cod** (`Cod`, `ZoneId = "Driftshore"`, `Rarity = "Unusual"`) | **+42,500 Coins**, **+175 License XP** |
| 5 | `Harbor_BluewideFineRare3` | Charting the Outer Lanes | Bring **3 Fine Bluewide Fish** (`ZoneId = "Bluewide"`, `Rarity = "Fine"`) | **+90,000 Coins**, **+230 License XP** |
| 6 | `Harbor_DeepReefMarlin1` | Through Storm and Reef | Bring **1 Marlin** (`Marlin`, `ZoneId = "DeepReef"`, `Rarity = "DoubleRare"`) | **+360,000 Coins**, **+380 License XP** |
| 7 | `Harbor_SunkenMutated1` | The Hum in the Deep | Bring **1 Mutated Sunken Reach Fish** (`ZoneId = "SunkenReach"`, any mutation) | **+1,300,000 Coins**, **+800 License XP** |

---

## 3. Server-Authoritative Turn-In & Delivery Rules
- **Validation & Security:** `AcceptNpcQuest` and `TurnInNpcQuest` enforce a `0.3s` per-player debounce, an alive player character, valid canonical quest IDs, and horizontal/Euclidean proximity **`<= 16` studs** to the quest's registered NPC anchor (`QuestNpcId` attribute).
- **Bag-Only Delivery:** Turn-ins scan and consume fish strictly from `fishBag` (fish placed in `showcaseSlots` are never touched).
- **Prized-Catch Protection (Consumption Priority):** When choosing matching fish from `fishBag` to fulfill a quest requirement:
  1. If the quest does **not** require a mutation, strictly prefer **unmutated** fish (`#mutations == 0`) before any mutated fish.
  2. Sort candidates ascending by `value` (lowest Coin value consumed first).
  3. Break ties ascending by `weight` (lightest catch consumed first).
- **Atomic Commit:** Removes the selected fish UIDs from `fishBag`, moves `questId` from `activeQuestIds` to `completedQuestIds`, credits Coins and License XP (`GrantLicenseXp`), marks the profile dirty, and fires `EconomyStateChanged` + `NpcQuestActionResult`.

---

## 4. Persistence (`PlayerProfile_v1`)
- Stored additively in `PlayerProfile_v1.quests`:
  - `activeQuestIds: string[]` (default `{}`)
  - `completedQuestIds: string[]` (default `{}`)
- **Live Bag Progress:** Quest progress (e.g., `2/3 Perch`) is derived directly from the player's current `fishBag` contents so selling fish never creates stale or desynced progress counters.
- **Safe Load Reconciliation:** On load, unknown quest IDs are stripped, duplicates are removed, quests present in `completedQuestIds` are purged from `activeQuestIds`, and at most 1 active quest per NPC is retained.

---

## 5. Minimal In-World UI & Overhead Indicators
Zero extra top-bar HUD pills are added—quests live cleanly inside the world:
- **Interaction:** A `ProximityPrompt` (`ActionText = "Talk"`) on each Quest NPC opens a compact dark-frosted `QuestDialogModal` (`380 × 324`, matching `FishBookModal` / `DailyTasksModal` styling).
- **Modal Contents:** NPC name & island subtitle, a rank-colored greeting banner (`RankGreetingCard`) addressing the player by their current Fishing License rank (`Deckhand` → `Open-Sea Hand`), Story Bible-aligned 1–2 line quest prompt with chain step indicator (`(1/7)`–`(7/7)`), live bag progress (e.g., `Perch in Bag: 2 / 3`), brief prized-catch protection note (`Unmutated & lowest-value matches used first`, or `Requires any mutated match` across all 10 mutations), Coin + XP reward chips, and a single `Accept Quest` or `Turn In` CTA (`X` or `Esc` to close).
- **Readable Turn-In Reply Step:** Turning in a quest holds the NPC's `TurnInDialogue` reaction and earned Coin/XP chips in the modal with a `Next Quest` (or `Continue` after quest `7/7`) button so the reply stays readable instead of being immediately overwritten by the next quest in the chain. Optional non-blocking `VoiceLineId` metadata (`PromptVoiceLineId`, `TurnInVoiceLineId`, `CompletedVoiceLineId`, `RankGreetingVoiceLineIds`) lets future audio lines hook in cleanly.
- **Overhead Indicators (`BillboardGui` `QuestIndicator`):**
  - Gold **`!`** — Next quest available to accept
  - Silver **`?`** — Active quest in progress (`bagCount < requiredCount`)
  - Glowing green **`?`** — Active quest ready to turn in (`bagCount >= requiredCount`)
  - Hidden — All quests for that NPC completed

---

## 6. Implementation Summary
1. `ReplicatedStorage/Shared/NpcQuestsConfig`: Frozen NPC specs (including `RankGreetings` across all 10 License ranks, `GetNpcRankGreeting`, `GetNpcRankGreetingVoiceLineId`, and optional `CompletedVoiceLineId` / `RankGreetingVoiceLineIds`), 14-quest chain definitions (including `TurnInDialogue`, `PromptVoiceLineId`, `TurnInVoiceLineId`, and optional `Rarity`, `ZoneId`, `SpeciesId`, `RequireMutated` filters), bag-matching counter helper, and lowest-value selection comparator.
2. `PlayerInventoryService` + `EconomyService` + `DataStorePersistenceService`: Additive `quests` persistence/reconciliation, `AcceptNpcQuest` / `TurnInNpcQuest` handlers (`0.3s` debounce, `<= 16` stud NPC proximity), `EconomyStateChanged.quests`, and `NpcQuestActionResult`.
3. Studio NPC Placement (`Workspace.SunnyIsland.QuestNpcs.OldManBarnaby` & `Workspace.LanternHarbor.QuestNpcs.HarborKeeperMira`): Friendly anchored blockout NPCs with `QuestNpcId` attributes, `"QuestNpc"` tags, and `QuestNpcPrompt` `ProximityPrompt`s.
4. `StarterPlayerScripts/Economy/NpcQuestUiController` + `EconomyStateStore` + `EconomyClient.client`: Prompt listener, `QuestDialogModal` with rank-colored greeting banner, 14-quest progress display, and reactive `!` / `?` overhead indicators.
