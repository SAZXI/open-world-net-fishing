# Design and Game Research Reference

Research for Open-World Net Fishing / Drift Isles, reviewed 17 December 2026. This reference brings together design principles, platform guidance and project context. It records observations and possible directions. Proposed changes require a separate design decision.

## The game's identity

The [Concept Summary](../01_Vision/Concept_Summary.md) describes a cozy fishing-first game that gradually opens into more adventurous waters. Players cast, haul, sell or showcase fish, upgrade equipment and travel. Easy casting offers a relaxed path and Challenge adds optional timing rewards. Sunny Island establishes the calm visual language, while Lantern Harbor and the outer waters introduce evening, depth and weather.

The design should make the first cast obvious, the catch satisfying and the next goal visible. New systems should support the fishing loop without making the calm route feel compulsory or punitive. Roblox's [core-loop guide](https://create.roblox.com/docs/production/game-design/core-loops) describes repeated actions and progression as connected layers. Its [onboarding guide](https://create.roblox.com/docs/production/game-design/onboarding) recommends teaching essentials and reaching enjoyable play quickly.

## Visual design fundamentals

- **Silhouette** identifies the subject from its outline. Sketch the outline at the intended camera angle before adding detail. A fishing net should read through its open weave, weighted edge, gathering point and movement.
- **Proportion** sets the relationship between parts. Compare a top view, side view and three-quarter view with a real reference. Preserve the dominant shape when stylizing.
- **Hierarchy** directs attention from the large form to structural parts and then accents. Use size, value contrast and spacing to keep details from competing.
- **Gestalt grouping** makes nearby or similar elements feel related. Group bindings around actual joints and leave the open catch area readable.
- **Color and value** work together. Check in grayscale and under day, dusk and storm lighting. Use shape or text alongside color for important information.
- **Material** communicates construction through roughness, reflectivity and edges. Wood, cord, stone and metal should have distinct visual responses without relying on strong gloss.

### Applying the principles

Use rounded shapes for gentle forms, angular shapes for tension and rectangular shapes for constructed pieces when those associations fit the reference. Shape language is a convention, so verify it with the intended audience. Compare a silhouette at thumbnail size before adding ornament.

Hue describes the color family, saturation its intensity and value its lightness. A palette can use a restrained dominant color, a contrasting structural color and a small accent. Compare the result in grayscale and against the actual scene. A bright accent loses emphasis if everything around it is equally bright.

For graphic layouts, use a small consistent type hierarchy, aligned edges and space between unrelated groups. Keep labels close to the item they describe. Use icons with recognizable outlines and add text when the meaning is uncertain. See the visual hierarchy and usability sources below.

