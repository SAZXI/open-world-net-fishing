# Privacy Settings Practice

## Map the data before designing controls

This fictional game offers optional usage analytics and crash diagnostics. The exercise collects no real data. Before implementation, identify the purpose, fields, recipients, retention, access and deletion process for each data flow. Review applicable platform rules and privacy obligations with the responsible specialists.

| Purpose | Example data to evaluate | Design decision |
| --- | --- | --- |
| Usage analytics | Aggregated feature interaction counts | Explain the purpose and offer a separate optional choice. Avoid collecting raw identifiers unless justified. |
| Diagnostics | Crash context and device information | Explain what can be included and remove sensitive content. Establish a retention period and restricted access. |
| Essential operation | State needed to provide gameplay | Explain necessary processing and distinguish it from optional sharing. Assess the appropriate legal basis separately. |

The example fields are proposals. Check the actual collection pipeline, third-party recipients and deletion capabilities before writing promises into the interface.

## Explore the flow

Open the [privacy settings prototype](../../../assets/ui_ux_study/privacy.html). Both optional choices start off. Enable one and save. Under Simulation controls, deliver a success or a lost response. Check the status before assuming the save completed.

Turn an enabled purpose off. The model immediately pauses local collection for that purpose. While saving or reconciling an uncertain outcome, it pauses all optional local collection. A confirmed opt-in can enable collection again. A lost request can leave the simulated server with the previous preference. Check status or retry the same save.

## Review the full lifecycle

1. Test that declining optional sharing leaves essential tasks available. Give choices comparable prominence and explain each purpose in plain language.
2. Verify collection gates in the client and server, including startup, offline use, retries and changes made on another device. Decide how a revocation reaches every collector and how failures are escalated.
3. Explain any limits on stopping future collection and on deleting previously collected data. Provide a separate route for applicable access or deletion requests.
4. Test whether people can find the settings, explain each purpose and reverse a choice. Include keyboard, touch and assistive technology.

The prototype models a single client and a simulated authoritative receipt lookup. It omits real storage, concurrent devices, retention and deletion. Those require separate system design and verification. The example does not establish legal compliance.

Further reading comes from the [W3C Privacy Principles](https://www.w3.org/TR/privacy-principles/).
