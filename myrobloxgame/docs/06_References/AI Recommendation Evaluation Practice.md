# AI Recommendation Evaluation Practice

## Frame the decision

Imagine a fish-market assistant that flags fish a player may want to keep. This is a fictional design exercise. The game does not implement the assistant described here. A flag invites review and never sells or locks a fish automatically.

Define a positive as a fish the player says they want to keep before seeing the suggestion. Define a flag as the assistant recommending a review. Ask whether the goal is to reduce regretted sales, reduce review effort or both. A player can change their mind, so record the timing and uncertainty of the preference label.

## Read the results

The two thresholds below use the same 200 fictional fish and 20 positive labels.

| Outcome | Broad threshold | Strict threshold |
| --- | --- | --- |
| Flagged, wants to keep | 18 | 14 |
| Flagged, does not want to keep | 22 | 6 |
| Unflagged, wants to keep | 2 | 6 |
| Unflagged, does not want to keep | 158 | 174 |

Precision is the share of flagged fish the player wants to keep. It is 18/40 or 45% for the broad threshold and 14/20 or 70% for the strict threshold. Recall is the share of desired keepers flagged. It is 18/20 or 90% and 14/20 or 70% respectively. The positive rate in this sample is 20/200 or 10%.

The strict threshold asks for half as many reviews and misses four more desired keepers. If each review costs 0.5 units and each missed keeper costs 10 units, the illustrative totals are 40 and 70. Change the assumed costs to 5 per review and 1 per miss. The totals become 202 and 106. These units are hypothetical. A missed flag does not itself cause a sale.

Run `node assets/ui_ux_study/research/recommendation-review.cjs` to reproduce the first calculation. Change the costs in a copy and explain where the preferred option changes.

## Design and test the interaction

Show why a fish was flagged using available facts, such as its mutation or value. Let players dismiss the suggestion, choose their own fish and review the final sale. Explain missing inventory information. Avoid displaying a precise confidence percentage without evidence that the scores are calibrated.

Evaluate on held-out sessions before selecting a threshold. Separate results by relevant contexts such as new and returning players, with sample sizes and uncertainty. Check whether the label collection changes behavior. Multiple fish from the same player may be correlated. Report actual regretted sales and review burden alongside the offline metrics.

## Check probability calibration

The [calibration exercise](../../../assets/ui_ux_study/research/calibration-review.cjs) uses 20 separate fictional observations. In one group 2 of 10 fish are wanted keepers, and in the other 8 of 10 are. Forecasts of 20% and 80% match those observed group rates. Forecasts of 5% and 95% rank the groups identically while overstating confidence in this sample.

The mean Brier score is the average squared difference between each probability and its binary outcome. Lower is better. The two forecasts score 0.16 and 0.1825. A constant 50% forecast scores 0.25 and matches the overall observed rate, while providing no separation between the groups.

Run `node assets/ui_ux_study/research/calibration-review.cjs`. The script also reports a weighted absolute calibration gap across bins. Its value depends on the bin boundaries and sample size. A zero gap in these examples cannot establish calibration for future players. Inspect reliability across ranges and relevant groups with sufficient data, using held-out sessions and uncertainty estimates.

For the interface, decide whether a percentage helps a player choose an action. A calibrated probability of wanting to keep a fish still depends on how that preference was measured. Explain the label and limitations, and test comprehension before displaying a number.

Test a manual review flow and the suggested review flow with comparable tasks. Record independent completion, mistaken sales, unnecessary reviews, assistance and perceived control. Define a stopping rule and a rollback owner before a live experiment. Ask whether the benefit persists when players learn the interface.

The calculation leaves out trust, accessibility, fairness, time distribution and implementation cost. Measure these separately. The [Human–AI guidance](https://www.microsoft.com/en-us/research/project/guidelines-for-human-ai-interaction/) provides design prompts for expectations, correction and control.
