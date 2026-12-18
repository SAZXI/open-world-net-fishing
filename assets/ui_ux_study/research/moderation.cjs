const scenarios = {
  sale: {
    task: 'Keep your rare catch and sell the other fish.',
    nodes: {
      start: { observation: 'The participant hovers over Sell and asks, “Will this sell everything?”', choices: {
        a: ['Ask what they expect to happen.', 'probe', 'A neutral probe reveals their expectation.', 'expectation'],
        b: ['Tell them to select the common fish first.', 'hint', 'This supplies task guidance. Any later completion is assisted.', 'selection'],
        c: ['Tell them to press Sell now.', 'lead', 'This directs the action and obscures their understanding.', 'result'],
        d: ['Offer to stop the session.', 'stop', 'Respect the participant’s choice to stop.', null],
      } },
      expectation: { observation: 'They say, “I think it sells the whole bag.” They have not selected anything.', choices: {
        a: ['Allow more exploration.', 'observe', 'Observation preserves the opportunity for independent action.', 'selection'],
        b: ['Point to the fish checkboxes.', 'hint', 'Record the exact hint and classify subsequent completion as assisted.', 'selection'],
        c: ['Ask whether the button is confusing.', 'lead', 'The question suggests an interpretation. Record the prompt as a limitation.', 'selection'],
        d: ['Offer to stop the session.', 'stop', 'Respect the participant’s choice to stop.', null],
      } },
      selection: { observation: 'The participant selects a common fish and activates Sell.', choices: {
        a: ['Observe the receipt, then ask how they knew it was complete.', 'observe', 'Separate the observed action from their explanation.', 'result'],
        b: ['Tell them the sale succeeded.', 'lead', 'This supplies the interpretation you wanted to investigate.', 'result'],
        c: ['Offer to stop the session.', 'stop', 'Record withdrawal and stop the task.', null],
      } },
      result: { observation: 'The simulated receipt shows the sale and the rare fish remains.', outcome: true, choices: {
        a: ['Ask what changed and what stayed in the bag.', 'probe', 'A neutral debrief checks their interpretation.', null],
        b: ['Ask, “That was easy, right?”', 'lead', 'This invites agreement and weakens the response.', null],
        c: ['Offer to stop the session.', 'stop', 'Respect the choice and record the reason if volunteered.', null],
      } },
    },
  },
  helm: {
    task: 'Sail to Deep Reef, then take control when you want to change direction.',
    nodes: {
      start: { observation: 'The participant selects Deep Reef and says, “Am I steering now?”', choices: {
        a: ['Ask what they think is happening.', 'probe', 'This asks for their interpretation without naming the mode.', 'takeover'],
        b: ['Explain that the boat is auto-sailing.', 'hint', 'This gives the answer to the mode-awareness question.', 'takeover'],
        c: ['Tell them to steer left.', 'lead', 'This directs takeover and changes the task evidence.', 'takeover'],
        d: ['Stop the session.', 'stop', 'End the task if the participant wants to stop.', null],
      } },
      takeover: { observation: 'The participant pauses and asks where to cancel.', choices: {
        a: ['Ask where they would look, then wait.', 'probe', 'Observe their search and record the expectation.', 'result'],
        b: ['Point to Cancel Course.', 'hint', 'The task now includes assistance.', 'result'],
        c: ['Stop the session.', 'stop', 'Respect a request to stop.', null],
      } },
      result: { observation: 'The participant takes over and the status changes to Manual Helm.', outcome: true, choices: {
        a: ['Ask how they knew control changed.', 'probe', 'Check their understanding after the action.', null],
        b: ['Tell them the status is clear.', 'lead', 'This supplies an evaluation and may bias the response.', null],
        c: ['Stop the session.', 'stop', 'End the task and preserve the observed outcome.', null],
      } },
    },
  },
};

function create(scenario = 'sale') {
  if (!Object.hasOwn(scenarios, scenario)) throw new RangeError('Unknown scenario');
  return { scenario, node: 'start', log: [], assisted: false, prompted: false, stopped: false };
}
function step(state, choice) {
  if (!state.node) throw new Error('Session ended');
  const node = scenarios[state.scenario].nodes[state.node];
  if (!Object.hasOwn(node.choices, choice)) throw new RangeError('Unknown choice');
  const [prompt, kind, feedback, next] = node.choices[choice];
  const outcome = Boolean(node.outcome);
  return { ...state, node: next, assisted: state.assisted || !outcome && (kind === 'hint' || kind === 'lead'),
    prompted: state.prompted || kind === 'lead', stopped: kind === 'stop',
    log: [...state.log, { observation: node.observation, prompt, kind, feedback, outcome }] };
}
function summary(state) {
  if (state.node) return 'Session in progress';
  const observed = state.log.some(entry => entry.outcome);
  if (state.stopped) return observed ? 'Outcome observed; debrief stopped' : 'Stopped before outcome observation';
  if (!observed) return 'Outcome not observed';
  return state.assisted ? 'Outcome observed with assistance or leading input' : 'Outcome observed without task assistance';
}
module.exports = { scenarios, create, step, summary };
if (require.main === module) {
  const readline = require('node:readline/promises');
  const rl = readline.createInterface({ input: process.stdin, output: process.stdout });
  (async () => {
    let state;
    try {
      state = create(process.argv[2] || 'sale');
      console.log('Practice task:', scenarios[state.scenario].task);
      while (state.node) {
        const node = scenarios[state.scenario].nodes[state.node];
        console.log('\nObservation:', node.observation);
        for (const [key, [prompt]] of Object.entries(node.choices)) console.log(`${key}. ${prompt}`);
        const choice = (await rl.question('Choose a letter or q to quit: ')).trim().toLowerCase();
        if (choice === 'q') return;
        if (!Object.hasOwn(node.choices, choice)) continue;
        state = step(state, choice);
        console.log(state.log.at(-1).feedback);
      }
      console.log('\nRecord:', summary(state));
      console.log(JSON.stringify(state.log, null, 2));
    } finally { rl.close(); }
  })().catch(error => { console.error(error.message); process.exitCode = 1; });
}
