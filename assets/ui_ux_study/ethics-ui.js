const quiz = document.getElementById("quiz");
const question = document.getElementById("question");
const answers = document.getElementById("answers");
const feedback = document.getElementById("feedback");
const next = document.getElementById("next");
let index = 0;
let answered = false;
let score = 0;
function renderQuestion() {
  answered = false;
  const item = EthicsModel.questions[index];
  question.textContent = `${index + 1} of ${EthicsModel.questions.length} · ${item.prompt}`;
  answers.replaceChildren();
  item.options.forEach((text, i) => {
    const label = document.createElement("label");
    label.className = "option";
    const input = document.createElement("input");
    input.type = "radio";
    input.name = "answer";
    input.value = String(i);
    input.required = true;
    label.append(input, document.createTextNode(text));
    answers.append(label);
  });
  quiz.hidden = false;
  document.getElementById("check").disabled = false;
  feedback.textContent = "";
  next.hidden = true;
}
quiz.addEventListener("submit", event => {
  event.preventDefault();
  if (answered) return;
  const selected = answers.querySelector("input:checked");
  if (!selected) return;
  const result = EthicsModel.grade(index, Number(selected.value));
  answered = true;
  if (result.correct) score++;
  feedback.textContent = `${result.correct ? "Correct." : "Review this choice."} ${result.reason}`;
  answers.querySelectorAll("input").forEach(input => { input.disabled = true; });
  document.getElementById("check").disabled = true;
  next.textContent = index + 1 === EthicsModel.questions.length ? "View results" : "Next question";
  next.hidden = false;
  next.focus();
});
next.addEventListener("click", () => {
  if (!answered) return;
  index++;
  if (index === EthicsModel.questions.length) {
    quiz.hidden = true;
    question.textContent = `Practice complete · ${score} of ${EthicsModel.questions.length} correct`;
    feedback.textContent = "Review the reasoning and apply it to a shop flow.";
    next.textContent = "Try again";
  } else {
    if (index > EthicsModel.questions.length) { index = 0; score = 0; }
    renderQuestion();
  }
  question.focus();
});
renderQuestion();
