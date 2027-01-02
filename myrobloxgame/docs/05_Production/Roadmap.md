---
title: Roadmap
status: active
area: production
updated: 2026-12-27
---

# Roadmap

Fishing is the game. Story stays optional; the player-facing Story UI is deferred for this release. [[Current Build and Next Steps]] tracks the active build and what remains unverified. Features ship in clean vertical phases so every release feels complete. See [[Concept_Summary]], [[Season 1 Mechanics Plan]], [[Release Validation Phases]], [[Sprint Board]], and [[Story_Bible]].

## Implemented Launch Foundation *(Live in `src/`)*
- **Core Loop & Modes:** Easy (AFK + Auto-Recast) and optional Challenge Mode (`Perfect` / `Good` / `Miss` timing bar + `12` Resisting Fish predator species).
- **World & Zones:** `SunnyIsland` starter cove, `LanternHarbor` hub, and `4` connected outer zones (`Driftshore`, `Bluewide`, `DeepReef`, `SunkenReach`) with `4` Floating Supply Rafts, day/night/tide/weather (`Clear`–`Squall`), and server-wide `GlowtideSurge` world events.
- **Fish, Hotspots & Pity:** `65` species across `7` active tiers (`Common` → `SuperRare`), **5 Fish Size tiers** (`Small`, `Normal`, `Big`, `Huge`, `Colossal`) with `1 in X` odds, `10` mutations (up to 2 per catch), unified **Luck** scaling across rarity/mutation/size, `FeedingFrenzy` / `ShimmeringSchool` Hotspots, Roaming Trophy schools, and Fair-Odds Pity (`PlayerProfile_v1.pity`).
- **Gear, Boats & Upgrades:** `7` main ladder nets (`Twine` → `Silver`) + `8` special side nets (`LanternNet` → `GoldenNet`), `6` drivable boats (`Rowboat` → `LanternGalleon`) with passive perks, Set-Course Auto-Sail & Fast-Travel docks, Co-op Crew Aura & Shared Net Casting, per-net/per-boat/per-second Showcase upgrades (`+5x` scale), `1–3` Enchant slots (`AutoSellWeave`), and Coin-only Bait & Chum.
- **Meta & Social Features:** Fishing License Lv. `1–50` + **Rebirths starting at Lv. 10**, **Fish Book** (`Book • X/65` + Harbor Light milestones + optional Season 1 Replay Journal backend), Daily (`16` pool) & Weekly (`12` pool) Tasks, `14` Barnaby/Mira NPC Quests, Cosmetic Shop (Coins + `GamePassId = 0` Robux placeholders), Career Record Boards (4 Server Crowns + Top-5), Photo Mode, and `PlayerProfile_v1` DataStore saving.

---

## Release Validation

The project audit's four delivery phases and their current status are tracked in [[Release Validation Phases]]; task-level details remain on [[Sprint Board]].

1. **Phase 1 — Stability:** Persistence fixes and controlled staging checks, boat movement validation, and Argon build checks are complete; two independent live-server persistence checks, first CI run, and clean reconstruction follow-ups remain.
2. **Phase 2 — Gameplay Verification:** Core Play Solo checks, two-player co-op verification, bounded two-player remote/load stress (`2,254` requests across `37` client-to-server remotes), Studio local-server Luau RNG telemetry (`220,000` rolls; `14/14` checks), and the real-time 45-minute fresh-profile progression run passed in memory-only Studio. Device Simulator exposed mobile HUD/modal overlap and undersized touch targets; physical touch-device QA and deployed public-server RNG telemetry remain open. The progression run flagged a Day-1 weekly reward burst and Set-Course/UI/world-access issues; balance and fix decisions remain open. See [[Phase 2 Fresh-Profile 45-Minute Progression Report]].
3. **Phase 3 — Presentation:** Common, Uncommon, Unusual and Rare hero assets are in the authored place. Rare mapping, live animation IDs, world-art verification and target-device checks remain open.
4. **Phase 4 — Release Preparation:** Not started. Final title, asset and monetization configuration, production sign-off, release build/recovery plan, and final QA are gated on earlier phases and explicit publishing approval.

---

## Player Base: Release, Update 1 & Update 2

- **Release design (Plot 01 pilot first):** No shed. Centered entrance with a career/stats sign beside it, one Aquarium, a Net Bench and a Fish Crate. Automatic plot assignment stays. Only usable stations; keep future areas clear without placeholders.
- **Update 1:** Add the relic crafting station to its reserved footprint on the Net Bench side.
- **Update 2:** Add the pet area on the opposite side, directly accessible from the center path.
- **Later Net Bench additions (update not assigned):** Cosmetic equipping UI and net crafting. Relic crafting stays a separate station.

See [[Sunny Island Player Base Layout Study]]. The layout is a design decision, not an authored change or a rollout approval.

## Update 1 & 2: Other Coastal Expansion Ideas
- **Coastal land exploration (not committed):** Larger starter shoreline and potential additional base capacity remain separate discussion items. Preserve Sunny Island's existing 12 plots in the pilot; decorative furniture is out of scope.
- **Custom Land Models & Sub-Zone Islands:** Sculpt standalone islands for *Willowbend*, *Coral Gardens*, *Kelpwood*, *Moonwake Bay*, *Icebreak Strait*, *Stormwake Sea*, and *Pearl Deep* + co-op *Postcards* stories.
- **Other social ideas (unassigned):** Message-in-a-bottle finds, deterministic Comfort Passes, and rotating cosmetics. Pet behaviors and crafting recipes are not specified by the base layout.

---

## Update 3 & Seasons 2–6: Outer Realms & Endgame
- **Reserved Rarity Tiers (#13–#37), Nets & Boats:** `UltraRare` → `Glitch/Paradox/Unobtainable`, `Coral`/`Pearl`/`Starweave`/`Ancient` + `GhostNet` nets, remaining roadmap boats (`Canoe`, `Speedboat`, `Catamaran`, `Storm Cutter`, `Ice Breaker`, `Deep Diver`), and reserved mutations (`Ember`, `Crystal`, `Pearl`, `Ghost`, `Neon`, `Candy`, `Sand`, `Ink`).
- **Seasons 2–6 Arc ([[Story_Bible]]):** *The Dredge* (Ember Shoals, Crystal Reach, Dredgeport, Glowtide Gate), *The First Weavers* (Old Netways), *The Keeper* co-op world boss (Deep Trench), *Skyward* (Star Sea), and *The Last Net* (The Edge).
- **Live Ops:** Recurring 6–8 week Season Pass tracks, seasonal events, and trading policy review (`IsPaidItemTradingAllowed`).

---

## Core Principles
- Cozy early, adventurous later; danger is always optional.
- Gates (net tier, zone access, License level) come from play only.
- Fair drops: pity timer, visible mechanics, zero Paid Random Items traps.
- No player-to-player trading for now.

## Open Questions
- Game title: Fishnett (semi-final)
- Whether to expand beyond the current 12 plot pads later.
