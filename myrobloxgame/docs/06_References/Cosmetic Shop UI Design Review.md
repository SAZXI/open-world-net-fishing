# Cosmetic shop UI design review

## Scope

This review follows the [shop controller](../../../src/StarterPlayer/StarterPlayerScripts/Economy/CosmeticShopUiController.luau), [cosmetic configuration](../../../src/ReplicatedStorage/Shared/CosmeticsConfig.luau) and [inventory service](../../../src/ServerScriptService/Economy/PlayerInventoryService.luau). A read-only desktop observation covered the closed shop pill. No purchase or phone test was performed.

## Desktop observation

The running Studio client reported a 1524×764 viewport and CoreUISafeInsets. The screenshot showed Shop beside Photo at the lower right. The Shop pill measured 96×36 in the client. The modal was hidden, so its content and purchase interactions were not visually verified. Its declared and live object sizes both measured 460×360.

The session was already in Play mode. The review left the session and its selection unchanged.

## Follow the decision

Players choose Net Skins, Boat Trims or Titles. Each card shows a color swatch, name, description, price or ownership state and an action. The header states that cosmetics provide zero stat boosts. A coin purchase in the inventory service also equips the item. The client shows an unlocked-and-equipped toast after a successful result.

The source checks the coin balance for button styling. When the balance is insufficient, the button still sends the request. The server checks the balance and returns an insufficient-coins result, which the client displays as a toast. This can explain the rejection after a press, but the muted appearance may suggest that the control is unavailable.

Robux actions can lead to a platform purchase prompt after the server responds. The card displays a configured price. Verify that the displayed price and published offer agree before release, including any platform pricing differences. The source review does not establish the live offer price.

## Trace interrupted feedback

Try the [shop interaction study](../../../assets/ui_ux_study/shop-study.html). It simulates coin purchases, lost responses and a platform prompt. The balance and ownership shown to the shopper can lag the simulated service until reconciliation.

The study moves focus to Check ownership when a lost response hides the original action. When an action disappears after completion, focus moves to Equip if available or to the status message. Adapter tests check these focus calls. Native keyboard and screen-reader behavior still need rendered testing.

The client sends a buy request from the card action. The reviewed controller has no per-card pending state. The server can return early when the shared action debounce rejects a request or the character is not alive. Those paths do not send a cosmetic result. A player could therefore press again without knowing what happened. This is a source-based risk, not an observed player behavior.

The coin inventory service checks ownership and balance before spending. On success it records ownership and equips the item. The server can return an insufficient-coins result. These checks help protect the balance, and the interface still needs to explain the outcome.

For a proposed flow, show a pending state on the selected card, preserve its identity and prevent repeat presses while pending. On a confirmed result, show Owned or Equipped on the card. On rejection, show the reason beside the action. If no result arrives, show an uncertain outcome and refresh the authoritative ownership and balance before offering another purchase. Check how the service can correlate a response with the original request before implementing this flow.

For Robux, distinguish requesting the platform prompt from completing a purchase. Check cancellation, prompt errors and ownership reconciliation separately. The source review does not establish that these cases work in the published experience.

## Visual and interaction risks

| Evidence | Question to test |
| --- | --- |
| The modal is 460×360 offset units. Tabs are 30 units tall, close is 28 and card actions are 34. | Do rendered hit regions and nearby HUDs leave enough room on phones? Measure after scaling. |
| Description text is 11 units and truncates at the end. | Can players understand the appearance from the swatch and visible text? Offer an accessible detail or preview route if needed. |
| The fairness badge and title use fixed positions. | Do long localized labels overlap or disappear? Check actual text bounds. |
| Unaffordable coin actions use a muted style and still send a request. | Do players understand why they cannot buy? Show the required balance or shortfall persistently, and consider a clear explanation action. |
| The client displays a toast after a result. | Can players tell whether an item was purchased and equipped if the toast is missed? Check the card state and interruption behavior. |

## Compare alternatives

![Inline affordability feedback and item details](../../../assets/ui_ux_study/research/cosmetic-shop-concepts.svg)

The illustration uses the configured 12,500 coin price for Coral Weave Net and a fictional 9,000 coin balance. The 3,500 coin shortfall is visible in both options. The preview is schematic.

Keep the compact list for quick comparisons, with a detail view for the full description and appearance. Alternatively, use expandable cards so the comparison stays in the list. Expansion needs to preserve scroll position and leave the purchase action clearly associated with its item.

For a coin item, show the price, current balance and whether purchase also equips it. For a Robux item, clearly label the action as opening the platform purchase prompt. Keep the currency explicit. Avoid urgency cues that imply a time limit without evidence.

Try the inline explanation first when the shortfall is the main question. The detail view offers room for a larger appearance preview and description. Test whether players can compare items and return to the same list position. If a purchase action is unavailable, keep the reason readable without requiring a press.

## Verify

Ask players to find a cosmetic for a specific slot, explain its cost and predict what happens after buying it. Include insufficient funds, already owned and equipped states. Use a simulated purchase in the study. Record wrong selections, assistance and recovery.

In Studio, inspect the modal at desktop and phone sizes, long labels, touch clearance and controller focus. Check actual server responses and platform purchase cancellation separately in an appropriate test environment. These checks remain open.
