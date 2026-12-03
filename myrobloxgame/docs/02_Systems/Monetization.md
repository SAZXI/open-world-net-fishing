---
title: Monetization
status: active
area: systems
updated: 2026-12-03
---

# Monetization (Robux) & Store Compliance

Direction: **earn steadily** through cosmetics, supporter titles, and optional deterministic comfort passes—while keeping all progression, zones, rarity odds, bait, and Fishing License levels **100% play-earned** and fully compliant with Roblox policies. See [[Cosmetic Shop]], [[Economy and Showcase System]], [[Upgrades]], and [[Fishing License]].

## Store Categories (`CosmeticsConfig` & Future Comfort Passes)
| Category | Examples | Fairness & Policy Rule | Status |
|---|---|---|---|
| **Cosmetics** *(main seller)* | Net skins (`NetSkin_LanternGold`), Boat trim (`BoatTrim_MidnightLantern`), Titles (`Title_HarborSupporter`), sails, dock decor, pet skins | Zero stats or progress effects | **3 Robux passes live in `CosmeticsConfig`** (`GamePassId = 0` Studio mock) |
| **Supporter & VIP** | Overhead title tags, chat style, private-server perks | Social expression only | **Title slot live** |
| **Comfort Passes** *(one-time, deterministic)* | Extra Home Dock plot, extra Showcase slot, deterministic convenience toggles *(no RNG odds modifiers)* | Saves effort, never skips tiers | **Reserved (Update 1+)** |
| **Play-Earned Only** *(Never Sold for Robux)* | Bait & Chum (`BaitConfig`), Luck boosts, Coins, Rare Fish, Zone/Net/License unlocks, Story Revivals | Eliminates pay-to-win & Paid Random Items compliance risk | **Locked strictly to gameplay Coins/XP** |

---

## Fairness Rules
1. **Gates cannot be bought:** Net tier, boat tier, zone access, and Fishing License level (`Lv. 1–50` + Rebirths) come from gameplay only.
2. **Cosmetics have zero stats (`CosmeticsConfig`):** Robux and Coin cosmetics change appearance/titles only.
3. **Never sell Bait, Luck Potions, Coins, or Story Revivals:** Bait & Chum (`QuickChum`, `TideLure`, `LanternOil`, `PredatorChum`), Enchant rolls (`EnchantsConfig`), and Luck bonuses come strictly from in-game Coins and progression.
4. **Fair odds in gameplay:** Server-tracked Fair-Odds Pity (`PlayerProfile_v1.pity`) guarantees rare/mutated relief on dry streaks (`[[Fish Spawner System]]`).
5. **Lesson from Fisch:** Never lock high-tier drop rates behind Robux luck multipliers or paid boost stacks.

---

## Roblox Paid Random Items Compliance Checklist *(Pre-Publish Gate)*
Per Roblox policy, any item whose **drop probabilities can be influenced directly or indirectly by Robux** (for example: if any future update ever introduced Robux luck boosts, Robux bait, or Coins purchasable for Robux that feed RNG Enchant rolls) triggers **Paid Random Items** compliance requirements:
1. **Explicit Numerical `%` Odds Disclosure:**
   - Every random reward source must disclose exact numerical probability percentages (including how a purchased modifier changes odds) via a clearly labeled **"Info"** or **"Details"** popup (never a standalone `(i)` icon).
2. **Regional Policy Gate (`PolicyService`):**
   - Server must query `PolicyService:GetPolicyInfoForPlayerAsync(player)` on join and **hide/block purchases** whenever `ArePaidRandomItemsRestricted == true` (and enforce `IsPaidItemTradingAllowed` if trading is ever enabled).
3. **Our Current Architecture Safeguard:**
   - Because `BaitConfig`, `EnchantsConfig`, `UpgradesConfig`, and Coins are **strictly non-Robux / play-earned only**, and Robux GamePasses are strictly **deterministic cosmetics/comfort** (`CosmeticsConfig`) with trading disabled, the launch build stays outside Paid Random Items scope while keeping `GamePassId = 0` Studio placeholders gated behind `CosmeticsConfig.ALLOW_STUDIO_MOCK_ROBUX` (rejected on live servers until real published GamePass IDs are configured in `Pre-publish setup`).

---

## Recurring & Future Store Roadmap (Update 1+)
- **Published GamePass IDs:** Assign live Roblox GamePass IDs to `NetSkin_LanternGold` (`149 R$`), `BoatTrim_MidnightLantern` (`199 R$`), and `Title_HarborSupporter` (`99 R$`) during pre-publish setup.
- **Rotating Cosmetics & Seasonal Events:** Monthly cosmetic rotations (`149–399 R$`) and Home Dock decorative packs.
- **Deterministic Comfort Passes (`199–399 R$`):** Extra Showcase slots or dock decor plots—strictly zero RNG modifiers.
- **Roblox Premium Engagement:** Relaxed open-world fishing sessions naturally earn Premium engagement payouts without aggressive monetization walls.
