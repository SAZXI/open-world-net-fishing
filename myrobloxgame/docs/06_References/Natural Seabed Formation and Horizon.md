---
title: Natural Seabed Formation and Horizon
status: active
area: references
updated: 2026-12-18
---

# Natural Seabed Formation and Horizon

The ocean floor develops through overlapping processes. Tectonics and volcanism establish large relief, erosion and deposition reshape it, and organisms can build or alter local structures. The shape seen today often preserves older conditions.

## 1. Large-scale formation

![Ocean margin section](../../../assets/map_design_study/ocean-margin-section.svg)

This is an exaggerated schematic of one continental margin. The shallow shelf extends offshore, the slope descends toward deep water, and a sediment-rich rise may occur near its base. Active margins can have narrow shelves and trenches. Many island shelves differ from continental margins.

- At mid-ocean ridges, plates move apart and magma forms new oceanic crust. Faulting and volcanism produce irregular relief.
- At subduction zones, one plate bends beneath another, forming a trench and often a volcanic arc.
- Volcanic islands grow from eruptions. As they age, erosion and subsidence can reshape their flanks. A submerged volcanic summit can remain as a seamount.
- On many continental margins, sediment accumulates over long periods. Shelf width and slope depend on tectonic setting, sediment supply and sea-level history.
- Sea-level changes can expose old shelves and valleys or drown former landforms. Glaciers have also carved valleys and left coarse deposits in affected regions.

Real ocean basins operate on much larger spatial and time scales than the game. Use the processes to explain local forms while retaining the approved play space.

## 2. Sediment moves and settles

![Sediment transport schematic](../../../assets/map_design_study/sediment-transport.svg)

Rivers, eroding shores, weathered rock and biological fragments supply sediment. Waves, tides and currents can lift or roll grains along the bottom. Movement depends on bed shear stress, grain size, cohesion and local conditions. When transport capacity falls, material can settle or accumulate. Storms can move it again.

| Setting | Common result | Shape and material cue |
| --- | --- | --- |
| Exposed rocky headland | Erosion or removal of loose sediment | Irregular rock, boulders, narrow sediment pockets |
| Sheltered bay | Sediment may accumulate if supply is available | Broad sand or finer deposits, gentle floor |
| Alongshore transport | Sand moves along the coast | Spits, bars or wider beaches where deposition occurs |
| Tidal inlet | Flow can scour a channel and build adjacent shoals | Deep passage beside uneven sand banks |
| Sandy shallow bed | Waves or currents create bedforms | Ripple crests with orientation related to flow |
| Deep quiet basin | Fine particles can accumulate over time | Broad sediment cover with occasional exposed relief |
| Submarine canyon | Gravity-driven sediment flows can carry material downslope | Branching incision and deposits farther downslope |

These are tendencies. Mud can erode when cohesive beds are disturbed, and sheltered water does not guarantee deposition. Grain size and depth alone cannot determine the bottom type. Ripples reflect local flow and sediment conditions. Waves can produce more symmetric ripples, while persistent directional currents can produce asymmetric forms.

## 3. Reefs and biological structures

Coral reefs grow where environmental conditions support reef-building organisms. Many tropical shallow reefs need light, suitable temperature and clean water. Growth, breakage, sediment burial and erosion create patches, ridges and gaps. Reefs can form on suitable submerged foundations. An atoll may develop as a volcanic island subsides while reef growth keeps pace near the surface.

For Horizon, build a rock or reef foundation first. Place coral colonies in groups on suitable surfaces, with open sand channels and rubble near damaged edges. Deep-water coral ecosystems also exist under different conditions. Treat luminous fantasy coral as a deliberate artistic choice.

## 4. Translate processes into low-poly terrain

