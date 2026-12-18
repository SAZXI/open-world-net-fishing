(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.EthicsModel = api;
})(globalThis, function () {
  const questions = [
    {
      prompt: "A net costs 800 coins plus a mandatory 100-coin fee. What should the shop show before purchase?",
      options: ["The total of 900 coins with a clear breakdown", "800 coins until the final confirmation"],
      correct: 0,
      reason: "Show the full cost early so players can compare options and make an informed choice.",
    },
    {
      prompt: "A limited offer ends tomorrow at a real, fixed time. How should the shop communicate it?",
      options: ["Use an endlessly resetting countdown", "Show the actual end time and relevant time zone"],
      correct: 1,
      reason: "Accurate timing supports planning. A resetting timer creates false urgency.",
    },
    {
      prompt: "A player opens optional analytics settings. Which default supports informed choice?",
      options: ["Explain the data and let the player opt in", "Preselect sharing and bury the explanation"],
      correct: 0,
      reason: "Explain the purpose and provide a meaningful choice. Check applicable privacy rules before collecting data.",
    },
    {
      prompt: "A sponsored item appears in a recommendation list. How should it be presented?",
      options: ["Present it as an independent recommendation", "Clearly label the sponsorship"],
      correct: 1,
      reason: "People need to understand the commercial relationship behind a recommendation.",
    },
    {
      prompt: "A player wants to stop a recurring membership. Which flow supports control?",
      options: ["Provide a discoverable cancellation path and confirmation", "Require repeated promotional screens to cancel"],
      correct: 0,
      reason: "Make stopping understandable and accessible. Explain when access ends and confirm the outcome.",
    },
    {
      prompt: "A game has a young audience. What should the team review before adding purchase prompts?",
      options: ["Only the number of purchases per session", "Age-appropriate comprehension, pressure and spending safeguards"],
      correct: 1,
      reason: "Consider the audience's understanding and vulnerability. Review platform rules and applicable laws with qualified specialists.",
    },
  ];
  function grade(index, choice) {
    const question = questions[index];
    if (!Number.isInteger(index) || !question || !Number.isInteger(choice) || choice < 0 || choice >= question.options.length) {
      throw new RangeError("Invalid answer");
    }
    return { correct: choice === question.correct, reason: question.reason };
  }
  return { questions, grade };
});
