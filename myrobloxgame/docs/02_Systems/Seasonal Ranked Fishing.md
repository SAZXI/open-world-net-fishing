---
title: Seasonal Ranked Fishing
status: active
area: systems
updated: 2026-12-19
---

# Seasonal Ranked Fishing

Monthly UTC competitive ladder (**Bronze 1 → Netmaster**) layered cleanly on top of [[Net Casting System]], [[Daily Tasks]], [[Cosmetic Shop]], and the D5 Career Record Board ([[Economy and Showcase System]]).

- **100% Separate from Core Progression:** Seasonal resets never touch [[Fishing License]] (Lv. 1–50 & Rebirths), Nets ([[Net Progression and Shop]]), Boats ([[Boats and Travel]]), [[Upgrades]], or [[Fish Book]].
- **Source of Truth:** Shared rules in `ReplicatedStorage/Shared/SeasonRankConfig.luau` + `SeasonThemesConfig.luau`; server-authoritative engine in `ServerScriptService/Economy/SeasonRankService.luau`; thin persistence fields in `PlayerProfile_v1.seasonRank` ([[DataStore Persistence]]).

---

## 1. Monthly UTC Cadence, Adaptive `rpScale` & 8-Rank Ladder
- **Reset Key:** Calendar month UTC (`os.date("!%Y-%m")`, e.g., `2026-12`), paired with optional per-month metadata in `SeasonThemesConfig.luau` (`SeasonName`, `TitleLabel`, `BadgeLabel`, `CrownLabel`, `AccentColor`, `RpScaleOverride?`).
- **Adaptive Per-Season `rpScale` (Locked at `00:00 UTC` on the 1st of Each Month):**
  - Season 1 baseline (`7` launch rarities): **`1.00x`**.
  - Auto-adapts by **`+0.25x`** per additional rarity tier beyond 7 (`1.00 + math.max(0, maxRarityRank - 7) * 0.25`), or uses a manual per-month override in `SeasonThemesConfig`. Never changes mid-month.
  - Multiplies all division RP thresholds (rounded cleanly to the nearest `100 RP`), Challenge `Miss` penalties, and Daily/Weekly Task RP together.
- **Live Netmaster Demotion:** If a player at `80,000+ * rpScale` RP drops to `#101+` on the global `OrderedDataStore`, their display rank immediately falls back to **Legend 4** while preserving full RP.

| Rank Tier | Divisions | `1.00x` Baseline RP Range | Step / Division | Auto Mode RP | Tier-1 Demotion Shield |
|---|---|---:|---:|---|---|
| **Bronze** | 1–4 | `0 – 1,999` | `+500` | Earns normally (`0` loss) | None *(0 loss)* |
| **Silver** | 1–4 | `2,000 – 5,999` | `+1,000` | Earns normally (`0` loss) | None *(0 loss)* |
| **Gold** | 1–4 | `6,000 – 11,999` | `+1,500` | Earns normally, **clamped at `(12,000 * rpScale) - 1`** | None *(0 loss)* |
| **Platinum** | 1–4 | `12,000 – 19,999` | `+2,000` | **Frozen** (`0` gain / `0` loss) | **3 charges** on Platinum 1 |
| **Diamond** | 1–4 | `20,000 – 31,999` | `+3,000` | **Frozen** (`0` gain / `0` loss) | **3 charges** on Diamond 1 |
| **Master** | 1–4 | `32,000 – 51,999` | `+5,000` | **Frozen** (`0` gain / `0` loss) | **3 charges** on Master 1 |
| **Legend** | 1–4 | `52,000 – 79,999+` | `+7,000` | **Frozen** (`0` gain / `0` loss) | **None** |
| **Netmaster** | Top `1–100` | `80,000+` (`× rpScale`) & `#1–#100` | Live Cutoff | **Frozen** (`0` gain / `0` loss) | **None** |

---

## 2. RP Earning Formulas & Auto vs. Challenge Gate

### Per-Fish Base RP
$$\text{FishRP} = \text{RarityBaseRP} \times \text{SizeTierMult} \times \text{MutationMult}$$

