---
title: Fishnett World Event Anticipation Plan
status: reference
area: references
updated: 2026-12-27
---

# Fishnett World Event Anticipation Plan

**Pilot Deep Frenzy.** Give players a destination and a catch to look forward to, then give them enough notice to finish fishing, sell their haul, or head out with a friend. At the start, let players see a school surface and immediately cast into it.

## Reference breakdown

| Reference | What happens | What to try in Fishnett |
| --- | --- | --- |
| [FFXIV Ocean Fishing](https://ffxiv.consolegameswiki.com/wiki/Ocean_Fishing#Participating_in_Ocean_Fishing) | Players can check the sailing schedule and prepare for a route. During the voyage, a catch can trigger a short Spectral Current that changes the available fish and bite pace for the boat. | Announce where and when. During the surge, offer a visible school with a distinct mix of existing fish. Let the normal cast and haul feel different for a few minutes. |
| [Guild Wars 2 event timers](https://wiki.guildwars2.com/wiki/Event_timers) | Players can look up when scheduled bosses and map events happen while choosing what else to do between them. | Put the next event in the existing World Status panel and offer one opt-in in-session reminder. |
| [Sea of Thieves world events](https://seaofthieves.wiki.gg/wiki/Encounters#World_Events) | Large horizon silhouettes identify and locate active encounters. Some also use a recognizable sound. | Give each surge a readable silhouette. Use map labels for the region and a separate marker for the school players can actually fish. |

These references describe mechanics. They do not establish how long Fishnett players will choose to wait.

## Why the current Deep Frenzy is easy to skip

World Status already shows a countdown to the next warning. The server chooses the event when that warning begins, so players have only **15 seconds** to learn that Deep Frenzy favors outer waters before its **150-second** active phase. In the Sunny Island playtest, the banner was clear and the offshore pillars were hard to pick out.

The Rowboat's configured top speed is 22 studs per second. Straight-line distance from the sampled Sunny Island pier position to the two current visual bearings implies roughly **66–68 seconds at top speed**. This is a lower bound to the bearing targets, with no allowance for boarding, acceleration, detours, or finding an actual school. Use timed trips to the pilot school to set the final lead time. See [[World Events]], [[Boats and Travel]] and [[Fishnett World Event Design Study]].

## Deep Frenzy pilot

| When | What the player sees | What the player can do |
| --- | --- | --- |
| About 2 minutes ahead | World Status forecasts “Deep Frenzy · Driftshore” with time until active, “Coral and Moss favored,” and an existing Map entry. An optional reminder keeps this discoverable after the panel closes. | Finish a haul, sell to make bag space, keep fishing, or meet a friend and sail early. Players who have yet to buy a boat can plan the pier catch. |
| Final 15 seconds | Tide Signal gives the last call. A slim bright core inside the offshore pillar reads through daytime haze. The map names the outer area and the Sunny Island entry point in text. | Choose the local or offshore route. |
| Start | A shallow school surfaces within reach of the Sunny Island pier. One marked outer school surfaces near the plotted Driftshore approach. Play a single short event cue if an authorized asset is available. | Cast with the usual net and get ordinary fish credit. The pier lets a starter participate. Driftshore offers the stronger existing event odds and a more varied eligible catch pool. |
| Mid-event | If the offshore school is exhausted, an eligible replacement can appear in the same area under the active hotspot cap. The map updates from server state. | Make another cast or move to the replacement without a second long sail. |
| End | Keep any earned catch and show an event recap with local/offshore catches and relevant collection progress. | Choose whether to check the forecast again, sell, or display a catch. |

The first pilot can retain the current active duration and event modifiers. The route lead time, school placement, and reminder window are proposals. Reserve enough active time for at least one haul after a late arrival, then adjust the active duration only if route tests justify it.

### Rewards and repeat visits

- Give a modest guaranteed participation milestone for **one successful haul from a marked event school**. Start with recap credit and ordinary discovery progression. Consider a one-time cosmetic later if the encounter itself is worth replaying.
- Let Coral and Moss catches be the exciting outcome. Preserve tier limits on the starter route and keep mutations obtainable through normal play. Keep the offshore bonus and collectible fish within the existing economy before testing added rewards.
- Add variety after the pilot works. Deep Frenzy can rotate between clearly forecast outer approaches. Night Drift can offer quick, quiet passes over cold-water schools. Glowtide can feature one unmistakable bioluminescent school. Storm Surge can offer an optional Challenge route with a sheltered cast option.

## Build order

1. **Forecast and route.** Select and hold the upcoming event early on the server, retaining the existing weighted rotation. Reuse World Status and Map. Preserve the distinction between next warning and active start timestamps. Define late-join and reschedule behavior. If the forecast or school location needs new fields, update [[RemoteEvent Contracts]] with the implementation.
2. **Schools and rewards.** Use the hotspot service and its validated water positions, respecting the active cap and concurrent casts. Reserve the two pilot slots by accounting for existing hotspots and allowing occupied schools to finish. Use actual confirmed event hauls for one-time participation credit, with clear behavior for a net that lands before the timer ends and hauls after it.
3. **Presentation.** Compare a tighter, high-contrast Deep Frenzy pillar against daytime and night skies. Keep school markers recognizable without hue or pulse. Introduce one soft activation sound only after playback permissions and the mix are verified. During a real catch, the catch confirmation takes priority over event audio.
4. **Test in Studio, then with players.** Time first-timer and experienced Rowboat departures from Sunny Island. Check a starter net from the pier, a late joiner, several players fishing the same school, and a haul across the event boundary. Review phone framing and reduced motion. Compare the event audio over real cast and catch cues once available.

### What would show that it works

Run a baseline with the current Deep Frenzy, then test the pilot. Ask players to keep playing normally and record whether they can explain **when it starts, where to cast, and what the catch opportunity is** without coaching. Measure forecast-to-first-event-haul conversion among players who see the forecast, time to first event haul, and repeat participation among players who encounter another surge. Track normal casts and active travel during the lead-up so idle time alone cannot be mistaken for interest. Compare starter and boat-owner results separately, and watch whether event fish displace ordinary fishing income.

Related notes include [[World Events]], [[Fish Spawner System]], [[Sunny Island]], [[Island Blockout and Map Spec]] and [[Fishnett World Event Design Study]].
