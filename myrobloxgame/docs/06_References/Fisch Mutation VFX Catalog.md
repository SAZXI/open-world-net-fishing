---
title: Fisch Mutation VFX Catalog
status: reference
area: references
updated: 2026-12-18
tags: [fisch, vfx, mutations, art-direction]
---

# Fisch Mutation VFX Catalog

## Source / Overview

Reviewed the 409 unique links in the [Fisch Wiki mutation navigation catalog](https://fischipedia.org/wiki/Mutations), including attributes and limited or event entries. Each entry below links to its community-maintained page. These are concise summaries of the page descriptions. Some entries have incomplete descriptions or explicitly report no visual change. The catalog can change over time.

The wiki describes appearance and sometimes movement. It generally does not specify exact animation curves, particle counts or engine implementation. The [Mosaic](https://fischipedia.org/wiki/Mosaic) and [Aurora](https://fischipedia.org/wiki/Aurora) images were also inspected visually. Other entries were reviewed through their page descriptions.

## Mechanics

Fisch associates mutations with fish and often changes sale value. Attributes such as size and sparkling are also listed here for completeness. Horizon keeps its own server-owned mutation rolls and inventory rules.

## UI & Feedback

Keep a readable mutation name in the catch reveal and Fish Book. The visual treatment should remain recognizable on the hauled fish, in the showcase and in the close-up view. Color alone is insufficient for distinguishing similar treatments.

## World & Layout

Check effects against bright water, dark water and the showcase background. Keep casting targets, nearby fish and the player's view of the net clear. Avoid broad persistent fog around every fish in a crowded pool.

## Visual Style / Feel

- **Body first.** Midas changes the overall gold appearance. Forgotten uses black translucency. Mosaic changes separate body sections. Give the fish a readable treatment even when particles are invisible.
- **Material tells the story.** Frozen encloses the fish in ice. Ashen Fortune describes rock with pulsing cracks. Wood, foliage, glass and sand textures are common alternatives.
- **One strong feature.** King's Blessing adds a crown; Lunar adds an asteroid-like ring; Aether has a central feature with circling particles. Make the feature connected or deliberately suspended.
- **Motion has a reason.** Nova alternates colors, Dutchman's Curse rotates a chain, and Sparkling emits while held. The wiki descriptions alone cannot establish timing.
- **Particles reinforce the material.** Frostbite uses snowflakes, Electric sparks, and Galaxy stars. Similar particles appear across many mutations, so their shape and color need support from the body.

## Takeaways for My Game

### Originality and reference use

Use Fisch to study broad principles such as contrast, timing and readability. Do not reproduce its specific textures, models, icons, named effects, particle arrangements or animations. Develop original visual treatments from Horizon’s marine ecology, nautical craft and Glowtide setting. Keep source attribution in research notes and use original or appropriately licensed assets in the game.

### Design rules for Horizon

1. Choose a dominant body treatment, one defining feature and one supporting motion. Test the silhouette with particles disabled.
2. Preserve the species' eye, head and tail. Join attached features into the body and inspect both sides during swimming and turning. Intentional orbiting elements need a coherent path and clear spacing.
3. Give the catch a short reveal, then settle into a quieter persistent effect. Suggested study timing is a 0.12 s onset, 0.35 s expansion and 0.5 s fade. These are proposed timings to test.
4. Use eased size and transparency changes over each particle's life. Give looped motion a continuous endpoint. Reduced motion should retain the identity with a static pose.
5. For two mutations, let the first determine the main body treatment and give the second a distinct feature. Check overlap, gaps and legibility at normal camera distance.
6. Compare against an unmutated fish at actual gameplay size. Check low graphics, mobile, bright and dark water, and multiple simultaneous fish. Cap transient bursts and reduce distant detail.

### Review of the ten-aura Studio clip

The ten treatments in the Studio clip use nearly uniform body tint, paired mist and dust emitters, and small moving details around the same footprint. At a glance the shared cloud reads before the individual motion. Increasing the particle count would strengthen that common shape.

The wiki gives several ways to vary that hierarchy. [Forgotten](https://fischipedia.org/wiki/Forgotten) uses translucency, [Mosaic](https://fischipedia.org/wiki/Mosaic) varies separate body regions, and [Aurora](https://fischipedia.org/wiki/Aurora) uses a blended glow. [Heavenly](https://fischipedia.org/wiki/Heavenly) concentrates attention on a single large feature, while [Frostbite](https://fischipedia.org/wiki/Frostbite_(Mutation)) and [Galaxy](https://fischipedia.org/wiki/Galaxy) pair different body treatments with recognizable particle shapes. These sources document appearance. They do not establish the engine implementation or the timing of the effects.

| Horizon mutation | What should stand out first | Main movement |
| --- | --- | --- |
| Gold | Brushed brass skin with recessed dark seams | One broad highlight travels along the flank |
| Bubble | A soft clear bubble cluster at the gills | Bubbles release in groups, rise, and shrink |
| Moss | A low ridge of rounded kelp fronds | Fronds bend together and release an occasional spore |
| Frost | An icy edge around the fins and back | Loose crystals fall through a low veil of cold vapor |
| Lantern | A warm light concentrated near the head | The light breathes slowly and sheds a few embers |
| Coral | A compact, rooted branch fan | The fan sways slowly while plankton drift out from its base |
| Storm | A dark blue body and a bright diagonal charge | Brief pulses travel from shoulder to tail with a quiet interval |
| Star | Three clear navigation lights at different depths | The lights brighten in sequence |
| Shadow | A dim body with an opaque eye and a trailing violet wake | Vapor rolls away from the tail |
| Rainbow | Iridescent colors on distinct body regions | A band of color travels from head to tail |

Review at normal catch distance with particle layers disabled. Gold, Moss, Frost, Lantern, Coral, Shadow, and Rainbow should still have their own visual cues. Then review the poses that stretch the fish furthest and confirm that rooted geometry stays connected. The Studio clip review informs these proposals. The table is a design target, not an implementation record.

### Earlier concepts

| Horizon mutation | Body treatment | Defining feature and motion |
| --- | --- | --- |
| Gold | Warm metallic gold with dark undersides | Broad reflective scale plates; a slow passing glint |
| Bubble | Aqua body with lighter belly | A few large transparent bubbles rising and fading |
| Moss | Dark green foliage texture | Rooted leaves that sway together |
| Frost | Icy blue-white patches | Embedded crystal facets with occasional snowflake motes |
| Lantern | Warm orange body | A connected curved lure with a gently pulsing bulb |
| Coral | Contrasting warm and cool patches | A branching coral growth rooted into the dorsal area |
| Storm | Dark blue body with bright sections | One angular bolt with a traveling flash and brief sparks |
| Star | Deep violet with pale highlights | A legible constellation with slow staggered twinkles |
| Shadow | Dark translucent violet | A restrained dark edge and soft trailing wisps |
| Rainbow | Distinct adjacent color regions | Smooth color transitions across the body; avoid loose rainbow strips |

These are independent study directions. Develop original shapes, palettes and motion from Horizon setting before implementation. The existing runtime uses local projected strokes and attachments, so body textures and true material changes would require additional asset or rendering work. Inspect the actual animated meshes before approving a design.

See [[Roblox Fish Mutation VFX References]], [[Fishnett VFX Design Studies]], [[VFX Learning Reference]], [[Net Casting System]] and [[Fish Book]].

## Linked catalog

- [Alpha](https://fischipedia.org/wiki/Alpha) — Changes the fish's colorway.
- [Big](https://fischipedia.org/wiki/Big) — Scales the fish larger with weight.
- [Giant](https://fischipedia.org/wiki/Giant) — Scales the fish larger with weight.
- [Glitched](https://fischipedia.org/wiki/Glitched) — No visual changes described.
- [Possessed](https://fischipedia.org/wiki/Possessed) — No visual changes described.
- [Shiny](https://fischipedia.org/wiki/Shiny) — Changes the fish's colorway.
- [Small](https://fischipedia.org/wiki/Small) — Scales the fish smaller with weight.
- [Sparkling](https://fischipedia.org/wiki/Sparkling) — Prominent sparkles emit while held.
- [Tiny](https://fischipedia.org/wiki/Tiny) — Scales the fish smaller with weight.
- [Abaia's Spite](https://fischipedia.org/wiki/Abaia%27s_Spite_%28Mutation%29) — Green and dark green with surrounding flames.
- [Abyssal](https://fischipedia.org/wiki/Abyssal_%28Mutation%29) — Bright blue to purple body and particles, with color variation tied to weight.
- [Aether](https://fischipedia.org/wiki/Aether) — Translucent light blue body, central white and dark feature, circling blue particles.
- [Albino](https://fischipedia.org/wiki/Albino) — All-white appearance.
- [Alien](https://fischipedia.org/wiki/Alien) — Translucent body with green particles.
- [Amber](https://fischipedia.org/wiki/Amber) — Grey and orange fish enclosed in amber.
- [Anomalous](https://fischipedia.org/wiki/Anomalous) — Light red body and red-to-white particles; saturation varies with weight.
- [Ascended](https://fischipedia.org/wiki/Ascended) — Faintly translucent white.
- [Ashen Fortune](https://fischipedia.org/wiki/Ashen_Fortune) — Rock covering with orange and blue pulsing cracks.
- [Atlantean](https://fischipedia.org/wiki/Atlantean) — Dark cyan with sparkling particles.
- [Atomic](https://fischipedia.org/wiki/Atomic) — Bright neon yellow with particles.
- [Aureate](https://fischipedia.org/wiki/Aureate) — Brown body and square particles.
- [Aurelian](https://fischipedia.org/wiki/Aurelian) — Deep red body and square particles.
- [Aureolin](https://fischipedia.org/wiki/Aureolin) — Orange body and square particles.
- [Aurora](https://fischipedia.org/wiki/Aurora) — Blue-green glow.
- [Aurous](https://fischipedia.org/wiki/Aurous) — Red body and square particles.
- [Aurulent](https://fischipedia.org/wiki/Aurulent) — Brown body and square particles.
- [Barnacle](https://fischipedia.org/wiki/Barnacle) — Yellow-brown color.
- [Bellona's Fury](https://fischipedia.org/wiki/Bellona%27s_Fury) — Dark orange with floating fire particles.
- [Bioluminescent](https://fischipedia.org/wiki/Bioluminescent) — Blue and neon cyan.
- [Blackwater](https://fischipedia.org/wiki/Blackwater) — Dark blue and black.
- [Blessed](https://fischipedia.org/wiki/Blessed) — White and yellow neon with a central wing and halo particle.
- [Blighted](https://fischipedia.org/wiki/Blighted) — Purplish black.
- [Bloom](https://fischipedia.org/wiki/Bloom) — Pink and white sections vary when held.
- [Blossomed](https://fischipedia.org/wiki/Blossomed) — Partial green foliage and brown wood covering.
- [Blue Moon](https://fischipedia.org/wiki/Blue_Moon_%28Mutation%29) — Light and navy blue sections.
- [Boreal](https://fischipedia.org/wiki/Boreal) — Described as a darker Oak.
- [Breezed](https://fischipedia.org/wiki/Breezed_%28Mutation%29) — Yellow and grey with surrounding circles.
- [Brined](https://fischipedia.org/wiki/Brined) — Neon teal and green glow.
- [Brown Wood](https://fischipedia.org/wiki/Brown_Wood) — Brown wood texture.
- [Bubblegum](https://fischipedia.org/wiki/Bubblegum) — Pink.
- [Carrot](https://fischipedia.org/wiki/Carrot) — Orange and green.
- [Celestial](https://fischipedia.org/wiki/Celestial) — Golden body and yellow sparkles.
- [Cement](https://fischipedia.org/wiki/Cement) — Stone texture.
- [Chaotic](https://fischipedia.org/wiki/Chaotic) — Partly transparent black with bright white areas and effects.
- [Charred](https://fischipedia.org/wiki/Charred) — Burnt, blackened appearance.
- [Chilled](https://fischipedia.org/wiki/Chilled) — Ice texture, cold clouds and a white glowing eye.
- [Coral](https://fischipedia.org/wiki/Coral_%28Mutation%29) — Blue and yellow with coral-like texture.
- [Cracked](https://fischipedia.org/wiki/Cracked) — Navy blue and yellow combinations.
- [Cragged](https://fischipedia.org/wiki/Cragged) — Rocky black surface, faint falling particles and lightning.
- [Crimson](https://fischipedia.org/wiki/Crimson) — Red, transparent body and red particles.
- [Crystalized](https://fischipedia.org/wiki/Crystalized) — Red glow.
- [Crystalline](https://fischipedia.org/wiki/Crystalline) — Purple and green, partly transparent with rainbow particles.
- [Cursed](https://fischipedia.org/wiki/Cursed) — Turquoise.
- [Cursed Touch](https://fischipedia.org/wiki/Cursed_Touch) — Bright neon green.
- [Darkened](https://fischipedia.org/wiki/Darkened) — All black.
- [Decayed](https://fischipedia.org/wiki/Decayed) — Dark brown.
- [Dirty](https://fischipedia.org/wiki/Dirty) — Brown dirt texture.
- [Distraught](https://fischipedia.org/wiki/Distraught) — Black with some translucent parts.
- [Dune](https://fischipedia.org/wiki/Dune) — Wet sand appearance.
- [Electric](https://fischipedia.org/wiki/Electric) — Emits electric sparks.
- [Electric Shock](https://fischipedia.org/wiki/Electric_Shock) — Black body with purple lightning particles.
- [Electrified](https://fischipedia.org/wiki/Electrified) — Yellow glow and surrounding yellow lightning.
- [Ember](https://fischipedia.org/wiki/Ember) — Two shades of orange.
- [Emberflame](https://fischipedia.org/wiki/Emberflame) — Orange glow.
- [Empyrean](https://fischipedia.org/wiki/Empyrean) — Light blue with matching effects and runic symbols.
- [Entrenched](https://fischipedia.org/wiki/Entrenched) — Dark purple.
- [Evil](https://fischipedia.org/wiki/Evil) — Red hue and red particles.
- [Exploded](https://fischipedia.org/wiki/Exploded) — No visual changes described.
- [Fabulous](https://fischipedia.org/wiki/Fabulous) — Partly transparent blue, pink and white with flying glitter.
- [Fallen](https://fischipedia.org/wiki/Fallen) — Greyish brown.
- [Feeding Frenzy](https://fischipedia.org/wiki/Feeding_Frenzy) — Visual description incomplete on the wiki.
- [Floral](https://fischipedia.org/wiki/Floral) — Green foliage texture with pink, blue, green, red and yellow areas.
- [Forest Spirit](https://fischipedia.org/wiki/Forest_Spirit) — Wood texture, falling leaves and spirits; colors vary by season.
- [Forgotten](https://fischipedia.org/wiki/Forgotten) — Black and translucent.
- [Fossilized](https://fischipedia.org/wiki/Fossilized) — Neon purple with rune particles.
- [Frostbite](https://fischipedia.org/wiki/Frostbite_%28Mutation%29) — Light blue with snowflake particles.
- [Frozen](https://fischipedia.org/wiki/Frozen) — Fish enclosed in a large translucent ice block.
- [Fungal](https://fischipedia.org/wiki/Fungal) — Green body with floating spores.
- [Galaxy](https://fischipedia.org/wiki/Galaxy) — Black translucent body with purple, blue, black and white star particles.
- [Gemstone](https://fischipedia.org/wiki/Gemstone_%28Mutation%29) — Multicolored glass appearance.
- [Glacial](https://fischipedia.org/wiki/Glacial) — Partly snowy blue and white texture with snowflakes.
- [Gleebous](https://fischipedia.org/wiki/Gleebous) — Neon green with green particles.
- [Glossy](https://fischipedia.org/wiki/Glossy) — Reflective appearance.
- [Glowy](https://fischipedia.org/wiki/Glowy) — Glow and circular particles.
- [Golden](https://fischipedia.org/wiki/Golden) — Golden body.
- [Gravitas](https://fischipedia.org/wiki/Gravitas) — Black and purple with orange fog, lightning and runes.
- [Greedy](https://fischipedia.org/wiki/Greedy) — Golden with glowing yellow sections.
- [Green Leaf](https://fischipedia.org/wiki/Green_Leaf) — Green foliage texture.
- [Gusty](https://fischipedia.org/wiki/Gusty) — White and light grey with clouds.
- [Hades' Curse](https://fischipedia.org/wiki/Hades%27_Curse) — Partly transparent green with black and green burning particles.
- [Harmonized](https://fischipedia.org/wiki/Harmonized) — Alternates light blue and purple with notes and feathers.
- [Heavenly](https://fischipedia.org/wiki/Heavenly) — Yellow glow, white accents and a central cross-shaped particle.
- [Hexed](https://fischipedia.org/wiki/Hexed) — Dark red with lightning particles.
- [Honey](https://fischipedia.org/wiki/Honey) — Partly translucent orange and yellow texture.
- [Husk](https://fischipedia.org/wiki/Husk) — Light brown and translucent.
- [Idol's Spirit](https://fischipedia.org/wiki/Idol%27s_Spirit) — Grey with glowing eyes.
- [Igneous](https://fischipedia.org/wiki/Igneous) — Orange with some translucent parts.
- [Ignited](https://fischipedia.org/wiki/Ignited) — Bright red and orange with small fire particles.
- [Jackpot](https://fischipedia.org/wiki/Jackpot) — Bright yellow and green glow with clover particles.
- [Kaito's Blessing](https://fischipedia.org/wiki/Kaito%27s_Blessing) — Wood texture with red areas.
- [King's Blessing](https://fischipedia.org/wiki/King%27s_Blessing) — Hovering crown.
- [Levitas](https://fischipedia.org/wiki/Levitas) — Translucent desaturated blue, subtle brightness cycling and purple glowing eyes when available.
- [Lightning](https://fischipedia.org/wiki/Lightning) — Lightning particles.
- [Lost](https://fischipedia.org/wiki/Lost) — Neon white and green.
- [Lucid](https://fischipedia.org/wiki/Lucid) — Translucent purple with sparkles.
- [Luminescent](https://fischipedia.org/wiki/Luminescent) — Sandy and transparent blue patches with particles.
- [Luminous](https://fischipedia.org/wiki/Luminous) — Dark blue and neon cyan.
- [Lumpy](https://fischipedia.org/wiki/Lumpy) — Purple body with round particles and stars.
- [Lunar](https://fischipedia.org/wiki/Lunar) — Yellow-blue glow with an asteroid-like ring.
- [Magical](https://fischipedia.org/wiki/Magical) — Gradual purple glow and lightning particles.
- [Marrow](https://fischipedia.org/wiki/Marrow) — Brown stone-like texture.
- [Mastered](https://fischipedia.org/wiki/Mastered) — Glowing sand texture cycles red and blue with matching particles.
- [Melody](https://fischipedia.org/wiki/Melody) — Orange glow with blue and pink particles.
- [Midas](https://fischipedia.org/wiki/Midas) — Golden body.
- [Monstrous](https://fischipedia.org/wiki/Monstrous) — Grey with a reddish tint.
- [Moon-Kissed](https://fischipedia.org/wiki/Moon-Kissed) — Light blue with shimmering particles.
- [Mossy](https://fischipedia.org/wiki/Mossy) — Dark grass texture and light green particles.
- [Mother Nature](https://fischipedia.org/wiki/Mother_Nature) — Wood texture and small green foliage.
- [Mourned](https://fischipedia.org/wiki/Mourned) — Dark blue.
- [Myriapodic](https://fischipedia.org/wiki/Myriapodic) — Pulsing red basalt texture, red-white stars and dots, dark red fog.
- [Mythical](https://fischipedia.org/wiki/Mythical_%28Mutation%29) — Glow cycling through rainbow colors.
- [Negative](https://fischipedia.org/wiki/Negative) — Inverted fish colors.
- [Nico's Nyantics](https://fischipedia.org/wiki/Nico%27s_Nyantics) — Blue and multiple pink shades on different parts.
- [Nova](https://fischipedia.org/wiki/Nova) — Alternates white and purple.
- [Noxious](https://fischipedia.org/wiki/Noxious) — Purple obsidian texture and bubbles.
- [Nuclear](https://fischipedia.org/wiki/Nuclear_%28Mutation%29) — Neon green with particles.
- [Obsidian](https://fischipedia.org/wiki/Obsidian_%28Mutation%29) — Obsidian texture.
- [Ocean's Apex](https://fischipedia.org/wiki/Ocean%27s_Apex) — Wiki description marked TBD.
- [Ocean's Ruin](https://fischipedia.org/wiki/Ocean%27s_Ruin) — Maroon and red particles.
- [Olympian](https://fischipedia.org/wiki/Olympian) — Dirty texture, lit eyes, collapsing black-white particles and reddish aura.
- [Oscar](https://fischipedia.org/wiki/Oscar) — Yellow glow, red accents and glowing yellow eyes.
- [Petrified](https://fischipedia.org/wiki/Petrified) — Rock texture with glowing yellow eyes.
- [Phantom](https://fischipedia.org/wiki/Phantom) — Black particles and partly translucent black body.
- [Photical](https://fischipedia.org/wiki/Photical) — Pink glow.
- [Pink](https://fischipedia.org/wiki/Pink) — Pink body.
- [Plagued](https://fischipedia.org/wiki/Plagued) — Dark texture.
- [Poisoned](https://fischipedia.org/wiki/Poisoned) — Deep dark violet.
- [Poseidon's Blessing](https://fischipedia.org/wiki/Poseidon%27s_Blessing) — Partly transparent blue with floating water particles.
- [Prism](https://fischipedia.org/wiki/Prism) — Orange, green, blue, pink and neon light blue.
- [Prismize](https://fischipedia.org/wiki/Prismize) — Translucent, with a new color pattern when held.
- [Purified](https://fischipedia.org/wiki/Purified) — Brighter colors.
- [Puritas](https://fischipedia.org/wiki/Puritas) — Pale blue brightness alternates, glowing eyes, central ring, flowers and butterflies.
- [Putrid](https://fischipedia.org/wiki/Putrid) — Green mist and flies around green body.
- [Radiant](https://fischipedia.org/wiki/Radiant) — Pale yellow, gold leaflets and black-yellow sparkles.
- [Rainbow](https://fischipedia.org/wiki/Rainbow_%28Mutation%29) — Partly transparent yellow, purple and green.
- [Rainbow Cluster](https://fischipedia.org/wiki/Rainbow_Cluster) — Cycling pastel rainbow glow.
- [Refined](https://fischipedia.org/wiki/Refined) — Dark violet.
- [Refracted](https://fischipedia.org/wiki/Refracted) — Neon blue, white and pink with matching outward light beams.
- [Relic](https://fischipedia.org/wiki/Relic_%28Mutation%29) — Brown and dirty.
- [Requies](https://fischipedia.org/wiki/Requies) — Dark green.
- [Revitalized](https://fischipedia.org/wiki/Revitalized) — Brighter colors.
- [Rockstar](https://fischipedia.org/wiki/Rockstar) — Black with red skull and star particles.
- [Rotting](https://fischipedia.org/wiki/Rotting) — Brown wood texture.
- [Royal](https://fischipedia.org/wiki/Royal) — Smooth gold with red metallic areas.
- [Rusty](https://fischipedia.org/wiki/Rusty) — Rusty appearance.
- [Sacratus](https://fischipedia.org/wiki/Sacratus) — Alternating desaturated blues, glowing eyes, central star and surrounding particles.
- [Sandy](https://fischipedia.org/wiki/Sandy) — Visual detail not specified in introduction.
- [Sanguine](https://fischipedia.org/wiki/Sanguine) — Dark red with red highlights and a glowing red eye.
- [Scalded](https://fischipedia.org/wiki/Scalded) — Grey and steam.
- [Scavenged](https://fischipedia.org/wiki/Scavenged) — Black with a light blue glowing accent.
- [Scorched](https://fischipedia.org/wiki/Scorched) — Black with intense flame particles.
- [Seasonal](https://fischipedia.org/wiki/Seasonal) — Spring pink, summer yellow, autumn orange-black, winter ice-white.
- [Serene](https://fischipedia.org/wiki/Serene) — Dark blue, blue wisps and stars, with offshoots.
- [Shady](https://fischipedia.org/wiki/Shady) — Rough grey and brown.
- [Shrouded](https://fischipedia.org/wiki/Shrouded) — Partly transparent, desaturated, green aura and floating symbols.
- [Silver](https://fischipedia.org/wiki/Silver) — Silver with slight shine.
- [Singularity](https://fischipedia.org/wiki/Singularity_%28Mutation%29) — Neon yellow and black with a rotating vertical glowing circle.
- [Siren's Spite](https://fischipedia.org/wiki/Siren%27s_Spite) — Red hue and a hovering red crown.
- [Skeletal](https://fischipedia.org/wiki/Skeletal) — Bone appearance.
- [Skrunkly](https://fischipedia.org/wiki/Skrunkly) — Grey-brown with stars, swirls and paw prints.
- [Sleet](https://fischipedia.org/wiki/Sleet) — Metallic bluish white.
- [Sludged](https://fischipedia.org/wiki/Sludged) — Wispy purple color.
- [Solar](https://fischipedia.org/wiki/Solar) — Yellow, partly translucent.
- [Solarblaze](https://fischipedia.org/wiki/Solarblaze) — Red-orange glow and flames.
- [Soultouched](https://fischipedia.org/wiki/Soultouched) — Translucent teal with light mist.
- [Sovereign](https://fischipedia.org/wiki/Sovereign) — Translucent purple with wisps.
- [Spicy](https://fischipedia.org/wiki/Spicy) — Surrounding red particles.
- [Spirit](https://fischipedia.org/wiki/Spirit) — Purple and slightly transparent.
- [Squalled](https://fischipedia.org/wiki/Squalled) — Partly translucent with fog.
- [Stone](https://fischipedia.org/wiki/Stone) — Stone texture.
- [Stormy](https://fischipedia.org/wiki/Stormy_%28Mutation%29) — Light and dark blue.
- [Studded](https://fischipedia.org/wiki/Studded) — Studded surface.
- [Subspace](https://fischipedia.org/wiki/Subspace) — Fading bright red with recurring pink sparkles.
- [Sunken](https://fischipedia.org/wiki/Sunken) — Strong green aura.
- [Sunlit](https://fischipedia.org/wiki/Sunlit) — Bright yellow, translucent with floating flames.
- [Surreal](https://fischipedia.org/wiki/Surreal) — Outlined, transparent with black-white galaxy particles.
- [Synth](https://fischipedia.org/wiki/Synth_%28Mutation%29) — Blue-pink glow and matching particles.
- [Tainted](https://fischipedia.org/wiki/Tainted) — Purple foliage texture.
- [Tentacle Surge](https://fischipedia.org/wiki/Tentacle_Surge) — Gradual dark purple glow and spots.
- [Terra](https://fischipedia.org/wiki/Terra) — Earthy brown.
- [Terro](https://fischipedia.org/wiki/Terro) — Dark brown stone texture.
- [Tidal](https://fischipedia.org/wiki/Tidal) — Cyan glow.
- [Tidal Surge](https://fischipedia.org/wiki/Tidal_Surge) — Dark blue, floating water particles and a central water bubble.
- [Titanium](https://fischipedia.org/wiki/Titanium) — Blue-grey.
- [Toxic](https://fischipedia.org/wiki/Toxic) — Dark purple with glowing purple bubbles.
- [Translucent](https://fischipedia.org/wiki/Translucent) — Partly transparent.
- [Tryhard](https://fischipedia.org/wiki/Tryhard) — Crimson with floating red particles.
- [Umbra](https://fischipedia.org/wiki/Umbra) — Black with neon orange-blue accents, a large eclipsed sun and particles.
- [Unlucky](https://fischipedia.org/wiki/Unlucky) — Dark grey stone with floating symbols.
- [Unsellable](https://fischipedia.org/wiki/Unsellable) — No visual changes described.
- [Verdant](https://fischipedia.org/wiki/Verdant) — White texture with green particles.
- [Vined](https://fischipedia.org/wiki/Vined) — Green leaf texture with a winding vine.
- [Vitalic](https://fischipedia.org/wiki/Vitalic) — Green foliage texture.
- [Withered](https://fischipedia.org/wiki/Withered) — Dark brown.
- [Wrath](https://fischipedia.org/wiki/Wrath) — Purple aura.
- [Zeus's Storm](https://fischipedia.org/wiki/Zeus%27s_Storm) — Bright yellow with surrounding lightning.
- [Acidic](https://fischipedia.org/wiki/Acidic) — Green, blue and purple with matching particles.
- [Amped](https://fischipedia.org/wiki/Amped) — Faint white tint and musical notes.
- [Apollo's Infliction](https://fischipedia.org/wiki/Apollo%27s_Infliction) — Dark beige with matching smoke and sparkles.
- [Astraeus](https://fischipedia.org/wiki/Astraeus) — Purple with orange-purple wisps, stars and offshoots.
- [Astral](https://fischipedia.org/wiki/Astral) — Neon purple with purple-black particles.
- [Awesome](https://fischipedia.org/wiki/Awesome) — Red, yellow, green and blue patterns vary when held; white glowing eye.
- [Banana](https://fischipedia.org/wiki/Banana_%28Mutation%29) — Pale yellow with banana slices.
- [Bathyal](https://fischipedia.org/wiki/Bathyal) — Neon blue with pixels and swirls.
- [Batty](https://fischipedia.org/wiki/Batty) — Pulses between black and dark red.
- [Baubled](https://fischipedia.org/wiki/Baubled) — Red, blue, yellow, green, white and gold sections.
- [Beach Ball](https://fischipedia.org/wiki/Beach_Ball) — Red-white with blue and yellow accents.
- [Beached](https://fischipedia.org/wiki/Beached) — Golden sand texture, colorful accents and a small parasol.
- [Beachy](https://fischipedia.org/wiki/Beachy) — Sand and neon blue; blue tone varies when held.
- [Bellona's Infliction](https://fischipedia.org/wiki/Bellona%27s_Infliction) — Burgundy with matching smoke and sparkles.
- [Birthday](https://fischipedia.org/wiki/Birthday) — Party hat and outward confetti.
- [Birthday Candle](https://fischipedia.org/wiki/Birthday_Candle_%28Mutation%29) — Pink-beige body, lit blue candle and confetti.
- [Blarney](https://fischipedia.org/wiki/Blarney) — Cyan, green and yellow glow.
- [Bliss](https://fischipedia.org/wiki/Bliss) — Purple, light blue and green foliage texture.
- [Blueberry](https://fischipedia.org/wiki/Blueberry) — Rough blue-purple texture and blueberry effects.
- [Boglin](https://fischipedia.org/wiki/Boglin) — Dark purple wood texture.
- [Bouka](https://fischipedia.org/wiki/Bouka) — Navy-yellow with vibration symbols and a front ponytail.
- [Brother](https://fischipedia.org/wiki/Brother) — Light and dark blue.
- [Bunny](https://fischipedia.org/wiki/Bunny) — Beige-pink with bunny ears on the head.
- [Candied](https://fischipedia.org/wiki/Candied) — Red shades and candy effects.
- [Candy](https://fischipedia.org/wiki/Candy) — Multiple pink shades.
- [Chocolate](https://fischipedia.org/wiki/Chocolate) — All brown.
- [Clockwork](https://fischipedia.org/wiki/Clockwork) — Sepia with glowing gold-brown gears.
- [Clover](https://fischipedia.org/wiki/Clover) — Green, black and yellow.
- [Contraband](https://fischipedia.org/wiki/Contraband) — Red with firework-like particles.
- [Cookie](https://fischipedia.org/wiki/Cookie_%28Mutation%29) — Brown with white areas.
- [Corn](https://fischipedia.org/wiki/Corn_%28Mutation%29) — Yellow with green areas.
- [Cosmos](https://fischipedia.org/wiki/Cosmos) — Neon blue with matching pixel particles.
- [Counterfeit](https://fischipedia.org/wiki/Counterfeit) — Dark grey with black spots and dark effects.
- [Creamsicle](https://fischipedia.org/wiki/Creamsicle) — White and orange shades.
- [Crimsonwrath](https://fischipedia.org/wiki/Crimsonwrath_%28Mutation%29) — Red-black with flames.
- [Darkheart](https://fischipedia.org/wiki/Darkheart_%28Mutation%29) — Black with a dark sword through the back.
- [Darkness](https://fischipedia.org/wiki/Darkness) — Black aura and smoke with a yellow spark.
- [Departed](https://fischipedia.org/wiki/Departed) — Black with floating black butterflies.
- [Despotism](https://fischipedia.org/wiki/Despotism) — Wiki description marked TBD.
- [Diurnal](https://fischipedia.org/wiki/Diurnal) — Dark grey rock with blue-green pattern; lacks Nocturnal's central lightning.
- [Doomed](https://fischipedia.org/wiki/Doomed) — Translucent crimson with red particles.
- [Doomsekkar](https://fischipedia.org/wiki/Doomsekkar) — Purple and green with neon green eyes.
- [Dreaming](https://fischipedia.org/wiki/Dreaming) — Pink foliage texture.
- [Dutchman's Curse](https://fischipedia.org/wiki/Dutchman%27s_Curse) — Neon green particles and rotating chain.
- [Easter](https://fischipedia.org/wiki/Easter_%28Mutation%29) — Multiple pastel colors.
- [Eerie](https://fischipedia.org/wiki/Eerie) — Transparent green with green effects.
- [Eldritch](https://fischipedia.org/wiki/Eldritch) — Translucent purple with dark purple particles.
- [Embraced](https://fischipedia.org/wiki/Embraced) — Light pink and cream without effects.
- [Energy](https://fischipedia.org/wiki/Energy) — Neon blue-green glow with green pixels.
- [Festive](https://fischipedia.org/wiki/Festive) — White and red.
- [Firework](https://fischipedia.org/wiki/Firework_%28Mutation%29) — Multicolor glow and fireworks.
- [Fixer](https://fischipedia.org/wiki/Fixer) — Baby blue with white accents.
- [Floatie](https://fischipedia.org/wiki/Floatie) — Cycles through Floatie Rod colors.
- [Flora](https://fischipedia.org/wiki/Flora) — Glowing purple sand texture and butterflies.
- [Flowed](https://fischipedia.org/wiki/Flowed) — Glossy black with green-black particles.
- [Fluttering](https://fischipedia.org/wiki/Fluttering) — White with floating white butterflies.
- [Frightful](https://fischipedia.org/wiki/Frightful) — Slightly transparent purple.
- [Frostbitten](https://fischipedia.org/wiki/Frostbitten) — Dark blue with sparkles.
- [Frostnova](https://fischipedia.org/wiki/Frostnova) — Light and dark blue.
- [Frosty the](https://fischipedia.org/wiki/Frosty_the) — Snow texture, snowflakes, carrot nose and glasses.
- [Fruit-Crowned](https://fischipedia.org/wiki/Fruit-Crowned) — Small pineapple crown.
- [Fury](https://fischipedia.org/wiki/Fury) — Neon orange-yellow glow and matching pixels.
- [Ghastly](https://fischipedia.org/wiki/Ghastly) — Translucent green glow.
- [Gifted](https://fischipedia.org/wiki/Gifted) — No visual changes described.
- [Gingerbread](https://fischipedia.org/wiki/Gingerbread) — White and brown.
- [Golden Part](https://fischipedia.org/wiki/Golden_Part) — Golden texture and gold sparkles.
- [Gravy](https://fischipedia.org/wiki/Gravy) — Brown with sauce splashes.
- [Grim](https://fischipedia.org/wiki/Grim) — Translucent with smoke and ghosts.
- [Guiltbound](https://fischipedia.org/wiki/Guiltbound) — Wiki description marked TBD.
- [Hadal](https://fischipedia.org/wiki/Hadal) — Semitransparent blue with a pixelated swirl.
- [Hades' Infliction](https://fischipedia.org/wiki/Hades%27_Infliction) — Dark purple smoke and sparkles.
- [Heartburst](https://fischipedia.org/wiki/Heartburst) — Neon pink with hearts.
- [Holiday](https://fischipedia.org/wiki/Holiday) — Red-green knitted texture.
- [Holly](https://fischipedia.org/wiki/Holly) — Wiki description marked TBD.
- [Honked](https://fischipedia.org/wiki/Honked) — Clown hat.
- [Icicled](https://fischipedia.org/wiki/Icicled) — Icy texture and snowflakes.
- [Idol](https://fischipedia.org/wiki/Idol) — Cyan-black with pink stars and cyan ponytails.
- [Infernal](https://fischipedia.org/wiki/Infernal) — Rock with pulsing orange cracks and fire.
- [Jack's Curse](https://fischipedia.org/wiki/Jack%27s_Curse) — Partly transparent orange-black with matching effects.
- [Jack-o'](https://fischipedia.org/wiki/Jack-o%27) — Golden yellow, translucent areas and fire.
- [Jingle Bell](https://fischipedia.org/wiki/Jingle_Bell) — Christmas-bell yellow.
- [Jolly](https://fischipedia.org/wiki/Jolly) — Christmas-tree appearance with multicolor lights.
- [Lavender](https://fischipedia.org/wiki/Lavender) — Lavender with darker accents.
- [Lemon](https://fischipedia.org/wiki/Lemon) — Yellow with white accents.
- [Liberty](https://fischipedia.org/wiki/Liberty) — Red-white-blue with stars.
- [Light](https://fischipedia.org/wiki/Light) — White-grey with outward light beams.
- [Lime](https://fischipedia.org/wiki/Lime) — Green-yellow with limes.
- [Lobster](https://fischipedia.org/wiki/Lobster_%28Mutation%29) — Dark red.
- [Lovely](https://fischipedia.org/wiki/Lovely) — Pale pink-purple with hearts.
- [Lovestruck](https://fischipedia.org/wiki/Lovestruck) — White and light pink without effects.
- [Lucky Gold](https://fischipedia.org/wiki/Lucky_Gold) — Gold with light green areas.
- [Marshmallow](https://fischipedia.org/wiki/Marshmallow) — Light lavender and off-white.
- [Merry](https://fischipedia.org/wiki/Merry) — Christmas-tree appearance with multicolor lights.
- [Mesmerized](https://fischipedia.org/wiki/Mesmerized) — Strong yellow with recurring star particles.
- [Minty](https://fischipedia.org/wiki/Minty) — Mint green neon glow.
- [Miraculous](https://fischipedia.org/wiki/Miraculous) — Changing pale yellow shades and bright yellow sections.
- [Mission Specialist](https://fischipedia.org/wiki/Mission_Specialist) — Cream-orange with white accents.
- [Naughty](https://fischipedia.org/wiki/Naughty) — Red shades and matching effects.
- [Nebula](https://fischipedia.org/wiki/Nebula) — Neon pink glow and matching pixels.
- [Necrotic](https://fischipedia.org/wiki/Necrotic) — Partly transparent red-brown with red effects.
- [New Years](https://fischipedia.org/wiki/New_Years) — Black-yellow with yellow fireworks.
- [Nice](https://fischipedia.org/wiki/Nice) — Green shades and matching effects.
- [Nightmare](https://fischipedia.org/wiki/Nightmare) — Dark blue, yellow eyes and a Dusekkar hat.
- [Nocturnal](https://fischipedia.org/wiki/Nocturnal) — Dark rocky blue-green pattern with central black lightning.
- [Northstar](https://fischipedia.org/wiki/Northstar) — Wiki description marked TBA.
- [Northstarry](https://fischipedia.org/wiki/Northstarry) — Navy blue, white glow and snowflakes.
- [Nutty](https://fischipedia.org/wiki/Nutty) — Wiki description marked TBA.
- [Oblivion](https://fischipedia.org/wiki/Oblivion) — Crimson rusty texture.
- [Olympian Infliction](https://fischipedia.org/wiki/Olympian_Infliction) — Violet with matching smoke and sparkles.
- [Omniscient](https://fischipedia.org/wiki/Omniscient) — Translucent dark cyan with blue smoke and bright particles.
- [Oppressed](https://fischipedia.org/wiki/Oppressed) — Wiki description marked TBD.
- [Otherworldly](https://fischipedia.org/wiki/Otherworldly) — Wiki description marked TBD.
- [Paleontologist](https://fischipedia.org/wiki/Paleontologist) — White and pink.
- [Paradise](https://fischipedia.org/wiki/Paradise) — Rough pink with blue-yellow accents, butterflies and sparkles.
- [Paranormal](https://fischipedia.org/wiki/Paranormal) — Rough blue, pale particles and ghosts moving inward.
- [Part](https://fischipedia.org/wiki/Part_%28Mutation%29) — Roblox stud texture.
- [Patriotic](https://fischipedia.org/wiki/Patriotic) — Red-white-blue, glowing eyes and star particles.
- [Peppermint](https://fischipedia.org/wiki/Peppermint) — White and coral.
- [Permafrost](https://fischipedia.org/wiki/Permafrost) — Icy blue with snowflakes.
- [Pirouette](https://fischipedia.org/wiki/Pirouette) — Dark body, outward red glowing spikes, swirling black smoke and crimson particles.
- [Popsicle](https://fischipedia.org/wiki/Popsicle_%28Mutation%29) — Random red, white and blue combinations.
- [Poseidon's Infliction](https://fischipedia.org/wiki/Poseidon%27s_Infliction) — Navy with matching smoke and sparkles.
- [Prismatic](https://fischipedia.org/wiki/Prismatic) — Prismatic coloring; further detail unspecified.
- [Pumpkin](https://fischipedia.org/wiki/Pumpkin) — Orange-green with grass texture.
- [Purgatorial](https://fischipedia.org/wiki/Purgatorial) — Wiki description marked TBD.
- [Quiet](https://fischipedia.org/wiki/Quiet) — Dark blue.
- [Reality-Torn](https://fischipedia.org/wiki/Reality-Torn) — Visual detail unclear.
- [Rewind](https://fischipedia.org/wiki/Rewind) — Wiki description marked TBD.
- [Rhythmic](https://fischipedia.org/wiki/Rhythmic) — Green shades with bright green effects.
- [Ribboned](https://fischipedia.org/wiki/Ribboned) — Pale pink and purple.
- [Rose](https://fischipedia.org/wiki/Rose) — Green foliage and red textures.
- [Sanctified](https://fischipedia.org/wiki/Sanctified) — Rough grey-brown with bright yellow areas.
- [Sand Castled](https://fischipedia.org/wiki/Sand_Castled) — Sand texture and a sandcastle at the front.
- [Santa](https://fischipedia.org/wiki/Santa_%28Mutation%29) — Red-white with a Santa hat and beard.
- [Seamphonic](https://fischipedia.org/wiki/Seamphonic) — Bright pink-white aura, sparkles and swirling patterns.
- [Sinister](https://fischipedia.org/wiki/Sinister) — Black with dark smoke.
- [Smurf](https://fischipedia.org/wiki/Smurf) — White and blue.
- [Snowman](https://fischipedia.org/wiki/Snowman_%28Mutation%29) — Snow texture and snowflakes.
- [Soultorn](https://fischipedia.org/wiki/Soultorn) — Pale green with black particles.
- [Sour](https://fischipedia.org/wiki/Sour) — Yellow-green with splash effects.
- [Splashed](https://fischipedia.org/wiki/Splashed) — Light blue with blue swirls.
- [Split](https://fischipedia.org/wiki/Split) — Wiki description marked TBD.
- [Spooky](https://fischipedia.org/wiki/Spooky) — Purple with orange effects.
- [Stardust](https://fischipedia.org/wiki/Stardust) — Neon dark blue, translucent areas and purple particles.
- [Starshell](https://fischipedia.org/wiki/Starshell) — Sand with pastel blue, yellow, green and red accents.
- [Stitched](https://fischipedia.org/wiki/Stitched) — White with stitch particles.
- [Strawberry](https://fischipedia.org/wiki/Strawberry) — Pink-purple with strawberries.
- [Summer](https://fischipedia.org/wiki/Summer_%28Mutation%29) — Sand, a beach umbrella and bubbles.
- [Super-Tanned](https://fischipedia.org/wiki/Super-Tanned) — Dark red-brown shades.
- [Supersonic](https://fischipedia.org/wiki/Supersonic) — Red-white, moving rings and a front bow.
- [Suppression](https://fischipedia.org/wiki/Suppression_%28Mutation%29) — Wiki description marked TBD.
- [Sweet](https://fischipedia.org/wiki/Sweet) — Bright and light pink without effects.
- [Tanned](https://fischipedia.org/wiki/Tanned) — Dark orange shades.
- [Thalassic](https://fischipedia.org/wiki/Thalassic) — Dark blue with blue pixel effects.
- [Thankful](https://fischipedia.org/wiki/Thankful) — Wiki description marked TBD.
- [Tiki](https://fischipedia.org/wiki/Tiki) — Brown wood and a tiki-mask particle.
- [Tropical](https://fischipedia.org/wiki/Tropical) — Sand, leafy areas and golden effects.
- [Unstable](https://fischipedia.org/wiki/Unstable) — Visual detail unclear.
- [Upside-Down](https://fischipedia.org/wiki/Upside-Down) — Fish turns upside down.
- [Veilfallen](https://fischipedia.org/wiki/Veilfallen) — Rough purple-grey.
- [Vile](https://fischipedia.org/wiki/Vile) — Translucent lime green with droplets and pulsing smoke clouds.
- [Webbed](https://fischipedia.org/wiki/Webbed) — Grey web-like texture.
- [Wicked](https://fischipedia.org/wiki/Wicked) — Partly transparent yellow with black areas and yellow effects.
- [Wired](https://fischipedia.org/wiki/Wired) — Dark with glowing orange cracks, embers and green-orange particles.
- [Wonderstruck](https://fischipedia.org/wiki/Wonderstruck) — Pale red-green shades change over time.
- [xperimental](https://fischipedia.org/wiki/Xperimental) — Light grey-white sand texture, partly translucent.
- [Zeus's Infliction](https://fischipedia.org/wiki/Zeus%27s_Infliction) — Bronze yellow with matching smoke and sparkles.
- [67](https://fischipedia.org/wiki/67) — Purple with floating numbers.
- [Blue](https://fischipedia.org/wiki/Blue) — Blue.
- [Botanic](https://fischipedia.org/wiki/Botanic) — No visual changes described.
- [Chlorowoken](https://fischipedia.org/wiki/Chlorowoken) — No visual changes described.
- [Doomsday](https://fischipedia.org/wiki/Doomsday) — Bright orange.
- [Fabricated](https://fischipedia.org/wiki/Fabricated) — Cloth texture.
- [Female](https://fischipedia.org/wiki/Female) — Pastel pink.
- [Fortune](https://fischipedia.org/wiki/Fortune) — Gold with sparkles and diamond rune particles.
- [Fragmented](https://fischipedia.org/wiki/Fragmented) — Translucent with teal outline.
- [Green](https://fischipedia.org/wiki/Green) — Green.
- [Haunted](https://fischipedia.org/wiki/Haunted) — Brown, partly translucent with brown lightning.
- [Lightened](https://fischipedia.org/wiki/Lightened) — No visual changes described.
- [Lustrous](https://fischipedia.org/wiki/Lustrous) — Gold with golden leaflets.
- [Mace](https://fischipedia.org/wiki/Mace) — Purple-white with a violet bucket hat.
- [Madness](https://fischipedia.org/wiki/Madness_%28Mutation%29) — Black with white skull and star particles.
- [Mango](https://fischipedia.org/wiki/Mango_%28Mutation%29) — Orange fibrous texture.
- [Mayhem](https://fischipedia.org/wiki/Mayhem) — Black with monochrome particles, bubbles, stars and white symbols.
- [Oak](https://fischipedia.org/wiki/Oak) — Wooden fish parts.
- [Red](https://fischipedia.org/wiki/Red) — Red.
- [Rooted](https://fischipedia.org/wiki/Rooted) — No visual changes described.
- [Sandstormy](https://fischipedia.org/wiki/Sandstormy) — Sandy.
- [Snowy](https://fischipedia.org/wiki/Snowy) — Snow texture.
- [Soulless](https://fischipedia.org/wiki/Soulless) — Translucent purple glow with ghosts.
- [Spectral](https://fischipedia.org/wiki/Spectral) — Partly transparent purple-white with skulls and lightning.
- [Tormented](https://fischipedia.org/wiki/Tormented) — Dark red slate with skull and slash particles.
- [Venomous](https://fischipedia.org/wiki/Venomous) — No visual changes described.
- [Wisp](https://fischipedia.org/wiki/Wisp) — Cyan, partly translucent, with glow and bubbles.
- [Yellow](https://fischipedia.org/wiki/Yellow) — Yellow.
- [Colossal Ink](https://fischipedia.org/wiki/Colossal_Ink) — Completely white.
- [Corvid](https://fischipedia.org/wiki/Corvid) — Blue-purple glowing sand with rune-like particles.
- [Galactic](https://fischipedia.org/wiki/Galactic) — Black with orange and black particles.
- [Glyphed](https://fischipedia.org/wiki/Glyphed) — Black-white with glyph particles.
- [Neon](https://fischipedia.org/wiki/Neon) — Selected parts glow neon.
- [Noctic](https://fischipedia.org/wiki/Noctic) — Black-white with matching lightning particles.
- [Nullified](https://fischipedia.org/wiki/Nullified) — Random neon rainbow colors, pixels and lightning.
- [Pancake](https://fischipedia.org/wiki/Pancake) — Flattened fish textures.

## Attribution

Source descriptions are from the linked Fisch Wiki pages, which state CC BY-NC-SA licensing unless otherwise noted. Summaries have been condensed and reorganized. Consult the original pages for current wording, exceptions and source images.

Roblox implementation guidance also consulted [particle emitters](https://create.roblox.com/docs/effects/particle-emitters), [beams](https://create.roblox.com/docs/effects/beams), [highlighting](https://create.roblox.com/docs/effects/highlighting), and [custom particle effects](https://create.roblox.com/docs/tutorials/use-case-tutorials/vfx/custom-particle-effects). These explain rendering controls, including sequences, attachments and occlusion.

