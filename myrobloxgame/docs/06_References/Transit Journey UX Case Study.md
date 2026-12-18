# Transit Journey UX Case Study

This fictional case applies UX methods to a journey planner. Travelers need to choose a route from Harbor to Market while understanding departure times, transfers and accessibility information. The [prototype](../../../assets/ui_ux_study/transit-study.html) uses a small set of prewritten routes and a single local day. It cannot plan real journeys.

The [heuristic review](Transit%20Heuristic%20Review.md) applies Nielsen’s principles to the current prototype and identifies questions for participant testing.

## First-time traveler walkthrough

Assume a traveler needs a listed step-free journey after 09:20. At each step, ask whether they will pursue the right goal, notice the action, connect it to the goal and understand the feedback. The following predictions come from inspection.

| Step | Expected action and feedback | Question to test |
| --- | --- | --- |
| Set the time | Select 09:20 under Leave after. | Does the traveler understand this as the earliest departure? |
| Set access | Select the step-free filter and read its note. | Do they distinguish a listing from current lift availability? |
| Search | Choose Find journeys. | Do they connect the button to applying the preferences? |
| Interpret no results | The status reports zero options and the exclusion details open. | Do they notice the reasons and understand the limits of this search? |
| Recover | Review exclusions or try an earlier departure if flexible. | Can they retain their access requirement and decide what to do next? |

The prototype opens exclusions automatically when no results remain. This makes the explanation available without an extra disclosure action. Test whether that helps people understand the outcome and whether the list becomes overwhelming. The walkthrough predicts behavior and does not establish what travelers actually do.

## Research questions

- Can a traveler distinguish a scheduled arrival from a live estimate?
- Can someone who needs step-free access identify what is listed, what is unknown and what still needs checking?
- When a connection becomes too short, can the traveler choose an alternative without assuming the original route is valid?

Observe people planning realistic journeys, including people with different mobility and access requirements. Ask what they expect before showing results. Record their chosen route, explanation, assistance and recovery. Avoid collecting precise home locations when a fictional origin suffices.

## Explore the prototype

1. Search from 09:00 with the current live feed. The rail-to-tram connection has too little transfer time after the delay. Open the exclusion explanation.
2. Switch to a stale feed. Scheduled connections return with a warning that current disruptions are unknown. Compare this with the unavailable-feed case.
3. Require routes listed as step-free. The bus is excluded because access is unknown. Review the tradeoff between excluding uncertain routes and helping travelers investigate them.
4. Search from 09:20. With the live feed there are no options in this fixture. Check whether the recovery suggestion explains which constraints can change.

## Design decisions and limits

Show time, transfer count, access information and data freshness together. Preserve unknown access as a distinct state. A schedule listing cannot guarantee a working lift or an accessible transfer today. A production service needs timestamps, disruption and accessibility feeds, explicit time zones and a method for verifying current conditions.

The revised exclusion explanation shows the available and required transfer time. In the live example, the connection has one minute available and needs five. Scheduled results also show transfer time between legs. Test whether travelers use this information to explain their choice.

The prototype checks a fixed minimum transfer time and sorts by arrival or transfers. Real journey planning needs walking time, service calendars, time zones, disruptions and other constraints. It has no live network, mapping or booking. Test actual journeys with travelers before drawing conclusions about usefulness.

Run `node --test assets/ui_ux_study/transit-model.test.cjs` for the fixture checks. Compare alternative result layouts with matched journeys and record whether people correctly explain uncertainty and select a feasible route.
