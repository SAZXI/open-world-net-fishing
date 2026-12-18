# Net Symbol Research

Research for the 15 active fishing nets in Drift Isles, 17 December 2026. The refined symbol collection is now documented in [[Net Design Collection]]. These are design options for review. No net models, motifs or game code were changed by this study.

## What a mark should communicate

The current [motif data](../../../assets/blender/net_designs/net_motifs.json) uses small line drawings on the rim and a center seal. In the [collection preview](../../../assets/blender/net_designs/previews/net_designs_contact.png), the marks compete with the weave. The user found the symbols hard to recognize. A label can explain a mark in the shop, but it cannot make the mark recognizable on its own during a cast.

There are three useful choices for this project.

- **Construction detail** shows what a net is made from, such as cord wraps, a bamboo node or a metal weight.
- **Pictogram** depicts an object, such as a lantern or horseshoe magnet. It needs its distinctive outline and enough space to read.
- **Decorative motif** gives a net character through repeated lines or facets. It can be attractive without claiming to depict a specific object.

Prioritize construction detail for the material-based ladder. For themed side nets, consider a recognizable physical fitting first and a small pictogram only when it adds meaning. A center seal is optional. A gathered knot or handline junction can keep the center readable as fishing equipment.

Real [cast-net references](https://en.wikipedia.org/wiki/Cast_net) show a spreading mesh, weights around the edge and a handline. A rigid decorative hoop is a stylization. Compare the net while open and gathered before deciding whether an ornament fits.

## Findings and design options

The current marks below are descriptions of the actual source paths. Suggested treatments are proposals to test, with no implementation approval implied.

| Net | Current mark and concern | Proposed visual direction |
| --- | --- | --- |
| Twine | A chevron. It does not identify twine. | Fine flax-colored strands, small tied knots and simple wrapped edges. Keep the center as a cord junction. |
| Rope | A zigzag. It can read as lightning. | Thicker twisted strands with a visible lay and a tied loop. A sheet bend can inspire the crossing at a join. |
| Reed | A diamond. It overlaps the Silver mark. | Bundles of narrow green-gold stems with slender tapered tips and straw ties. Use a small leaf silhouette only where the tip remains visible. |
| Bamboo | Three crossing strokes. They can resemble a fence. | Split green bamboo strips with distinct raised nodes, warm bindings and tapered ends. Repeat the node rhythm at the rim. |
| Iron | An open rectangular outline. It resembles a bracket. | Dark, chunky weighted fittings with visible collars and worn warm highlights. Let the weight shape identify the net. |
| Steel | Two chevrons. They suggest rank or direction. | Cool steel wire and beveled reinforcing clamps. A close, even weave can distinguish it from the heavier Iron fittings. |
| Silver | A diamond. It suggests a gemstone. | Pale silver wire with cool shadow tones and polished edge highlights. Use a smooth rounded setting only as an optional accent. |
| Lantern | A pentagonal outline with a line. It can read as a house. | Small lantern fittings with a warm core, cap, protective bars and a loop handle. A silhouette should show the cage around the light. |
| Night | An angular crescent and a small diamond. Fine corners can disappear. | A clearly curved crescent formed by an offset cutout, with one small star. Use indigo and pale highlights. Test the orientation in the cast view. |
| Tide | A zigzag and a bar. It can read as a mountain or bolt. | Two or three broad rolling wave curves, aligned with the rim. Use a gentle rise and fall with teal and seafoam accents. |
| Bubble | Two angular loops. They resemble diamonds more than bubbles. | Several round bubbles of different sizes with a small off-center highlight. Keep gaps between the circles. |
| Magnet | An open U with short tips. The base idea is recognizable. | A thick horseshoe magnet fitting with a clear gap and contrasting pole tips. Keep both ends visible from the gameplay camera. |
| Storm | An open zigzag outline. It can merge with the Rope or Tide marks. | One strong lightning bolt with a clear zigzag silhouette, broad middle and sharp tip. Reserve angular tension for this theme. |
| Chain | Linked diamond outlines. They suggest an infinity mark or gems. | Two elongated interlocking oval links with clear overlap and alternating orientation. Repeat the physical links on a short rim section. |
| Golden | A crown outline. Royalty is not established by the name alone. | Gilded fittings, warm gold facets and restrained bright edges. Consider a crown only if a royal theme is deliberately approved. |

## Reference observations

- [Sheet bend](https://www.animatedknots.com/sheet-bend-knot) shows a rope passing through and around another rope. [Clove hitch](https://www.animatedknots.com/clove-hitch-knot) shows a wrap around a support. Study the crossing and overlap for joins.
- [Bamboo](https://en.wikipedia.org/wiki/Bamboo) and [common reed](https://en.wikipedia.org/wiki/Phragmites_australis) provide plant references. Their proposed net treatments are stylizations.
- [Lantern](https://en.wikipedia.org/wiki/Lantern) references show a protected light source. [Chain](https://en.wikipedia.org/wiki/Chain) references show connected links. [Pearls](https://en.wikipedia.org/wiki/Pearl) vary in shape and are not generally diamond-cut gems.
- [Horseshoe magnet](https://en.wikipedia.org/wiki/Horseshoe_magnet) provides a U-shaped reference. [Lucide's crown](https://lucide.dev/icons/crown), [moon](https://lucide.dev/icons/moon), [zap](https://lucide.dev/icons/zap), [magnet](https://lucide.dev/icons/magnet), [link](https://lucide.dev/icons/link), [waves](https://lucide.dev/icons/waves), [leaf](https://lucide.dev/icons/leaf), [gem](https://lucide.dev/icons/gem) and [droplets](https://lucide.dev/icons/droplets) show simplified icon conventions. These are visual references, not approved game assets.

## Recognition checks

1. Sketch two or three variants for each intended theme. Keep a reference beside the sketch and explain which feature makes it recognizable.
2. Show each sketch without its name. Ask players what they see. Record their words and common confusions before explaining the intended meaning.
3. Compare the finalists on the actual net from top, side and gameplay camera views. Check at small size, in grayscale and against bright and dark water.
4. Check the full collection together. Look for confusing pairs such as Reed and Silver, Rope and Storm, or Bubble and Chain.
5. Test a short cast and haul on a phone-sized view. Check whether the detail survives motion and whether the net still looks like a net.
6. Show the shop preview in context with labels and stats. Keep important information available in text.

[Nielsen Norman Group's icon testing guide](https://www.nngroup.com/articles/icon-testing/) distinguishes recognition in isolation from finding and understanding icons in context. Its [icon usability guide](https://www.nngroup.com/articles/icon-usability/) notes that many icons are ambiguous and recommends labels. [W3C's use-of-color guidance](https://www.w3.org/WAI/WCAG22/Understanding/use-of-color.html) advises against relying on color alone. Its [non-text contrast guide](https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html) gives a 3:1 reference for meaningful graphical information in web interfaces. That ratio is a useful UI check, not a guarantee that a moving 3D object will read clearly.

## Decision still open

Whether to keep any center emblem, which motifs players recognize, and which proposed fittings fit the game's art direction remain untested. Review sketches and player interpretations before rebuilding the collection.
