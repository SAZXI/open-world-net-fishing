---
title: DataStore Persistence
status: active
area: tech
updated: 2026-12-27
---

# DataStore Persistence

> **Plot 01 data:** The serialized profile stores the catch crate as `catchCrate`; older saves without this field start with an empty crate. Fish transfers retain existing fish identity and attributes; ownership follows the player profile, not the land instance. Latest pilot persistence/rejoin verification is open. See [[Economy and Showcase System]] and [[RemoteEvent Contracts]].

## 1. Overview & Design Goals
`DataStorePersistenceService` (`ServerScriptService/Economy/DataStorePersistenceService`) hydrates and persists `PlayerInventoryService` profiles across sessions using `DataStoreService`, with an explicit `IsProfileLoaded(player)` gate guarding mutations and net casts until hydration finishes. See [[Concept_Summary]], [[Economy and Showcase System]], [[Net Progression and Shop]], and [[RemoteEvent Contracts]].

- **Zero Extra Persistence Remotes:** Hydration updates `PlayerInventoryService` and pushes state cleanly through `EconomyStateChanged`, `StoryStateChanged`, `RecordBoardUpdated`, and player attributes.
- **Anti-Data-Loss First:** Never overwrites cloud data if initial load failed, prevents gameplay until hydration succeeds, locks profiles across servers, and flushes cleanly on leave and server shutdown.

---

## 2. Store Config & Saved Schema (`schemaVersion = 1`)
- **DataStore Name:** `"PlayerProfile_v1"`
- **Key Format:** `"Player_" .. tostring(player.UserId)`