- **Rarity Base RP:** `Common = 12`, `Uncommon = 24`, `Unusual = 48`, `Fine = 90`, `Rare = 165`, `DoubleRare = 300`, `SuperRare = 520`. Future Rank `8+` rarities use diminishing returns: `math.round(520 * (1.20 ^ (RarityRank - 7)))`.
- **Size Tier Multiplier:** `Small = 0.85x`, `Normal = 1.00x`, `Big = 1.25x`, `Huge = 1.65x`, `Colossal = 2.25x`.
- **Mutation Multiplier:** `0` mutations `1.00x`, `1` mutation `1.35x`, `2+` mutations `1.85x`.

### Haul Rule & Additive Active Bonuses
- **Best + 20% Additional:** Each haul awards **100%** of its highest-RP fish plus **+20%** of every additional fish caught in that same net haul.
- **Active Bonuses (Additive):**
  - Challenge Mode `Good`: **`+25%`**
  - Challenge Mode `Perfect`: **`+55%`**
  - Resisting Predator: **`+35%`**
  - D2 Hotspot / Roaming Trophy: **`+30%`**
  - M4 Glowtide Surge ([[World Events]]): **`+25%`**
  - Final Haul RP: `math.max(1, math.round(haulBaseRp * (1 + additiveBonusSum)))`.

### Daily & Weekly Task Bonus RP (Scaled by `rpScale`)
- **Daily Task Completion:** `+200 RP` per task (`× rpScale`), `+500 RP` (`× rpScale`) for `3/3` bonus.
- **Weekly Task Completion:** `+800 RP` per task (`× rpScale`), `+2,000 RP` (`× rpScale`) for `3/3` bonus.
- Still clamped at `(12,000 * rpScale) - 1` for Bronze–Gold players until they cross into Platinum 1 with a Challenge Mode catch; awarded normally at Platinum+.

### Auto Mode Gate vs. Platinum+ Freeze
- **Bronze 1 – Gold 4:** Auto Mode earns RP normally with zero loss, clamped at **`(12,000 * rpScale) - 1`**. Crossing into **Platinum 1** requires a **Challenge Mode** catch (shows a clear toast if clamped).
- **Platinum 1 – Netmaster:** Switching to Auto Mode **freezes** RP (`0` gain, `0` loss) so competitive anglers can farm Coins or finish their [[Fish Book]] risk-free.

---

## 3. Option A Penalties, Escalation & 3-Charge Shields
- **Bronze, Silver & Gold:** 100% protected—zero RP loss and zero demotions.
- **Platinum 1 – Netmaster (Challenge Mode Only, scaled by `rpScale`):**
  - Cast mode locks at cast start in `NetCastingService`, so toggling Challenge → Auto mid-soak/haul applies on the *next* cast only.
  - **Zero-Penalty Safe List:** Never deduct RP on Auto Mode, empty open-water pity soaks, `BoatDespawned`, `PhotoMode`, `FastTravel`, `TeleportShop`, `Died`, `CharacterRemoving`, `NetSwapped`, or server shutdown (`BindToClose`). **No Tide Upkeep and no Weather-Dodge penalties.**

| Rank Band | Standard Challenge `Miss` (`1.00x`) | Predator / Trophy `Miss` (`1.00x`) |
|---|---:|---:|
| **Platinum** | `-35 RP` | `-55 RP` |
| **Diamond** | `-55 RP` | `-85 RP` |
| **Master** | `-80 RP` | `-120 RP` |
| **Legend** | `-110 RP` | `-165 RP` |
| **Netmaster** | `-135 RP` | `-200 RP` |

- **Escalating Miss Streak (3+ Consecutive Misses):** `+25%` per extra miss (`1st–2nd: 1.00x`, `3rd: 1.25x`, `4th: 1.50x`, `5th: 1.75x`, `6th+: 2.00x` cap). Landing any clean Challenge Mode catch resets `missStreak = 0`.
- **Demotions & Tier-1 Shields:** Sub-rank demotions (`4 → 3 → 2 → 1`) begin at **Platinum 1**. **Platinum 1**, **Diamond 1**, and **Master 1** grant **`3` Tier-1 Demotion Shield charges**; **Legend** and **Netmaster** have **no shield**.

---

