# UX Experiment Decision Review

## Fictional decision

A team tests a new fishing-market confirmation. Each arm has 100 assigned players. In A, 95 outcomes are observed and 65 succeed. In B, 75 outcomes are observed and 60 succeed. A success means the correct fish are sold once without assistance. These are invented counts for practice.

## Interpret the evidence

| Measure | A | B |
| --- | --- | --- |
| Success among observed outcomes | 65/95 = 68.4% | 60/75 = 80% |
| Missing outcomes | 5/100 | 25/100 |
| Possible success among all assigned | 65–70% | 60–85% |

The observed difference is about 11.6 percentage points in favor of B. If each missing outcome could be either a success or a failure, the difference over all assigned players ranges from −10 to +20 percentage points. These are bounds from missing outcomes. They do not include sampling uncertainty.

Equal assignment counts provide no evidence of an allocation imbalance in this example. They do not explain why B has more missing outcomes. A difference among observed players can reflect who was observed. Check event delivery, disconnects, device mix and whether the new flow prevents completion.

## Decision and follow-up

Hold the rollout while investigating the missing outcomes. Review the event definitions and trace the flow on each device. Preserve the current confirmation path while checking for lost or duplicate sales. If the new design blocks a task, address the defect before another comparison.

Define success, missingness and safety measures in advance. Check assignment and event delivery separately. Compare accessible task completion and mistaken sales alongside speed. Plan a new experiment with sufficient independent units and an analysis suited to the assignment method. If the uncertainty remains consequential, keep the decision open.

## Practice

Run `node assets/ui_ux_study/research/experiment-quality.cjs` and substitute the counts above into `effectBounds`. Explain which assumptions produce each endpoint. Then propose evidence that would justify rollout and evidence that would justify stopping the change. The [experiment exercises](../../../assets/ui_ux_study/research/experiment-quality.cjs) use simple bounds and an independent 1:1 assignment diagnostic.
