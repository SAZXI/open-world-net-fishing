# Direct Manipulation Practice

## Offer equivalent actions

Direct manipulation lets people act on visible objects, such as dragging a fish to a new position in a favorites list. Some people cannot hold a pointer while moving it accurately. The [W3C explanation of WCAG 2.2 criterion 2.5.7](https://www.w3.org/WAI/WCAG22/Understanding/dragging-movements.html) calls for a single-pointer alternative for author-provided dragging functionality, with exceptions for essential dragging and unmodified user-agent behavior.

Keyboard access and a click or tap alternative need separate evaluation. Arrow-key shortcuts alone do not provide a pointer alternative. A swipe-only replacement can introduce a path-based gesture barrier. Consider visible Move up and Move down buttons or a destination menu.

## Try the ordering exercise

Open the [reordering prototype](../../../assets/ui_ux_study/reorder.html). Drag a handle onto another row to move the item to that position. Repeat the task using only the move buttons. Both paths use the same ordering operation. The buttons include the fish name in their accessible labels.

Check the first and last positions, the confirmation message and focus after a move. At a boundary, focus moves to the remaining available direction for that item. Reset restores the original order.

## Evaluate the complete task

Ask a participant to move the last fish to the first position, then undo the change using the available controls. Observe errors, effort and understanding of the resulting order. Test pointer clicks, touch and keyboard separately. Check screen-reader announcements and focus after reordering.

The HTML drag example depends on browser drag-and-drop support. Touch dragging and assistive technology have not been verified. The exercise demonstrates alternative controls and shared state, not a complete accessibility conformance result.
