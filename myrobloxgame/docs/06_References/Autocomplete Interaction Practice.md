# Autocomplete Interaction Practice

## Choose the behavior

The [W3C combobox pattern](https://www.w3.org/WAI/ARIA/apg/patterns/combobox/) distinguishes allowed values from suggestions and manual selection from automatic selection. This fish search permits arbitrary text and uses manual selection. Typing alone does not commit the first suggestion.

The [search prototype](../../../assets/ui_ux_study/search-combo.html) keeps DOM focus in the input. Arrow keys identify a suggestion through `aria-activedescendant`, Enter accepts the active suggestion and Escape closes the list. Normal text editing keys remain available. When no suggestion is active, Enter submits the typed search.

## Handle changing requests

Each query receives a new request token. A response can update the list only while its token matches the current loading request. Closing the list invalidates outstanding responses. This prevents a slow response from replacing newer results or reopening a dismissed list.

Try typing a short query followed quickly by a longer one. The prototype deliberately delays short queries. Try `offline` for a simulated error and a nonexistent fish for an empty result. Edit the text or press an arrow to retry. Error and empty states leave the typed query available for search.

## Evaluate

Check the accessible name, expanded state, active option and announcements with a screen reader. Test keyboard selection, pointer selection, text composition, rapid typing, dismissal and focus leaving the field. Verify that results remain understandable with zoom and on touch devices.

The model tests cover request ordering and selection state. The prototype has a fixed local dataset and simulated latency. Rendered and assistive-technology behavior remain unverified.
