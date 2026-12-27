---
title: Horizon Spatial Blueprint Proposal
status: draft
area: production
updated: 2026-12-18
---

# Horizon Spatial Blueprint Proposal

Step 2 of [[Horizon Map Production Plan]]. The world concept is approved. These coordinates are proposed for review before any production geometry or zone configuration changes.

![Proposed scaled world blueprint](../../../../assets/map_design_study/redesign-blueprint.svg)

## World frame

- X increases east. Z decreases north. Y = 0 is the castable water surface.
- Expanded bounds are X −1300 to 2700 and Z −4520 to 280, covering 4,000 × 4,800 studs. The added water extends 200 studs along each outer edge.
- The diagram uses equal X and Z scale with a 500-stud grid. Ellipses reserve land and shoreline space. Detailed coastlines and elevations come later.
- The six water zones use shared boundary lines. These are gameplay boundaries and have no visible walls.

## Island footprints

Coordinates are X, Z in studs. Radii describe the reserved ellipse in the east and north directions.

| ID | Island | Center X, Z | X radius | Z radius | Full width × length |
| --- | --- | --- | --- | --- | --- |
| A | Sunny Island | 250, −270 | 600 | 330 | 1,200 × 660 |
| B | Lantern Harbor | −560, −930 | 260 | 200 | 520 × 400 |
| C | Drift Island | 450, −1620 | 190 | 160 | 380 × 320 |
| D | Rift Ring Island | −540, −2700 | 80 | 70 | 160 × 140 |
| E | Sunken Island | 800, −3750 | 220 | 210 | 440 × 420 |

Sunny Island has room reserved for the public hub and player plots. Harbor, Drift Island and the two outer islands sit at different angles along the main route. Bluewide remains open water to the east. Final land shapes can vary inside the reservations.

## Water zones

The proposed shared seams below run west to east. Coordinates are X, Z. They replace the current seam shapes only if this blueprint is later implemented.

| Seam | Points |
| --- | --- |
| S1 | (−1300, −620), (−1100, −620), (−500, −700), (100, −680), (600, −650), (1000, −670) |
| S2 | (−1300, −1190), (−1100, −1190), (−500, −1240), (0, −1280), (500, −1230), (1000, −1250) |
| S3 | (−1300, −2150), (−1100, −2150), (−500, −2210), (200, −2250), (1000, −2200), (1750, −2150), (2500, −2200), (2700, −2200) |
| S4 | (−1300, −3260), (−1100, −3260), (−400, −3320), (400, −3280), (1200, −3350), (1900, −3290), (2500, −3300), (2700, −3300) |

The east divider is X = 1000 from Z = 280 to S3. West of it, Sunny lies south of S1, Harbor lies between S1 and S2, and Driftshore lies between S2 and S3. Bluewide fills the eastern side south of S3. Deep Rift fills S3 to S4, and Sunken Reach fills S4 to the north edge.

Keep the existing internal IDs `SunnyIsland`, `LanternHarbor`, `Driftshore`, `Bluewide`, `DeepReef` and `SunkenReach` during integration planning. Reference depths remain provisional until Step 6.

## Island shops

| ID | Island | X, Z |
| --- | --- | --- |
| P1 | Sunny Island | 360, −420 |
| P2 | Lantern Harbor | −480, −880 |
| P3 | Drift Island | 500, −1580 |
| P4 | Rift Ring Island | −594, −2700 |
| P5 | Sunken Island | 850, −3680 |

Each island has a shop. Bluewide remains open water without a shop. These centers are provisional. Place each shop on accessible land during island design, with P4 on the ring rim. Check shop entrances, paths and dock access when the coastlines are built.

## Sailing routes

| Waypoint | X, Z | Purpose |
| --- | --- | --- |
| W1 | 300, −660 | Sunny approach |
| W2 | −200, −930 | Harbor approach |
| W3 | 140, −1620 | Driftshore west approach |
| W4 | −200, −2700 | Rift approach |
| W5 | 800, −3360 | Sunken approach |
| W6 | 450, −1150 | Junction south of Drift Island |
| W7 | 1650, −1950 | Bluewide approach |

The main route follows W1 → W2 → W3 → W4 → W5. The eastern branch follows W3 → W6 → W7 → W5. Both are suggested sailing lines and remain open to free travel.

| Segment | Length, studs | Approximate minimum distance to island ellipse |
| --- | ---: | ---: |
| W1–W2 | 568 | 61 |
| W2–W3 | 769 | 100 |
| W3–W4 | 1132 | 120 |
| W4–W5 | 1198 | 120 |
| W3–W6 | 563 | 77 |
| W6–W7 | 1442 | 221 |
| W7–W5 | 1646 | 180 |

The main route is approximately 3,667 studs. At the configured base top speeds of 22 and 72 studs per second, straight-line travel totals roughly 167 and 51 seconds. Turns, acceleration, upgrades and stops change actual travel time.

## Planning checks

The [blueprint generator](../../../../assets/map_design_study/build_redesign_blueprint.cjs) checks the proposed zone area, sampled island containment, shop centers and route distances against 720-point ellipse outlines.

- Zone areas sum to 19,200,000 square studs, about 21% more than the previous frame. Shared seams define the proposed partition.
- All five sampled island footprints and five shop centers fall in their intended zones.
- The main and branch lines stay at least approximately 61 studs from the island ellipses.
- These checks cover the proposed flat plan. Dock extensions, hull sweep, depth, actual terrain and runtime routing still require Studio review.

## Decision

The user approved the world layout, the expanded Sunny Island footprint and the later world boundary expansion. Island positions and sailing routes remain unchanged.
