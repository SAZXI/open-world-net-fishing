const domains = [
  ["Research", "2. Understand people and context", [
    ["Players ask for a bigger sell button. What should you investigate first?", ["Whether they can find it and predict its effect", "Which accent color is fashionable", "How many pixels to add"], 0, "Observe realistic tasks and investigate the cause before choosing a fix."],
    ["Three of five interviewees mention a problem. What does this establish?", ["Exactly 60% of all players have it", "A pattern worth investigating in the sample", "The problem affects only three players"], 1, "Small qualitative samples reveal issues and context without estimating population prevalence."],
  ]],
  ["Information architecture", "3. Structure information", [
    ["Players look for boat upgrades under Equipment. How could you check the grouping?", ["Run a tree test with realistic tasks", "Change the font immediately", "Count the number of colors"], 0, "Tree testing examines whether people can find items in a proposed hierarchy."],
    ["A search returns no results after two filters. What helps recovery?", ["Silently remove the query", "Show only an empty panel", "Explain the filters and offer to clear them"], 2, "Preserving context helps people understand and revise their search."],
  ]],
  ["Interaction", "4. Interaction design", [
    ["A purchase response is lost. What should the interface communicate?", ["The purchase definitely failed", "The outcome is uncertain and can be checked", "The purchase definitely succeeded"], 1, "A lost response cannot establish the transaction outcome."],
    ["A confirmation dialog closes. Where should keyboard focus usually return?", ["To the invoking control or a logical fallback", "To the browser address bar", "To a random visible control"], 0, "A predictable return location preserves the user's place."],
  ]],
  ["Visual hierarchy", "5. Visual design", [
    ["A HUD has five equally prominent elements. How can you establish hierarchy?", ["Give every element a brighter color", "Emphasize the task-critical status and group related controls", "Remove all spacing"], 1, "Relative emphasis and grouping guide attention toward the current task."],
    ["A decorative fish illustration competes with the sell action. What is a useful first revision?", ["Make every element larger", "Add motion to the illustration", "Reduce its visual weight and compare the result"], 2, "Size, contrast and detail affect relative emphasis. Review the revision in context."],
  ]],
  ["Typography", "19. Typography and reading", [
    ["Long instructions are difficult to read on a wide screen. What should you compare?", ["Line length, spacing and text size", "Only the logo size", "Only the page background"], 0, "Reading depends on several interacting typographic properties."],
    ["A translated button wraps at enlarged text size. What is a good response?", ["Clip the second line", "Allow the control to grow and reflow", "Disable text enlargement"], 1, "Flexible layout preserves the label and access to the action."],
  ]],
  ["Accessibility", "6. Accessibility and inclusive design", [
    ["An error is indicated only by a red border. What improves the design?", ["Use a darker red only", "Add a text explanation associated with the field", "Hide the field"], 1, "Text and programmatic association make the error understandable through multiple channels."],
    ["A contrast calculator passes. What can you conclude?", ["The specified color pair meets the chosen threshold", "The entire product is accessible", "Keyboard navigation works"], 0, "A color-pair check covers one aspect of accessibility."],
  ]],
  ["Evaluation", "25. Quantitative UX evaluation", [
    ["A faster design has more abandoned tasks. How should you compare it?", ["Compare successful times alone", "Ignore abandonment", "Report completion and time with their denominators"], 2, "Time among successes can conceal failures and selection effects."],
    ["An experiment has unequal missing outcomes across variants. What next?", ["Investigate missingness before interpreting the effect", "Declare the larger estimate the winner", "Replace every missing outcome with success"], 0, "Differential missingness can bias comparisons."],
  ]],
  ["Content", "68. Write actionable feedback", [
    ["A save fails. Which message best supports recovery?", ["Error 14", "Your changes could not be saved. Try again.", "Something happened"], 1, "Describe the outcome and an available next step in plain language."],
    ["A code has expired. What should the message include?", ["Only an apology", "A technical stack trace", "The expiry and how to request a new code"], 2, "Explain the issue and the recovery action."],
  ]],
  ["Localization", "28. Internationalization and localization", [
    ["A date appears as 04/05. What helps avoid ambiguity?", ["Use locale-aware formatting and clear date context", "Use the same numeric format everywhere", "Remove the year from every date"], 0, "Dates and ordering vary across locales."],
    ["An interface switches to right-to-left text. What should you review?", ["Mirror every image automatically", "Text direction, layout and directional icons", "Keep all content left aligned"], 1, "Some directional elements should mirror while other imagery retains its meaning."],
  ]],
  ["Design systems", "23. Design-system governance", [
    ["Two buttons look similar but have different interaction contracts. What should you compare?", ["Only their colors", "Their states, semantics and use cases", "Only their names"], 1, "Shared components need compatible behavior and clear usage guidance."],
    ["A shared color token changes. What should be checked?", ["Only the example where it changed", "Only the token name", "Affected components, states and contrast pairs"], 2, "A shared token can affect many surfaces and states."],
  ]],
  ["Service design", "22. Service design", [
    ["A booking screen confirms a visit that staff cannot see. What should a blueprint map?", ["Only the confirmation screen", "The user journey and supporting staff and system processes", "Only the brand colors"], 1, "Service blueprints connect visible interactions to backstage work."],
    ["A user must call support after a failed online request. What should you examine?", ["The handoff and what context support receives", "Only the call button's size", "Only the website's title"], 0, "Cross-channel handoffs shape the end-to-end experience."],
  ]],
  ["Ethics and trust", "33. Ethical design and informed choice", [
    ["A shop proposes a countdown that resets every visit. What is the concern?", ["It may misrepresent urgency", "It makes the font too small", "It guarantees accessibility"], 0, "False urgency can undermine informed choice and trust."],
    ["A study wants recordings of player sessions. What should happen first?", ["Collect recordings without notice", "Explain collection, access and withdrawal and obtain appropriate consent", "Publish raw recordings"], 1, "Consent and data handling should be clear before collection."],
  ]],
];

