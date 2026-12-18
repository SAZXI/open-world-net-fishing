(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.AuthStudy = api;
})(globalThis, function () {
  const cases = [
    { id: "password", title: "Password entry", prompt: "A returning player uses a password manager.",
      options: ["Allow autofill and paste in the password field", "Require the player to type every character"], best: 0,
      why: "Password managers and paste can assist with remembering and transcribing credentials." },
    { id: "code", title: "One-time code", prompt: "A player receives a six-digit code in another app.",
      options: ["Require memorizing each digit before typing", "Allow pasting the complete code into a labeled field"], best: 1,
      why: "A single field that accepts the whole code reduces transcription demands. Test actual autofill and paste on target devices." },
    { id: "challenge", title: "Verification challenge", prompt: "A sign-in challenge asks players to solve a visual puzzle.",
      options: ["Provide a suitable alternative that avoids a cognitive test", "Offer the same puzzle with a different image"], best: 0,
      why: "A different image can preserve the same barrier. Evaluate alternatives with people who use assistive technology." },
    { id: "recovery", title: "Account recovery", prompt: "A player cannot remember the answer to a security question.",
      options: ["Require the answer before showing any recovery options", "Offer an accessible recovery method with appropriate identity verification"], best: 1,
      why: "A memory question can block access. Recovery needs an accessible route and a security review of identity verification." },
    { id: "expiry", title: "Expired code", prompt: "A code expires while the player switches apps.",
      options: ["Explain expiry and offer a clearly labeled way to request a new code", "Clear the form without explaining the change"], best: 0,
      why: "Explain what happened and provide a recovery action. Review time limits and applicable exceptions separately." }
  ];
  function evaluate(id, choice) {
    const item = cases.find(c => c.id === id);
    if (!item || !Number.isInteger(choice) || !item.options[choice]) return null;
    return { correct: choice === item.best, why: item.why };
  }
  return { cases, evaluate };
});
