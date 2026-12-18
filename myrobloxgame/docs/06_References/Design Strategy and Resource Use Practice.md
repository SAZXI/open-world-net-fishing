# Design Strategy and Resource Use Practice

## Context

The [UK interaction designer capability framework](https://understand-digital-data-roles-skills.service.gov.uk/role/interaction-designer/) includes designing for everyone, strategic design, collaboration, evidence, iteration and leadership. It explicitly includes environmental sustainability in inclusive design responsibilities. Its role levels describe a government context. Use them as prompts for practice.

## Decision exercise

Imagine a fishing game team choosing how to update a task panel. Designers want clear feedback, engineers want predictable performance and players need readable progress on low-end devices. The following options are fictional.

| Option | Benefit to test | Risk |
| --- | --- | --- |
| Animate every update | Changes may be noticeable | Motion and rendering load may distract or burden devices |
| Update on state changes, with optional motion | Keeps progress available with fewer visual changes | Bursts may still need coalescing and the final result must remain clear |

Separate visual animation from network updates. A client animation can run without network traffic. A server event can arrive without animation. Measure each independently in the actual implementation.

## Estimate a resource budget

The [transfer exercise](../../../assets/ui_ux_study/research/resource-budget.cjs) estimates asset bytes on cache misses and bytes from updates. Run it with `node assets/ui_ux_study/research/resource-budget.cjs`. The example inputs are invented. Change session count, cache hit rate and update frequency to test sensitivity.

The model assumes one asset opportunity per session, a fixed average update size and no protocol overhead. It excludes rendering, device power, server processing, storage and network conditions. Transfer volume cannot establish energy use or carbon emissions. Measure representative devices and workloads before making environmental claims. Consider the lifecycle of the feature and the accessibility cost of reducing feedback.

## Facilitate a decision

1. Invite design, engineering, accessibility and player-research perspectives. Share the task, constraints and uncertainties in advance.
2. Ask each person to describe a risk independently. Group the risks and invite disagreement before selecting an option.
3. Compare both options against task comprehension, motion comfort, device performance and implementation cost. Identify who owns the decision and what evidence could change it.
4. Record the chosen experiment, unresolved concerns, responsible owner and review date. Offer an asynchronous way to contribute.
5. Test task comprehension with relevant players and profile frame time and network traffic separately. Revisit the decision when results arrive.

## Worked decision

Start with state-change feedback and a reduced-motion option as a hypothesis. Keep important results visible in text. If players miss changes, compare a brief optional emphasis with a persistent status summary. If performance is poor, profile the actual bottleneck before changing update rates. The team should record dissent and the reasons for its decision.