domains.push(
  ["Data visualization", "38. Accessible charts and uncertainty", [
    ["Two fish catch estimates overlap substantially. What should a chart communicate?", ["Show estimates and their uncertainty", "Rank the estimates without intervals", "Round both until they appear identical"], 0, "Intervals help readers see the uncertainty behind estimates."],
    ["A chart compares daily catches across two groups of different sizes. What should you check?", ["Whether both groups use the same color", "Whether counts or rates answer the question", "Whether the chart has a legend"], 1, "A rate may be appropriate when group sizes differ. Define its denominator."],
  ]],
  ["Human–AI interaction", "27. Human–AI interaction", [
    ["An assistant suggests selling a rare fish. What should the interface make clear?", ["The suggestion is ready to execute automatically", "The model is confident, even if uncalibrated", "The proposed action and how to reject it"], 2, "Consequential suggestions need clear control and an appropriate review step."],
    ["A recommendation lacks relevant inventory data. What is useful feedback?", ["Explain the missing data and offer a manual route", "Show a precise confidence percentage", "Repeat the recommendation without qualification"], 0, "Communicate actual limitations and preserve user control."],
  ]],
  ["Motion", "29. Motion and sensory comfort", [
    ["A progress animation causes discomfort. Which change preserves information?", ["Remove the progress state", "Offer a static status and reduced motion", "Make the animation faster"], 1, "Essential feedback can remain available without continuous movement."],
    ["A transition delays the next action. What should you investigate?", ["Whether the transition can be interrupted or shortened", "Whether more decorative frames could be added", "Whether the same delay can be applied everywhere"], 0, "Transitions should support comprehension and responsiveness."],
  ]],
  ["Spatial interaction", "40. Spatial and immersive interfaces", [
    ["A dock marker moves behind a hill. What alternative can preserve orientation?", ["Increase the marker animation speed", "Hide the destination until visible", "Offer a direction cue or destination list"], 2, "An alternative reference frame can keep the destination discoverable."],
    ["Several world labels overlap at a distance. What should you evaluate?", ["Distance, occlusion and a selectable list", "Only the label font family", "Whether all labels can be made larger"], 0, "Spatial labels need contextual testing and alternative access."],
  ]],
  ["Strategy", "98. Facilitate sustainable design decisions", [
    ["A team wants to reduce interface updates. What should guide the choice?", ["A lower update count alone", "Task comprehension and measured performance", "The number of designers preferring minimalism"], 1, "A design decision needs user outcomes and relevant constraints."],
    ["A team estimates fewer transferred bytes. What environmental claim follows?", ["The same percentage reduction in carbon", "A guaranteed reduction in device power", "No quantified emissions claim without further evidence"], 2, "Transfer volume alone cannot determine energy use or emissions."],
  ]],
  ["Collaboration", "98. Facilitate sustainable design decisions", [
    ["Design and engineering disagree on a warning. What should a workshop record?", ["Options, evidence, decision owner and unresolved risks", "Only the majority vote", "Only the final color choice"], 0, "A decision record preserves reasoning and accountability."],
    ["A stakeholder cannot attend a design session. How can their input be included?", ["Assume they agree", "Offer an asynchronous review with the same context", "Delay every decision indefinitely"], 1, "Accessible participation can include asynchronous contributions."],
  ]],
  ["Voice interaction", "39. Conversational and voice interfaces", [
    ["A voice system hears two possible destinations. What should it do?", ["Choose the first without telling the user", "End the session", "Ask a concise clarification and offer another input"], 2, "Clarification reduces consequential recognition errors."],
    ["A spoken confirmation is lengthy. What should be tested?", ["A concise summary with a way to review details", "A faster speech rate only", "Removing the chance to cancel"], 0, "Keep key consequences understandable and correction available."],
  ]],
  ["Quantitative research", "80. Compare paired usability outcomes", [
    ["The same people try both designs. What matters in analysis?", ["Treat every attempt as independent", "Account for paired observations and order", "Discard people who made errors"], 1, "Paired observations share participants and can have order effects."],
    ["A task-time average excludes everyone who failed. What should be reported?", ["Only the faster average", "Failures as zero seconds", "Success and missing or failed outcomes alongside time"], 2, "Time among successful attempts does not describe all attempts."],
  ]],
);