| Field | Type | Default | Description |
|---|---|---|---|
| `schemaVersion` | `number` | `1` | Version integer for forward migration helpers on load. |
| `coins` | `number` | `0` | Non-negative integer Coins balance (mirrored to `leaderstats.Coins`). |
| `fishBag` | `SavedFishEntry[]` | `{}` | Active bag fish (live cap `100` + `+2` per `highestLicenseLevel > 1` + `CargoHold * 15`; load preserves up to `math.max(bagCapacity, 300)`); each stores `uid`, `fishId`, `rarity`, `weight`, `sizeTier`, `oddsDenom`, `mutations`, `value`. |
| `showcaseSlots` | `SavedShowcaseSlot[]` | 3 empty slots | Slots `1..3`; each stores `slotIndex`, optional `fish`, `storedCoins` (odds-linked `Coins/sec` rate & `40m` / `2400s` cap), and `lastSavedAt` (`os.time()`). |
| `ownedNets` | `string[]` | `{ "Twine" }` | Unlocked net IDs (`"Twine"`, `"Rope"`, `"Reed"`, ...); see [[Net Progression and Shop]]. |
| `equippedNetId` | `string` | `"Twine"` | Currently equipped net ID. |
| `ownedBoats` | `string[]` | `{}` | Unlocked boat IDs (`"Rowboat"`, `"Dinghy"`); see [[Boats and Travel]]. |
| `equippedBoatId` | `string?` | `nil` | Currently equipped boat ID. |
| `fishBook` | `SavedFishBook` | `{ entries = {}, claimedMilestones = {} }` | Per-species discovery records (`count`, `bestWeight`, `bestSizeTier`, `mutations`, `rewardClaimed`) and claimed milestone IDs; see [[Fish Book]]. |
| `license` | `SavedLicense` | `{ level = 1, xp = 0 }` | Fishing License level (`1..50`) and current level XP; see [[Fishing License]]. |
| `highestLicenseLevel` | `number` | `1` | Peak License level reached across all Rebirths (`1..50`), preserving base Bag Capacity after Rebirth. |
| `rebirths` | `number` | `0` | Completed Rebirth count (`Lv. 10` + `120` catches for R1; `+0.03x` permanent luck & `+1` extra max upgrade level per Rebirth). |
| `dailyTasks` | `SavedDailyTasks` | Current UTC day's 3 tasks | Active UTC `dayKey`, 3 task entries (`id`, `progress`, `claimed`), and `bonusClaimed`; see [[Daily Tasks]]. |
| `quests` | `SavedQuests` | `{ activeQuestIds = {}, completedQuestIds = {} }` | Accepted active quest IDs and completed NPC quest IDs; see [[Island NPC Quests]]. |
| `cosmetics` | `SavedCosmetics` | `{ ownedCosmetics = {}, equippedCosmetics = {} }` | Unlocked cosmetic IDs and equipped slot map (`netSkin`, `boatTrim`, `title`); see [[Cosmetic Shop]]. |
| `netUpgrades` | `{ [netId]: { [statId]: number } }` | `{}` | Per-net stat upgrade levels (`Size`, `Reach`, `HaulSpeed`, `Luck`), clamped to each net tier's cap (`Twine`: 2, `Rope`: 3, `Reed`: 4); see [[Upgrades]]. |
| `boatUpgrades` | `{ [boatId]: { [upgradeId]: number } }` | `{}` | Per-boat upgrade levels (`Engine`, `CargoHold`, `Cabin`), clamped to each boat tier's cap (`Rowboat`: 2, `Dinghy`: 4); see [[Upgrades]]. |
| `showcaseUpgradeLevel` | `number` | `0` | Home Dock Showcase Pools upgrade level (`0..5`, +10%/lv passive rate & cap); see [[Upgrades]]. |
| `records` | `SavedCareerRecords` | `{ totalHauls = 0, totalCatches = 0, perfectChallenges = 0, heaviestWeightKg = 0, heaviestSpeciesId = nil, bestValueCoins = 0, bestValueLabel = nil }` | Lifetime angler career statistics & personal bests synced via `EconomyStateChanged.records`. |
| `baitCharges` | `{ [baitId]: number }` | `{}` | Remaining charges per Coin-purchased bait/chum ID (`0..50`); see [[Economy and Showcase System]]. |
| `equippedBaitId` | `string?` | `nil` | Currently active equipped bait ID (auto-cleared when charges hit `0`). |
| `netEnchants` | `{ [netId]: { unlockedSlots: number, slots: { [slotKey]: string } } }` | `{}` | Per-net unlocked enchant slot counts (`1..3`) and rolled enchant IDs (stored with JSON-safe string slot keys `"1"`–`"3"`); see [[Upgrades]]. |
| `weeklyTasks` | `SavedWeeklyTasks` | Current UTC week's 3 tasks | Active 7-day UTC `weekKey`, 3 weekly task entries (`id`, `progress`, `claimed`), and `bonusClaimed`; see [[Daily Tasks]]. |
| `pity` | `SavedPityState` | `{ rarityDryStreak = 0, mutationDryStreak = 0 }` | Server-only Fair-Odds Pity dry-streak counters (clamped `0..999`); drives soft luck/chance ramps & hard floors without extra remotes. |
| `story` | `SavedStoryState` | `{ unlockedIds = {}, completedIds = {} }` | Unlocked and watched/completed Season 1 episode IDs (`"S1_E01"`..`"S1_E24"`); see [[Story System]]. |
| `seasonRank` | `SavedSeasonRank` | `{ seasonKey = UTC YYYY-MM, rp = 0, peakDivisionId = "Bronze1", missStreak = 0, shieldCharges = 0, claimedDivisions = {}, careerBestDivisionId = "Bronze1", netmasterSeasons = 0, lastRewardedSeasonKey = nil, pendingResetRecap = nil }` | Monthly UTC Seasonal Ranked Fishing state (Bronze 1 → Netmaster); kept strictly separate from License/Rebirths/Nets/Boats/Upgrades/Fish Book. See [[Seasonal Ranked Fishing]]. |
| `savedAt` | `number` | `os.time()` | Last successful save Unix timestamp. |

