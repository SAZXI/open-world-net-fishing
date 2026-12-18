(() => {
  const container = document.getElementById("cases");
  for (const item of AuthStudy.cases) {
    const field = document.createElement("fieldset");
    const legend = document.createElement("legend");
    legend.textContent = item.title;
    field.append(legend);
    const prompt = document.createElement("p");
    prompt.textContent = item.prompt;
    field.append(prompt);
    const feedback = document.createElement("p");
    feedback.className = "feedback";
    feedback.setAttribute("role", "status");
    item.options.forEach((option, index) => {
      const label = document.createElement("label");
      const input = document.createElement("input");
      input.type = "radio";
      input.name = item.id;
      input.value = String(index);
      input.addEventListener("change", () => {
        const result = AuthStudy.evaluate(item.id, index);
        feedback.textContent = (result.correct ? "Helpful choice. " : "Review this choice. ") + result.why;
      });
      label.append(input, document.createTextNode(option));
      field.append(label);
    });
    field.append(feedback);
    container.append(field);
  }
})();
