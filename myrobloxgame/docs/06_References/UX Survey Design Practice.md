# UX Survey Design Practice

## Start with a decision

For a fictional fishing game, ask whether players who sold fish understood the sale confirmation. Decide in advance what evidence would prompt a wording review. A survey can reveal reported perceptions. Observe a sale task to learn where players actually hesitate.

## Draft and pretest

1. Ask whether the player sold fish in the past seven days. Offer “Yes,” “No” and “I don’t remember.” Show the next question only after Yes.
2. Ask “Thinking about your most recent sale, how clear was the confirmation of the amount received?” Offer “Not at all clear,” “Slightly clear,” “Moderately clear,” “Very clear” and “Extremely clear.” Allow skipping.
3. Offer an optional text field asking what, if anything, was unclear. Avoid requesting personal information.
4. Explain the purpose, voluntary participation and how responses will be used. Set access and retention rules before collecting data. Check keyboard navigation, readable labels and screen-reader announcements.

Avoid leading wording such as “How helpful was our improved confirmation?” Split questions that ask about both speed and clarity. Ask a small set of relevant participants to explain each question in their own words. Revise ambiguous wording and repeat the pretest.

## Interpret carefully

Record who was invited, who responded, who qualified and who skipped each item. Recruitment and nonresponse can bias results even when every answer is complete. Avoid generalizing from volunteers to all players without evidence about coverage and differences between groups.

The [analysis exercise](../../../assets/ui_ux_study/research/survey.cjs) uses fictional counts. Of 20 invited, 12 respond. Two are ineligible, one skips the clarity item and nine rate it. Three rate it Very or Extremely clear. That is 3/9 among rated answers. Among the ten eligible respondents, the positive fraction ranges from 3/10 to 4/10 depending on the skipped answer. These bounds do not account for people who never responded.

Run `node assets/ui_ux_study/research/survey.cjs` from the workspace. Change the counts in a copy and explain the denominator for each result. The invitation response fraction is a simple count ratio and does not establish a standardized survey response rate.

Further reading comes from [AAPOR’s best practices](https://aapor.org/standards-and-ethics/best-practices/).
