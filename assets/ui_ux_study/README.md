# Fish Market UX Practice

This standalone browser prototype explores selection, feedback and recovery. It uses fictional data and has no connection to Roblox or player accounts.

Open `index.html` in a browser. Alternatively, from the workspace root run `node assets/ui_ux_study/serve.cjs` and visit the local address printed in the terminal. Stop the server with Ctrl+C.

The Collection practice link opens a second exercise in `collection.html`.

The [interaction patterns exercise](patterns.html) demonstrates a horizontal tab list and a native modal review dialog. Try arrow keys, Home, End, Tab and Escape. Confirm and cancel affect practice feedback only.

## Collection exercises

1. Search for Silver and compare the results with the unfiltered list.
2. Combine a zone, rarity and discovery filter. Explain why some combinations produce no results.
3. Clear the filters and verify that the full list returns.
4. Use Tab and the native selection controls to repeat the task. Try a narrow window and enlarged text.

The fictional collection shows all species names, including undiscovered ones. A real game may choose to conceal names. Decide that policy before adapting the pattern.

## Exercises

1. Select the smallest fish and inspect the selected count and price.
2. Sell it and check the receipt, balance and remaining inventory.
3. Open Practice controls and enable simulated rejection. Select a fish and sell it. Check that the balance and inventory remain unchanged and that the selection is available for retry.
4. Reset the practice. Navigate with Tab and Space. Try a narrow window and enlarged text. Inspect wrapping, focus and access to the action.
5. Run a neutral task with a consenting participant. Record independent completion, errors and their explanation of the result. Use the guide's discussion template.

## Verification

Run `node --test assets/ui_ux_study/market-model.test.cjs assets/ui_ux_study/contrast.test.cjs` from the workspace root. Model tests cover empty and invalid selection, reversible selection, pending state, successful sale, rejection, reset and every nonempty selection subset.

Desktop Chrome's accessibility tree was inspected for the initial screen, selection, pending state, successful sale, rejection and reset. The successful sale of the 120-coin minnow changed the balance from 500 to 620 and removed that fish. A simulated rejection retained the selected perch and the 620-coin balance.

Desktop visual review confirmed the title, inventory, price and action hierarchy. Tab moved focus from the first checkbox to the second with a visible outline. Space selected the second fish and updated the total. Reload restored the initial view.

The CSS contrast tests calculate relative luminance for specified color pairs. Body text against the page measured 14.52:1, text against the surface 11.57:1, accent text 8.42:1, button text 10.57:1, border against the surface 3.84:1 and focus against the surface 9.82:1. These checks cover the specified colors and do not establish full accessibility conformance.

Physical touch, controller navigation, screen-reader behavior, visual appearance at multiple viewport sizes and participant usability remain unverified. The prototype is a learning exercise and has no production server security or persistence.

The collection model has five additional tests for ordering, search, combined filters, empty results and accent folding. Run `node --test assets/ui_ux_study/collection-model.test.cjs`. The collection interface has not yet received a rendered or assistive-technology review.

Run `node --test assets/ui_ux_study/collection-ui.test.cjs` for four adapter tests. A minimal DOM double verifies initial rendering, combined filters, empty results, reset timing and submission prevention. These tests do not verify browser layout, native control behavior or screen-reader announcements.

The synthetic statistical exercise is available with `node assets/ui_ux_study/ux-metrics.cjs` and its tests with `node --test assets/ui_ux_study/ux-metrics.test.cjs`.

Run `node --test assets/ui_ux_study/pattern-model.test.cjs` for tab navigation and markup relationship checks. Browser focus containment and assistive-technology behavior still require manual review.

## Localization exercise

Open [localization.html](localization.html) and switch between English, German and Arabic. Compare zero, one, two, ten, eleven, one hundred and 103. Inspect the plural category, number formatting and preview direction. Try a narrow window and enlarged text.

Run `node --test assets/ui_ux_study/localization-model.test.cjs` to check message selection, formatting and markup. The translations are teaching examples and require fluent review before production use. The automated checks do not establish visual quality or screen-reader behavior.

