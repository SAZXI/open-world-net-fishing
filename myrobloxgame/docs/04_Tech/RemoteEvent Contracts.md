---
title: RemoteEvent Contracts
status: active
area: tech
updated: 2027-01-02
---

# RemoteEvent Contracts

Architecture and client/server networking contracts for the codebase. Per project rules, full Luau scripts live on disk in `src/` synced to Roblox Studio—this note documents structure, schemas, validation, and message flow only.

---

## 1. Networking Principles & Folder Layout
- **Server-Authoritative:** The client handles input capture, HUD updates, and local VFX/net arc interpolation. The server owns the casting state machine, auto-aim validation, soak/haul timers, fish/mutation RNG, and inventory updates.
- **Studio Hierarchy:**
  - `ReplicatedStorage/Remotes/NetCasting/` — Net casting & auto-recast remotes
  - `ReplicatedStorage/Remotes/FishShadows/` — Fish shadow snapshot, spawn, roam, stock, and despawn sync
  - `ReplicatedStorage/Remotes/Economy/` — Inventory sync, Selling NPC, Showcase Slots, and Net Shop
  - `ReplicatedStorage/Remotes/Boats/` — Boat purchasing, equipping, and spawn/despawn
  - `ReplicatedStorage/Remotes/World/` — Day/Night clock, Tide, and Weather state sync
  - `ReplicatedStorage/Remotes/Story/` — Season 1 story episode sync, completion, and Journal replay
  - `ReplicatedStorage/Shared/` — Shared read-only config tables (`NetConfig`, `CastingConstants`, `FishConfig`, `EconomyConstants`, `BoatConfig`, `DailyTasksConfig`, `WeeklyTasksConfig`, `WorldEnvironmentConfig`, `WorldEventConfig`, `NpcQuestsConfig`, `CosmeticsConfig`, `UpgradesConfig`, `EnchantsConfig`, `BaitConfig`, `StoryEpisodesConfig`, `SeasonRankConfig`, `SeasonThemesConfig`)

---

## 2. Net Casting RemoteEvents (`ReplicatedStorage/Remotes/NetCasting`)

| RemoteEvent | Direction | Purpose | Key Payload Fields |
|---|---|---|---|
| `RequestCast` | `Client → Server` | Request a new net cast from dock or boat. | `mode: "Easy" \| "Challenge"`, `targetPos: Vector3?`, `suggestedShadowId: string?`, `aimDirection: Vector3?` |
| `RequestCancelCast` | `Client → Server` | Cancel an active `Casting` or `Soaking` session. | `reason: "PlayerCancel" \| "Unequip" \| "PhotoMode"?` |
| `SetAutoCast` | `Client → Server` | Toggle the AFK auto-recast loop on or off. | `enabled: boolean` |
| `SubmitChallengeTiming` | `Client → Server` | Submit timing or a fight tap during a `Challenge` cast. | `cycleId: number`, `kind?: "Fight"`, `sequence?: number` |
| `CastStateChanged` | `Server → Client` *(owner)* | Sync authoritative state, timing window/grade, resisting flag, co-op bonus, and error codes to owner HUD. | `state`, `mode?`, `cycleId?`, `targetPos?`, `duration?`, `caughtCount?`, `capacity?`, `autoCastEnabled`, `isResisting?`, `challengeWindow?`, `fightWindow?`, `challengeGrade?`, `coop?`, `errorCode?` |
| `HaulCompleted` | `Server → Client` *(owner)* | Notify owner of committed catches after `Hauling` finishes. | `catches: CatchEntry[]`, `usedPity: boolean`, `mode?`, `challengeGrade?`, `bonusCatches?`, `autoSoldCount?`, `autoSoldCoins?` |
| `NetVisualSync` | `Server → AllClients` | Replicate lightweight cast/splash/haul animations across all nearby players. | `playerId: number`, `action`, `netId: string`, `originPos?`, `targetPos?`, `duration?`, `previewCatches?`, `castMode?` |
| `SetHeldFish` | `Client → Server` | Pull out or stow a fish in the player's hand (replicated to all clients via `Player` attributes). | `nil` (stow) or `{ uid?: string, fishId: string, sizeTier?: string, weight?: number, mutations?: string[] }` |

### Payload Schemas

#### `RequestCast` (`Client → Server`)
- `mode`: `"Easy" | "Challenge"` (`"Challenge"` disables `autoCastEnabled` and opens a server-validated timing window).
- `targetPos` *(optional)*: World position from the client's landing-zone preview; server validates finiteness, clamps horizontal distance to `[MIN_CAST_DISTANCE, net.Reach]`, snaps to nearby shadows within `AIM_SHADOW_SNAP_RADIUS`, and verifies water surface hit.
- `suggestedShadowId` *(optional)*: ID of the shadow the client noticed; server verifies existence and range.
- `aimDirection` *(optional)*: Unit hint vector for forward bias; server clamps/normalizes and falls back to character/boat look vector.

#### `SubmitChallengeTiming` (`Client → Server`)
- `cycleId`: Finite integer matching the player's active `Challenge` cast cycle. Timing submissions are graded once using server receipt time. Fight submissions use `kind: "Fight"` and a strictly increasing finite integer `sequence`. The server enforces the active cycle, deadline, and tap rate.

#### `RequestCancelCast` (`Client → Server`)
- `reason` *(optional)*: `"PlayerCancel"`, `"Unequip"`, or `"PhotoMode"`. Valid only during `Casting` or `Soaking` (`"PhotoMode"` cancels cleanly with zero Seasonal Ranked RP penalty).

#### `SetAutoCast` (`Client → Server`)
- `enabled`: `boolean`. Server updates player session flag and emits `CastStateChanged` with the current state and updated `autoCastEnabled`.

#### `CastStateChanged` (`Server → Client`, owner only)
- `catchPos`, `catchMotion` *(optional)*: cosmetic open-water catch animation using the same fields as shadow catch motion.
- `state`: `"Idle" | "Casting" | "Soaking" | "Hauling" | "Cooldown"`
- `mode` *(optional)*: `"Easy" | "Challenge"`
- `cycleId` *(optional)*: `number` monotonic cycle ID for the active cast
- `targetPos` *(optional)*: `Vector3` resolved water splash point.
- `duration` *(optional)*: `number` (seconds) for current phase (`CastDuration`, `MaxSoakTime`, `HaulDuration`, or `Cooldown`).
- `caughtCount` *(optional)*: `number` updated on each catch tick during `Soaking`.
- `capacity` *(optional)*: `number` equipped net capacity.
- `autoCastEnabled`: `boolean`
- `isResisting` *(optional)*: `boolean` (`true` when targeting a resisting predator shadow in Challenge Mode)
- `challengeWindow` *(optional)*: `{ startTime: number, duration: number, targetCenter: number, perfectHalfWidth: number, goodHalfWidth: number, isResisting?: boolean }`
- `challengeGrade` *(optional)*: `"Perfect" | "Good" | "Miss"`
- `coop` *(optional)*: `{ crewAllies: number, sameBoatAllies: number, sharedAllies: number, bonusLuckPct: number, intervalReductionPct: number, mutChanceBonusPct: number }` *(refreshed for the owner and affected boatmates on cast/soak/haul/idle or seat transitions and when live bonuses change; `crewAllies` equals `sameBoatAllies`)*
- `errorCode` *(optional)*: `"NO_WATER_IN_RANGE" | "BOAT_MOVING_TOO_FAST" | "SWIMMING" | "BUSY" | "INVALID_NET" | "INVENTORY_FULL" | "TETHER_BROKEN"`

#### `HaulCompleted` (`Server → Client`, owner only)
- `catches`: array of `{ uid: string, fishId: string, rarity: string, weight: number, mutations: string[], estimatedValue: number }`
- `usedPity`: `boolean` (`true` if the pity floor awarded 1 Common fish on an empty soak).
- `mode` *(optional)*: `"Easy" | "Challenge"`
- `challengeGrade` *(optional)*: `"Perfect" | "Good" | "Miss"`
- `bonusCatches` *(optional)*: `number` bonus catches rolled from Challenge Mode timing rewards.
- `autoSoldCount` *(optional)*: `number` unmutated `Common`/`Uncommon` fish auto-sold on haul via `AutoSellWeave`.
- `autoSoldCoins` *(optional)*: `number` Coins credited from `AutoSellWeave` on haul.