### Load Reconciliation & Offline Showcase Accrual
- Backfills missing fields from defaults and runs versioned migrations when `schemaVersion < CURRENT_SCHEMA_VERSION`.
- Future Update 1+ systems (such as home dock decor from [[Roadmap]]) will extend `PlayerProfile` via `schemaVersion` migration.
- Validates every `fishId` against `FishConfig` (transparently migrating retired prototype fish IDs to canonical IDs via `FishConfig.LegacyIdMigrations` and marking `dirty = true` to persist migrated IDs), validates fish mutations against the full 10-mutation pool in `FishConfig.Mutations`, and validates every `netId` against `NetConfig` (including all `7` active ladder nets `Twine`–`Silver` and all `8` Special Side Nets `LanternNet`, `NightNet`, `TideNet`, `BubbleNet`, `MagnetNet`, `StormNet`, `ChainNet`, `GoldenNet`; always ensures `"Twine"` is owned and falls back to `"Twine"` if `equippedNetId` is invalid or unowned).
- Reconciles `fishBook` safely for legacy profiles: initializes empty `entries` and `claimedMilestones` when absent, resolves and merges retired prototype fish IDs via `FishConfig.ResolveId` (`count` summed, `bestWeight` clamped against `0.65x..3.00x` size bounds & maxed, optional `bestSizeTier`, valid mutations deduplicated, `rewardClaimed` OR'd), validates `claimedMilestones`, and backfills any already-owned `fishBag` or `showcaseSlots` species as discovered (`dirty = true` when migrated/backfilled). Legacy fish without `sizeTier` / `oddsDenom` default cleanly to `"Normal"` and `FishConfig.ComputeCatchOdds`.
- Reconciles `license`, `highestLicenseLevel`, and `rebirths` safely for legacy profiles: defaults `license` to `{ level = 1, xp = 0 }` when absent, clamps `level` to `[1, 50]` and `xp` to `[0, xpToNext - 1]` (`0` at `level == 50`), reconciles `rebirths` (`0..20`) **before** per-net/boat/showcase upgrades so Rebirth extra max levels aren't truncated, clamps `highestLicenseLevel` to `[level, 50]`, recomputes peak-level-scaled `bagCapacity`, and mirrors `LicenseLevel`, `HighestLicenseLevel`, and `Rebirths` on the `Player` instance.
- Reconciles `dailyTasks` safely for legacy profiles and day rollovers: generates 3 fresh tasks for `math.floor(os.time() / 86400)` whenever `dailyTasks` is absent or saved `dayKey` differs from today's UTC key (`dirty = true`), otherwise validates each saved task ID against today's deterministic 3-task set, clamps `progress` to `[0, target]`, and sanitizes `claimed` / `bonusClaimed`.
- Reconciles `quests` safely for legacy profiles: defaults `{ activeQuestIds = {}, completedQuestIds = {} }` when absent, strips unknown quest IDs against `NpcQuestsConfig`, deduplicates entries, ensures completed quests cannot remain active, and enforces at most 1 active quest per NPC (`dirty = true` when sanitized).
- Reconciles `cosmetics` safely for legacy profiles: defaults `{ ownedCosmetics = {}, equippedCosmetics = {} }` when absent, strips unknown IDs against `CosmeticsConfig`, deduplicates `ownedCosmetics`, clears any unowned or slot-mismatched `equippedCosmetics` entries (`dirty = true` when sanitized), and mirrors `EquippedNetSkin`, `EquippedBoatTrim`, and `EquippedTitle` on the `Player` instance.
- Reconciles `netUpgrades`, `boatUpgrades`, and `showcaseUpgradeLevel` safely for legacy profiles:
  - Migrates legacy `statUpgrades.ShowcaseYield` into `showcaseUpgradeLevel` (`[0, 5]`) when `showcaseUpgradeLevel` is absent, and cleanly drops deprecated flat `statUpgrades` / flat `boatUpgrades` keys (`dirty = true`).
  - Migrates `"Bamboo"` → `"Reed"` inside `netUpgrades` via `NetConfig.ResolveId`, strips unknown net/boat/stat/upgrade IDs against `UpgradesConfig`, and clamps finite integer levels to each tier's `MaxLevel` (`Twine`: 2, `Rope`: 3, `Reed`: 4; `Rowboat`: 2, `Dinghy`: 4).
  - Hydrates `netUpgrades`, `boatUpgrades`, and `showcaseUpgradeLevel` **before** `fishBag` (so equipped `CargoHold` adds to `bagCapacity`) and `showcaseSlots` (so `showcaseUpgradeLevel` scales `coinsPerSecond` and `maxStoredCoins`), and mirrors `EquippedNetSizeBonus`, `EquippedNetReachBonus`, and `BoatUpgradesVersion` on the `Player` instance. `fishBag` hydration preserves up to `math.max(bagCapacity, 300)` saved entries so temporarily equipping a lower-capacity boat never truncates saved fish on rejoin (live catches remain capped at `bagCapacity`).
- Reconciles `records` safely for legacy profiles: initializes zeroed defaults (`totalHauls`, `totalCatches`, `perfectChallenges`, `heaviestWeightKg`, `heaviestSpeciesId`, `bestValueCoins`, `bestValueLabel`), clamps counts/coins/weights to finite non-negative bounds, validates `heaviestSpeciesId` through `FishConfig.ResolveId`, and backfills heaviest/best-value records from existing `fishBag` and `showcaseSlots` entries when `records` is absent.
- Reconciles `baitCharges` & `equippedBaitId`: strips unknown bait IDs against `BaitConfig`, clamps finite charge counts to `[0, spec.MaxStack]`, and clears `equippedBaitId` if invalid or if `baitCharges[equippedBaitId] <= 0`.
- Reconciles `netEnchants`: resolves net IDs via `NetConfig.ResolveId`, clamps `unlockedSlots` to `[0, EnchantsConfig.GetMaxSlotsForNet(netId)]`, validates slot indices against `1..unlockedSlots` and enchant IDs against `EnchantsConfig`, strips duplicate enchants on the same net, and stores slot keys as JSON-safe strings (`"1"`–`"3"`).
- Reconciles `weeklyTasks`: generates 3 fresh License-gated tasks for `math.floor(os.time() / 604800)` whenever absent or stale, otherwise preserves valid saved entries for the active `weekKey` and clamps `progress` to `[0, target]`.
- Reconciles `pity` safely for legacy profiles: defaults missing fields to `{ rarityDryStreak = 0, mutationDryStreak = 0 }`, clamping finite integers to `[0, 999]` (`dirty = true` if sanitized).
- Reconciles `story` safely for legacy profiles: defaults `{ unlockedIds = {}, completedIds = {} }`, filters IDs against `StoryEpisodesConfig.ById`, preserves `StoryEpisodesConfig.Order`, deduplicates entries, and ensures every `completedId` also appears in `unlockedIds` (`dirty = true` when repaired). See [[Story System]].
- Reconciles `seasonRank` safely for legacy profiles: initializes default current-UTC-month `Bronze1` state when absent, validates `seasonKey` (`YYYY-MM`), clamps `rp` (`>= 0`), `missStreak` (`0..99`), `shieldCharges` (`0..3`), and `netmasterSeasons` (`0..999`), validates `peakDivisionId` / `careerBestDivisionId` against `SeasonRankConfig.RANKS_BY_ID` (migrating legacy `peakRankId`/`careerBestRankId`/`claimedTiers` safely), and sanitizes `claimedDivisions` and `pendingResetRecap`. Live `00:00 UTC` + lazy multi-month soft resets (`-1` full rank per missed month), veteran first-haul backfill, and previous-month Top-100 Netmaster settlement run inside `SeasonRankService` via `PlayerInventoryService.SetSeasonRankHooks`.
- **Global Top 100 `OrderedDataStore` (`SeasonRank_<YYYY-MM>`):** Managed exclusively by `SeasonRankService` using throttled dirty writes (`240s` sweep, `>= 180s` autosave gate, forced on `PlayerRemoving`/`BindToClose`), a single server-wide `GetSortedAsync(false, 100)` poll every `105s`, and the same Studio Memory-Only fallback when API Services are disabled. See [[Seasonal Ranked Fishing]].
- Recomputes `coinsPerSecond` (`math.max(1, math.floor(math.sqrt(oddsDenom) + 0.5))` uncapped, scaled by `showcaseUpgradeLevel`, with `FishConfig.ComputeCatchOdds` fallback when `oddsDenom` is absent on legacy entries) and `maxStoredCoins` (`math.max(500, rate * 2400)`, 40-minute fill window) server-side from `EconomyConstants` and `showcaseUpgradeLevel`.
- Grants capped offline showcase earnings on join: adds `math.floor(coinsPerSecond * math.clamp(os.time() - lastSavedAt, 0, 86400))` to `storedCoins` (capped at `24h` offline elapsed via `SHOWCASE_MAX_OFFLINE_SECONDS` and `maxStoredCoins`).

---

## 3. Reliability, Retries, & Save Lifecycle

```mermaid
flowchart LR
    Join["PlayerAdded"] --> Load["UpdateAsync acquire session lease (3x retry)"]
    Load -->|Success / New| Hydrate["Hydrate Profile + Sync Client"]
    Load -->|Outage / foreign lock| Guard["Reject session; no unsaved play"]
    Hydrate --> Mutate["Gameplay Mutations (dirty = true)"]
    Mutate --> Auto["Autosave + lease renewal (every 60s)"]
    Mutate --> Leave["PlayerRemoving Flush"]
    Mutate --> Close["BindToClose Parallel Flush"]
```

- **`pcall` + Retry Backoff:** DataStore lease acquisition and writes wrap `UpdateAsync` in `pcall` with up to `3` attempts (`0.5s`, `1.5s`, `3.0s` backoff).
- **Explicit failure behavior:** If live DataStore initialization or profile loading fails, the profile remains unavailable and the player is asked to reconnect. Unsaved default profiles are never treated as successful loads or saves. Memory-only play is enabled only for the documented Studio fallback.
- **Cross-server session lease:** Each loaded profile stores an internal `__sessionLock` containing server identity, a unique token, and expiry time. Acquisition rejects a live foreign lease; saves require the current token and renew expiry; a 60-second loop renews active leases; PlayerRemoving and shutdown release the lease. Expired leases allow recovery after a crashed server. The internal field is stripped before hydration, preserving the existing `PlayerProfile_v1` fields and migrations.
- **Lease loss:** A failed renewal ends the player's session rather than allowing further unsaved progression.
- **Dirty Flag & `isSaving` Lock:** Inventory, coin, showcase, and net-shop mutations mark `profile.dirty = true`. A per-player `isSaving` flag prevents overlapping autosave and `PlayerRemoving` writes.
- **Save Triggers:**
  1. **Periodic Autosave and Lease Renewal:** Every `60s`, renews active profile leases and flushes loaded, non-failed, `dirty` profiles with slight stagger between players.
  2. **Session Exit (`PlayerRemoving`):** Immediately flushes if `loaded and not loadFailed and dirty`, then clears the session.
  3. **Server Shutdown (`game:BindToClose`):** Launches parallel flushes for all remaining dirty profiles and waits until complete (capped at `25s` in live servers or `10s` in Studio).

---

## 4. Graceful Studio Fallback (API Services Disabled)
When `RunService:IsStudio()` is true and Roblox rejects DataStore access (e.g., Studio API Services are disabled or the place is not published to a Universe):
1. Detect the API-disabled / unpublished error cleanly inside the first `pcall`.
2. Switch `DataStorePersistenceService` to **Memory-Only Studio Mode** for the remainder of the session.
3. Emit one clear `warn(...)` explaining how to enable `Game Settings → Security → Enable Studio Access to API Services` (and publish the place if needed) instead of throwing errors or delaying playtest stop.

---

## 5. Phase 1 Verification Status (2026-12-13)

See [[Release Validation Phases]] for the consolidated four-phase status. This section is the detailed evidence record for Phase 1 persistence checks.

- **Passed (Studio Isolated Tests & Staging Cloud DataStore — Private Staging Universe `10786649887` / Place `91883509902622`):**
  - **Isolated unit tests (`ServerStorage.UnitTest.RunUnitTest`):** **`14/14` passed (`0` failed)** in fresh Server VM, including shutdown flush-before-release ordering, concurrent in-flight save wait, and retaining the lease when a shutdown flush fails.
  - **Real Server VM serialization/migration (`EconomyDebug:Invoke("TestPersistenceRoundTrip")`):** Verified `schemaVersion = 1` snapshot/hydration, unknown net/boat stripping, legacy migration flag, and offline showcase accrual (`600 / 2400`).
  - **Direct Cloud `ProfileSessionStore` lease tests (`P1L_ec4f16ca-d254-49ac-8631-0e48a8a2e1ee`, `Player_-900001`, and `P1C2_2c44578a`):** Passed acquire, active foreign lease rejection, expired lease recovery, stale-owner `Write`/`Renew`/`Release` rejection (`false`), owner write, and clean release (all keys left `UNLOCKED`).
  - **Root cause diagnosed & fixed on staging (`Player_3423150293`):**
    1. **Production `FlushPlayer` / `BindToClose` shutdown race (`PlayerInventoryService.luau` + `DataStorePersistenceService.luau`):** `FlushPlayer` checked `not profile.dirty` before `if profile.isSaving` while clearing `profile.dirty = false` prior to yielding in `SavePlayerData`. Fixed by waiting on `profile.isSaving` before checking `not profile.dirty`, deduplicating concurrent `ReleasePlayerSession` calls via `releasingUsers`, extracting `DataStorePersistenceService.RunShutdownFlush` for `BindToClose`, and raising `BIND_TO_CLOSE_TIMEOUT_STUDIO` from `3s` to `10s`.
    2. **Studio test hook race (`PlayerInventoryService.luau` `EconomyDebug`):** Added `profile.loaded and not profile.loadFailed` guards to mutating debug actions and Studio-only readiness diagnostics (`loaded`, `loadFailed`, `dirty`, `isSaving`, `fishCount`, `memoryOnlyMode`) to `GetProfileSummary`.
  - **Post-fix staging cloud player-profile round-trip & `PlayerRemoving`/reconnect (`Player_3423150293`):** Passed across consecutive sessions (ending at `coins = 2185, fishBagLen = 2, UNLOCKED`), with `PlayerRemoving` + concurrent `BindToClose` finishing cleanly (`1.24s–1.92s`, `remaining = 0`).
  - **Check 1 — Isolated `BindToClose`-first shutdown (`Player_-902413` + unit tests):**
    - Real Roblox `game:BindToClose` callback executed `DataStorePersistenceService.RunShutdownFlush` on dedicated staging key `Player_-902413` (no `PlayerRemoving` event possible for `-902413`; pre-stop cloud state was `coins = nil, LOCKED`). On Stop Play Solo, `BindToClose` itself initiated `SavePlayerData` (`wrote = true`) and `ReleasePlayerSession` (`released = true`, `1.76s`, `remaining = 0`), leaving `Player_-902413` at `schema = 1, coins = 902, savedAt = 1797145267, testTag = BindToClose_First, UNLOCKED`.
    - Confirmed by `2` new isolated shutdown coordination unit tests (`13/13` passed).
  - **Check 2 — Active lease conflict & active-session lease loss (`Player_3423150293` + `P1C2_2c44578a`):**
    - **Join conflict:** With foreign lock `staging-foreign-server-A` active on `Player_3423150293`, Play Solo retried 3 times (`Load failed ... Profile is locked by another active server session`), set `loadFailed = true`, kicked with `"Your fishing data could not be loaded. Please reconnect in a moment; your saved progress is safe."`, and left both the foreign lock and `coins = 2185` untouched.
    - **Active-session lease loss:** After injecting a staging-only foreign takeover lock while Play Solo was connected, the live 60s renewal loop detected `RenewPlayerSession == false`, logged `Persistence session lock lost for 3423150293; ending session`, kicked with `"Your data session moved to another server. Please reconnect so your progress stays safe."`, and refused to release the foreign lock (`released = false`).
    - **Expired-lease recovery & stale-token write rejection:** After the foreign TTL expired, Play Solo recovered `Player_3423150293` cleanly (`loaded = true, coins = 2185, fishCount = 2`); `P1C2_2c44578a` verified `staleWriteA = false, staleRenewA = false, staleReleaseA = false, finalCoins = 42, UNLOCKED`.
  - **Check 3 — Real 60-second autosave & lease renewal (`Player_3423150293`):**
    - Baseline `coins = 2125`, `savedAt = 1797144520`, `lockExpiresAt = 1797144940`; mutated `+60` coins -> `2185` (`dirty = true`).
    - After running `68s` uninterrupted (`now = 1797144774 -> 1797144862`), autosave/renewal updated cloud without stopping Play Solo (`coins = 2185`, `savedAt = 1797144821` [`+301s`], `lockExpiresAt = 1797145001` [`+61s`], memory `dirty = false`, `playerStillConnected = true`, zero warnings). Clean stop released lock (`UNLOCKED`) and immediate reconnect hydrated `coins = 2185, fishCount = 2, dirty = false`.
  - **Project build check:** `argon build robloxgame.project.json` (`Argon 2.0.29`) succeeded cleanly (`exit 0`).
- **Remaining Blockers Before Final Phase 1 Sign-Off (Attempted 2026-12-13, Both Pending):**
  - **Check A — True two-server Cloud DataStore lease test (Pending):** Attempted launching a second independent `RobloxStudioBeta.exe` process both bare (`PID 21896`) and with `--task EditPlace --placeId 91883509902622 --universeId 10786649887` (`PID 15988`); Windows Roblox Studio handed off to the existing Studio instance (`PID 18684`, `studio_id = 74bba38f-b117-4009-bfc4-9e1aa256a2e0`) and exited, leaving only one connected Studio process (`list_roblox_studios` returned 1 instance). Live Roblox cloud servers on `91883509902622` still run the older `2026-12-13T06:07:42Z` published build (predating commit `0a86d4d` and uncommitted fail-closed shutdown fixes), and publishing is not approved yet. Requires publishing the current staging build and running two independent live staging server processes (with distinct `JobId`s).
  - **Check B — Real-player controlled server shutdown (Pending):** Triggering a controlled server shutdown via Roblox server-management controls (`Shut Down All Servers` / `Migrate to Latest Update` / Open Cloud `restartServers`) requires (1) publishing the latest staging build to private staging Place `91883509902622` (currently `updateTime = 2026-12-13T06:07:42.085Z`), (2) a live staging server joined by a dedicated staging test account (keeping `Player_3423150293` untouched per staging rules), and (3) Creator Dashboard shutdown action or granted Open Cloud write scope (`open_cloud_invoke` currently lacks `universe-place:read` / server-restart scopes). Studio Play Solo Stop always fires `PlayerRemoving` ahead of `BindToClose` for real `Players` instances and cannot prove `BindToClose`-first ordering.
  - Shutdown and player-leave diagnostics count successful flush/release callback returns (`flushCallsSucceeded` / `releaseCallsSucceeded`). A successful flush callback can be a no-op when the profile is clean, so those counters do not represent the number of DataStore writes.
  - On a failed leave/shutdown flush, the session lease is retained until its 180-second expiry rather than released immediately. This avoids another session loading the older snapshot while the previous server still has an unsaved profile; the player may need to reconnect after the lease expires.
