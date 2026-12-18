# Accessibility Evaluation Practice

## Scope and method

Review the complete [component reference page](../../../assets/ui_ux_study/components.html), including the interaction states of its label and waypoint forms. The initial source review below covers this page only. Linked pages and shared navigation need separate evaluation if included in a broader claim.

Use [WCAG 2.2](https://www.w3.org/TR/WCAG22/) for normative web criteria and the [WCAG evaluation methodology](https://www.w3.org/TR/WCAG-EM/) for planning a representative evaluation. Record the target level, page and process scope, technologies, browser and assistive technology versions, viewport and date. Include complete processes and their branches when defining a conformance claim.

## Source review ledger

| Criterion | Evidence available | Current conclusion and next check |
| --- | --- | --- |
| 1.3.1 Info and Relationships | Labels use `for` and matching input IDs. Error summary has a heading and list. | Source supports the intended relationships. Inspect the accessibility tree and verify names and descriptions in each state. |
| 2.1.1 Keyboard | Native inputs and buttons are present. Scripts focus the error summary or field after invalid submission. | Keyboard operation remains unverified. Tab through both forms, submit empty values, follow error links and complete each form. |
| 2.4.3 Focus Order | The summary precedes the waypoint fields in the document and links focus the corresponding field. | Source supports a recovery path. Check actual focus after submission, editing and resubmission with keyboard and pointer. |
| 3.3.1 Error Identification | Invalid fields receive text errors and `aria-invalid`. The waypoint summary links to fields. | Source contains identification. Verify errors are perceivable, associated with the correct fields and cleared appropriately. |
| 3.3.2 Labels or Instructions | Both forms provide labels and length or range hints. | Review whether instructions are understandable and available before entry. Test with relevant users. |
| 4.1.3 Status Messages | Save status elements have `role="status"`. The label form changes status during its simulated save. | Verify announcements without moving focus, including fast updates and an invalid submission with focus already in the field. |
| 1.4.3 Contrast Minimum | Shared tokens define the page colors. | Measure actual text and backgrounds in all relevant states, including errors. Token values alone cannot establish the rendered result. |
| 1.4.10 Reflow | Form styles use flexible widths. The swatch grid has a 90-pixel minimum column. | Test at a width equivalent to 320 CSS pixels, with long errors and enlarged text. Check for clipping and loss of functionality. |

This ledger is incomplete. Other applicable A and AA criteria, exceptions, full-page states and non-interference requirements need review before any conformance claim.

## Reproduce and record

1. Open the page in a supported browser. Record the environment and navigate from the start using only a keyboard.
2. Submit each empty form. Record focus, visible messages and announced names. Follow each waypoint error link, fix one field, then submit valid values.
3. Repeat with a screen reader. Capture the actual announcement and whether it occurred once, was understandable and arrived at the right time.
4. Check text enlargement, reflow and contrast in the default, invalid, pending and saved states. Test both long text and narrow viewports.
5. For each result, record the criterion, steps, expected and observed behavior, evidence location, impact and owner. Mark untested or uncertain results explicitly. Retest fixes in the same environment and record the outcome.

## Practice finding

The initial review found that the single label form counted grapheme clusters when `Intl.Segmenter` was available while the waypoint validator counted Unicode code points. A combined character could produce different length decisions across forms. Both forms now use the same counting function. Tests cover combining marks and a joined emoji. When segmentation is unavailable, the fallback counts code points and can differ from a visible character count. The accessibility impact and rendered behavior still require evaluation.