1. Choose a geological setting for each patch, such as a volcanic flank, sheltered sandy cove or rocky shelf.
2. Draw the large profile from shore to offshore. Add one offset ridge or channel and leave some broad quiet areas.
3. Carve channels along plausible flow or downslope routes. Make them join or widen where appropriate. Avoid uniformly spaced terraces.
4. Place sediment according to exposure and supply. Keep some rock exposed on steep faces and sheltered sand in pockets.
5. Add subtle ripples to selected sandy patches. Align nearby crests with the intended flow and vary them across the field.
6. Add small rocks and reef colonies where the substrate supports them. Ground their bases and preserve routes.
7. Reduce mesh density on broad flat areas. Spend triangles on silhouette changes, channel edges and ledges. Use flat shading with coherent facets.
8. Review the same patch from overhead, boat height and swimming height. Check the form in neutral light before adding haze or caustics.

### Study profiles

Compare the [asymmetric shelf study](../../../assets/blender/underwater_study/renders/terrain_profile_asymmetric_shelf_channel.png) with the [flat basin](../../../assets/blender/underwater_study/renders/terrain_profile_flat_basin.png) and [repeated terraces](../../../assets/blender/underwater_study/renders/terrain_profile_repeated_terraces.png). These are art studies. A flat basin or terrace can be natural in the right setting. Pick the profile that follows the local formation story.

## 5. Apply to Horizon

The following are design interpretations for the existing zones. Preserve approved island anchors, castable water and navigation routes. The game's reference depths are compressed for play and do not represent real ocean depth.

| Zone | Reference Y | Suggested formation story and shapes |
| --- | --- | --- |
| Sunny Island | −12 | Sheltered cove with a broad sand shelf, small rock exposures near headlands and an open dock approach |
| Lantern Harbor | −20 | Rocky headland and breakwater frame a sheltered sediment pocket; preserve quay access |
| Driftshore | −30 | Uneven island flank, offset shelf and a channel that descends around a ridge |
| Bluewide | −45 | Broad sediment-covered floor with occasional exposed ridges; maintain long open sailing lanes |
| Deep Rift (DeepReef) | −65 | Stronger relief around a fault-like depression and ring foundation; avoid continuous walls across routes |
| Sunken Reach | −90 | Deep basin with localized rock outcrops and sediment pockets around the island base |

These suggestions do not establish a physical simulation. Existing map depth profiles are zone references, and the actual floor varies locally. Keep land cutouts and fish placement aligned with any approved changes.

## 6. Practice and review

- **Shelf study.** Make three profiles with the same endpoints and different transition widths. Compare the swimming-height view and choose a width that supports the intended route.
- **Flow study.** Draw an exposed headland, sheltered bay and inlet. Mark likely transport and deposition, then shape a channel and adjacent shoal.
- **Material study.** Use rock, sand and finer sediment on the same geometry. Explain each patch using slope, exposure and supply.
- **Reef study.** Place colonies on a stable foundation with gaps. Compare sparse and crowded arrangements from the same camera.
- **Game review.** Check water queries at Y = 0, boat clearance, land cutouts, visible fish silhouettes and terrain contact. Use the existing Studio geometry and source configuration as the reference.

For an approved production change, inspect the current Studio terrain and the matching source and recovery files first. Preserve the existing water and gameplay contracts. Play Solo and automated game tests require an explicit request under workspace rules.

## Sources

- [NOAA Ocean floor features](https://www.noaa.gov/education/resource-collections/ocean-coasts/ocean-floor-features) — broad ocean-floor landforms and examples.
- [USGS Mapping the Seafloor](https://www.usgs.gov/science/science-explorer/ocean/mapping-the-seafloor) — geological relief, substrates and mapping methods.
- [USGS Sediment Mobility Research](https://www.usgs.gov/programs/cmhrp/science/sediment-mobility-research) — combined waves, tides and currents move sediment; grain size affects mobility.
- [[Underwater Scene Art Practice Guide]]
- [[Horizon Low Poly Map Design Workbook]]
- [[Island Blockout and Map Spec]]

The [diagram generator](../../../assets/map_design_study/seabed_processes.cjs) produces the two schematic diagrams with Node.js. They are teaching illustrations and have no surveyed scale.
