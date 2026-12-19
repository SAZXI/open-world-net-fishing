---
title: Rarity Tiers
status: active
area: systems
updated: 2026-12-18
---

# Rarity Tiers

37 tiers are planned across the full seasonal roadmap. **7 tiers (`65` species) are active at launch**, while tiers 13–37 remain reserved for updates so each new tier arrives alongside new zones, nets, and species. See [[Fish_Roster]], [[Net Progression and Shop]], [[Fish Spawner System]], and [[Economy and Showcase System]].

Numbering follows the full 37-tier design list (slots 3–7 intentionally unused between `Uncommon` and `Unusual`).

## Active at Launch (`FishConfig`)
| Design # | Canonical Tier ID | Mean Base Value (C) | Species Base `1 in X` Range *(Fallback)* | Net Ladder Cap | Launch Species |
|---|---|---|---|---|---|
| 1 | `Common` *(C)* | `500` | `1 in 2` – `1 in 11` *(`1 in 2`)* | Twine (`Rank 1`) | `10` |
| 2 | `Uncommon` *(UC)* | `1,250` | `1 in 12` – `1 in 30` *(`1 in 5`)* | Rope (`Rank 2`) | `10` |
| 8 | `Unusual` | `3,000` | `1 in 35` – `1 in 80` *(`1 in 15`)* | Reed (`Rank 3`) | `9` |
| 9 | `Fine` | `7,500` | `1 in 95` – `1 in 220` *(`1 in 40`)* | Bamboo (`Rank 4`) | `9` |
| 10 | `Rare` *(R)* | `20,000` | `1 in 260` – `1 in 620` *(`1 in 120`)* | Iron (`Rank 5`) | `9` |
| 11 | `DoubleRare` *(RR)* | `50,000` | `1 in 750` – `1 in 1,800` *(`1 in 400`)* | Steel (`Rank 6`) | `9` |
| 12 | `SuperRare` *(SR)* | `120,000` | `1 in 2,200` – `1 in 5,000` *(`1 in 1,500`)* | Silver (`Rank 7`) | `9` |

Value scales roughly **2.5x per active tier** (`Common` mean `500 C` up to `SuperRare` mean `120,000 C`). Every one of the **65 launch species** has its own unique `BaseOddsDenom` (`1 in 2` `Minnow` up to `1 in 5,000` `Coelacanth`); see [[Fish_Roster]] for per-species odds, **5 Fish Size tiers (`Small`–`Colossal`)**, and combined `speciesBaseOdds × mutation × size` `1 in X` catch odds.

## Reserved for Updates
| #   | Tier                            |
| --- | ------------------------------- |
| 13  | Ultra Rare (UR)                 |
| 14  | Heroic                          |
| 15  | Masterwork                      |
| 16  | Fabled                          |
| 17  | Epic                            |
| 18  | Exotic                          |
| 19  | Secret Rare (SEC)               |
| 20  | Ancient                         |
| 21  | Relic / Artifact                |
| 22  | Heirloom                        |
| 23  | Legendary (LR)                  |
| 24  | Mythic / Mythical               |
| 25  | Ascended                        |
| 26  | Exalted                         |
| 27  | Divine / Godly (GR)             |
| 28  | Sacred / Seraphic               |
| 29  | Celestial                       |
| 30  | Astral                          |
| 31  | Ethereal                        |
| 32  | Cosmic / Galactic               |
| 33  | Immortal / Eternal              |
| 34  | Transcendent                    |
| 35  | Omega / Supreme                 |
| 36  | Abyssal / Void / Oblivion       |
| 37  | Glitch / Paradox / Unobtainable |

## Rules
- Each main-ladder net has a **`RarityCapRank` (`1`–`7`)**: the highest tier it can catch (`Special` side nets inherit the player's highest owned main-ladder rank). Higher nets and unified **Luck** scale weight odds upward (`effectiveLuck ^ ((RarityRank - 1) * 0.45)`) while still catching lower tiers.
- Early starter coves (`SunnyIsland`, `LanternHarbor`) produce `Common` and `Uncommon` species only.
- New tiers ship together with new realms, nets, and species (`Seasons 2–6` in [[Story_Bible]]).
- Reserved future net tiers (`Coral`, `Pearl`, `Starweave`, `Ancient`) map onto later rarity bands.
- **Fair Drops & No Paid RNG:** Server-tracked Fair-Odds Pity (`PlayerProfile_v1.pity` in [[Fish Spawner System]]) protects dry streaks, and neither rarity tiers nor Paid Random Items are sold for Robux ([[Monetization]]).