#### `NetVisualSync` (`Server → AllClients`)
- `playerId`: `number` (`Player.UserId`)
- `action`: `"Cast" | "Splash" | "Bite" | "Haul" | "Cancel"`. `Bite` carries `targetPos` and triggers a brief surface pulse for nearby clients when the server records a catch.
- `netId`: `string` (`"Twine" | "Rope" | "Reed"`, extensible to all 7 launch nets in [[Concept_Summary]])
- `originPos` *(optional)*: `Vector3`
- `targetPos` *(optional)*: `Vector3`
- `duration` *(optional)*: `number`
- `castMode` *(optional, on Cast)*: `"Easy" | "Challenge"`. Selects the character's visual anticipation. Gameplay timing remains server owned.
- `previewCatches` *(optional, included on `action == "Haul"`)*: array of up to `3` `{ fishId: string, sizeTier?: string, mutations?: string[] }` entries. The server selects the highest rarity from the full haul first, breaking ties by mutation count and then catch order. `NetVisualController` renders the previews as the net rises. Selection does not change awarded catches.

#### `SetHeldFish` (`Client → Server`)
- `payload == nil`: Stows any currently held fish and clears replicated attributes.
- `payload` *(table)*: `{ uid?: string, fishId: string, sizeTier?: string, weight?: number, mutations?: string[] }`.
  - Server enforces a `0.20s` per-player debounce, rejects seated/dead characters, validates `fishId` against `FishConfig.Get`, resolves `sizeTier` via `FishConfig.ResolveSizeTier`, clamps finite `weight` to species/tier bounds, and sanitizes `mutations` to at most 2 distinct valid IDs.
  - Replicates to all clients (including late-joiners) via `Player` attributes: `HeldFishUid`, `HeldFishId`, `HeldFishSizeTier`, `HeldFishWeight`, and `HeldFishMutations` (comma-joined string). Automatically cleared on cast (`NetCastingService`), boat seat, death, or respawn.

---

## 3. Fish Shadow RemoteEvents (`ReplicatedStorage/Remotes/FishShadows`)

| RemoteEvent | Direction | Purpose | Key Payload Fields |
|---|---|---|---|
| `RequestShadowSnapshot` | `Client → Server` | Request active shadow & hotspot state once client listeners are ready. | *(empty / optional `{}`)* |
| `ShadowSnapshot` | `Server → Client` *(owner)* | Hydrate all currently active shadows and hotspots for a joining client. | `serverTime: number`, `shadows: ShadowSyncEntry[]`, `hotspots: HotspotSyncEntry[]` |
| `ShadowSpawned` | `Server → AllClients` | Broadcast a newly spawned fish shadow (or Roaming Trophy) and its initial swim path. | `ShadowSyncEntry` |
| `ShadowUpdated` | `Server → AllClients` | Replicate a new roam waypoint or stock change on catch. | `shadowId`, `startPos?`, `endPos?`, `moveStartTime?`, `moveDuration?`, `stock?`, `caughtEffect?`, `catchPos?` |
| `ShadowDespawned` | `Server → AllClients` | Remove a depleted or expired shadow from clients. | `shadowId: string`, `reason: "Depleted" \| "Expired"`, `catchPos: Vector3?` |
| `HotspotSpawned` | `Server → AllClients` | Broadcast a newly spawned Dynamic Fishing Hotspot surface ring & particle emitter. | `HotspotSyncEntry` |
| `HotspotDespawned` | `Server → AllClients` | Fade out and remove an expired Dynamic Fishing Hotspot. | `hotspotId: string`, `reason: "Expired"` |

### Payload Schemas

#### `ShadowSyncEntry` (used in `ShadowSnapshot` and `ShadowSpawned`)
  - `fishId`: `string?` — species ID for a visible deep swimmer, school member, or the Studio prototype. Ordinary silhouette entries may omit it.
  - `visualKind`: `"Deep" | "School" | nil` — requests a species model for normal gameplay. Studio prototype entries use their separate renderer.
  - `visualDepth`: `number?` — depth in studs below the sampled water surface for a normal visible swimmer.
  - `mutations`: `string[]?` — server assigned mutations for an individual fish or hotspot silhouette. These mutations are retained on catch.
- `shadowId`: `string`
- `zoneId`: `string` (`"SunnyIsland" | "LanternHarbor" | "Driftshore" | "Bluewide" | "DeepReef" | "SunkenReach"`)
- `rarity`: `string` (`"Common"` through `"SuperRare"`; see [[Rarity_Tiers]])
- `sizeClass`: `"S" | "M" | "L"`
- `shadowGroup` *(optional)*: `"Oval" | "Slender" | "Disky" | "Bottom"` (set for modeled Common species so `FishShadowVisualController` clones the matching `ReplicatedStorage/Assets/ShadowModels/Shadow_<Group>` proxy; omitted for unmodeled tiers)
- `isTrophy` *(optional)*: `boolean` (`true` on Roaming Trophy Shadows)
- `hotspotId` *(optional)*: `string` (present when spawned inside a Dynamic Fishing Hotspot)
- `stock`: `number` (remaining catches before depletion; `1` for Trophy shadows)
- `maxStock`: `number`
- `startPos`: `Vector3` (water surface XZ + submerged offset)
- `endPos`: `Vector3`
- `moveStartTime`: `number` (`workspace:GetServerTimeNow()` timestamp)
- `moveDuration`: `number` (seconds to travel from `startPos` to `endPos`)

#### `HotspotSyncEntry` (used in `ShadowSnapshot.hotspots` and `HotspotSpawned`)
- `hotspotId`: `string`
- `zoneId`: `string`
- `hotspotType`: `"FeedingFrenzy" | "ShimmeringSchool"`
- `centerPos`: `Vector3` (anchored at `Water` surface `Y = 0`)
- `radius`: `number` (`14` in starter zones, `16` in outer zones)
- `spawnedAt`: `number` (`workspace:GetServerTimeNow()`)
- `expiresAt`: `number` (`workspace:GetServerTimeNow()` timestamp)

#### `HotspotDespawned` (`Server → AllClients`)
- `hotspotId`: `string`
- `reason`: `"Expired"`

#### `RequestShadowSnapshot` (`Client → Server`)
- No required fields; server enforces a `2.0s` per-player debounce and replies with `ShadowSnapshot`.

#### `ShadowUpdated` (`Server → AllClients`)
- `shadowId`: `string`
- `startPos`, `endPos`, `moveStartTime`, `moveDuration` *(optional)*: included whenever the shadow begins a new swim segment.
- `stock` *(optional)*: updated remaining stock after a net catch.
- `caughtEffect` *(optional)*: `boolean` (`true` triggers a brief client splash/dart feedback).
- `catchPos` and `catchMotion` *(optional)*: surface position and cosmetic catch animation data.

#### `ShadowDespawned` (`Server → AllClients`)
- `shadowId`: `string`
- `reason`: `"Depleted" | "Expired"`
- `catchPos` and `catchMotion` *(optional)*: included for a catch that depletes the shadow.

`catchMotion` contains `fishId: string`, `mutations: string[]`, and `target: Vector3`. Clients use it to animate the caught fish toward the net.

```mermaid
sequenceDiagram
    participant C as Client
    participant S as Server (FishSpawner + NetCasting)
    participant O as All Clients

    C->>S: RequestShadowSnapshot
    S-->>C: ShadowSnapshot { serverTime, shadows[] }

    loop Roaming Segment Complete
        S->>S: Pick next valid in-water waypoint
        S-->>O: ShadowUpdated { shadowId, startPos, endPos, moveStartTime, moveDuration }
    end

    Note over C,O: Catch Tick Inside Net Radius
    S->>S: Decrement shadow stock (stock -> 0)
    alt stock > 0
        S-->>O: ShadowUpdated { shadowId, stock, caughtEffect: true }
    else stock == 0
        S-->>O: ShadowDespawned { shadowId, reason: "Depleted" }
    end
```

---

## 4. Economy & Showcase RemoteEvents (`ReplicatedStorage/Remotes/Economy`)

