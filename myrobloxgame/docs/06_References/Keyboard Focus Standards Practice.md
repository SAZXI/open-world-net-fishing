# Keyboard focus standards practice

Use this exercise to distinguish focus visibility, obscuring and indicator appearance in a web interface. The normative reference is [WCAG 2.2](https://www.w3.org/TR/WCAG22/). The linked Understanding pages explain individual criteria. This exercise is not a conformance audit.

## Separate the checks

| Criterion | Level | Question |
| --- | --- | --- |
| [2.4.7 Focus Visible](https://www.w3.org/TR/WCAG22/#focus-visible) | AA | Is a keyboard focus indicator visible in a mode of operation? |
| [2.4.11 Focus Not Obscured (Minimum)](https://www.w3.org/TR/WCAG22/#focus-not-obscured-minimum) | AA | Is the focused component entirely hidden by author-created content? Review the criterion's notes. |
| [2.4.12 Focus Not Obscured (Enhanced)](https://www.w3.org/TR/WCAG22/#focus-not-obscured-enhanced) | AAA | Is any part of the focused component hidden by author-created content? Review the criterion's notes. |
| [2.4.13 Focus Appearance](https://www.w3.org/TR/WCAG22/#focus-appearance) | AAA | Does the indicator meet the area and focused-versus-unfocused contrast requirements, subject to the exceptions? |
| [1.4.11 Non-text Contrast](https://www.w3.org/TR/WCAG22/#non-text-contrast) | AA | Does required visual information identifying controls or states have sufficient contrast against adjacent colors, subject to exceptions? |

Focus Appearance compares the same pixels in focused and unfocused states and requires at least 3:1 contrast for the qualifying area. That area must be at least as large as a 2 CSS pixel thick perimeter of the unfocused component or subcomponent. Non-text Contrast uses adjacent colors for the relevant visual information. Check the full wording and exceptions before assigning a result.

## Worked examples

1. A sticky banner covers a focused button completely. Investigate a failure of 2.4.11 and 2.4.12. Move the banner or reserve space, then navigate forward and backward again.
2. The banner covers half the button. The component may meet 2.4.11 while failing 2.4.12. Inspect the indicator separately for visibility and contrast.
3. A blue indicator changes from #005fcc to #004fae on focus. The two blues have approximately 1.29:1 contrast. A blue adjacent to white can have strong contrast while the change at the same pixels is weak. Measure the actual indicator area and colors before judging 2.4.13.
4. A black indicator replaces white pixels. Their contrast is 21:1. This supports the color part of the example. Verify the qualifying area, visibility and applicable exceptions separately.

Use `node -e "const c=require('./assets/ui_ux_study/color-model.js'); console.log(c.contrast('#005fcc','#004fae'), c.contrast('#000000','#ffffff'))"` to reproduce the ratios.

## Apply the checks

Open the [License HUD web study](../../../assets/ui_ux_study/license-study.html). Tab to the pill, open the panel, and move to the review action. Cancel the dialog and check the return focus. Confirm a practice reset and check where focus moves when the review action becomes disabled.

Record the browser, viewport, zoom, focused element, any overlay, and screenshots of focused and unfocused states. Inspect clipping and contrast against the actual background. Repeat at narrow widths and with enlarged text. Test the whole flow with the supported assistive technologies.

The prototype specifies a 3px outline with a 3px offset. Source inspection establishes the declaration. Rendered visibility, indicator area and contrast remain unverified. These web criteria do not establish Roblox controller accessibility.

The [Focus Appearance explanation](https://www.w3.org/WAI/WCAG22/Understanding/focus-appearance.html) was reviewed in the browser. It confirms that the qualifying area uses the same pixels across states and that an inset indicator may need to be thicker than 2 CSS pixels. Consult the normative recommendation and its exceptions before making a formal conformance claim.

## Rectangular area exercise

For a 90 by 30 CSS pixel component, the reference perimeter area is 480 square CSS pixels. An ideal rectangular outline inset by 3 pixels has an outer rectangle of 84 by 24 pixels. At 2 pixels thick its area is 2016 minus 1600, or 416 square pixels. At 3 pixels thick its area is 2016 minus 1404, or 612 square pixels. Only the latter exceeds the reference in this model.

Run `node assets/ui_ux_study/focus-area.cjs` and `node --test assets/ui_ux_study/focus-area.test.cjs` to reproduce the arithmetic. The model assumes sharp rectangular corners and a uniformly qualifying indicator. Check actual focused and unfocused colors, clipping, exceptions and rendered geometry separately. The [normative criterion](https://www.w3.org/TR/WCAG22/#focus-appearance) permits ignoring pixels modified by user-agent resolution enhancements and anti-aliasing.

