---
title: Cosmetic Shop
status: active
area: systems
updated: 2026-12-03
---

# Cosmetic Shop & Fair Robux Store Framework

## 1. Overview & 100% Fair Monetization Rule
Players can express their coastal style with Coins earned through fishing **or** optional Robux supporter passes, strictly honoring our zero pay-for-progress rules:
- **Zero Stat Boosts:** Cosmetics never grant luck, net speed, bag capacity, License XP, or drop-rate bonuses.
- **No Paid Progression Skips or Loot Boxes:** Every net tier, boat tier, island, and License rank remains 100% play-earned, with direct item purchases and visible pricing.

See [[Monetization]], [[Concept_Summary]], [[Roadmap]], [[Lantern Harbor]], [[DataStore Persistence]], and [[RemoteEvent Contracts]].

---

## 2. Cosmetic Slots & Launch Catalog (9 Items across 3 Slots)

### `netSkin` *(Net ring/mesh & splash VFX tint; `EquippedNetSkin` attribute)*
| ID | Name | Source / Price | Visual Style |
|---|---|---|---|
| `NetSkin_CoralWeave` | Coral Weave Net | `12,500 Coins` | Warm coral-pink woven ring (`RGB(246, 134, 118)`) |
| `NetSkin_SeafoamGlow` | Seafoam Glow Net | `22,500 Coins` | Coastal seafoam neon accent (`RGB(108, 232, 198)`) |
| `NetSkin_LanternGold` | Lantern Gold Net | `149 Robux` (`GamePassId = 0` placeholder) | Golden harbor-lantern shimmer (`RGB(255, 212, 102)`) |

### `boatTrim` *(Spawned hull trim paint & optional bow lantern; `EquippedBoatTrim` attribute)*
| ID | Name | Source / Price | Visual Style |
|---|---|---|---|
| `BoatTrim_SunburstOak` | Sunburst Oak Trim | `17,500 Coins` | Warm golden-oak trim & crisp canvas accents |
| `BoatTrim_HarborTeal` | Harbor Teal Trim | `30,000 Coins` | Deep harbor teal paint & brass trim |
| `BoatTrim_MidnightLantern` | Midnight Lantern Trim | `199 Robux` (`GamePassId = 0` placeholder) | Midnight navy hull trim + glowing warm bow lantern |

### `title` *(Cozy overhead angler tag; `EquippedTitle` attribute)*
| ID | Name | Source / Price | Display |
|---|---|---|---|
| `Title_CoveRegular` | Cove Regular | `10,000 Coins` | Soft sky-blue `"Cove Regular"` tag |
| `Title_TideWatcher` | Tide Watcher | `25,000 Coins` | Seafoam `"Tide Watcher"` tag |
| `Title_HarborSupporter` | Harbor Supporter | `99 Robux` (`GamePassId = 0` placeholder) | Warm gold `"Harbor Supporter"` tag |

---

## 3. Dual-Currency & `MarketplaceService` Robux Framework
- **Coin Cosmetics:** `BuyCosmetic` validates `0.3s` per-player debounce, alive player, non-ownership, and `coins >= Price`. Deducts Coins, unlocks the cosmetic, auto-equips its slot, marks profile dirty, and pushes `EconomyStateChanged` + `CosmeticActionResult`.
- **Robux GamePass Flow (`GamePassId > 0`):**
  - On player join, `MonetizationService` reconciles published passes via `pcall(MarketplaceService.UserOwnsGamePassAsync, ...)`.
  - Calling `BuyCosmetic` on a Robux item responds with `action = "PromptPass", gamePassId` so the client invokes `MarketplaceService:PromptGamePassPurchase(...)`.
  - Server listens to `MarketplaceService.PromptGamePassPurchaseFinished` to grant and auto-equip the cosmetic authoritatively (and scaffolds `MarketplaceService.ProcessReceipt` for future Developer Products).
- **Studio Dev-Mode Mock Toggle (`ALLOW_STUDIO_MOCK_ROBUX`):**
  - When `RunService:IsStudio()` is true and `GamePassId == 0`, `CosmeticsConfig.ALLOW_STUDIO_MOCK_ROBUX = true` enables testing the full Robux grant/save/equip flow directly in Studio (clearly labeled `"Studio Mock"` in UI).
  - In live production servers (`not RunService:IsStudio()`), any unconfigured `GamePassId == 0` cleanly rejects with `errorCode = "PASS_NOT_CONFIGURED"` and never grants free items.

---

## 4. Persistence (`PlayerProfile_v1`)
- Stored additively in `PlayerProfile_v1.cosmetics`:
  - `ownedCosmetics: string[]` (default `{}`)
  - `equippedCosmetics: { netSkin?: string, boatTrim?: string, title?: string }` (default `{}`)
- **Safe Load Reconciliation:** Defaults empty on legacy profiles, strips unknown IDs against `CosmeticsConfig`, deduplicates `ownedCosmetics`, clears unowned or slot-mismatched `equippedCosmetics` entries, and mirrors `EquippedNetSkin`, `EquippedBoatTrim`, and `EquippedTitle` attributes on the `Player` instance.

---

## 5. Minimal UI & World Access (Zero Top-Bar Clutter)
- **Compact Bottom-Right `Shop` Pill (`UDim2.new(1, -18, 1, -18)`, `96 × 36`):** Keeps the top-bar HUD pills clean (alongside `PhotoModeController`'s `Photo [P]` pill immediately to its left) while giving one-click access anywhere, plus an in-world `CosmeticShopPrompt` at Lantern Harbor's `HarborGearStallPad`.
- **`CosmeticShopModal` (`460 × 360`, dark-frosted):** Features a `"Cosmetics Only • Zero Stat Boosts"` fairness pill, 3 category tabs (`Net Skins`, `Boat Trim`, `Titles`), color/style swatches, clear Coin vs. Robux price badges, `Buy` / `Equip` / `Unequip` CTAs, `Esc`/`X` close, and lightweight toast feedback.

---

## 6. Implementation Summary
1. `ReplicatedStorage/Shared/CosmeticsConfig` + `EconomyConstants` + `NetCastingServer`: Frozen catalog (`9` cosmetics across `3` slots), `ALLOW_STUDIO_MOCK_ROBUX`, and `BuyCosmetic` / `EquipCosmetic` / `CosmeticActionResult` remotes.
2. `PlayerInventoryService` + `EconomyService` + `MonetizationService`: Additive `cosmetics` persistence/reconciliation, `MarketplaceService` GamePass reconciliation/prompts (`ProcessReceipt` scaffold + Studio mock), `Equipped*` attribute mirroring, and `BoatService` boat trim hook.
3. Visual & World Wiring: Apply `EquippedNetSkin` tint in `NetVisualController`, render `EquippedTitle` billboard tags above players, and wire `CosmeticShopPrompt` on Lantern Harbor's `HarborGearStallPad`.
4. `CosmeticShopUiController` + `EconomyStateStore` + `EconomyClient.client`: Bottom-right `Shop` pill, `CosmeticShopModal`, `MarketplaceService:PromptGamePassPurchase` trigger, and reactive equip/purchase states.
