---
name: economy-balance-audit
description: >-
  Use this skill when auditing, tuning, or rebalancing coins, net/boat prices,
  bait ROI, weekly/daily task payouts, upgrades, enchants, or progression pacing
  in the Open-World Net Fishing project.
---

# Economy & Pacing Balance Audit

Follow this workflow whenever reviewing or tuning progression economy so changes are backed by exact simulator math instead of guesswork.

## Target Pacing Philosophy ("Never Feels Boring")

- **0–15 min (Fast Hook):** Quick early unlocks (`Twine → Rope` in ~3–5 min, `Rowboat → Lantern Harbor` in ~12–15 min) so new players feel immediate momentum.
- **15–90 min (Steady Flow):** A meaningful net, boat, upgrade, or zone unlock every ~8–15 min without skipping entire zones via one-shot bonus bursts.
- **90 min+ (Rewarding Chase):** Late-game milestones (`Iron → Steel → Silver`, endgame boats, side nets, enchants, Rebirth) should take long enough that upgrades, baits, and Showcase slots genuinely pay off.

## Steps

1. **Run the reproducible RNG & economy simulator**
   - Execute `py tools/phase2_rng_economy_sim.py --seed 42 --samples 20000` (use `--samples 200000` for final sign-off).
   - Confirm `Server Formula Parity Checks Passed: 18/18` before trusting any numbers.
2. **Audit the 5 core balance signals**
   - **Main Net Ladder EPM & Unlock Times:** Check `EasyOpen`, `EasyShadow`, `ChallengeGood`, and `ChallengePerfect` time-to-next-net in Part 3. Flag any tier under `3 min` (except `Twine → Rope`) or over `30 min` in `EasyShadow`.
   - **Challenge vs. Easy Gap:** Check `ChallengePerfect / EasyShadow` EPM ratio (target `~1.8x–2.5x`; flag if `> 3.0x`).
   - **Bait ROI & Floor Bugs:** Check Part 2A–2D across all tiers. Flag baits with negative Net ROI (`< 0%`) in their intended zones, single-bait monopolies, or `0.65s` interval-floor waste (`-100% ROI`).
   - **Meta Coin Injections:** Inspect `WeeklyTasksConfig.luau`, `DailyTasksConfig.luau`, `NpcQuestsConfig.luau`, and `EconomyConstants.luau` (Fish Book + License bonuses). Flag any Day-1 burst that lets a fresh player skip a zone or buy the next tier immediately.
   - **Mid-Tier Sinks:** Check `UpgradesConfig.luau`, `EnchantsConfig.luau`, and `BoatConfig.luau` to ensure upgrades/side nets/boats are worth buying instead of being skipped.
3. **Report concrete numbers before editing**
   - Present a concise table of current vs. proposed values and simulated before/after unlock times.
   - Wait for user confirmation before modifying `src/ReplicatedStorage/Shared/*.luau`.
4. **Re-verify after any config edit**
   - Re-run `py tools/phase2_rng_economy_sim.py --seed 42 --samples 200000` and confirm `18/18` parity checks still pass.
   - Update matching GDD docs (`myrobloxgame/docs/02_Systems/Net Progression and Shop.md`, `Boats and Travel.md`, `Economy and Showcase System.md`) when numbers change.
