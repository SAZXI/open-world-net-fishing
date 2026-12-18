# UI Layout and Component Workshop

Build a fish-market design file from the [measured layout sheet](../../../assets/ui_ux_study/research/layout-sheet.svg). This is a design exercise. Its dimensions come from the [layout calculator](../../../assets/ui_ux_study/market-reflow.cjs) in logical pixels, with zero safe-area insets. The sheet illustrates geometry and placeholder text. It does not measure actual font rendering or Roblox controls.

## Construct the frames

1. Create frames for 1020 × 600, 666 × 374 and 320 × 240. Add safe-area guides appropriate to the device when testing real layouts. Center the market panel inside the safe region.
2. Create a vertical auto-layout frame for the panel content. Use 12 units of padding and 8 units between groups as the starting values. Add header, tabs, inventory, summary and actions in that order.
3. Place the title and close control in the header. Let the title fill available width and grow vertically. Give Close a minimum 44 × 44 hit area. Stack the title and Close when they cannot fit side by side.
4. Use a horizontal tab group when its labels fit. Stack the tabs when they do not. Give each action a minimum 44-unit height and check the longest translated label. Add space for focus outlines.
5. Give the inventory the remaining height and make its contents scroll. On a very short screen, allow the whole panel to scroll so the actions remain reachable. Check which scroll area receives keyboard or controller input.
6. Put the selected count and total near the actions. Let the actions fill equal widths when they fit and stack them when they do not. Allow the summary to wrap. Compare the compact result with the calculator, whose text heights are fixed approximations.

In Figma, frames can use Auto layout with fixed, Hug contents or Fill container sizing. Set minimum dimensions where needed and use nested frames for the header and actions. Duplicate the frame for the narrow arrangement and change the direction of the relevant groups. In other tools, use equivalent layout constraints. A designer must still inspect the text at each size.

## Compare intrinsic web layouts

Open the [Grid and Flexbox study](../../../assets/ui_ux_study/intrinsic-layout.html). Resize the viewport and compare the final row. Grid keeps shared column tracks. Wrapping Flexbox distributes available space independently on each line. The cards use a preferred minimum width of 14rem, a gap of 1rem and a container query for their internal layout.

Start with a meaningful reading order. Change the available space and long labels before adding breakpoints. The grid uses `auto-fit` with `minmax()` to create as many tracks as fit and collapse unused tracks. The flex example uses `flex-basis` and `flex-grow` to wrap and distribute space. Its container query applies to content inside each card, using the card as the size container.

This is a web implementation example. Roblox uses different layout primitives and needs its own rendered checks. The [web.dev Macro layouts](https://web.dev/learn/design/macro-layouts) article, by Google’s web.dev team, explains page-level Grid and Flexbox layouts and when media queries are useful. Article content is available under CC BY 4.0 unless otherwise noted.

## Make reusable components

| Component | Properties | Review |
| --- | --- | --- |
| Fish row | Name, weight, rarity, value, selected state | Show selection with a checkmark and text or an equivalent accessible state. Test long names and focus. |
| Action button | Primary or secondary, enabled or disabled, focus, pending | Reserve space for the label and activity indicator. Prevent duplicate submissions while pending. |
| Market tab | Label, active or inactive, focus | Show the current tab without making it look like the main sale action. |
| Sale feedback | Pending, success, rejected, unknown | Preserve selection on rejection. Reconcile an unknown outcome before offering a fresh sale. |

Create component variants for visual states and text properties for content. Avoid creating a separate variant for every fish name. Specify the accessible name, focus order, interaction and data source alongside each component. Link the variants to the relevant prototype transitions.

## Figma exercise for a fish row

Start with the [editable vector sheet](../../../assets/ui_ux_study/research/fish-row-sheet.svg). Import it into a Figma design file as a visual reference. The SVG contains static shapes and text. Rebuild the nested Auto Layout frames and component states in Figma using the steps below.

Regenerate the sheet with `node assets/ui_ux_study/research/fish-row-sheet.cjs`. The compact example moves the selection indicator to the start and wraps the name. Focus can appear together with selection, so include that combination in the component review.

The [Figma Auto Layout guide](https://help.figma.com/hc/en-us/articles/360040451373-Guide-to-auto-layout-in-Figma) was reviewed on 18 December 2026. Figma supports nested horizontal and vertical flows, padding, gaps, and Hug contents, Fill container and fixed sizing. Minimum and maximum dimensions can be added alongside sizing behavior.

1. Create a text layer named Fish name and a second named Weight and value. Use sample text such as Harbor Perch and 1.3 kg · 120 coins. Select both and press Shift+A to create an Auto Layout frame. Set the flow to vertical, gap to 4 and width to Fill container when nested in the row. Let its height hug its contents.
2. Put the text frame beside a 24-unit fish icon and a selection indicator. Select the three layers and add horizontal Auto Layout. Start with 12 units of padding, an 8-unit gap and center alignment. Give the row a minimum height of 44. Set the icon to fixed dimensions and the text frame to Fill container.
3. Convert the row to a component. Create ordinary, selected and unavailable states. Keep fish name and metadata editable as text properties. Show selection with a checkmark and a clear state label. Keep keyboard focus distinct from selection.
4. Nest instances inside a vertical list. Set list width to Fill container and height to Hug contents for the design sheet. Duplicate the sheet at compact widths. Try a long translated label, a hidden icon and a large value. Inspect wrapping and the minimum hit area.
5. If the row becomes crowded, make a compact variant with metadata below the name and move the selection indicator to the start of the row. Compare reading order and alignment. Check the parent sizing on each axis when combining Hug contents and Fill container.

### Configure the component properties

The [Figma component properties guide](https://help.figma.com/hc/en-us/articles/5579474826519-Explore-component-properties) was reviewed on 18 December 2026. Use text properties for the fish name and metadata. Apply a boolean property to the icon layer’s visibility and an instance swap property to the nested icon component if multiple icons are needed. Set preferred instances to the relevant fish icons.

Use variant properties on the component set for selection, focus and density. Include the selected and focused combination so those independent states can coexist. Model unavailable behavior explicitly and decide whether it can receive focus. The top-left variant determines the default property values, so place the ordinary row there. Check the instance controls with a long name and a hidden icon.

Figma boolean properties control layer visibility. If a prototype needs transitions between distinct objects, preserve those objects when wiring the interactions. The target implementation still needs its own focus and selection behavior.

The dimensions are starting values for the exercise. Measure actual rendered hit areas after scaling in the game. Figma frames describe appearance and resizing behavior. Implement input, focus, state changes and accessibility semantics in the target interface, then verify them with relevant users.

## Review and hand off

Try a long fish name, enlarged text, an empty bag, a rejected sale and an unknown result. Check that no text clips, the action remains reachable and focus is visible. Compare the three frames at the same scale. The compact sheet clips the panel to illustrate the initial viewport, so inspect the scrolled position as well.

For handoff, record the chosen breakpoints, padding, minimum targets, overflow behavior, text rules and state transitions. Include a reference frame for each state and name the component owner. The [market brief](Market%20UI%20Design%20Brief.md) contains the proposed behavior and its verification limits. Actual Roblox rendering and input require Studio and device checks.

Regenerate the sheet with `node assets/ui_ux_study/research/layout-sheet.cjs` from the workspace root. The generator overwrites only the study SVG.
