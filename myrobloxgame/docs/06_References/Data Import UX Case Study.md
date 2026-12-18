# Data Import UX Case Study

## Context

An inventory manager wants to add records from a spreadsheet without overwriting existing stock. The [local import study](../../../assets/ui_ux_study/import-study.html) uses fictional CSV text. It does not upload data or connect to a service.

## Design the flow

1. Inspect the header and explicitly match code, name and quantity to distinct columns. Duplicate column labels remain distinguishable by position.
2. Review the normalized records and errors. Identify the source record for each error. Explain the accepted quantity range and code format.
3. Block the entire import when any record is invalid. Return to editing with the pasted data intact. This study chooses an all-or-nothing import to avoid unnoticed partial results.
4. Confirm the number of new records before importing. Show the result and offer undo while the imported records can be safely removed.
5. If the inventory revision changes after review, require another review. If it changes after import, the study blocks undo and explains the need to review records manually.

## Try the alternatives

Open the study and inspect the sample columns. Match the three fields, review and import. Undo the import. Then paste a duplicate code or a negative quantity and inspect the error messages. Use Simulation controls to change the revision before committing or undoing.

Use an Edit record action to select the corresponding CSV record in the text area. A quoted field can span several lines, so the selection follows CSV records. After editing, inspect the columns again. The study retains the mapping when the header is unchanged and clears it when the header changes. Check the mapping even when labels match, especially with duplicate column names.

Compare this approach with a partial import. Partial import can help when many rows are valid, but the receipt must identify which records were accepted and provide a safe way to retry only the remaining ones. Ask an operator how they reconcile the result with the source spreadsheet.

## Evaluate

Give a participant a fictional spreadsheet with one existing code and one invalid quantity. Ask them to add the new records while keeping existing stock unchanged. Observe whether they identify both problems, correct the mapping and explain what will change before importing.

Check keyboard navigation, error discovery, long names, quoted fields and enlarged text. Ask what they expect Undo to do after another operator changes inventory. Record independent completion, assistance, mistakes and recovery separately.

## Implementation limits

The model simulates revision checks in memory. A real service needs authorization, server validation and atomic writes against concurrent changes. Define retention, audit and recovery policies. The study’s conservative revision check can block undo after an unrelated change. A production design may need record-level versions and a reviewed recovery path.

Run `node --test assets/ui_ux_study/import-model.test.cjs assets/ui_ux_study/import-ui.test.cjs` for parser, validation, review and recovery checks. These tests do not establish usability or browser accessibility.