The [Interaction Design Foundation's visual hierarchy guide](https://www.interaction-design.org/literature/topics/visual-hierarchy) covers size, contrast, repetition, proximity and empty space. The [W3C use-of-color guidance](https://www.w3.org/WAI/WCAG22/Understanding/use-of-color.html) explains why color should not carry information alone. These are useful principles for game visuals even though WCAG is a web standard.

## Reference and object design

Research the object before assigning decorative motifs. Real [cast nets](https://en.wikipedia.org/wiki/Cast_net) spread in flight, have weights distributed along the edge, and are retrieved by a handline. Real constructions vary, so collect several clear views of the particular type being stylized.

For a net study, compare the opening, mesh spacing, weighted perimeter, handline attachment and the gathered shape. A recognizable feature can be exaggerated moderately if it still explains how the net works. The user's feedback was that the previous symbols did not resemble their intended subjects. Treat that as unresolved visual feedback. The raised emblems in the current [Net Design Collection](Net%20Design%20Collection.md) are decorative and have no gameplay function. Their recognizability has not been validated with players.

For each net, first describe its construction in ordinary words, then sketch its distinctive fittings and weave. Compare unlabeled silhouettes and materials with the references. Use ornament only when its connection to the theme is legible. A crown, moon or lightning mark needs its own recognizable reference if retained. A natural knot or handline junction is a useful alternative study for the center.

## Low-poly modeling and production

- Meshes consist of vertices, edges and faces. Flat shading shows face planes. Smooth shading interpolates normals. Inspect face orientation, silhouette and shading from several angles.
- Model thickness where the object is visible from the side. Use narrow bevels to catch light on hard edges. Add loops where a form bends or deforms and simplify broad flat surfaces.
- Keep an editable source and compare a simplified copy at gameplay distance. Count evaluated triangles, materials and instances. A low triangle count alone does not guarantee good performance.
- Roblox supports custom meshes, rigging and PBR maps. Test scale, orientation, material appearance and collision in Studio. Imported meshes and procedural client visuals have different costs and workflows.
- Reuse identical assets where possible. Many separate parts, moving objects, transparent layers and shadow-casting lights can increase rendering cost. Profile the actual scene on target devices.

Sources include the [Blender mesh structure manual](https://docs.blender.org/manual/en/latest/modeling/meshes/structure.html), [Roblox custom 3D assets](https://create.roblox.com/docs/art/modeling) and [Roblox performance guidance](https://create.roblox.com/docs/performance-optimization/improve). Existing hands-on exercises are in the [Low Poly Design Learning Workbook](Low%20Poly%20Design%20Learning%20Workbook.md).

## World, lighting and navigation

The world is documented as six zones, from Sunny Island and Lantern Harbor to Driftshore, Bluewide, DeepReef and SunkenReach. The current [ZoneMapConfig](../../../src/ReplicatedStorage/Shared/ZoneMapConfig.luau) describes polygon zones and land exclusions. Physical geometry and zone boundaries need separate verification in Studio.

Build readable routes with landmarks, clear approaches and visible destinations. Sunny Island's documented hub places the pier, market, showcases and boat dock near spawn. Check the first-person approach, boat approach and overhead map separately. Keep navigation landmarks distinct in fog and at night.

Lighting changes the appearance of materials and water. Check the same asset under the project's day, dusk, night and weather conditions. Avoid excessive brightness or haze that hides fish shadows, shore edges or UI. See [Roblox global lighting](https://create.roblox.com/docs/environment/lighting), [Sunny Island](../03_World/Sunny%20Island.md) and [WorldEnvironmentConfig](../../../src/ReplicatedStorage/Shared/WorldEnvironmentConfig.luau).

For natural references, NOAA explains that [shore shape and weather influence tides](https://oceanservice.noaa.gov/education/tutorial_tides/tides08_othereffects.html). An [estuary](https://oceanservice.noaa.gov/facts/estuary.html) mixes fresh and salt water. [Corals](https://oceanservice.noaa.gov/facts/coral.html) are animals, and some reef-building corals rely on algae. A [thermocline](https://oceanservice.noaa.gov/facts/thermocline.html) is a transition between warmer surface water and cooler deep water. These references can inform distinct coastal and deep-water environments while leaving room for the game's fantasy setting.

## Interaction, interface and accessibility

Show the current cast state, available action and result. Make invalid actions understandable and allow recovery. A player should distinguish a target, a landed net, a haul and a completed sale. Keep the timing challenge optional and ensure feedback remains readable on touch screens.

Use consistent labels, icons and placement. Pair color with text or shape for rarity and errors. Test text against its actual background, including bright water. WCAG's web text reference is 4.5:1 for ordinary text and 3:1 for large text, with stated exceptions. These values are useful starting checks for game UI, alongside device testing.

Sources include [Nielsen's usability heuristics](https://www.nngroup.com/articles/ten-usability-heuristics/), [Roblox UI and UX design](https://create.roblox.com/docs/production/game-design/ui-ux-design), [W3C contrast guidance](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html) and [Roblox UI](https://create.roblox.com/docs/ui).

## Motion and sound

Plan the cast in phases of anticipation, release, spread, splash, soak and gathering on haul. Test timing and readability at normal speed. Shape changes should preserve attachment to the handline and avoid abrupt pops. A brief splash and restrained sound can confirm impact without obscuring the target.

Keyframes store values at times and interpolation determines the transitions. Use the [Blender keyframe guide](https://docs.blender.org/manual/en/latest/animation/keyframes/introduction.html) to examine curves. Separate ambient water, interaction feedback and music in the mix. Check volume and repetition over a long session. [Roblox sound](https://create.roblox.com/docs/sound) describes sound objects, groups and effects.

The [Fish Animation and Locomotion Reference](Fish%20Animation%20and%20Locomotion%20Reference.md) covers fish motion. Fish should retain species-specific silhouettes through bends and turns. Test tails, fins, skin weights and alignment with the surface shadow.

Roblox's [animation guide](https://create.roblox.com/docs/animation) describes animation tools and events. Its [particle guide](https://create.roblox.com/docs/effects/particle-emitters) notes that quality settings affect appearance. For a splash, check particle size, lifetime, transparency and visibility at low graphics settings. Keep the net and fish readable through the effect. Synchronize sounds with the visible contact frame.

## Input and shop design

Design controls for touch, keyboard and gamepad. Respond to the player's primary input type and check safe areas, modal stacking and reachable controls. The [Roblox input guide](https://create.roblox.com/docs/input) explains cross-platform input. The historical release report documents mobile overlap and small touch targets that need device verification.

Show each net's purpose, price, ownership and location in the shop. Compare useful stats in consistent units. A preview should reflect the equipped item's actual appearance. Roblox's [monetization foundations](https://create.roblox.com/docs/production/game-design/monetization-foundations) discusses contextual shops and clearly communicating item value. Preserve the project's stated preference for optional cosmetics and fair progression.

## World scale and production

The map configuration covers a large sea. If instance streaming is used, client code must tolerate relevant instances streaming out and back in. Check routes, shops and interactions at boundaries. See [Roblox instance streaming](https://create.roblox.com/docs/workspace/streaming). The current streaming configuration was not verified in Studio for this research.

Use prototypes to answer specific questions before producing a full asset set. A single net shown unlabeled from several angles can test recognition. A short cast can test motion and effect readability. The [onboarding techniques guide](https://create.roblox.com/docs/production/game-design/onboarding-techniques) discusses visual hints and contextual tutorials. The [content updates guide](https://create.roblox.com/docs/production/game-design/content-updates) emphasizes sustainable production schedules.

## Gameplay, progression and economy

The current [CastingConstants](../../../src/ReplicatedStorage/Shared/CastingConstants.luau) defines a 0.5-second cast, a 0.6-second cooldown and separate bite chances for shadow and open-water fishing. These constants alone do not determine earnings. Net stats, zone pools, mutations, size, inventory and reward claims also matter.

The project describes seven main nets and eight special nets. Main nets cap rarity, while special nets inherit the highest owned main-ladder cap. Check [NetConfig](../../../src/ReplicatedStorage/Shared/NetConfig.luau) and [Net Progression and Shop](../02_Systems/Net%20Progression%20and%20Shop.md) for current values. Price, reach, capacity and speed should be evaluated together.

Track currency sources such as sales, showcases, tasks and book rewards, plus sinks such as nets, boats and upgrades. Separate liquid coins from unsold fish and unclaimed rewards. Compare time to affordable purchases across multiple fresh profiles and play styles. Expected value is the sum of each outcome's probability multiplied by its value. Rare outcomes and pity rules can change the distribution, so inspect tails and dry streaks as well as averages.

The [45-minute report](../05_Production/Phase%202%20Fresh-Profile%2045-Minute%20Progression%20Report.md) records one historical run. It flagged a large weekly reward burst, a boat snag and UI overlap. It did not establish the typical time to afford the first upgrade. Avoid changing balance on that single observation alone.

Roblox's [economy guide](https://create.roblox.com/docs/production/game-design/balance-virtual-economies) discusses sources, sinks and impact estimation. Its [quest guide](https://create.roblox.com/docs/production/game-design/introduction-to-quest-design) describes teaching, variety and narrative uses. Favor optional goals that invite exploration while keeping the core fishing loop viable.

## Social, narrative and live content

The concept includes shared boating and fishing, optional story episodes, collections and world events. Use shared actions that communicate who is participating and when a bonus is active. Preserve solo play and avoid making players compete for every fish shadow.

Story moments should clarify a place or reward and leave player control intact. Test modal priority so dialogue never hides critical close or sell controls. Seasonal content should fit the established world and be reviewed for economic effects. [Roblox LiveOps guidance](https://create.roblox.com/docs/production/game-design/liveops-essentials) discusses content cadence and connecting updates to core play.

## Technical trust and release quality

The workspace uses disk-based Luau as the source of truth and Studio for unsynced world instances and inspection. Server services own catches, currency and inventory. Treat client requests as untrusted and validate types, finite values, ownership, distance and rate limits. See [Roblox client-server security](https://create.roblox.com/docs/scripting/security/client-server-boundary).

Data stores persist across places in an experience. Concurrent writes require care, and Studio access can touch live data. Use an isolated test experience for persistence checks. See [Roblox data stores](https://create.roblox.com/docs/cloud-services/data-stores) and the project's [DataStore Persistence](../04_Tech/DataStore%20Persistence.md).

The [Release Validation Phases](../05_Production/Release%20Validation%20Phases.md) records historical checks and outstanding work. A passing offline simulation establishes only the modeled assumptions. Physical touch input, multi-server persistence and deployed telemetry need their own evidence.

## Research and review method

1. Define the player question and the intended experience.
2. Gather references and identify what makes them recognizable.
3. Make a small sketch or prototype and compare it at the target camera distance.
4. Ask players to identify or use it without explaining the answer. Record what they actually do.
5. Test the relevant device, lighting and multiplayer conditions. Record limitations.
6. Iterate from evidence and preserve the original reference for comparison.

Roblox's [prototyping guide](https://create.roblox.com/docs/production/game-design/prototyping) recommends quick experiments and repeated playtests. Its [analytics guide](https://create.roblox.com/docs/production/game-design/analytics-essentials) covers engagement, retention and monetization measures. Suggested local measures include time to first cast, cast rejection reasons, first sale and first affordable upgrade. Use aggregate data and distinguish correlation from causation.

## Open questions

- Can players identify each net's intended theme without labels or explanation?
- Do the current center emblems and fins improve recognition or distract from the fishing-net construction?
- Do revised visuals remain legible during actual casts on mobile, at distance and under changing weather?
- How do simultaneous casts affect frame time and draw calls on target devices?
- Across multiple fresh profiles, when do players first afford each meaningful upgrade, and where do they hesitate?

These questions remain open until reviewed with representative evidence. No game assets, balance values or runtime behavior were changed for this research.
