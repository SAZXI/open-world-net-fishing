# UI/UX Portfolio Assessment

Use this rubric to review a complete design project. Attach the actual work and name the evidence behind each judgment. The [transit case](Transit%20Journey%20UX%20Case%20Study.md) is a worked example with fictional data.

The [Daily Tasks portfolio case](UI%20UX%20Portfolio%20Case%20-%20Daily%20Tasks.md) applies the rubric to Studio measurements and a standalone prototype.

The [Data Import portfolio case](UI%20UX%20Portfolio%20Case%20-%20Data%20Import.md) compares automated interaction evidence with the rendered and participant checks still needed.

## Evidence levels

| Level | Evidence |
| --- | --- |
| 0 | No evidence supplied |
| 1 | A reasoned proposal or draft exists |
| 2 | A working artifact or documented check supports the decision within its stated scope |
| 3 | Relevant people or deployment conditions have been studied and the decision revisited |

Levels describe evidence for each criterion. They do not establish professional certification. Record disagreements and gaps instead of averaging them away.

## Worked review

| Criterion | Transit evidence | Level and next step |
| --- | --- | --- |
| Research | The case specifies questions and observation tasks. | 1 · Recruit relevant travelers with consent and observe choices. |
| Information structure | Results and exclusion reasons are separate in the prototype. | 2 · Test whether travelers find exclusions when needed. |
| Visual design | The prototype uses headings and bordered result groups. | 1 · Inspect rendered layouts at realistic sizes and with long labels. |
| Interaction | Model tests cover delayed transfers, filters and empty results. | 2 · Observe recovery after an infeasible search. |
| Accessibility | Native controls and a status region are specified in markup. | 1 · Check keyboard, screen-reader and device operation with relevant users. |
| Content | The exclusion now states available and required transfer minutes. | 2 · The model and adapter tests check the text. Test whether travelers understand it. |
| Measurement | The case proposes recording choices and explanations. | 1 · Define success and collect observations before comparing designs. |
| Delivery | The prototype separates fixture logic and interface code. | 2 · Review production data contracts, time zones and freshness with engineers. |

The review prompted a concrete change to transfer feedback. The live fixture previously said only that the transfer was too short. The revised explanation supplies the one-minute interval and five-minute requirement. Automated checks verify the example text. No participant has evaluated the revision.

## Review your own work

The [practical assessment](../../../assets/ui_ux_study/research/practical-assessment.cjs) provides open-ended tasks and criterion-level self-review prompts. Create the artifacts before reading the worked approaches. A self-rating needs independent evidence.

For each criterion, link an artifact, state the decision, describe the evidence and name its limits. Ask a reviewer to challenge one assumption. Record the revision and what evidence would change your mind again. Include a dated version of the before and after work.
