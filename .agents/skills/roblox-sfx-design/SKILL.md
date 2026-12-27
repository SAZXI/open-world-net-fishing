---
name: roblox-sfx-design
description: >-
  Design, critique, prototype and implement sound effects for Fishnett and Roblox
  games. Use for fishing sounds, UI feedback, environmental ambience, spatial
  audio, sound layering, mixing, audio asset selection and runtime SFX tuning.
---

# Roblox sound effects design

Create sound that makes the action, material and importance of an event audible. Preserve the requested gameplay and visual direction. Match the scope of the request, from a design review to an authorized implementation.

## Start

1. Read workspace guidance and inspect the relevant scripts, existing audio assets and event timing. Disk owns synced Luau.
2. For Fishnett, consult the [Sound Effects Learning Reference](../../../myrobloxgame/docs/06_References/Sound%20Effects%20Learning%20Reference.md) for craft, Roblox routing and fishing examples. Use the [study lab](../../../assets/sfx_study/) for synthetic comparisons when useful.
3. Identify the event, listener, source position, priority, repetition rate and state that ends the sound. Determine whether feedback is private, shared in the world or continuous.
4. For Roblox implementation, check current official audio documentation and API guidance. Confirm asset ownership, permissions and playback routing in the target experience.

## Design and mix

- Describe attack, body and decay. Align the main transient with visible contact or release. Add quieter texture and tails only when they clarify the action.
- Establish recognizable sound families for material and state. Vary takes, pitch and timing within tested bounds. Avoid immediate repeats and excessive variation of important cues.
- Balance in the full scene. Give critical cues room over music and ambience, check masking and leave headroom for overlapping events. Compare alternatives at similar perceived loudness.
- Use positional audio for world sources and non-positional audio for private UI feedback. Tune distance attenuation against the actual camera and listener position.
- Keep essential information available visually. Consider separate volume controls for effects, ambience and music.

## Implement when requested

- Prefer the current modular audio API for new work. Check AudioPlayer.Asset, Wire routing, AudioEmitter attenuation and AudioListener output against the current references. Preserve working Sound-based systems unless migration is requested or necessary.
- Trigger from the relevant state transition. Prevent duplicate predicted and confirmed cues. Keep gameplay outcomes and inventory mutations server-authoritative.
- Bound simultaneous voices and rapid triggers. Stop or fade loops on state exit, respawn and removal. Clean up instances and connections. Handle unavailable assets without blocking gameplay.
- Use licensed or original audio and verify experience permissions. Do not upload or publish assets without authorization. Follow the workspace remote-contract rules if changing a payload.

## Verify

- Listen in context at normal and rapid repetition rates, with competing sounds and nearby players. Check near and far positions, loop seams and low-end speakers.
- Inspect loading failures, clipping, masking, duplicate playback and orphaned loops. Test relevant Studio and device behavior when available. Report which checks were actually performed.
- Never save the Studio place without an explicit request.

## Resources

- [Sound Effects Learning Reference](../../../myrobloxgame/docs/06_References/Sound%20Effects%20Learning%20Reference.md) for production techniques, debugging and sources.
- [Study lab](../../../assets/sfx_study/) for original WAV examples, a layer mixer and signal checks. Run its generator, checker or local server as documented in the reference.
- [Roblox audio objects](https://create.roblox.com/docs/audio/objects) and [audio effects](https://create.roblox.com/docs/audio/effects) for current routing and processing guidance.
