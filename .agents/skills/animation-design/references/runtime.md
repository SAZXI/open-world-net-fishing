# Roblox and procedural runtime

## Track playback

- Inspect the target rig hierarchy, Animator, loaded asset access and competing tracks. Use current Roblox documentation for joint types, evaluation phases and replication rules.
- Set intentional priority, weight, speed, looping and fade times. Test transitions while another track is active. For local Studio tests, temporary clip IDs have limited scope.
- Marker callbacks suit cosmetic cues. Validate gameplay actions, cooldowns and rewards on the server independently. Account for speed changes, loops, seeking and interruption.
- `Stopped` can fire while a track still influences the pose during its fade. Use `Ended` when cleanup must wait for the influence to finish. Disconnect listeners and release tracks with their owning session.
- Verify player and NPC playback with the intended ownership and multiple clients when replication matters. A local preview cannot establish published asset permissions or replication.

## Procedural motion

- Define the baseline pose and coordinate space. Compose offsets onto a freshly evaluated pose at the appropriate phase. Check joint type and current engine guidance before writing transforms.
- Keep phase continuous across frame rates, distance changes and interruptions. Use time-based integration and bounded offsets. Smooth transitions using velocity where needed.
- For locomotion, reconcile actual displacement with planted contacts. Clamp reach and respect joint limits. Release or reposition infeasible locks.
- Separate authoritative simulation and event timing from visual interpolation. Reconcile predicted visuals after correction. Clean up connections and session state on character or player removal.
- Profile active tracks, skinning, effects and script work on target devices. Use distance-based update rates with hysteresis and preserve phase when resuming.

## Avoid

- Accumulating offsets onto last frame's output, competing writers on the same joint, and assuming every rig uses the same joint class.
- Binding rewards or damage directly to client animation markers. Trusting client timestamps or asset IDs without validation.
- Treating `Stopped` as proof of zero influence, or assuming a seek fires all skipped markers.
- Saving or publishing the place, uploading animation assets, or modifying synced Studio scripts without the appropriate authorization.

## Verification

Check idle and action overlap, loop seams, interruption, speed changes and marker ordering. Inspect the actual Studio result and console when authorized. Record whether tests used temporary clips, published assets, one client or multiple clients. Follow the workspace rules for disk Luau and place saving.