| RemoteEvent | Direction | Purpose | Key Payload Fields |
|---|---|---|---|
| `RequestEconomySync` | `Client → Server` | Hydrate coins, bag, showcase slots, and nets on client ready. | *(empty / optional `{}`)* |
| `EconomyStateChanged` | `Server → Client` *(owner)* | Sync authoritative coins, bag fish, showcase slots, nets, boats, Fish Book, License, Rebirths, Daily/Weekly Tasks, Quests, Cosmetics, Upgrades, Net Enchants, Bait, and Career Records. | `coins`, `bagCapacity`, `fish?`, `showcase?`, `ownedNets?`, `equippedNetId?`, `ownedBoats?`, `equippedBoatId?`, `fishBook?`, `license?`, `highestLicenseLevel?`, `rebirths?`, `dailyTasks?`, `weeklyTasks?`, `quests?`, `cosmetics?`, `netUpgrades?`, `boatUpgrades?`, `showcaseUpgradeLevel?`, `netEnchants?`, `records?`, `baitCharges?`, `equippedBaitId?` |
| `SellFish` | `Client → Server` | Sell all or selected bag fish at the Selling NPC. | `mode: "All" \| "Selected"`, `fishUids?: string[]` |
| `SellCompleted` | `Server → Client` *(owner)* | Confirm sale totals for UI feedback. | `soldCount: number`, `coinsEarned: number`, `newCoins: number` |
| `SetShowcaseSlot` | `Client ↔ Server` *(owner)* | Place, swap, or remove a showcased fish, or transfer a fish at the Plot 01 catch crate. | Showcase request `slotIndex`, `fishUid?`. Crate request `crateAction: "Deposit" | "Withdraw"`, `fishUid`. Reply `kind`, `ok`, `errorCode?`, and `slotIndex?` or `action?`. State changes arrive through `EconomyStateChanged`. |
| `ClaimShowcaseCoins` | `Client → Server`, `Server → Client` *(owner)* | Collect accrued passive coins from a showcase slot. | Request `slotIndex`. Reply `slotIndex`, `ok`, `coinsAwarded` |
| `BuyNet` | `Client → Server` | Purchase and auto-equip a net upgrade at the Fish Market. | `netId: string` |
| `EquipNet` | `Client → Server` | Equip an already-owned net anywhere on the map. | `netId: string` |
| `NetShopResult` | `Server → Client` *(owner)* | Confirm net purchase/equip result or validation error. | `action: "Buy" \| "Equip"`, `ok: boolean`, `netId: string`, `coinsSpent?`, `errorCode?` |
| `ClaimFishBookReward` | `Client → Server` | Claim a species discovery reward, milestone reward, or all unclaimed Fish Book rewards. | `claimType: "Species" \| "Milestone" \| "All"`, `targetId?: string` |
| `FishBookRewardResult` | `Server → Client` *(owner)* | Confirm Fish Book reward claim payout or validation error. | `ok: boolean`, `claimType`, `targetId?`, `claimedCount`, `coinsEarned`, `newCoins`, `errorCode?` |
| `LicenseLevelUp` | `Server → Client` *(owner)* | Notify owner of Fishing License level-ups, rank promotion, and automatic rewards. | `oldLevel`, `newLevel`, `rankTitle`, `rankChanged`, `coinsAwarded`, `newBagCapacity`, `luckBonus` |
| `ClaimDailyTaskReward` | `Client → Server` | Claim a completed Daily Task reward, the 3/3 Daily Bonus, or all unclaimed Daily rewards. | `claimType: "Task" \| "Bonus" \| "All"`, `targetId?: string` |
| `DailyTaskRewardResult` | `Server → Client` *(owner)* | Confirm Daily Task claim payout or validation error. | `ok: boolean`, `claimType`, `targetId?`, `claimedCount`, `coinsEarned`, `xpEarned`, `newCoins`, `errorCode?` |
| `AcceptNpcQuest` | `Client → Server` | Accept the next available quest from a nearby Island Quest NPC. | `questId: string` |
| `TurnInNpcQuest` | `Client → Server` | Turn in required bag fish to complete an active Island NPC quest. | `questId: string` |
| `NpcQuestActionResult` | `Server → Client` *(owner)* | Confirm quest acceptance, completion payout, or validation error. | `action: "Accept" \| "TurnIn"`, `ok: boolean`, `questId: string`, `coinsEarned?`, `xpEarned?`, `consumedCount?`, `errorCode?` |
| `BuyCosmetic` | `Client → Server` | Purchase a Coin cosmetic or initiate a Robux GamePass cosmetic purchase. | `cosmeticId: string` |
| `EquipCosmetic` | `Client → Server` | Equip or unequip an owned cosmetic item (`netSkin`, `boatTrim`, or `title`). | `slot: "netSkin" \| "boatTrim" \| "title"`, `cosmeticId?: string` |
| `CosmeticActionResult` | `Server → Client` *(owner)* | Confirm cosmetic buy/equip/unequip, GamePass prompt request, or validation error. | `action: "Buy" \| "Equip" \| "Unequip" \| "PromptPass"`, `ok: boolean`, `cosmeticId?`, `slot?`, `coinsSpent?`, `gamePassId?`, `isMockRobux?`, `errorCode?` |
| `BuyNetUpgrade` | `Client → Server` | Purchase the next tier-capped level of a stat upgrade on an owned net at the Fish Market / Gear Stall. | `netId: string`, `statId: "Size" \| "Reach" \| "HaulSpeed" \| "Luck"` |
| `BuyBoatUpgrade` | `Client → Server` | Purchase the next tier-capped level of an upgrade on an owned boat at a Boat Dock. | `boatId: string`, `upgradeId: "Engine" \| "CargoHold" \| "Cabin"` |
| `BuyShowcaseUpgrade` | `Client → Server` | Purchase the next level (`1..5`) of Home Dock `ShowcasePools` at the Fish Market / Gear Stall. | *(empty / optional `{}`)* |
| `UpgradeActionResult` | `Server → Client` *(owner)* | Confirm net, boat, or showcase upgrade purchase or validation error. | `category: "Net" \| "Boat" \| "Showcase"`, `action: "Buy"`, `ok: boolean`, `targetId?: string`, `upgradeId: string`, `level: number`, `cost?: number`, `errorCode?: string` |
| `BuyBait` | `Client → Server` | Purchase a Coin-priced Bait/Chum charge pack at the Fish Market or Gear Stall. | `baitId: string` |
| `EquipBait` | `Client → Server` | Equip an owned bait (`charges > 0`) or pass `nil` to unequip anywhere on the map. | `baitId?: string` |
| `BaitActionResult` | `Server → Client` *(owner)* | Confirm bait purchase/equip/unequip result or validation error. | `action: "Buy" \| "Equip" \| "Unequip"`, `ok: boolean`, `baitId?: string`, `charges?: number`, `coinsSpent?: number`, `errorCode?: string` |
| `ClaimWeeklyTaskReward` | `Client → Server` | Claim a completed Weekly Task reward, the 3/3 Weekly Bonus, or all unclaimed Weekly rewards. | `claimType: "Task" \| "Bonus" \| "All"`, `targetId?: string` |
| `WeeklyTaskRewardResult` | `Server → Client` *(owner)* | Confirm Weekly Task claim payout or validation error. | `ok: boolean`, `claimType`, `targetId?`, `claimedCount`, `coinsEarned`, `xpEarned`, `newCoins`, `errorCode?` |
| `UnlockNetEnchantSlot` | `Client → Server` | Unlock the next Enchant Slot (`1`–`3`) on an owned net at the Fish Market / Gear Stall. | `netId: string` |
| `RollNetEnchant` | `Client → Server` | Roll or reroll a passive Enchant in an unlocked slot (`1`–`3`) on an owned net. | `netId: string`, `slotIndex: number` |
| `EnchantActionResult` | `Server → Client` *(owner)* | Confirm net enchant slot unlock or roll result or validation error. | `action: "UnlockSlot" \| "Roll"`, `ok: boolean`, `netId: string`, `slotIndex?: number`, `enchantId?: string`, `unlockedSlots?: number`, `coinsSpent?: number`, `errorCode?: string` |
| `RequestRebirth` | `Client → Server` | Trigger a Rebirth once License Level & Total Catches milestones are met. | *(empty / optional `{}`)* |
| `RebirthResult` | `Server → Client` *(owner)* | Confirm Rebirth completion or validation error. | `ok`, `rebirths?`, `highestLicenseLevel?`, `rebirthLuckBonus?`, `extraUpgradeLevels?`, `bagCapacity?`, `requiredLicenseLevel?`, `requiredTotalCatches?`, `errorCode?` |
| `RequestRecordBoardSync` | `Client → Server` | Request latest live server Career Record Board snapshot (`2.0s` debounce). | *(empty / optional `{}`)* |
| `RecordBoardUpdated` | `Server → Client` *(owner / all)* | Push cached 4 Server Crowns + Top-5 standings snapshot (throttled `>= 2.0s` on updates). | `totalSpecies`, `updatedAt`, `crowns: { heaviest?, bestValue?, perfectChallenges?, fishBook? }`, `standings: ServerStandingEntry[]` |
| `RequestSeasonRankSync` | `Client → Server` | Request current personal Seasonal Rank state + cached Global Top 100 snapshot (`2.0s` debounce). | *(empty / optional `{}`)* |
| `AcknowledgeSeasonRecap` | `Client → Server` | Dismiss and clear persisted `pendingResetRecap` after viewing the New Season Recap modal (`0.5s` debounce). | *(empty / optional `{}`)* |
| `SeasonRankStateChanged` | `Server → Client` *(owner)* | Push authoritative monthly rank, theme, `rpScale`, scaled thresholds, shield charges, Auto-freeze/Gold-cap flags, `netmasterSeasons`, and optional `pendingResetRecap`. | `seasonKey`, `seasonName`, `rpScale`, `rp`, `divisionId`, `tierId`, `division?`, `displayName`, `colorRGB`, `minRankRp`, `nextRankRp?`, `goldCapRp`, `platinumFloorRp`, `netmasterMinRp`, `tierThresholds`, `peakDivisionId`, `peakDivisionName`, `careerBestDivisionId`, `careerBestDivisionName`, `netmasterSeasons`, `missStreak`, `shieldCharges`, `maxShieldCharges`, `isAutoFrozen`, `isGoldClamped`, `globalRank?`, `top100CutoffRp`, `claimedDivisions`, `pendingResetRecap?` |
| `SeasonRankLeaderboardUpdated` | `Server → Client` *(owner / all)* | Broadcast cached Global Top 100 leaderboard + live `#100 Cutoff` refreshed every `105s`. | `seasonKey`, `updatedAt`, `cutoffRp`, `entries: SeasonRankLeaderboardEntry[]` |
| `SeasonRankFeedback` | `Server → Client` *(owner)* | Deliver compact RP gain/loss, shield absorb, promotion, demotion, Gold-cap, Auto-freeze, and soft-reset toast notifications. | `kind`, `deltaRp`, `newRp`, `rankName`, `message`, `reason?` |

