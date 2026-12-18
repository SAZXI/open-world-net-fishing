# Collaborative Editing Practice

## Understand shared work

Two people planning a fishing trip need to know which plan is current, who changed it and how to recover their own work. Presence can suggest who is participating. It does not prove that a field is locked or that someone has seen a change.

The [shared trip prototype](../../../assets/ui_ux_study/collaboration.html) simulates two editors. Each has a draft based on a snapshot. The shared plan and change history show accepted updates. The example uses explicit saves and field versions.

## Explore the scenarios

1. Change Ari’s destination and Bo’s meeting time before saving either. Save both. Independent field changes are preserved.
2. Reset. Change the destination in both drafts. Save Ari’s draft, then Bo’s. The second save asks for review. Compare the current plan with the draft. Choose to keep the draft against the current plan, then save again, or discard and reload.
3. Change the same field again before undoing an earlier edit. The earlier editor cannot undo over the newer change. Undo of an unchanged field preserves unrelated changes.
4. Try undoing with an unsaved draft. Save or discard that draft first. Check that the interface explains the restriction.

## Design decisions

The model checks field versions on save and undo. Reopening a conflict for review does not write to the shared plan. If another editor changes the field again before saving, the version check detects another conflict.

For a real collaborative product, specify identity, authorization, versioning, presence expiry, offline behavior and the retention of activity records. Consider whether showing names or live presence is necessary and appropriate. Test simultaneous edits, delayed updates and permission changes. A real-time editor may need different merge strategies for text and structured fields.

The exercise uses local state and fictional identities. It does not implement networking, authentication or a production synchronization protocol. Test the conflict explanations and focus behavior with people using different input methods.
