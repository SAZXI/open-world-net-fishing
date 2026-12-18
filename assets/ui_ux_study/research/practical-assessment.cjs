// Self-review prompts. Ratings are self-reported evidence levels, not proficiency scores.
const tasks = [
  {
    title: "Recover a delayed reservation",
    brief: "A library confirms a pickup request, but the response disappears. The reader may retry from another device.",
    deliverable: "Draw the states and recovery paths. Specify the request identity, user messages and focus behavior.",
    criteria: [
      "Distinguishes confirmed, rejected and unknown outcomes.",
      "Explains how a retry avoids a duplicate reservation.",
      "Preserves the chosen branch and provides an accessible recovery route.",
    ],
    review: "A timeout leaves the outcome unknown. Reconcile the original request before creating a new one. Show the branch and current status, and keep a route to check again.",
    section: "45. Design for uncertain transaction outcomes",
  },
  {
    title: "Design for a crowded screen",
    brief: "A task panel has long translated labels, a fixed footer and a keyboard user whose focus disappears near the bottom.",
    deliverable: "Sketch wide and compact layouts. Annotate the focus route, scroll regions and a test with enlarged text.",
    criteria: [
      "Keeps actions reachable as text grows.",
      "Distinguishes selected state from keyboard focus.",
      "Specifies a rendered keyboard check for obscured controls.",
    ],
    review: "Let content reflow and scroll between the header and footer. Keep focus visible while moving in both directions. Check actual viewport and text enlargement behavior.",
    section: "53. Evaluate obscured focus",
  },
  {
    title: "Interpret a mixed study",
    brief: "In a fictional comparison, 8 of 10 people finish design A and 6 of 8 observed people finish B. Twelve people were assigned to B.",
    deliverable: "Write the observed rates, missing-outcome bounds and a decision memo. State what further evidence could change the decision.",
    criteria: [
      "Uses the assigned and observed denominators explicitly.",
      "Bounds B between 6/12 and 10/12 without treating missing outcomes as failures or successes.",
      "Explains uncertainty and avoids claiming a causal improvement from observed rates alone.",
    ],
    review: "A has 80% observed success. B has 75% among observed participants and 50%–83.3% across all assigned under extreme missing-outcome assumptions. Investigate missingness before deciding.",
    section: "49. Check an experiment before interpreting the result",
  },
  {
    title: "Choose a visual hierarchy",
    brief: "A transit disruption screen shows an urgent platform change, an estimated delay and promotional content. Space is limited.",
    deliverable: "Produce two annotated layouts. Explain reading order, typography and the evidence needed to choose between them.",
    criteria: [
      "Makes the platform change and uncertainty distinguishable.",
      "Uses grouping and type hierarchy with a readable compact alternative.",
      "Defines a task that checks comprehension and correct action.",
    ],
    review: "Prioritize the changed platform and route to it. Label the delay as an estimate with its update time. Test whether travelers identify the correct platform under time pressure.",
    section: "5. Visual design",
  },
];

const levels = [
  "No evidence supplied",
  "A reasoned proposal or draft exists",
  "A working artifact or documented check supports this criterion",
  "Relevant people or deployment conditions were studied and the decision revisited",
];

function nextSteps(task, ratings) {
  if (!Array.isArray(ratings) || ratings.length !== task.criteria.length ||
      !ratings.every(n => Number.isInteger(n) && n >= 0 && n < levels.length))
    throw new RangeError("Rate every criterion from 0 to 3.");
  return task.criteria.map((criterion, i) => ({
    criterion, level: ratings[i], evidence: levels[ratings[i]],
    next: [
      "Create a draft and explain the decision.",
      "Build or document a check of the draft.",
      "Evaluate with relevant people or conditions and revise.",
      "Record limits and revisit when conditions change.",
    ][ratings[i]],
  }));
}

async function run() {
  const rl = require("node:readline/promises").createInterface({ input: process.stdin, output: process.stdout });
  try {
    console.log("Practical UI/UX assessment. Create artifacts separately. No answers are saved.");
    for (const task of tasks) {
      console.log(`\n${task.title}\n${task.brief}\nDeliverable: ${task.deliverable}`);
      const action = (await rl.question("Press Enter to review, s to skip, q to quit: ")).trim().toLowerCase();
      if (action === "q") break;
      if (action === "s") continue;
      console.log(`Worked approach: ${task.review}\nGuide section: ${task.section}`);
      levels.forEach((label, n) => console.log(`  ${n}: ${label}`));
      const ratings = [];
      for (const criterion of task.criteria) {
        let answer;
        do { answer = (await rl.question(`${criterion} [0–3, q to quit] `)).trim(); }
        while (!/^[0-3q]$/.test(answer));
        if (answer === "q") return;
        ratings.push(Number(answer));
      }
      for (const item of nextSteps(task, ratings)) console.log(`${item.criterion} → ${item.next}`);
    }
    console.log("Self-ratings are prompts for review. Ask a reviewer to inspect the artifacts.");
  } finally { rl.close(); process.stdin.pause(); }
}
if (require.main === module) run().catch(error => { console.error(error.message); process.exitCode = 1; });
module.exports = { tasks, levels, nextSteps };
