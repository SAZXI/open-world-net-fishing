# UI/UX Competency Practice

Use this practice assessment alongside the [learning guide](UI%20and%20UX%20Design%20Learning%20Guide.md). The scenarios and evidence are fictional. The worked answers show one defensible approach. Other answers can be valid when supported by evidence.

## 1. Discover the problem

**Scenario** A community library’s website receives complaints that people reserve the wrong pickup branch. The team proposes a larger Reserve button.

**Practice** Identify the user goal, assumptions, research questions and a neutral task.

**Worked answer** The goal is to reserve a book at a reachable branch. The cause is unknown. People may overlook the branch, misunderstand the default or change their plans. Observe people reserving a book for a specified pickup location without naming controls. Ask what they expected the branch setting to mean. Record the chosen branch, assistance and the participant’s explanation.

## 2. Structure and visualize

**Practice** Sketch search, book details, branch selection, review and confirmation. Annotate visual hierarchy, content and alternatives for a small screen.

**Worked answer** Show availability and branch beside each reservation option. On review, group the title, pickup branch and pickup deadline. Provide a Change branch action and a clearly labeled Confirm reservation button. Stack the content at narrow widths and let the page scroll. Compare with a branch-first search for people who prioritize location.

## 3. Design interaction and recovery

**Practice** Describe loading, no availability, confirmation pending, success, rejected and unknown outcomes. Include keyboard focus.

**Worked answer** Explain loading and allow leaving. For no availability, offer another branch or a hold queue if the service supports one. Preserve the chosen book when availability changes. Prevent duplicate submissions while pending. If the response is lost, check the reservation status using the same request identity before retrying. Move focus to the review heading on entering review and return to the invoking control when closing a dialog.

## 4. Evaluate inclusion and delivery

**Practice** Review the flow for keyboard use, screen readers, text enlargement, language changes and informed choice. Specify a component handoff.

**Worked answer** Use labeled native controls and visible focus. Announce meaningful status changes and associate errors with their fields. Check long branch names and localized dates at enlarged text sizes. Show the pickup branch before confirmation. Specify button states, labels, focus behavior and loading and error examples. Verify behavior with assistive technology and participants with relevant access needs.

## 5. Decide what to change

**Scenario** In six fictional sessions, three people reserved independently, two needed help and one selected the wrong branch. The team wants to ship a new default branch immediately.

**Practice** Separate evidence from hypotheses and propose an evaluation.

**Worked answer** The sessions reveal a possible branch-selection problem. They do not establish its prevalence or the cause. Review the observed paths and ask what each person expected. Compare a visible branch review with a branch-first flow using the same task. Define independent success as the correct branch confirmed once without help. Record errors, assistance and abandonment. Check whether the change introduces confusion for returning users.

## Review your answers

For each exercise, check whether you identified the user’s goal, stated assumptions, considered an alternative and described a way to test the decision. Review the complete flow for accessibility and recovery. Ask a reviewer to challenge the weakest assumption. Revise the design and explain what evidence would change your choice.

These exercises support self-review. They do not establish professional proficiency or replace research with real users.
