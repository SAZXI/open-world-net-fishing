---
title: Horizon Seabed Spatial Proposal
status: approved
area: production
updated: 2026-12-27
---

# Horizon Seabed Spatial Proposal

> This remains a proposal. Keep proposed seabed geometry separate from the current authored baseline described in [[Current Build and Next Steps]] until casting, boat routes, shoreline exits and performance are verified.

Step 6 of [[Horizon Map Production Plan]]. Shape the seabed around the approved island locations and sailing routes. Use the formation processes in [[Natural Seabed Formation and Horizon]] to guide the shapes.

![Seabed depth field and sections](../../../assets/map_design_study/seabed-spatial-proposal.svg)

## Shape by region

| Region | Reference Y | Proposed seabed |
| --- | --- | --- |
| Sunny Island | −12 | A broad sandy cove shelf, with exposed rock near the headlands and a clear dock approach. |
| Lantern Harbor | −20 | A sheltered sediment pocket behind the quay, with a scoured entrance and deeper boat channel. |
| Driftshore | −30 | An offset rock shelf with sand pockets. A descending channel passes around the island flank. |
| Bluewide | −45 | Broad sediment cover with occasional low ridges. Leave the sailing branch open. |
| Deep Rift | −65 | A small ring island above a broader deep channel. Keep the eastern opening navigable. |
| Sunken Reach | −90 | A broad basin with rock rubble and a sloping foundation beneath the spike pillar. |

These Y values are existing zone references from [ZoneMapConfig](../../../src/ReplicatedStorage/Shared/ZoneMapConfig.luau). Water is at Y 0. Local floor heights can vary around each reference.

## Formation and materials

- Let rock form the large ridges and island foundations. Break steep faces into uneven facets and place fallen blocks near their feet.
- Put sand in sheltered pockets and on gentle shelves where sediment can collect. Leave exposed rock on steeper or strongly scoured surfaces.
- Shape channels around obstacles and let them widen or join downslope. Use local shoals beside channels where sediment can settle.
- Add sparse ripples to sandy areas and reef patches on suitable stable foundations. Keep gaps for swimming and fishing.
- Blend heights across zone boundaries. Gameplay boundaries should have no visible walls or abrupt floor steps.

## Navigation and review

Keep the approved island cutouts, boat approaches and casting water clear. Check the floor against boat hull depth, dock ramps, fish spawn bounds and swimming routes during blockout.

The diagram uses a sampled illustrative depth field and simplified island shapes. Its colors show the proposed depth pattern. The side sections exaggerate vertical scale to explain the forms. Final depths, slopes and collision require blockout review.

The [study generator](../../../assets/map_design_study/build_seabed_proposal.cjs) uses the planning blueprint. It does not change game terrain or zone configuration.

## Decision

The user approved the seabed direction and requested a smaller Deep Rift ring island. The underwater channel remains broader than the island.