const questions = domains.flatMap(([domain, section, items]) => items.map(([prompt, options, answer, why], i) =>
  ({ id: `${domain}:${i + 1}`, domain, section, prompt, options, answer, why })));

function summarize(answers) {
  const ids = new Set();
  const results = new Map(domains.map(([domain, section]) => [domain, { domain, section, correct: 0, attempted: 0, skipped: 0 }]));
  for (const { id, choice } of answers) {
    const question = questions.find(q => q.id === id);
    if (!question || ids.has(id) || !(choice === null || Number.isInteger(choice) && choice >= 0 && choice < question.options.length)) {
      throw new TypeError("Invalid or duplicate answer");
    }
    ids.add(id);
    const result = results.get(question.domain);
    if (choice === null) result.skipped++;
    else { result.attempted++; if (choice === question.answer) result.correct++; }
  }
  return [...results.values()];
}

function shuffleOptions(question, randomIndex = require("node:crypto").randomInt) {
  const order = question.options.map((_, i) => i);
  for (let i = order.length - 1; i > 0; i--) {
    const j = randomIndex(i + 1);
    [order[i], order[j]] = [order[j], order[i]];
  }
  return { options: order.map(i => question.options[i]), originalIndices: order };
}

async function run() {
  const readline = require("node:readline/promises").createInterface({ input: process.stdin, output: process.stdout });
  const answers = [];
  try {
    console.log("Study diagnostic. Choose a, b or c, s to skip, q to finish. Answers stay in this process.");
    for (const q of questions) {
      const display = shuffleOptions(q);
      console.log(`\n${q.domain} · ${q.prompt}`);
      display.options.forEach((option, i) => console.log(`  ${"abc"[i]}. ${option}`));
      let response;
      do { response = (await readline.question("> ")).trim().toLowerCase(); }
      while (!["a", "b", "c", "s", "q"].includes(response));
      if (response === "q") break;
      const choice = response === "s" ? null : display.originalIndices["abc".indexOf(response)];
      answers.push({ id: q.id, choice });
      console.log(`${choice === null ? "Skipped" : choice === q.answer ? "Correct" : "Review"}. ${q.why}`);
    }
    console.table(summarize(answers));
    console.log("Use the guide sections to review missed or skipped topics. Demonstrate skills through practical work and feedback.");
  } finally { readline.close(); process.stdin.pause(); }
}
if (require.main === module) run().catch(error => { console.error(error.message); process.exitCode = 1; });
module.exports = { questions, summarize, shuffleOptions };