### Payload Schemas

#### `FishInstance`
- `uid`: `string`
- `fishId`: `string`
- `rarity`: `string`
- `weight`: `number`
- `sizeTier`: `"Small" | "Normal" | "Big" | "Huge" | "Colossal"`
- `oddsDenom`: `number`
- `mutations`: `string[]`
- `value`: `number`

#### `ShowcaseSlotSync`
- `slotIndex`: `1 | 2 | 3`
- `fish`: `FishInstance?`
- `coinsPerSecond`: `number` *(odds-linked `ComputeCoinsPerSecond(oddsDenom) * yieldMult`, uncapped `>= 1` base C/sec; client falls back to `ComputeCoinsPerSecond(fish.oddsDenom)` if absent, with `coinsPerMinute = coinsPerSecond * 60` compatibility alias)*
- `storedCoins`: `number`
- `maxStoredCoins`: `number` *(40-minute fill cap: `math.max(500, coinsPerSecond * 2400)`)*

#### `RequestEconomySync` (`Client → Server`)
- Debounced `2.0s` per player; server responds with full `EconomyStateChanged`.

#### `SellFish` (`Client → Server`)
- `mode`: `"All"` or `"Selected"`.
- `fishUids` *(required when `mode == "Selected"`)*: array of `string` UIDs (validated non-empty, bounded length).
- Server enforces `0.3s` debounce and proximity `<= 16` studs to `SellingNpcAnchor`.

#### `SetShowcaseSlot` & `ClaimShowcaseCoins`

The Plot 01 catch crate uses `SetShowcaseSlot` with `crateAction` and a fish UID. The server resolves the player's assigned plot and checks proximity to its crate. The crate holds 20 fish; transfers preserve the server-owned fish entry and reject full destinations or missing UIDs. Crate contents are stored in the player's profile as `catchCrate` and returned to that player as `crate` in economy state. Validated requests return `kind: "Crate" | "Showcase"`, `ok` and optional `errorCode`. Invalid, distant, or rate-limited requests may be ignored.
- `slotIndex`: integer `1`, `2`, or `3`.
- `fishUid` *(for `SetShowcaseSlot`, optional)*: `string` UID from active bag to place/swap, or `nil` to remove back to bag (auto-claims accrued `storedCoins` on swap/remove).
- Server enforces `0.3s` debounce and proximity `<= 14` studs to the target `SlotN` pool.
- `SetShowcaseSlot` replies to validated requests with `kind`, `ok`, optional `errorCode`, and the requested `slotIndex` or crate `action`.
- `ClaimShowcaseCoins` replies to the requesting player with `slotIndex`, `ok` and `coinsAwarded`. A rejected or empty claim awards zero Coins.

