# UI/UX Portfolio Case · Data Import

This worked review applies the [portfolio rubric](UI%20UX%20Portfolio%20Assessment.md) to the [data import case](Data%20Import%20UX%20Case%20Study.md). The inventory and study scenarios are fictional. The prototype and automated test files are available for inspection.

## Evidence review

| Criterion | Level | Evidence and limit |
| --- | --- | --- |
| Research | 1 | The case proposes a neutral task with an invalid quantity and duplicate code. No operator observations are available. |
| Information structure | 2 | The [markup](../../../assets/ui_ux_study/import-study.html) separates preparation, mapping, review and result. The [adapter checks](../../../assets/ui_ux_study/import-ui.test.cjs) exercise the transitions in a simulated document. Findability remains untested. |
| Visual design | 1 | The CSS specifies wrapping and a scrollable preview table. No rendered layout or enlargement check is recorded for this study. |
| Interaction | 2 | The [model tests](../../../assets/ui_ux_study/import-model.test.cjs) cover invalid records, stale reviews and blocked undo. They establish the simulated state transitions. |
| Accessibility | 1 | The markup labels the text area and mapping fields. The adapter moves focus and selects the source record. Actual keyboard, screen-reader and touch behavior remain unverified. |
| Content | 1 | Errors identify the record and explain accepted values. Ask operators to interpret the messages and correct the data. |
| Measurement | 1 | The case defines completion and errors for a proposed study. No participant measures are available. |
| Delivery | 2 | The prototype separates its model from the interface and has local tests. Production authorization, persistence and concurrent writes remain unimplemented. |

The levels describe the evidence for each criterion in this case. They are not a score for the designer’s overall ability.

## Challenge the review

1. A test verifies that focus() was called after an error. What evidence would establish that keyboard users can find and edit the intended record in a browser?
2. A reviewer proposes importing valid rows automatically. Which receipt and retry behavior would prevent duplicate imports? What would you observe to compare this with the all-or-nothing design?
3. A new version passes every automated test. Which portfolio levels can change, and which still require rendered checks or participant evidence?

## Worked response

For the first question, navigate the actual interface by keyboard, trigger an error in a multiline quoted record, activate Edit record and inspect the selected text and visible focus. Repeat with relevant assistive technology and ask an operator to correct the record. A simulated focus call only establishes the adapter’s intent.

For partial imports, define stable record identifiers and an import receipt listing accepted, rejected and skipped records. Retry only the unresolved records with a server-enforced duplicate policy. Observe whether operators can reconcile the receipt against their source and recover without adding duplicates.

Additional model tests can strengthen the interaction and delivery evidence within their tested scope. Visual and accessibility judgments need the corresponding rendered checks. Research and measurement need actual study evidence. Revisit each level when that evidence becomes available.
