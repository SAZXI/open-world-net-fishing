# UI/UX Capstone · Appointment Booking

This worked case is a fictional service-design exercise. It builds on the [conversation practice](../../../assets/ui_ux_study/conversation.html). No participants have been recruited and no booking service has been deployed.

Try the [interactive booking prototype](../../../assets/ui_ux_study/booking.html). Choose a time, review it and confirm. Use Practice response to simulate a slot becoming unavailable or a lost confirmation. In the latter case, check booking status before managing the reservation. The prototype uses fixed Manila times and stores all state in the page.

The [Appointment Service Blueprint](Appointment%20Service%20Blueprint.md) extends the case with backstage responsibilities, failure ownership and evidence to gather.

## Problem and assumptions

A person needs to book an appointment, understand the time and change their choice before committing. The service needs accurate reservations and a way to handle unavailable slots. We assume people may use a phone, keyboard or assistive technology and may be interrupted during the task.

Research questions include whether people understand the time zone, can recover from a lost slot and can find their confirmation. Interview prospective users about scheduling constraints. Observe a neutral booking task. Verify assumptions with the service team and document disagreements.

## Alternatives

| Approach | Strength to investigate | Risk to investigate |
| --- | --- | --- |
| Calendar first | Supports choosing a specific date | Dense grids can be difficult on narrow screens or with keyboard navigation |
| Available slots list | Makes available times explicit | A long list can make comparison across weeks difficult |

Start with a grouped list of available dates and times. Provide a date filter for people with a specific day in mind. Compare this with a calendar using the same tasks. The choice remains a hypothesis.

## Proposed screens

1. **Choose a time** — Show the service name, date groups, time zone and available slots. Label each option with its full date and time. Include a way to change the date range.
2. **Review** — Show the selected date, time zone, service and any required information. Provide Change and Confirm actions. Explain what information will be used for.
3. **Confirmation** — Show the confirmed appointment and reference. Provide a way to view or cancel the booking. Communicate the result in text.
4. **Manage** — Show cancellation consequences before confirmation. Report the result and offer a route back to available times.

On narrow screens, stack the date groups and review content. Keep actions reachable with text enlarged. On wider screens, a review summary can sit beside the choices if reading and focus order remain clear.

## States and recovery

| State | Interface response | Next action |
| --- | --- | --- |
| Loading | Explain that availability is loading | Allow leaving the flow |
| No slots | Explain the selected range has no availability | Change the date range |
| Slot selected | Show the chosen date and time | Review or change |
| Confirming | Show pending feedback and prevent duplicate submission | Wait or leave with clear status |
| Slot unavailable | Explain that the slot is no longer available | Choose another slot |
| Outcome unknown | Explain that the result is being checked | Check booking status before retrying |
| Confirmed | Show the confirmed details | Manage or close |

The service must validate availability and record the reservation. A client timeout can leave the outcome unknown. Use a request identity and a status lookup or equivalent service contract to reconcile before retrying. Preserve entered information where safe.

## Accessibility and content

- Use named controls, visible focus and a logical keyboard order. Return focus to the invoking control after a dialog closes when appropriate.
- Announce important status changes without repeatedly interrupting the user. Keep errors next to the relevant field and explain the correction.
- Show dates, times and time zones in readable text. Use locale-aware formatting and verify ambiguous dates with users.
- Offer a text route for any conversational interaction. Avoid requiring precise gestures or timed responses.
- Collect only necessary information. Explain its purpose and review retention and access with the service team.

## Evaluation plan

Give participants realistic tasks without naming controls. Ask them to book a suitable time, change a choice, and recover when the selected slot becomes unavailable. Recruit relevant users and include varied devices and access needs. Obtain consent and agree on recording and retention before sessions.

Define independent success as selecting the intended slot, confirming once and correctly explaining the result without assistance. Record errors, assistance, abandonment and time separately. Check whether participants understand the time zone and cancellation route.

Review observations alongside task counts. Prioritize errors that create unwanted bookings. Test a revision with new participants when possible. A small qualitative study can reveal problems and mechanisms without estimating population rates.

## Handoff and open questions

Specify component states, content limits, responsive behavior and focus handling. Review the service contract for availability, duplicate requests and unknown outcomes. Verify the implemented flow with keyboard, screen readers, zoom and real devices.

Open questions include whether users need a calendar overview, how often time zones differ and how long a status check takes. These require evidence from the actual service and its users.

## Practice assessment

Sketch the four screens and annotate the focus order. Write a neutral test task for each recovery path. Explain which decision you would revise if participants repeatedly chose the wrong date. Compare your answer with the [learning guide](UI%20and%20UX%20Design%20Learning%20Guide.md) and record the evidence you would need.

Run `node --test assets/ui_ux_study/booking-model.test.cjs assets/ui_ux_study/booking-ui.test.cjs` from the workspace root. The tests cover state transitions, filtering, feedback and focus decisions using a simulated document. The booking service and lost response are simulated. Production needs server-side availability validation, durable request identities and status reconciliation. Test with real users and assistive technology before drawing usability conclusions.
