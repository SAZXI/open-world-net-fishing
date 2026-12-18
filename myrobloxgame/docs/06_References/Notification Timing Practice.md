# Notification Timing Practice

## Classify the interruption

Ask what the person needs to know, when it matters and whether they must act. A routine confirmation can be brief. An unresolved action needs a durable route back to the task. An urgent message needs timely attention and a way to understand or resolve the issue.

For the fishing game, a sale confirmation, a full bag and an uncertain sale outcome have different consequences. Test whether each message belongs near the action, in a status area or in a history. Avoid moving keyboard or controller focus for routine updates.

## Source review

The [boat UI controller](../../../src/StarterPlayer/StarterPlayerScripts/Boats/BoatUiController.luau) writes messages into one toast label and sets its expiry to three seconds after each call. A later call can replace the previous text. This source behavior suggests a risk when events arrive close together. It does not establish how often players miss feedback in play.

Review the sequence of course start, manual takeover and arrival. Check what remains visible in the course panel after a toast expires. Observe whether players understand the current mode and destination without relying on the transient message.

## Explore a scheduling policy

Run `node assets/ui_ux_study/research/notification-study.cjs`. The example uses fictional events and a virtual clock. Routine and action messages can expire from the banner while remaining in history. An urgent event can preempt a transient banner. During a modal, urgent information is available inline and queued for the banner afterward.

The timing values are study choices. Change the sequence and discuss which events should be grouped, deduplicated or resolved. The model does not implement visual layout, screen-reader announcements or a production notification service.

## Test with people

Create a task with two messages arriving close together. Record which messages participants notice, what they understand and whether they can recover later. Check focus and obstruction while dialogs are open. Test with assistive technology and reduced motion. Review message history retention and avoid exposing sensitive details.
