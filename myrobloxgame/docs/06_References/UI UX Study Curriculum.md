# UI/UX Study Curriculum

For the game-specific learning path, start with the [Drift Isles game UI and HUD study map](Drift%20Isles%20Game%20UI%20and%20HUD%20Study%20Map.md). Apply the methods below to fishing, navigation, progression and other in-game interfaces.

For day-to-day decisions, keep the [design field reference](UI%20UX%20Design%20Field%20Reference.md) nearby.

Use this sequence with the [learning guide](UI%20and%20UX%20Design%20Learning%20Guide.md). Section numbers refer to that guide. Work at your own pace and revisit a module when a project exposes a gap. The [diagnostic](../../../assets/ui_ux_study/research/diagnostic.cjs) can help select a starting point.

Run `node assets/ui_ux_study/research/diagnostic.cjs` from the workspace root. It presents 40 questions across 20 domains in shuffled answer order. Skip unfamiliar questions and use the linked guide sections for review. The result samples conceptual knowledge. Practical work and feedback remain necessary to assess design skill.

## 1. Foundations and the design process

Sections · 1, 2, 3, 4, 8, 10, 11, 12, 13, 18, 24, 114

Explain the difference between a user goal, a business goal and a proposed interface. Map a task from entry through recovery. Start with the fish-market flow and identify assumptions.

**Evidence** · A task map, problem statement and two alternative flows. Explain what observation would change your choice.

## 2. Research and critique

Sections · 15, 16, 30, 34, 35, 37, 52, 58, 62, 63, 65, 81, 82, 84, 118

Plan a neutral task, recruit relevant participants and distinguish observations from interpretations. Practice a heuristic review and cognitive walkthrough. Use the [transit case](Transit%20Journey%20UX%20Case%20Study.md) to compare their findings.

**Evidence** · A study plan, coded observations or clearly labeled practice data, and a revision linked to a finding. State what remains untested.

## 3. Visual craft

Sections · 5, 19, 21, 31, 38, 41, 47, 64, 76, 78, 85, 104, 108

Build hierarchy with spacing, type, color and grouping. Compare a grayscale wireframe with a styled version. Use the visual perception sheet and typography study to examine specific choices.

**Evidence** · Two annotated layouts, a type scale and contrast checks for actual color pairs. Explain the hierarchy at the intended viewing size.

## 4. Inclusive and responsive interfaces

Sections · 6, 7, 14, 17, 28, 29, 40, 42, 43, 44, 46, 48, 50, 53, 54, 55, 69, 75, 83, 87, 92, 97, 100, 101, 103, 106, 107, 109, 110, 111, 112, 120, 124, 125, 126, 127, 130, 131, 132, 133, 134, 135, 136, 137, 140, 142, 144

Review keyboard and controller focus, text enlargement, motion, language and touch targets. Compare compact and wide layouts. Check the relevant WCAG criteria for web work and platform guidance for games.

Use section 120 of the learning guide to compare world-sized and screen-sized labels and trace overlapping anchors.

Use section 124 to compare timing curves, reverse a transition and review reduced-motion behavior. Use sections 125 and 126 to compare catch-reveal source and runtime evidence.

Use section 127 to compare the reveal on a compact phone simulation and identify what text-fit measurements cannot establish.

**Evidence** · A review matrix by input, viewport and state. Separate automated checks, manual observations and untested conditions.

## 5. Interaction and content

Sections · 20, 26, 36, 39, 45, 51, 57, 60, 66, 68, 73, 74, 79, 86, 88, 90, 93, 95, 99, 105, 113, 115, 116, 119, 121, 128, 129, 138, 139, 141, 143, 145, 146

Specify controls and their loading, empty, error and recovery states. Practice uncertain transactions and offline conflicts. Compare visible information with progressive disclosure.

**Evidence** · A state diagram, annotated prototype and recovery copy. Explain what happens after interruption or an unknown outcome.

Review the [NPC quest dialog](NPC%20Quest%20Dialog%20UX%20Review.md). Compare declared control sizes with estimated rendered sizes and identify the runtime checks still needed.

## 6. Measurement and uncertainty

Sections · 25, 49, 59, 61, 67, 70, 71, 77, 80, 91, 102, 117, 122, 123

Define success and its denominator before comparing designs. Practice missing outcomes, sample size, longitudinal data and subgroup comparisons with the study scripts.

**Evidence** · A measurement plan and a worked analysis with assumptions, uncertainty and a decision that the data can support.

## 7. Service design, systems and delivery

Sections · 9, 22, 23, 27, 32, 33, 56, 72, 89, 94, 96, 98

Map the visible experience to supporting systems and teams. Specify reusable components, ownership and informed choices. Review the [appointment capstone](UI%20UX%20Capstone%20-%20Appointment%20Booking.md).

**Evidence** · A service blueprint, component specification and handoff notes with acceptance criteria. Identify who owns failures and future changes.

## Capstone review

Try the [museum exchange transfer assessment](UI%20UX%20Transfer%20Assessment%20-%20Museum%20Exchanges.md) before opening its worked response. It combines interaction, content, accessibility, service recovery and research interpretation.

Choose a real task or a clearly labeled fictional case. Submit the artifacts from the modules together with a revision history. Use the [portfolio assessment](UI%20UX%20Portfolio%20Assessment.md) to review evidence by criterion. Seek feedback from relevant users and practitioners when feasible. Record remaining gaps and repeat the affected work.

The [Daily Tasks portfolio case](UI%20UX%20Portfolio%20Case%20-%20Daily%20Tasks.md) demonstrates how to connect a Studio observation, a design decision, a prototype and a proposed evaluation.

The [Data Import portfolio case](UI%20UX%20Portfolio%20Case%20-%20Data%20Import.md) offers a second review in a different domain. Challenge its evidence levels before reading the worked responses.

For a practical self-review, run `node assets/ui_ux_study/research/practical-assessment.cjs`. Create each requested artifact before revealing the worked approach. Rate the evidence for each criterion, then ask a reviewer to inspect the actual work. The script saves no answers and does not certify proficiency.

The exercises and diagnostic support learning. Completed exercises alone do not demonstrate proficiency across all users, platforms or specialist areas.

## Connect the modules

For a continuous practice project, use the fish-market task throughout the sequence.

1. Define the player’s goal and record assumptions before sketching. Carry the research question into the next module.
2. Map the task and identify a plausible alternative flow. Keep observations separate from explanations.
3. Sketch both flows in grayscale, then apply type and color roles. Explain what receives attention first and why.
4. Check the same task with narrow layouts and different input methods. Record which conditions you actually tested.
5. Specify pending, rejected and unknown sale outcomes. Preserve the player’s selection where possible and explain how to recover.
6. Define independent success, mistaken sales and assistance before comparing the flows. Keep missing outcomes visible in the analysis.
7. Write the component and service handoff. Record who validates a sale and who owns recovery when its outcome is unknown.

Finish by revisiting the original assumption. Name one finding that would change the design, one tradeoff you accepted and one question that remains open. Use the portfolio rubric to distinguish a proposal from a tested decision.
