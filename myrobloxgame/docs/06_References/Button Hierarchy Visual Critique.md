# Button Hierarchy Visual Critique

## Published reference

The [GOV.UK button guidance](https://design-system.service.gov.uk/components/button/) and its [group example](https://design-system.service.gov.uk/components/button/secondary-combo/) show Save and continue beside Save as draft. In the viewed example the first button has a green fill with light text. The second has a light gray fill with dark text. The buttons share a baseline and have a visible gap. The stronger fill makes the first action a plausible focal point.

This isolated example lacks the surrounding form. The visual observation supports a hierarchy hypothesis. It does not establish which action users notice first or how well either action works in a complete service.

## Apply the reasoning

The [market layout study](../../../assets/ui_ux_study/market-redesign.html) places Sell selected beside Sell all. The latter opens a confirmation dialog with Keep fish and Sell all. The study uses a shared primary style and a secondary style. The [stylesheet](../../../assets/ui_ux_study/market-redesign.css) also gives buttons a minimum 44-pixel width and height in this web prototype.

Consider the task and consequences at each step. Selling selected fish is the routine action. Selling everything can remove fish the player wants to keep. A secondary treatment can reduce its visual prominence in the initial panel. At confirmation, use explicit wording and show the scope and value of the sale. Make keeping the fish easy to choose. A distinctive destructive style may be useful if testing shows that the consequence remains unclear. Verify its text and focus contrast in every state.

## Critique exercise

1. Sketch the panel and confirmation at a narrow width. Mark the intended first action and the reading order.
2. Compare a stacked arrangement with the side-by-side arrangement. Check long labels, focus visibility and the space available for the sale summary.
3. Ask players to sell one fish and keep another, then explain what Sell all would do. Record first actions, mistakes and explanations.
4. Revise the hierarchy if the evidence supports a change. Check touch and controller input in the target game separately.

The public example was viewed visually. The market comparison is source-based. No participant study or rendered market review was performed for this critique.