## 4. `OrderedDataStore` Budget, Monthly Soft Reset & Rewards
- **Store Name:** `SeasonRank_<YYYY-MM>`, integer RP values keyed by `tostring(player.UserId)`.
- **Safe Budget & Live Top 100 Leaders:** Never writes per catch; dirty-tracked scores flush on a `240s` sweep, autosave piggyback (`>= 180s` throttle), and `PlayerRemoving` / `BindToClose`. One server-wide `GetSortedAsync(false, 100)` poll every `105s` refreshes the `OrderedDataStore` snapshot, which is merged live with connected players' current RP (`> 0 RP`) so **Global Top 100** always displays who is leading regardless of rank (`Bronze 1` → `Netmaster`), while the **Netmaster** tier itself still requires `80,000+ * rpScale` RP and Top 100. Studio Memory-Only fallback matches `DataStorePersistenceService`.
- **Monthly Soft Reset (`00:00 UTC` Live Rollover + Lazy Login):**
  - Drops **1 full rank by Division ID per missed month** (`Netmaster → Legend 1`, `Diamond 3 → Platinum 3`, `Bronze 1–4 → Bronze 1`), then sets `rp` to the new month's `rpScale`-adjusted floor for that division.
  - Verifies Final Top 100 against the closed `SeasonRank_<prevYYYY-MM>` store to award `Title_NetmasterCrown` + `1,000,000 C` and increment `netmasterSeasons`.
  - Populates `pendingResetRecap` to display the one-time **New Season Recap** modal (dismissed via `AcknowledgeSeasonRecap`).

### Division Milestone Rewards (`claimedDivisions`) & Veteran First-Haul Backfill
| Division | Coins | Bait Pack(s) | Cosmetics (`Currency = "Reward"`) |
|---|---:|---|---|
| **Silver 1** | `15,000 C` | `5x QuickChum` | — |
| **Silver 2–4** *(each)* | `3,000 C` *(20%)* | — | — |
| **Gold 1** | `40,000 C` | `5x TideLure` | — |
| **Gold 2–4** *(each)* | `8,000 C` *(20%)* | — | — |
| **Platinum 1** | `90,000 C` | `6x LanternOil` | `Title_SeasonPlatinum` |
| **Platinum 2–4** *(each)* | `18,000 C` *(20%)* | — | — |
| **Diamond 1** | `180,000 C` | `8x PredatorChum` | `Title_SeasonDiamond` *(Badge/Title)* |
| **Diamond 2–4** *(each)* | `36,000 C` *(20%)* | — | — |
| **Master 1** | `1,200,000 C` | `10x TideLure` + `5x PredatorChum` | `NetSkin_MasterWeave`, `Title_SeasonMaster` |
| **Master 2–4** *(each)* | `240,000 C` *(20%)* | — | — |
| **Legend 1** | `3,000,000 C` | `12x PredatorChum` | `Title_SeasonLegend`, `NetSkin_LegendPrism` |
| **Legend 2–4** *(each)* | `600,000 C` *(20%)* | — | — |
| **Netmaster** *(Prev Month Final Top 100)* | `10,000,000 C` | — | `Title_NetmasterCrown` *(Title & Glowing Crown)* |

- Rewards unlock permanently on first reach (`claimedDivisions[divId] = true`). Veterans who soft-reset into a higher division auto-claim all unclaimed divisions below/at their start on their **first haul of the new month**.

---

## 5. UI, Networking & Studio Debug Commands
- **Seasonal Ranked screen (`RecordBoardUiController`):** The independent `SeasonRankModal` opens from the live rank HUD. It displays division progress, season name and `rpScale`, monthly thresholds, shield and mode status, the live `#100 Cutoff`, and Global Top 100. Career contains My Records and Server Board. The one-time **New Season Recap** remains in `SeasonResetRecapModal`.
- **Live HUD:** The top-right seasonal rank tracker shows the current division, RP progress and relevant shield or mode status. Selecting it opens the standalone Seasonal Ranked screen. It uses the existing server state and hides while another modal or Photo Mode is active.
- **Feedback Toasts:** Compact bottom-center `SeasonRankToast` banner for rank changes and feedback.
- **RemoteEvents:** `RequestSeasonRankSync`, `AcknowledgeSeasonRecap`, `SeasonRankStateChanged`, `SeasonRankLeaderboardUpdated`, and `SeasonRankFeedback` under `ReplicatedStorage/Remotes/Economy` (see [[RemoteEvent Contracts]]).
- **Studio-Only Debug Commands (`RunService:IsStudio()` only, unregistered live):**
  - Chat (`/rank ...`) & `ServerScriptService/Economy/SeasonRankDebug` `BindableFunction`: `/rank add <delta>`, `/rank set <rp>`, `/rank miss [escape]`, `/rank reset [months] [top100]`, `/rank scale <mult>`, `/rank status`.
