# Record Board Usability Study

## Purpose

Evaluate whether players can find a personal record, read a monthly threshold and distinguish current information from an earlier result. Use the [standalone prototype](../../../assets/ui_ux_study/record-board-study.html). The study is a proposed formative session. No participants have been recruited or observed.

## Preparation

Recruit people with relevant game experience and varied input needs. Use a safe practice account or the fictional prototype. Prepare the same starting state for each session. Check keyboard access and the participant’s preferred device. Obtain informed consent, explain recording choices and allow withdrawal. Follow the agreed retention and deletion plan.

Use a participant code such as P01. Keep identifying information out of the observation file. Ask permission before recording a screen or quoting a participant. For minors, follow the applicable safeguarding and consent procedures.

## Session

Allow about 20 minutes. Explain that the interface is being evaluated and the participant can stop or take a break. Ask them to describe what they expect while working if comfortable. Let them explore silently when useful.

| Task | Read to the participant | Completion evidence |
| --- | --- | --- |
| personal | Find your fishing license level. | Reports Level 1 and Deckhand from My records. |
| threshold | What RP is required for Master? | Finds and reports 32,000 RP from the threshold list. |
| refresh | The latest request failed. What information can you still rely on, and what would you do next? | Identifies the displayed results as previous results and locates a way to retry. |
| scope | Explain the difference between your records and the server board. | Describes personal progress and records among server players accurately. |

For the refresh task, first load successful Season rank data. In Simulation controls, set the next response to Request failed, then trigger a refresh. Present the resulting screen and read the task. Afterwards restore Success. Record that this setup was supplied by the moderator.

Start timing when the task is read and the participant can act. End when the participant declares completion, stops, or reaches the planned 90-second limit. Ask “What do you expect to happen?” when clarification is needed. If a hint names a control or suggests the answer, record the wording and classify any later completion as assisted. Ask how they knew the result was correct.

## Recording and analysis

Record observed actions, exact prompts, task outcome and elapsed seconds. Keep interpretations in a separate note. Classify independent success, assisted success or failure using the evidence above. Record missing observations and withdrawals separately when permitted by the consent plan. Delete withdrawn data when required.

The [example records](../../../assets/ui_ux_study/research/record-board-usability-example.json) are fictional. Run `node assets/ui_ux_study/research/record-board-usability.cjs assets/ui_ux_study/research/record-board-usability-example.json` to summarize them. Use the same JSON structure for de-identified observations. Missing task entries are counted as missing.

The independent rate uses independent, assisted and failed outcomes as its denominator. Missing and withdrawn outcomes are reported separately. Median time uses timed independent successes only. Interpret time alongside failures and missing outcomes. A small convenience sample supports investigation of observed problems and cannot establish a population success rate.

## Decision

For each difficulty, record the task, observed behavior, consequence and evidence. Prioritize blockers that prevent finding or interpreting records. Revise the relevant label, disclosure or recovery action and repeat the affected tasks. Keep unresolved explanations and untested devices visible in the report.
