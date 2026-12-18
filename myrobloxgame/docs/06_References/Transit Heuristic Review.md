# Transit Heuristic Review

This inspection applies [Jakob Nielsen’s 10 Usability Heuristics](https://www.nngroup.com/articles/ten-usability-heuristics/) to the [transit prototype](../../../assets/ui_ux_study/transit-study.html). Nielsen Norman Group lists the article as last reviewed in January 2024. The observations come from source inspection and automated fixture checks. No participant study or rendered accessibility review was performed.

| Heuristic | Observation and design decision |
| --- | --- |
| Visibility of system status | The result status distinguishes live, stale and unavailable feeds. Check whether travelers notice the warning before choosing. |
| Match with the real world | Departure and arrival use local times in the fictional same-day case. Real journeys need clear dates and zones. |
| User control and freedom | Travelers can change preferences and search again. Consider preserving choices when leaving and returning to the planner. |
| Consistency and standards | Results use the same time and access labels. Review wording against local transit conventions. |
| Error prevention | The model excludes a connection with insufficient transfer time. It shows one minute available against five required. Verify real walking and transfer assumptions. |
| Recognition rather than recall | Each result repeats access and transfer information. Check whether the exclusion explanation is discoverable when needed. |
| Flexibility and efficiency | Travelers can sort by arrival or transfers. Observe whether these options support common and uncommon journeys. |
| Aesthetic and minimalist design | Excluded routes sit in a disclosure to keep results focused. When no routes remain, test whether this placement hides useful recovery information. |
| Recognize, diagnose and recover from errors | An empty result suggests an earlier departure if possible or reviewing exclusions. Check that travelers can retain necessary access requirements. |
| Help and documentation | The access note explains limits of listings. Test whether people can find a trustworthy source for current station conditions. |

## Priorities

First investigate whether travelers mistake scheduled times for live estimates or assume listed access guarantees a working lift. These errors could affect a journey. Next test whether the collapsed exclusions are discoverable when no result remains. These priorities reflect potential consequences. Actual frequency and severity remain unknown.

## Follow-up

Have reviewers inspect the same tasks independently, then compare findings and evidence. Observe travelers selecting a disrupted journey and explaining access uncertainty. Record independent completion, assistance and incorrect assumptions. Revise the design and repeat the tasks with relevant users.
