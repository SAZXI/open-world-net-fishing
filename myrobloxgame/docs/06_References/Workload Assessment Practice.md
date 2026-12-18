# Workload Assessment Practice

Workload is the demand a task places on a person. A low workload rating can coexist with errors, and a demanding task can still be enjoyable. Assess performance, accessibility and preference alongside workload.

## Measure perceived workload

The [NASA Technical Reports Server](https://ntrs.nasa.gov/citations/20000021488) hosts Sandra Hart’s 1986 *NASA Task Load Index (TLX): Paper and Pencil Package*. The archive describes it as a procedure for collecting subjective workload assessments. The archive record was inspected for this lesson. The linked PDF could not be reviewed in full during this session.

NASA-TLX uses six dimensions. Mental demand concerns thinking and attention. Physical demand concerns physical activity. Temporal demand concerns time pressure. Performance concerns perceived success. Effort concerns how hard the person worked. Frustration concerns irritation, stress or discouragement.

For this scoring exercise, all dimensions range from 0 to 100. Performance runs from good at 0 to poor at 100. Check the direction of the actual questionnaire before scoring. Raw TLX averages the six ratings. The weighted procedure uses 15 pairwise comparisons to count how often each dimension is selected as more influential. Multiply each rating by its count and divide the sum by 15. Record the version and procedure used. Avoid comparing weighted and raw scores as though they were interchangeable.

## Worked example

Run `node assets/ui_ux_study/research/workload.cjs`. The fictional compact panel scores 47.5 on the raw scale and the expanded panel scores 32.5. The expanded panel has a higher physical demand rating in this example. These numbers illustrate arithmetic. They are not player ratings or evidence that a layout is better.

## Plan a task comparison

1. Give participants the same goal, such as finding a weekly reward and recovering from a failed claim. Use representative devices and allow participants to stop.
2. Counterbalance the order of layouts. Record prior experience and device context. Keep task conditions comparable.
3. After each task, collect ratings with consistent instructions and anchors. Record completion, errors, assistance and time separately. Ask what contributed to high ratings.
4. Compare each participant’s ratings across layouts. Inspect individual dimensions and differences, including missing responses. Small samples support exploratory findings with substantial uncertainty.
5. Revise the layout based on the task evidence. A lower score alone does not establish better accessibility or a successful interaction.

Use the [task panel](../../../assets/ui_ux_study/task-panel.html) for a rehearsal. Run `node --test assets/ui_ux_study/research/workload.test.cjs` to check the scoring functions. The exercise does not administer the original questionnaire or validate its use with players.

## Interpret paired ratings

The script also compares complete participant pairs using B minus A. Negative values indicate lower reported workload for B under the exercise’s scoring direction. Each participant contributes one difference. Inspect the dimension differences and the AB and BA order groups. A difference between order groups can suggest practice, fatigue or differences between participants.

The example includes one missing B response. The paired mean uses the two complete pairs, and the report retains the enrollment and missing counts. Missing ratings are never replaced with zero. If people with high workload tend to stop, the complete-pair estimate can be biased. Investigate missingness and report task failures separately.

The order groups in this example are descriptive. A study needs an appropriate sample and analysis plan to estimate uncertainty and distinguish layout effects from order effects. Avoid treating the fictional difference as a recommendation.
