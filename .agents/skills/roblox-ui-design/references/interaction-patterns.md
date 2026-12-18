# Interaction patterns

## Fishing and world HUD

- Idle shows essential status and available actions. Aiming shows the evaluated target and whether it is valid. Casting gives immediate acknowledgment. Soaking shows progress and cancellation. Hauling and challenge states expose timing and outcome clearly.
- Keep time-critical cues near the action without covering the target. Use the game clock for display and server validation for results. Avoid implying a local prediction is a confirmed reward.
- Show catch identity, rarity and value long enough to read. Keep results accessible in the collection after transient feedback ends.
- Show proximity actions with object, verb and current input. Avoid multiple prompts for the same interaction.

## Menus and transactions

- Fish Book needs recognizable entries, discovery status, search or filters where useful and a clear detail view. Preserve selection and scroll position when returning.
- Shops show item, price, currency, ownership and the action together. Explain insufficient funds and requirements. Pending purchases need a visible state and protection against repeated input.
- Handle rejected, empty, loading and unknown outcomes. On an unknown result, refresh authoritative state before encouraging a retry.
- Quests show requirements, consumed items and rewards before commitment. Make completed, claimable and locked states distinct.
- Give one modal ownership of input at a time. Suspend or queue competing banners and dialogue, then restore the prior focus and reading position. Close and back actions should be discoverable.

## Cross-input and inclusion

- Show hints for the current preferred input and update when it changes. Support touch, keyboard and controller navigation where relevant.
- Define controller focus order, visible focus, initial selection and return focus. Test repeated inputs and switching devices mid-flow.
- Keep touch targets comfortably sized and separated after scaling. Check real rendered bounds and conflicts with the movement stick and jump button.
- Test text size, contrast, color-independent cues, reduced motion, long strings and interruption recovery. Avoid requiring precision timing for essential menu navigation.
- Evaluate with neutral tasks such as finding a fish's value or cancelling a cast. Record errors, assistance and comprehension alongside completion.