The `localization-ui.test.cjs` checks language switching and quantity updates with a DOM double. The in-app browser could not connect to the local server during review, so rendered RTL layout and assistive-technology behavior remain unverified.

## HUD visual study

Open [hud-study.html](hud-study.html) to compare two fishing HUD arrangements. Change the fishing state and inspect hierarchy, grouping and the relationship between status and action. The HUD previews are static illustrations. Sketch your own layout and test it with players against a busy scene.

## Component reference

Open [components.html](components.html) to inspect shared color roles, button emphasis and field validation. The examples use [tokens.css](tokens.css), also consumed by the market and HUD studies. The label save is simulated in memory. Run `node --test assets/ui_ux_study/components.test.cjs` for validation and pending-state adapter checks.

## Ethics practice

Open [ethics.html](ethics.html) for six scenarios on pricing, urgency, privacy, sponsorship, cancellation and younger audiences. Each answer includes a rationale. Run `node --test assets/ui_ux_study/ethics-model.test.cjs` for grading checks. The quiz is a learning aid and does not establish legal compliance.

## Service request table

Open [requests.html](requests.html) to practice sorting, filtering, selecting open requests and undoing the last bulk resolution. Changing the filter clears selection. The exercise uses fictional data and stores changes in the page only. Run `node --test assets/ui_ux_study/requests-model.test.cjs` for model checks. Review keyboard, scrolling and screen-reader behavior in a real browser.

## Chart exercise

Open [chart.html](chart.html) to compare a labeled bar chart with its structured data table and uncertainty intervals. Run `node --test assets/ui_ux_study/chart.test.cjs` to check the displayed values against the Wilson calculation. All data are fictional.

## Conversation exercise

Open [conversation.html](conversation.html) to practice a simulated appointment dialogue. Choose a visible reply or type it, cancel, or repeat. Simulation controls demonstrate silence and a failed booking. The exercise uses text only and does not access a microphone or book anything.

## Transaction recovery

Open [transaction.html](transaction.html). Select fish, start a sale and deliver the simulated request. Compare a lost response with a lost request. Check the status or retry the same sale, then inspect the simulated server. Run `node --test assets/ui_ux_study/transaction-model.test.cjs` for model checks. This synchronous teaching server does not implement real network transport or durable storage.

## Directional focus

Open [spatial-focus.html](spatial-focus.html). Tab into the action grid and use arrow keys to move focus. Change the layout or disable Upgrade to compare routes. Run `node --test assets/ui_ux_study/spatial-focus.test.cjs` for geometry checks. This exercise uses keyboard arrows to illustrate directional navigation and has no gamepad integration.

## Market layout comparison

Open [market-redesign.html](market-redesign.html) and compare it with [index.html](index.html). The proposed sell flow separates the header, uses larger controls and asks for confirmation before selling everything. Try a narrow window, keyboard navigation, a rejected sale and closing while a sale is pending. This is a web mockup with simulated data, without Roblox tabs or device emulation.

## Color contrast exercise

Open [color.html](color.html) to compare opaque sRGB colors against WCAG contrast thresholds. The preview is decorative and the ratio and results are provided as text. The calculator does not establish full accessibility conformance.

## Grouped data table

Open [harbor-comparison.html](harbor-comparison.html) to sort fictional catch counts. Inspect the row, period and species headers with a screen reader. Run `node --test assets/ui_ux_study/harbor-comparison.test.cjs` to check sorting and generated header references. Screen-reader announcements and rendered scrolling still need manual testing.

## Photo toolbar

Open [photo-study.html](photo-study.html) to compare fixed and wrapping controls. Change the field of view, hide the toolbar and restore it. The scene uses simulated zoom. Run `node --test assets/ui_ux_study/photo-study.test.cjs assets/ui_ux_study/research/photo-toolbar-layout.test.cjs` to check state transitions and layout calculations.

## Editable grid

Open [grid-study.html](grid-study.html) to practice arrow navigation, editing and cancellation. Compare its single tab stop with the grouped table. Run `node --test assets/ui_ux_study/grid-study.test.cjs` for navigation and adapter checks. Browser and assistive-technology behavior require manual verification.