#### `BuyNet` & `EquipNet` (`Client → Server`)
- `netId`: `string` (canonical ID in `NetConfig`: ladder `Twine`..`Silver` and special side nets `LanternNet`, `NightNet`, `TideNet`, `BubbleNet`, `MagnetNet`, `StormNet`, `ChainNet`, `GoldenNet`).
- `BuyNet`: enforces `0.3s` debounce, valid `NetConfig` entry (`INVALID_NET`), proximity within `MaxBuyDistance` (`16` studs at island stalls, `36` studs at outer-zone Floating Supply Rafts) of a `"NetShopAnchor"` whose `ShopZoneId == NetConfig[netId].ShopZoneId` (`WRONG_SHOP_ZONE` if at a different zone's shop; `TOO_FAR` if not near any net shop), ownership check (`not owned`), and `coins >= NetConfig[netId].Price`. Deducts coins, unlocks net, and auto-equips (`EquippedNet` attribute + `EconomyStateChanged` + `NetShopResult`).
- `EquipNet`: enforces `0.3s` debounce and ownership (`ownedNets[netId] == true`); allowed anywhere on the map.

#### `NetShopResult` (`Server → Client`, owner only)
- `action`: `"Buy" | "Equip"`
- `ok`: `boolean`
- `netId`: `string`
- `coinsSpent` *(optional)*: `number`
- `errorCode` *(optional)*: `"ALREADY_OWNED" | "INSUFFICIENT_COINS" | "NOT_OWNED" | "TOO_FAR" | "WRONG_SHOP_ZONE" | "INVALID_NET"`

#### `FishBookEntrySync` & `FishBookSync` (embedded in `EconomyStateChanged.fishBook`)
- `FishBookEntrySync`: `{ count: number, bestWeight: number, bestSizeTier?: string, mutations: string[], rewardClaimed: boolean }`
- `FishBookSync`: `{ entries: { [fishId: string]: FishBookEntrySync }, claimedMilestones: { [milestoneId: string]: boolean } }`

#### `ClaimFishBookReward` (`Client → Server`)
- `claimType`: `"Species" | "Milestone" | "All"`
- `targetId` *(required for `"Species"` and `"Milestone"`, omitted for `"All"`)*: canonical `fishId` across the 65 species (`Minnow`–`Coelacanth` in `FishConfig.Order`) or milestone ID (`"SunnyIsland" | "LanternHarbor" | "AllStarter"`).
- Server enforces `0.3s` per-player debounce, alive player, canonical target validation, discovery/unlock verification, and anti-double-claim checks (no world proximity requirement; see [[Fish Book]]).

#### `FishBookRewardResult` (`Server → Client`, owner only)
- `ok`: `boolean`
- `claimType`: `"Species" | "Milestone" | "All"`
- `targetId` *(optional)*: `string`
- `claimedCount`: `number` (total species + milestone rewards granted)
- `coinsEarned`: `number`
- `newCoins`: `number`
- `errorCode` *(optional)*: `"NOT_DISCOVERED" | "ALREADY_CLAIMED" | "INVALID_TARGET" | "NOTHING_TO_CLAIM"`

#### `LicenseSync` (embedded in `EconomyStateChanged.license`, alongside `highestLicenseLevel?` & `rebirths?`)
- `level`: `number` (`1..50`)
- `xp`: `number` (XP toward next level; `0` at `maxLevel`)
- `xpToNext`: `number` (`0` at `maxLevel`)
- `rankTitle`: `string` (`"Deckhand" | "Netter" | "Skiffhand" | "Tidecaster" | "Seaweaver" | "Driftfarer" | "Current Runner" | "Squallhand" | "Wayfinder" | "Open-Sea Hand"`)
- `luckBonus`: `number` (passive License luck bonus, `0.00..0.24`; stacks with `+0.03 * rebirths`)
- `maxLevel`: `number` (`50`)

#### `RequestRebirth` (`Client → Server`) & `RebirthResult` (`Server → Client`, owner only)
- Server validates `0.3s` debounce, alive character, `license.level >= GetRebirthRequiredLicenseLevel(rebirths)` (`10, 15, 20, 25...`), and `records.totalCatches >= GetRebirthRequiredTotalCatches(rebirths)` (`120, 350, 750, 1350, 2200...`).
- Resets `coins = 0` and `license = { level = 1, xp = 0 }` while keeping equipment/upgrades/Fish Book/quests/bag/showcase/tasks/records, preserving `highestLicenseLevel` for Bag Capacity, incrementing `rebirths`, and granting `+0.03x` permanent luck + `+1` extra max upgrade level per Rebirth.
- `RebirthResult.errorCode` *(optional)*: `"NO_PROFILE" | "NOT_ALIVE" | "LICENSE_LEVEL_TOO_LOW" | "TOTAL_CATCHES_TOO_LOW"`.

#### `RequestRecordBoardSync` (`Client → Server`) & `RecordBoardUpdated` (`Server → AllClients / owner`)
- `ServerCrownEntry`: `{ userId: number, displayName: string, valueText: string, numericValue: number }`
- `ServerStandingEntry`: `{ userId: number, displayName: string, rankTitle: string, licenseLevel: number, rebirths: number, discoveredCount: number, totalCatches: number, heaviestWeightKg: number, bestValueCoins: number, perfectChallenges: number }`
- `RecordBoardUpdated`: `{ totalSpecies: number, updatedAt: number, crowns: { heaviest: ServerCrownEntry?, bestValue: ServerCrownEntry?, perfectChallenges: ServerCrownEntry?, fishBook: ServerCrownEntry? }, standings: ServerStandingEntry[] }` *(aggregated purely in memory from active players, throttled `>= 2.0s` on broadcasts, `2.0s` per-player debounce on `RequestRecordBoardSync`)*.

#### `RequestSeasonRankSync`, `AcknowledgeSeasonRecap` (`Client → Server`), & `SeasonRankStateChanged`, `SeasonRankLeaderboardUpdated`, `SeasonRankFeedback` (`Server → Client`)
- `RequestSeasonRankSync`: Debounced `2.0s` per player; server responds with `SeasonRankStateChanged` and the cached `SeasonRankLeaderboardUpdated` snapshot (see [[Seasonal Ranked Fishing]]).
- `RequestSeasonRankRewardClaim` *(Client → Server)*: Send a single division ID string. The server enforces a 0.5s per-player debounce, requires a loaded profile and current UTC season, and verifies the division was earned and has not been claimed. Successful claims update inventory and the existing `claimedDivisions` ledger and emit `SeasonRankStateChanged`. Netmaster is excluded and settles automatically at season end. Unclaimed eligible division rewards are granted automatically before the monthly ledger resets.
- `AcknowledgeSeasonRecap`: Debounced `0.5s` per player; clears `seasonRank.pendingResetRecap` on the server once dismissed and emits updated `SeasonRankStateChanged`.
- `SeasonRankStateChanged` *(owner only; also mirrors `SeasonRankId` and `SeasonRankRp` attributes on `Player`)*:
  - `seasonKey`: `string` (`YYYY-MM` UTC), `seasonName`: `string`, `rpScale`: `number` (`1.00` baseline, locked per month), `rp`: `number`, `divisionId`: `string` (`"Bronze1"`..`"Legend4"` or `"Netmaster"`), `tierId`: `string`, `division`: `number?` (`1..4` or `nil` for Netmaster), `displayName`: `string`, `colorRGB`: `{ number, number, number }`, `minRankRp`: `number`, `nextRankRp`: `number?`, `goldCapRp`: `number`, `platinumFloorRp`: `number`, `netmasterMinRp`: `number`, `tierThresholds`: `{ { tierId: string, minRp: number } }`, `peakDivisionId`: `string`, `peakDivisionName`: `string`, `careerBestDivisionId`: `string`, `careerBestDivisionName`: `string`, `netmasterSeasons`: `number`, `missStreak`: `number`, `shieldCharges`: `number`, `maxShieldCharges`: `number` (`3` on Platinum 1 / Diamond 1 / Master 1, `0` elsewhere), `isAutoFrozen`: `boolean`, `isGoldClamped`: `boolean`, `globalRank`: `number?` (`1..100` when in Top 100 at `>= netmasterMinRp`), `top100CutoffRp`: `number`, `claimedDivisions`: `{ [divisionId: string]: boolean }`, `pendingResetRecap`: `{ prevSeasonKey, prevSeasonName, prevPeakDivisionId, prevPeakDivisionName, prevFinalRp, prevGlobalRank?, newSeasonKey, newSeasonName, newStartDivisionId, newStartDivisionName, newStartRp, newRpScale, awardedNetmasterCrown, crownCoinsAwarded }?`.
- `SeasonRankLeaderboardUpdated` *(owner / all, refreshed every `105s` from `SeasonRank_<YYYY-MM>` `OrderedDataStore`)*:
  - `seasonKey`: `string`, `updatedAt`: `number`, `cutoffRp`: `number`, `entries`: array of `{ rank: number, userId: number, displayName: string, rp: number }`.
- `SeasonRankFeedback` *(owner only)*:
  - `kind`: `"Gain" | "Loss" | "Promote" | "Demote" | "Shield" | "GoldCap" | "AutoFrozen" | "SoftReset" | "Milestone" | "Top100Reward"`, `deltaRp`: `number`, `newRp`: `number`, `rankName`: `string`, `message`: `string`, `reason`: `string?`.

#### `LicenseLevelUp` (`Server → Client`, owner only)
- `oldLevel`: `number`
- `newLevel`: `number`
- `rankTitle`: `string`
- `rankChanged`: `boolean`
- `coinsAwarded`: `number`
- `newBagCapacity`: `number`
- `luckBonus`: `number`

#### `DailyTaskSyncEntry` & `DailyTasksSync` (embedded in `EconomyStateChanged.dailyTasks`)
- `DailyTaskSyncEntry`: `{ id: string, progress: number, claimed: boolean }`
- `DailyTasksSync`: `{ dayKey: number, resetAtUnix: number, tasks: DailyTaskSyncEntry[], bonusClaimed: boolean }`

#### `ClaimDailyTaskReward` (`Client → Server`)
- `claimType`: `"Task" | "Bonus" | "All"`
- `targetId` *(required for `"Task"`, omitted for `"Bonus"` and `"All"`)*: active daily task ID (e.g., `"CatchAny_8"`).
- Server enforces `0.3s` per-player debounce, alive player, UTC day rollover check (`dayKey`), completion check (`progress >= target` or all 3 completed for `"Bonus"`), and anti-double-claim checks (no world proximity gate; see [[Daily Tasks]]).

#### `DailyTaskRewardResult` (`Server → Client`, owner only)
- `ok`: `boolean`
- `claimType`: `"Task" | "Bonus" | "All"`
- `targetId` *(optional)*: `string`
- `claimedCount`: `number` (total tasks + bonus rewards granted)
- `coinsEarned`: `number`
- `xpEarned`: `number`
- `newCoins`: `number`
- `errorCode` *(optional)*: `"NOT_COMPLETED" | "ALREADY_CLAIMED" | "INVALID_TARGET" | "NOTHING_TO_CLAIM"`

#### `NpcQuestsSync` (embedded in `EconomyStateChanged.quests`)
- `activeQuestIds`: `string[]` (at most 1 active quest per NPC)
- `completedQuestIds`: `string[]` (completed quest IDs in the NPC starter chains)

#### `AcceptNpcQuest` & `TurnInNpcQuest` (`Client → Server`)
- `questId`: `string` canonical quest ID (`"Sunny_Perch3"`..`"Sunny_SunkenSuperRare1"` for Barnaby and `"Harbor_Anchovy3"`..`"Harbor_SunkenMutated1"` for Mira — 14 total sequential quests in `NpcQuestsConfig`, see [[Island NPC Quests]]).
- Both enforce `0.3s` per-player debounce, alive player character, canonical quest/chain unlock validation, and proximity `<= 16` studs to the quest's NPC anchor (`QuestNpcId`).
- `TurnInNpcQuest` verifies an active quest match and selects required fish from `fishBag` (unmutated first when mutation isn't required, lowest Coin value first, lightest weight tiebreaker; never touches `showcaseSlots`), consumes them, awards Coins + License XP, marks profile dirty, and pushes `EconomyStateChanged` + `NpcQuestActionResult`.

#### `NpcQuestActionResult` (`Server → Client`, owner only)
- `action`: `"Accept" | "TurnIn"`
- `ok`: `boolean`
- `questId`: `string`
- `coinsEarned` *(optional)*: `number`
- `xpEarned` *(optional)*: `number`
- `consumedCount` *(optional)*: `number`
- `errorCode` *(optional)*: `"INVALID_QUEST" | "LOCKED" | "ALREADY_ACTIVE" | "ALREADY_COMPLETED" | "NOT_ACTIVE" | "MISSING_FISH" | "TOO_FAR"`

#### `CosmeticsSync` (embedded in `EconomyStateChanged.cosmetics`)
- `ownedCosmetics`: `string[]` (unlocked cosmetic IDs)
- `equippedCosmetics`: `{ netSkin?: string, boatTrim?: string, title?: string }` (mirrored to `EquippedNetSkin`, `EquippedBoatTrim`, `EquippedTitle` player attributes)

#### `BuyCosmetic` & `EquipCosmetic` (`Client → Server`)
- Both enforce `0.3s` per-player debounce, alive character check, and canonical ID/slot validation against `CosmeticsConfig` (accessible via the HUD `Shop` pill or Lantern Harbor's `HarborGearStallPad`).
- `BuyCosmetic`: For Coin items, verifies non-ownership and `coins >= Price`, deducts Coins, unlocks, and auto-equips. For Robux items (`GamePassId > 0`), checks `UserOwnsGamePassAsync` or responds with `action = "PromptPass", gamePassId` so the client invokes `MarketplaceService:PromptGamePassPurchase`. When `GamePassId == 0`, only grants via Studio mock when `RunService:IsStudio() and CosmeticsConfig.ALLOW_STUDIO_MOCK_ROBUX == true` (`isMockRobux = true`); live servers reject with `"PASS_NOT_CONFIGURED"`.
- `EquipCosmetic`: Pass `cosmeticId` to equip an owned item matching `slot`, or `nil` to unequip `slot`.

#### `CosmeticActionResult` (`Server → Client`, owner only)
- `action`: `"Buy" | "Equip" | "Unequip" | "PromptPass"`
- `ok`: `boolean`
- `cosmeticId` *(optional)*: `string`
- `slot` *(optional)*: `"netSkin" | "boatTrim" | "title"`
- `coinsSpent` *(optional)*: `number`
- `gamePassId` *(optional)*: `number`
- `isMockRobux` *(optional)*: `boolean`
- `errorCode` *(optional)*: `"INVALID_COSMETIC" | "INVALID_SLOT" | "ALREADY_OWNED" | "NOT_OWNED" | "INSUFFICIENT_COINS" | "PASS_NOT_CONFIGURED"`

#### `UpgradesSync` (`EconomyStateChanged.netUpgrades`, `boatUpgrades`, `showcaseUpgradeLevel`)
- `netUpgrades`: `{ [netId: string]: { Size?: number, Reach?: number, HaulSpeed?: number, Luck?: number } }`
- `boatUpgrades`: `{ [boatId: string]: { Engine?: number, CargoHold?: number, Cabin?: number } }`
- `showcaseUpgradeLevel`: `number` (`0..5`)

#### `CareerRecordsSync` (embedded in `EconomyStateChanged.records`)
- `totalHauls`: `number`
- `totalCatches`: `number`
- `perfectChallenges`: `number`
- `heaviestWeightKg`: `number`
- `heaviestSpeciesId` *(optional)*: `string`
- `bestValueCoins`: `number`
- `bestValueLabel` *(optional)*: `string`

#### `BuyNetUpgrade`, `BuyBoatUpgrade`, `BuyShowcaseUpgrade` (`Client → Server`)
- All 3 enforce `0.3s` per-player debounce, alive player character, canonical `UpgradesConfig` validation, tier-cap check (`lv < tierCap`), and `coins >= NextLevelPrice`.
- `BuyNetUpgrade`: `{ netId: string, statId: "Size" | "Reach" | "HaulSpeed" | "Luck" }`; enforces `<= 16` studs proximity to a Fish Market / Gear Stall (`IsNearFishBuyer` / `IsNearGearStall`) and net ownership (`NOT_OWNED`, `TIER_CAPPED`).
- `BuyBoatUpgrade`: `{ boatId: string, upgradeId: "Engine" | "CargoHold" | "Cabin" }`; enforces `<= 16` studs proximity to a registered Boat Dock (`SunnyIsland.ReservedPads.BoatDockPad` or `LanternHarbor.HarborBoatDock`) and boat ownership (`NOT_OWNED`, `TIER_CAPPED`), increments `BoatUpgradesVersion` (updating any active boat live), and recomputes `bagCapacity` for `CargoHold`.
- `BuyShowcaseUpgrade`: `{}`; enforces `<= 16` studs proximity to Fish Market / Gear Stall, increments `showcaseUpgradeLevel` (`0..5`, `MAX_LEVEL`), recomputes Showcase slot rates/caps live, and syncs `showcase`.

#### `UpgradeActionResult` (`Server → Client`, owner only)
- `category`: `"Net" | "Boat" | "Showcase"`
- `action`: `"Buy"`
- `ok`: `boolean`
- `targetId` *(optional)*: `netId` or `boatId`
- `upgradeId`: `string`
- `level`: `number`
- `cost` *(optional)*: `number`
- `errorCode` *(optional)*: `"INVALID_UPGRADE" | "NOT_OWNED" | "TIER_CAPPED" | "MAX_LEVEL" | "INSUFFICIENT_COINS" | "TOO_FAR"`

#### `BuyBait`, `EquipBait` & `BaitActionResult`
- `BuyBait`: `{ baitId: string }`; enforces `0.3s` debounce, alive player, proximity `<= 16` studs to Fish Market / Gear Stall (`TOO_FAR`), canonical `BaitConfig` ID (`INVALID_BAIT`), stack limit `< MaxStack` (`STACK_FULL`), and `coins >= Price` (`INSUFFICIENT_COINS`). Auto-equips if no bait is equipped.
- `EquipBait`: `{ baitId?: string }`; enforces `0.3s` debounce, alive player (allowed anywhere). Passing `nil` unequips (`action = "Unequip"`); otherwise verifies `charges > 0` (`NO_CHARGES`).
- `BaitActionResult` *(owner only)*: `{ action: "Buy" | "Equip" | "Unequip", ok: boolean, baitId?: string, charges?: number, coinsSpent?: number, errorCode?: "INVALID_BAIT" | "STACK_FULL" | "INSUFFICIENT_COINS" | "NO_CHARGES" | "TOO_FAR" }`.

#### `WeeklyTasksSync`, `ClaimWeeklyTaskReward` & `WeeklyTaskRewardResult`
- `WeeklyTasksSync` *(embedded in `EconomyStateChanged.weeklyTasks`)*: `{ weekKey: number, resetAtUnix: number, tasks: DailyTaskSyncEntry[], bonusClaimed: boolean }`.
- `ClaimWeeklyTaskReward`: `{ claimType: "Task" | "Bonus" | "All", targetId?: string }`; enforces `0.3s` debounce, alive player, UTC 7-day rollover check (`weekKey`), completion verification, and anti-double-claim checks (no proximity gate).
- `WeeklyTaskRewardResult` *(owner only)*: `{ ok: boolean, claimType, targetId?, claimedCount, coinsEarned, xpEarned, newCoins, errorCode? }`.

#### `NetEnchantsSync`, `UnlockNetEnchantSlot`, `RollNetEnchant` & `EnchantActionResult`
- `NetEnchantsSync` *(embedded in `EconomyStateChanged.netEnchants`)*: `{ [netId: string]: { unlockedSlots: number, slots: { [slotKey: string]: string } } }`.
- `UnlockNetEnchantSlot`: `{ netId: string }`; enforces `0.3s` debounce, alive player, proximity `<= 16` studs to Fish Market / Gear Stall (`TOO_FAR`), net ownership (`NOT_OWNED`), `unlockedSlots < MaxSlotsForNet` (`MAX_SLOTS`), and `coins >= SlotUnlockCost` (`INSUFFICIENT_COINS`).
- `RollNetEnchant`: `{ netId: string, slotIndex: number }`; enforces `0.3s` debounce, alive player, proximity `<= 16` studs (`TOO_FAR`), net ownership (`NOT_OWNED`), `1 <= slotIndex <= MaxSlots` (`INVALID_SLOT`), `slotIndex <= unlockedSlots` (`SLOT_LOCKED`), and `coins >= RollCost(netId)` (`INSUFFICIENT_COINS`). Prevents duplicate enchants on the same net.
- `EnchantActionResult` *(owner only)*: `{ action: "UnlockSlot" | "Roll", ok: boolean, netId: string, slotIndex?: number, enchantId?: string, unlockedSlots?: number, coinsSpent?: number, errorCode?: "INVALID_NET" | "NOT_OWNED" | "MAX_SLOTS" | "INVALID_SLOT" | "SLOT_LOCKED" | "INSUFFICIENT_COINS" | "TOO_FAR" }`.

```mermaid
sequenceDiagram
    participant C as Client (Owner)
    participant S as Server (PlayerInventory + Economy)

    Note over C,S: Selling NPC Flow
    C->>S: SellFish { mode: "Selected", fishUids: [...] }
    S->>S: Validate debounce, distance <= 16 studs, server fish values
    S-->>C: SellCompleted { soldCount, coinsEarned, newCoins }
    S-->>C: EconomyStateChanged { coins, bagCapacity, fish }

    Note over C,S: Showcase Place & Claim Flow
    C->>S: SetShowcaseSlot { slotIndex: 1, fishUid }
    S->>S: Validate distance <= 14 studs, move fish to slot 1
    S-->>C: EconomyStateChanged { coins, bagCapacity, fish, showcase }

    Note over S: Passive 10s accrual ticks storedCoins
    C->>S: ClaimShowcaseCoins { slotIndex: 1 }
    S->>S: Add storedCoins -> coins, reset storedCoins = 0
    S-->>C: EconomyStateChanged { coins, bagCapacity, showcase }

    Note over C,S: Net Shop Purchase & Equip Flow
    C->>S: BuyNet { netId: "Rope" }
    S->>S: Validate <= 16 studs, price <= coins -> deduct & set EquippedNet
    S-->>C: NetShopResult { action: "Buy", ok: true, netId: "Rope", coinsSpent: 250 }
    S-->>C: EconomyStateChanged { coins, ownedNets, equippedNetId }
```

---

## 5. Boat RemoteEvents (`ReplicatedStorage/Remotes/Boats`)

| RemoteEvent | Direction | Purpose | Key Payload Fields |
|---|---|---|---|
| `BuyBoat` | `Client → Server` | Purchase and auto-equip a boat at the Boat Dock. | `boatId: string` |
| `EquipBoat` | `Client → Server` | Equip an already-owned boat. | `boatId: string` |
| `SpawnBoat` | `Client → Server` | Spawn an owned boat at `BoatSpawnMarker`. | `boatId?: string` |
| `DespawnBoat` | `Client → Server` | Despawn the caller's active boat. | *(empty / optional `{}`)* |
| `FastTravelDock` | `Client → Server` | Instantly travel from a nearby dock to another registered dock. | `dockId: string` |
| `TeleportNearestShop` | `Client → Server` | Instantly teleport to the nearest island Sell or Gear shop (excludes Supply Rafts). | `shopType: "Sell" \| "Gear"` |
| `BoatActionResult` | `Server → Client` *(owner)* | Confirm boat/dock/shop-teleport action result, active boat flag, or error code. | `action`, `ok`, `boatId?`, `dockId?`, `shopType?`, `shopId?`, `shopName?`, `cooldownRemaining?`, `hasActiveBoat`, `errorCode?` |

### Payload Schemas

#### `BuyBoat` & `EquipBoat` (`Client → Server`)
- `boatId`: `string` (`"Rowboat" | "Dinghy" | "Sailboat" | "FishingSkiff" | "Trawler" | "LanternGalleon"`).
- `BuyBoat`: enforces `0.3s` debounce, proximity `<= 16` studs to the nearest registered boat dock (`SunnyIsland` `BoatDockPad` or `LanternHarbor` `HarborBoatDock`), ownership check (`not owned`), and `coins >= BoatConfig[boatId].Price`. Deducts coins, unlocks boat, auto-equips, marks profile dirty, and emits `EconomyStateChanged` + `BoatActionResult`.
- `EquipBoat`: enforces `0.3s` debounce and ownership (`ownedBoats[boatId] == true`).

#### `SpawnBoat` & `DespawnBoat` (`Client → Server`)
- `SpawnBoat`: accepts optional `boatId` (defaults to `equippedBoatId`); enforces `0.5s` debounce, proximity `<= 16` studs to the nearest registered boat dock (`SunnyIsland` `BoatDockPad` or `LanternHarbor` `HarborBoatDock`), and ownership. Cleanly despawns any existing active boat owned by the player before spawning at that dock's `BoatSpawnMarker` (`Workspace.ActiveBoats`).
- `DespawnBoat`: enforces `0.5s` debounce and removes the caller's active boat if present.

#### `FastTravelDock` (`Client → Server`)
- `dockId`: `string` (`"SunnyIsland" | "LanternHarbor"`).
- Enforces `1.5s` per-player debounce, alive player character, canonical dock validation (`INVALID_DOCK`), proximity `<= 16` studs to any registered boat dock (`TOO_FAR`), and rejects traveling to the dock the player is already standing at (`ALREADY_AT_DOCK`).
- Cleanly unseats if seated, despawns any active boat owned by the player, zeroes character velocities, and safely teleports (`PivotTo`) the player to the destination dock's arrival pad.

#### `TeleportNearestShop` (`Client → Server`)
- `shopType`: `"Sell" | "Gear"` (strictly validated server-side; client cannot supply coordinates or shop IDs).
- Resolves only registered **island** shops in `BoatConfig.SHOP_TELEPORT_TARGETS` (`SunnyIslandMarket` for both Sell & Gear; `LanternHarborFishBuyer` for Sell; `LanternHarborGearStall` for Gear), explicitly excluding all outer-sea Supply Rafts (`IsSupplyRaft == true` / `Workspace.OuterWaters`).
- Enforces a `3.0s` per-player cooldown (`ON_COOLDOWN`, returning `cooldownRemaining`), alive character with finite coordinates, and rejects with `ALREADY_AT_SHOP` (without consuming cooldown) if already within `<= 12` studs XZ of the closest matching shop.
- Cancels active net casts/auto-cast via `beforeFastTravelHook`, unseats & destroys `SeatWeld`, despawns the player's active boat, zeroes velocities, raycasts onto solid walkable ground in front of the stall, and pivots (`PivotTo`) the character facing the shop.

#### `BoatActionResult` (`Server → Client`, owner only)
- `action`: `"Buy" | "Equip" | "Spawn" | "Despawn" | "FastTravel" | "TeleportShop"`
- `ok`: `boolean`
- `boatId` *(optional)*: `string`
- `dockId` *(optional)*: `string`
- `shopType` *(optional)*: `"Sell" | "Gear"`
- `shopId` *(optional)*: `"SunnyIslandMarket" | "LanternHarborFishBuyer" | "LanternHarborGearStall"`
- `shopName` *(optional)*: `string`
- `cooldownRemaining` *(optional)*: `number` (seconds remaining when `errorCode == "ON_COOLDOWN"`)
- `hasActiveBoat`: `boolean`
- `errorCode` *(optional)*: `"ALREADY_OWNED" | "INSUFFICIENT_COINS" | "NOT_OWNED" | "TOO_FAR" | "INVALID_BOAT" | "NO_ACTIVE_BOAT" | "INVALID_DOCK" | "ALREADY_AT_DOCK" | "INVALID_SHOP_TYPE" | "ALREADY_AT_SHOP" | "ON_COOLDOWN" | "NO_SHOP_AVAILABLE"`

```mermaid
sequenceDiagram
    participant C as Client (Owner)
    participant S as Server (Boats + PlayerInventory)

    C->>S: BuyBoat { boatId: "Rowboat" }
    S->>S: Validate <= 16 studs, price <= coins -> deduct & unlock
    S-->>C: BoatActionResult { action: "Buy", ok: true, boatId: "Rowboat", hasActiveBoat: false }
    S-->>C: EconomyStateChanged { coins, ownedBoats, equippedBoatId }

    C->>S: SpawnBoat { boatId: "Rowboat" }
    S->>S: Despawn prior boat -> spawn Rowboat at BoatSpawnMarker
    S-->>C: BoatActionResult { action: "Spawn", ok: true, boatId: "Rowboat", hasActiveBoat: true }

    C->>S: DespawnBoat
    S->>S: Remove active boat from Workspace.ActiveBoats
    S-->>C: BoatActionResult { action: "Despawn", ok: true, hasActiveBoat: false }
```

---

## 6. World State & Event RemoteEvents (`ReplicatedStorage/Remotes/World`)

| RemoteEvent | Direction | Purpose | Key Payload Fields |
|---|---|---|---|
| `RequestWorldState` | `Client → Server` | Request initial or refreshed world clock, tide, and weather state. | *(empty / optional `{}`)* |
| `WorldStateChanged` | `Server → Client` / `AllClients` | Sync canonical clock anchor, tide phase, base weather, and stackable mist state. | `serverTime`, `clockTime`, `dayLengthSeconds`, `timePhase`, `tide`, `tidePhase`, `weather`, `hasMist?`, `weatherEndsAt` |
| `RequestWorldEventSync` | `Client → Server` | Request initial or refreshed server-wide ocean surge event state. | *(empty / optional `{}`)* |
| `WorldEventStateChanged` | `Server → Client` / `AllClients` | Sync active/warning server-wide Ocean Surge event phase (`GlowtideSurge`, `NightDrift`, `DeepFrenzy`, `StormSurge`), server-clock timestamps, and countdown anchor. | `serverTime`, `phase`, `eventId?`, `displayName?`, `phaseStartedAt`, `phaseEndsAt`, `nextEventAt` |

### Payload Schemas

#### `RequestWorldState` (`Client → Server`)
- No required fields; server enforces a `2.0s` per-player debounce and replies to the caller with `WorldStateChanged`.

#### `WorldStateChanged` (`Server → Client` / `AllClients`)
- `serverTime`: `number` (`workspace:GetServerTimeNow()` anchor timestamp)
- `clockTime`: `number` (`0..24` at `serverTime`)
- `dayLengthSeconds`: `number` (`900` seconds per full in-game day)
- `timePhase`: `"Dawn" | "Day" | "Dusk" | "Night"`
- `tide`: `"Low" | "Mid" | "High"`
- `tidePhase`: `number` (`0..1` cycle progress inside `TIDE_CYCLE_SECONDS = 450`)
- `weather`: `"Clear" | "Breezy" | "LightRain" | "Rain" | "Misty" | "Squall"` *(base rotation rolls `Clear`, `Breezy`, `LightRain` [Sunshower], `Rain`, `Squall`; `"Misty"` retained for backwards compatibility)*
- `hasMist` *(optional)*: `boolean` *(stackable Fog/Mist layer that composes over any base weather; defaults `false` when omitted)*
- `weatherEndsAt`: `number` (`workspace:GetServerTimeNow()` timestamp when current weather ends)

#### `RequestWorldEventSync` (`Client → Server`)
- No required fields; server enforces a `2.0s` per-player debounce and replies to the caller with `WorldEventStateChanged`.

#### `WorldEventStateChanged` (`Server → Client` / `AllClients`)
- `serverTime`: `number` (`workspace:GetServerTimeNow()` anchor timestamp)
- `phase`: `"Idle" | "Warning" | "Active"`
- `eventId` *(optional)*: `"GlowtideSurge" | "NightDrift" | "DeepFrenzy" | "StormSurge"` (`nil` when `"Idle"`)
- `displayName` *(optional)*: `string` (`"Glowtide Surge"`, `"Night Drift"`, `"Deep Frenzy"`, or `"Storm Surge"`)
- `phaseStartedAt`: `number` (`workspace:GetServerTimeNow()` timestamp)
- `phaseEndsAt`: `number` (`workspace:GetServerTimeNow()` timestamp used by client `MM:SS` countdown; `0` when `"Idle"`)
- `nextEventAt`: `number` (`workspace:GetServerTimeNow()` timestamp of next scheduled surge warning)

- **Server Authority:** World clock, tide cycle, weather transitions (`WorldEnvironmentService`), and Ocean Surge events (`WorldEventService`) are strictly server-owned. Clients interpolate `Lighting` and VFX locally from synced anchors. (Fair-Odds Pity counters live strictly server-side in `PlayerProfile_v1.pity` with no extra remote fields.)

---

## 6.5 Story RemoteEvents (`ReplicatedStorage/Remotes/Story`)

| RemoteEvent | Direction | Purpose | Key Payload Fields |
|---|---|---|---|
| `RequestStorySync` | `Client → Server` | Request initial Season 1 story state and run server catch-up sweep. | *(empty / optional `{}`)* |
| `StoryStateChanged` | `Server → Client` *(owner)* | Push unlocked, completed, and pending Season 1 episode lists (plus banner/replay triggers). | `unlockedIds`, `completedIds`, `pendingIds`, `newlyUnlockedId?`, `replayEpisodeId?` |
| `CompleteStoryEpisode` | `Client → Server` | Mark an unlocked episode watched or skipped. | `episodeId: string`, `skipped: boolean?` |
| `ReplayStoryEpisode` | `Client → Server` | Request replay of an already-unlocked episode from the Journal. | `episodeId: string` |

### Payload Schemas & Server Validation
- **`RequestStorySync` (`Client → Server`):** Enforces a `2.0s` per-player debounce, runs `evaluateCatchUp` across persistent profile milestones & Fish Book entries, and replies to the caller with `StoryStateChanged`.
- **`StoryStateChanged` (`Server → Client`, owner only):**
  - `unlockedIds`: `string[]` (canonical ordered `"S1_E01"`..`"S1_E24"`)
  - `completedIds`: `string[]` (episodes finished or skipped)
  - `pendingIds`: `string[]` (`unlockedIds` minus `completedIds`, driving `FishBookPill`'s gold `NotifyDot` & Journal tab badge)
  - `newlyUnlockedId` *(optional)*: `string` (earliest newly unlocked episode ID for `StoryUnlockBanner`)
  - `replayEpisodeId` *(optional)*: `string` (triggers `StoryDialogueModal` in replay mode when set)
- **`CompleteStoryEpisode` (`Client → Server`):** Enforces a `0.3s` per-player debounce, validates `typeof(payload) == "table"`, `typeof(payload.episodeId) == "string"` against `StoryEpisodesConfig.Get`, and optional `typeof(payload.skipped) == "boolean"`. Verifies the episode is already unlocked, records completion in `PlayerProfile_v1.story.completedIds`, runs a follow-up catch-up sweep (immediately unlocking `S1_E24` when `S1_E23` finishes), and fires `StoryStateChanged`.
- **`ReplayStoryEpisode` (`Client → Server`):** Enforces a `0.5s` per-player debounce, validates `episodeId` against `StoryEpisodesConfig.Get`, verifies ownership in `unlockedIds`, and replies with `StoryStateChanged { ..., replayEpisodeId = episodeId }`.

---

## 7. Net Casting Client–Server Flow

```mermaid
sequenceDiagram
    participant C as Client (Owner)
    participant S as Server
    participant O as All Clients

    Note over C,O: Happy Path (Easy AFK Cast & Auto-Haul)
    C->>S: RequestCast { mode: "Easy", suggestedShadowId?, aimDirection? }
    S->>S: Validate debounce, Idle state, net, boat speed, water target
    S-->>C: CastStateChanged { state: "Casting", targetPos, duration: 0.5, autoCastEnabled }
    S-->>O: NetVisualSync { playerId, action: "Cast", netId, originPos, targetPos, duration: 0.5 }

    S->>S: Wait CastDuration -> Enter Soaking
    S-->>C: CastStateChanged { state: "Soaking", duration: MaxSoakTime, caughtCount: 0, capacity }
    S-->>O: NetVisualSync { playerId, action: "Splash", netId, targetPos }

    loop Every CatchInterval until full or MaxSoakTime
        S->>S: Roll catch & mutations -> increment caughtCount
        S-->>C: CastStateChanged { state: "Soaking", caughtCount, capacity, autoCastEnabled }
    end

    S->>S: Trigger Auto-Haul -> Enter Hauling
    S-->>C: CastStateChanged { state: "Hauling", duration: HaulDuration, caughtCount, capacity }
    S-->>O: NetVisualSync { playerId, action: "Haul", netId, originPos, targetPos, duration: HaulDuration }

    S->>S: Commit catches to inventory
    S-->>C: HaulCompleted { catches, usedPity }
    S-->>C: CastStateChanged { state: "Cooldown", duration: 0.6, autoCastEnabled }

    alt autoCastEnabled == true and still valid
        S->>S: Auto-start next Casting cycle
    else
        S-->>C: CastStateChanged { state: "Idle", autoCastEnabled: false }
    end

    Note over C,O: Rejection / Cancel Branch
    C->>S: RequestCast { mode: "Easy" }
    S-->>C: CastStateChanged { state: "Idle", autoCastEnabled: false, errorCode: "NO_WATER_IN_RANGE" }
```

---

## 8. Server Validation & Security Rules

### Plot 01 showcase replication

The crate uses the existing `SetShowcaseSlot` RemoteEvent described above; `NetShedCrate.client.luau` is a station-prompt script, not a separate RemoteFunction. The profile field is `catchCrate`.

For aquarium rendering, `PlotService` currently publishes a fish descriptor through the assigned slot’s `PublicDisplay` attribute and the owner player’s `PilotPublicDisplay` attribute. It contains `uid`, `fishId`, `rarity`, `weight`, `sizeTier` and `mutations`, not the owner’s bag or crate. Before release, review whether the replicated UID is necessary; keep authorization and inventory transfers on the server. See [[Current Build and Next Steps]].
- **Type & Sanity Checks:** Validate every incoming argument with `typeof`; drop malformed packets or `NaN`/infinite vectors silently.
- **Rate Limiting:** Enforce a `0.3s` per-player debounce on `RequestCast` and `SetAutoCast`; reject casts when `state ~= "Idle"` with `BUSY`.
- **Origin & Range Authority:** Never trust client-supplied positions. Derive origin from server-side `HumanoidRootPart` or boat seat, verify boat speed `<= 6 studs/s`, and verify water target `<= net.Reach`.
- **Server-Only RNG & Inventory:** Fish species, rarity, mutations, and inventory persistence are rolled and written exclusively on the server.
- **Lifecycle Cleanup:** Connect `PlayerRemoving` and `Humanoid.Died` on the server to immediately cancel active timers/tasks and clear player casting sessions.

---

## 9. Upcoming Update 1+ Contract Sections
- **Persistence:** See [[DataStore Persistence]] *(server-only `PlayerProfile_v1` hydration & save lifecycle; reuses `EconomyStateChanged`)*.
- **Update 1+ Comfort Passes & Home Dock ([[Monetization]], [[Roadmap]]):** Future deterministic comfort passes, base/dock decorating, and helper companion/pet remotes.
- **Outer-Island Fast Docks:** `FastTravelDock` currently supports `SunnyIsland` ↔ `LanternHarbor`; future outer-island docks (`Driftshore`+ / Season 2+) remain reserved.

### Challenge round presentation

The server sends `challengeWindow` with `startTime`, `duration`, `targetCenter`, `perfectHalfWidth`, and `goodHalfWidth`. The cursor traverses the bar in 1.25 seconds for four legs. A miss or timeout cancels before catch generation. A resisting cast may send `fightWindow` with `startTime`, `duration`, `required`, and `taps`. Six accepted taps complete the four-second fight. Failed fights cancel without a haul. The existing latency grace applies to receipt deadlines.
