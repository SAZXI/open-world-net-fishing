# Appointment Service Blueprint

This fictional blueprint extends the [appointment capstone](UI%20UX%20Capstone%20-%20Appointment%20Booking.md). It describes a proposed service and the responsibilities behind the interface. The [practice prototype](../../../assets/ui_ux_study/booking.html) simulates only the client experience.

## Journey and responsibilities

The example follows a person booking and managing a consultation. The line of interaction separates the person’s actions from the service’s response. The line of visibility separates the visible experience from backstage work.

| Layer | Find a time | Review and confirm | Resolve uncertainty | Manage booking |
| --- | --- | --- | --- | --- |
| Person | Compare dates and times | Check the chosen time and zone, then confirm once | Check status if the response is lost | Review cancellation consequences |
| Visible service | Show available slots and time zone | Show details and pending status | Explain the uncertainty and offer a status check | Show reference and cancellation result |
| Backstage | Query current availability | Validate the slot and atomically reserve it | Look up the original request identity | Authorize and record cancellation |
| Supporting systems | Staff schedules and availability rules | Reservation storage and duplicate-request protection | Status records and monitoring | Scheduling system and support tools |
| Evidence to gather | Can people identify the intended date? | Can people explain what they confirmed? | Can people avoid a duplicate booking? | Can people distinguish kept from canceled? |

## Failure paths and ownership

| Failure | Visible response | Proposed owner and next action |
| --- | --- | --- |
| Availability cannot load | Explain that times could not be loaded and offer retry or exit | Service engineering checks availability health; support receives an incident route |
| Another person takes the slot | Explain the slot is unavailable and retain safe context | Scheduling service rejects the reservation atomically and returns fresh availability |
| Confirmation response is lost | Explain that the result is unknown and offer a status check | Reservation service reconciles the original request identity before any new attempt |
| Status check also fails | Keep the result unknown and provide a safe support route | Support can locate the request using an authorized reference and escalate unresolved cases |
| Cancellation fails | Keep the existing booking visible and explain the failure or uncertainty | Reservation service checks the recorded state before retrying cancellation |

These are proposed responsibilities. Confirm ownership, escalation hours and support access with the people operating the service. Avoid exposing private booking information in logs or support references.

## Continue across channels

Suppose a person loses the confirmation response and cannot complete the status check. Offer a support route with an opaque request reference and a plain explanation of what is known. The reference locates the request after appropriate identity verification. It does not grant access to the booking.

| Stage | Person sees or does | Service responsibility |
| --- | --- | --- |
| Digital status check fails | Sees that the outcome remains unknown and can choose support | Preserve the original request identity and avoid presenting another confirmation as safe |
| Support contact | Gives the reference through an available channel and completes the required verification | Support retrieves the authorized record and sees the prior check outcome |
| Resolution | Receives the confirmed details, a definite rejection or an escalation reference | Scheduling resolves the original request. Support records the outcome and explains the next step |
| Return later | Can find the same booking or unresolved case | The service keeps status consistent across channels and defines ownership outside support hours |

Use the same meaning for pending, confirmed and rejected in every channel. A phone conversation may need different wording and pacing from a screen. Test whether people can explain the result in both settings and whether they have to repeat information unnecessarily. Include people who cannot use the digital status page.

The [UK Government Design Principles](https://www.gov.uk/guidance/government-design-principles) were reviewed on 18 December 2026. Their guidance on services and consistency emphasizes the whole journey and shared patterns that can adapt to context. The principles also call for considering environmental impact across the service lifecycle. Measure resource use across channels before making quantified impact claims.

## Measure and review

Define an independent booking as a person confirming the intended slot once and correctly identifying the result without help. Track unavailable slots, unknown outcomes, duplicate reservations and cancellation failures separately. Use aggregate operational counts where possible and agree on access and retention before collecting records.

Walk the blueprint with design, scheduling, engineering and support. Ask who owns each failure and what happens outside support hours. Test the visible recovery with participants, then verify the backstage guarantees in an integrated service test. The browser prototype cannot establish those guarantees.

## Practice

Trace a lost confirmation through every layer. Describe what the person sees if the status lookup fails twice. Specify which record prevents a duplicate reservation and what support needs to help. Review the proposal with the service owner before turning it into a production contract.
