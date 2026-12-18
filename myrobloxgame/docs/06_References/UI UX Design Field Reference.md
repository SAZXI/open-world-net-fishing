# UI/UX design field reference

For in-game applications, use the [Drift Isles game UI and HUD study map](Drift%20Isles%20Game%20UI%20and%20HUD%20Study%20Map.md).

Start with the user’s task, context and consequences. Choose a method that can answer the current question. Keep the evidence and remaining assumptions visible.

| When you need to know… | Try… | Watch for… |
| --- | --- | --- |
| What people are trying to accomplish | Observe the task and interview people about recent experiences. | Stated preferences can differ from behavior. |
| Where people expect to find something | Card sorting, followed by a [tree test](../../../assets/ui_ux_study/research/navigation-paths.cjs) with realistic tasks. | A correct first branch can still lead to a wrong destination. |
| What gets attention first | Compare grayscale layouts at the intended size, then test a task. See the [art-direction study](Visual%20Design%20History%20and%20Art%20Direction%20Practice.md). | Strong contrast alone does not establish comprehension. |
| Whether an action is understandable | Run a neutral task and ask what the person expects before acting. | Leading questions can hide confusing labels. |
| Whether a flow works with varied input | Traverse it with keyboard, touch and controller as supported. Include errors and enlarged text. Use the [focus practice](Keyboard%20Focus%20Standards%20Practice.md). | A passing automated check covers only its tested conditions. |
| What happens after interruption | Draw pending, confirmed, rejected and unknown states. [Simulate a lost response](../../../assets/ui_ux_study/transaction.html). | A timeout does not prove a write failed. |
| Whether one version performs better | Define success and denominators in advance. Compare outcomes and uncertainty using the [experiment review](UX%20Experiment%20Decision%20Review.md). | Missing data, selection and order can change the interpretation. |
| Whether a shared component should change | Trace its uses, states and owners. Review affected contexts. | A local improvement can harm another workflow. |
| Whether the service can fulfill a promise | Map user actions to backstage systems and staff handoffs. | A convincing confirmation can conceal a failed handoff. |

For slow responses, compare the [loading-state simulator](../../../assets/ui_ux_study/loading-study.html) at short and long delays. Record when feedback appears, when content becomes usable and what happens to late responses.

## A five-minute critique

1. Name the person, task and context.
2. Identify the first action and the information needed to make it safely.
3. Trace success, failure and recovery. Include focus and access needs.
4. Separate observations from explanations and proposals.
5. Choose one test that could change the decision.

## Example

A player wants to sell small fish while keeping a rare one. Show the selected fish and total before confirmation. If a sale response disappears, preserve the selection and check the authoritative outcome before offering a new sale. Observe whether players can identify the fish being sold and recover from an interrupted request.

## Study further

Use the [curriculum](UI%20UX%20Study%20Curriculum.md) for a sequence, the [learning guide](UI%20and%20UX%20Design%20Learning%20Guide.md) for concepts, and the [portfolio assessment](UI%20UX%20Portfolio%20Assessment.md) for evidence review. The [License HUD decision memo](License%20HUD%20Design%20Decision%20Memo.md) shows how to apply the questions to a concrete interface.
