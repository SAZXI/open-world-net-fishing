---
title: Sound Effects Learning Reference
status: reference
area: references
updated: 2026-12-19
tags: [audio, sfx, roblox, sound-design]
---

# Sound Effects Learning Reference

Sound effects communicate actions, materials, distance and changes in game state. This reference covers the craft, production process and Roblox playback options, with study ideas for Fishnett. The examples are design proposals, not implemented features.

## Listen and describe

For each sound, identify its trigger, source, intended listener and importance. Listen for its attack (how it begins), body (the main texture) and decay (how it ends). Describe pitch, loudness, brightness, roughness, rhythm and perceived distance. Compare it in isolation and against music, ambience and other effects. A useful sound conveys its purpose at normal gameplay volume.

Use layers when one recording cannot communicate the event. A water impact might combine a short transient, a broad splash and a few trailing droplets. Align the main transient with the visible impact. Offset the quieter details to suggest movement and decay. Mute each layer in turn and remove layers that add little.

## Sound design fundamentals

- **Frequency and timbre** shape identity. Low frequencies suggest weight, midrange carries much of the detail on small speakers, and high frequencies can convey brightness or texture. Listen for harshness and masking.
- **Amplitude** affects perceived loudness alongside frequency and duration. Peak level alone does not tell you how loud a clip feels. Leave headroom for overlapping sounds.
- **Pitch and time** can change apparent size and speed. Small variations help repeated sounds feel natural. Excessive variation can obscure a recognizable cue. Playback speed can change both pitch and duration, while a pitch shifter can change pitch independently.
- **Envelope and rhythm** define timing. A quick attack reads as an impact. A longer swell can signal anticipation. Fade tails naturally and avoid abrupt cuts that click.
- **Space** includes direction, distance and reflections. Nearby sources usually sound clearer. Reverb can suggest an enclosed space. Check mono playback and listen on speakers as well as headphones.
- **Variation** works best within a sound family. Record several takes or prepare a small set of alternates. Avoid immediate repeats and keep important signals consistent.

## Production workflow

1. Write a brief with the trigger, material, duration, priority, listening distance and repetition rate.
2. Record original material with permission or select properly licensed assets. Capture several takes and room tone. Keep source files and license records.
3. In an editor such as Audacity or Reaper, trim and clean the recording. Use short fades where needed. Avoid aggressive noise reduction that introduces artifacts.
4. Layer and shape the sound. Use EQ to make space, compression for excessive dynamics and reverb only when the space calls for it. Compare at matched loudness.
5. Export a clean master and a delivery copy. Check for clipping, clicks, silence at the start and excessive tail. For loops, align the end and start and audition many repetitions.
6. Import or select a permitted Roblox asset, test it in the target experience and record its ID, owner, permissions and intended use.
7. Test in context. Listen during rapid repeats, quiet moments and crowded scenes. Revise based on what players can actually hear.

Roblox currently lists single-stream MP3, OGG, WAV and FLAC imports under 20 MB and 7 minutes, at up to 48 kHz, with supported channel layouts described in its asset guide. Verify the guide before uploading because limits can change. Private audio may require explicit experience permissions. Use mono as a starting point for point sources and evaluate stereo for non-positional music or ambience.

## Roblox playback

Roblox recommends the modular audio API for new work. Existing Sound, SoundGroup and SoundEffect objects can still be maintained. Check the current API references before implementation.

| Purpose | Routing |
| --- | --- |
| Non-positional UI or music | AudioPlayer → Wire → AudioDeviceOutput |
| Positional world sound | AudioPlayer → Wire → AudioEmitter, with AudioListener → Wire → AudioDeviceOutput |
| Processing | Insert compatible audio effects into the wire path before the destination |

An AudioPlayer loads an asset and controls playback. An AudioEmitter's world position and distance attenuation determine how a listener hears it. Configure a listener through SoundService or explicitly, and avoid duplicate output paths. Inspect the official guides for current property names and setup details.

The current AudioPlayer reference uses Asset for the content ID and IsReady to report whether the asset is buffered. Use Play and Stop for runtime control. AudioEmitter exposes DistanceAttenuationMode and DistanceAttenuationBounds for presets. Custom curves use SetDistanceAttenuation. The DistanceAttenuation property itself is internal. Confirm listener routing and asset permissions in the target experience.

AudioEqualizer shapes frequency ranges. AudioCompressor reduces dynamic range and can support ducking. AudioReverb adds reflections. AudioEcho repeats delayed sound. AudioPitchShifter changes pitch. AudioFader controls level, and AudioAnalyzer helps inspect level and frequency content. Effect order affects the result.

For responsive private feedback, play locally. For sounds other players should hear, derive events from validated gameplay state and send only the information needed for nearby clients to render them. Keep currency, catches and inventory authoritative on the server. Avoid sending a remote each frame.

## Mixing and runtime

Choose a priority for each sound family. Keep essential gameplay cues clear over ambience and music. Use separate volume controls for music, effects and ambience. Consider muting or lowering repetitive UI sounds and provide visual equivalents for essential audio cues.

Bound simultaneous voices per family. Rate-limit rapid triggers, stop stale loops and release instances and connections when their owner disappears. Preload a small set of frequent assets where appropriate, and handle unavailable assets without blocking gameplay. Measure loading, memory and CPU on lower-end devices. Test with multiple nearby players and streamed-out objects.

For positional sounds, test near, mid and far distances, camera movement and sound behind the listener. A long audible radius can make many sources compete. For continuous ambience, crossfade zones and stagger loop starts to reduce obvious repetition. Test quiet and loud device volume settings.

### Debugging playback

| Symptom | Check |
| --- | --- |
| Silent asset | Ownership and experience permissions, moderation, loading status, output wiring and gain |
| UI cue changes with distance | Check whether it is routed through a world emitter |
| World cue is everywhere | Check emitter placement, listener location, attenuation bounds and duplicate output paths |
| Repeated clicks or pops | Inspect clip boundaries, abrupt gain changes, and loop seams |
| Catch cue is lost | Mute competing layers to find masking, then adjust balance or timing |
| Sound doubles | Check local prediction, server confirmation and duplicate subscriptions |
| Loop continues after leaving | Check state exit, character cleanup, streaming and connection lifetime |

Preload only critical assets when their first-use delay matters. Handle failures and keep the game responsive. Studio's audio visualization and activity monitor can help inspect sources. Test with the intended experience permissions and on actual target devices.

## Fishnett study palette

| Moment | Suggested sound | Playback |
| --- | --- | --- |
| Cast windup | Short cloth and rope movement, rising gently | Local feedback, with a spatial version for observers if needed |
| Net release | Air movement with a brief rope snap | Spatial near the net |
| Water entry | Broad splash, low body and trailing droplets | Spatial at the contact point |
| Retrieval | Soft rope tension and intermittent water drips | Controlled loop or spaced events while retrieving |
| Catch reveal | Brief tonal accent with a distinct rarity variation | Local, reserved for confirmed catches |
| Sale confirmation | Short, clear confirmation tone | Local after server confirmation |
| Shore ambience | Water wash, wind and occasional distant birds | Layered positional zones or local ambience |
| Boat movement | Hull creak, wake and motor or rowing texture as appropriate | Spatial, driven by movement state |
| UI navigation | Quiet select, stronger confirm, distinct error | Local and rate-limited |

These are starting points for listening tests. Keep the main cast and splash readable, and avoid continuously sounding every visual particle. Coordinate sound with actual contact and state changes.

## Practice and evaluation

1. Make three water impacts from the same source for a small splash, normal cast and large catch. Compare their apparent size at matched listening levels.
2. Build a short rope release from two or three layers. Scrub against the cast animation and adjust the transient.
3. Create a seamless shore loop. Listen for seams and repetition over several minutes.
4. Mix a catch cue against the shore loop and UI sounds. Test on headphones, phone speakers and with mono output.
5. Trigger several casts together. Check for clipping, masking, excessive voice counts and orphaned loops.
6. Record the asset permissions, device, listening conditions and unresolved issues. Confirm playback in Studio and in the intended published experience when authorized.

## Audio engineering notes

Digital audio samples a waveform at a fixed rate. At 48 kHz there are 48,000 samples per second per channel. The Nyquist frequency is half the sample rate. Bit depth determines the number of amplitude levels in integer PCM. A 16-bit WAV is a useful delivery format for these studies. Keep higher-resolution masters when recording and editing.

For amplitude ratios, the change in decibels is 20 log10(new amplitude / reference amplitude). In digital files, 0 dBFS denotes full scale. A peak of 0.5 is approximately -6 dBFS. RMS estimates average signal energy over a window. Integrated loudness in LUFS uses a perceptual weighting and gating procedure and is not interchangeable with RMS. True peaks can exceed sample peaks after reconstruction. Leave headroom and audition the final mix.

When two sounds overlap, their sample values add. Two identical in-phase signals can increase amplitude by about 6 dB. Uncorrelated signals of equal power increase average power by about 3 dB. The result depends on timing and correlation. A limiter can catch peaks, while a well-balanced mix reduces the need for heavy limiting.

### Recording and synthesis

Foley recreates actions using physical materials. Record water pours, cloth movement and rope handling at a safe level in a quiet space. Capture several distances and takes. A field recording carries the acoustic character of its location. Note wind, handling noise and background voices before choosing a take. Obtain permission when recording people or private locations.

Subtractive synthesis shapes noise or oscillators with filters and envelopes. A low-pass filter reduces high frequencies above its cutoff. Band-pass filtering isolates a frequency region. A transient plus filtered noise can suggest an impact. Tonal oscillators can give UI cues a consistent musical identity. Vary the filter or pitch over time to suggest movement.

Granular and layered editing can turn short recordings into longer textures. Listen for repeated grains and clicks. For loops, check the transition in a repeated sequence and compare the ambience on both sides of the seam. A small boundary sample difference alone cannot prove a seamless loop.

### Perception and space

Masking occurs when one sound makes another harder to hear, especially in overlapping frequency ranges. Lower competing layers or adjust their timing and frequency balance. Compare at matched perceived levels.

Distance changes level and often the balance of frequencies and reflections. A point source gives direction cues, while broad ambience may need several sources or non-positional playback. Camera and character listener positions can differ substantially in third-person views. Test both close and wide camera distances. Treat underwater filtering as an artistic choice and preserve critical cues.

### Interactive behavior

Separate the event time from the audio asset duration. Trigger a cast release on the release moment and a splash at contact. For prediction, suppress duplicate confirmation sounds when the server response arrives. Skip expired transient cues after a long delay. Stop or fade continuous sounds when a state ends. Test cancellation, respawn, disconnect and streaming removal.

Group sounds by purpose and priority. When a voice limit is reached, prefer important nearby cues and fade or drop low-priority ambience. Randomize within tested bounds and avoid immediately repeating the same take. Never let client audio playback award a catch or change inventory.

## Offline study lab

The [study assets](../../../assets/sfx_study/) contain original procedural examples, a layer mixer and a reproducible generator. They are synthetic sketches for learning and need listening review before production use.

From the workspace root, run `node assets/sfx_study/generate.mjs` to regenerate the WAV files, then `node assets/sfx_study/check.mjs` to inspect their format and signal levels. Run `node assets/sfx_study/serve.mjs` and open the local address printed in the terminal to use the mixer. Stop the server with Ctrl+C.

Compare the three water sizes at similar perceived levels. In Water layers, mute impact, body and droplets in turn. Compare the UI cues and catch reveal, then loop the shore wash. Change playback rate to hear the combined pitch and duration change. The lab uses a local browser audio graph and does not verify Roblox playback.

The checker validates PCM format, non-silence and sample clipping, and reports peak, RMS and boundary step. It cannot judge sound quality, perceptual loudness or whether a loop is inaudible. Test those by listening on multiple devices.

## Sources

- [Roblox Audio overview](https://create.roblox.com/docs/audio)
- [Audio assets and import requirements](https://create.roblox.com/docs/audio/assets)
- [Audio objects](https://create.roblox.com/docs/audio/objects)
- [Audio effects](https://create.roblox.com/docs/audio/effects)
- [AudioPlayer API](https://create.roblox.com/docs/reference/engine/classes/AudioPlayer)
- [AudioEmitter API](https://create.roblox.com/docs/reference/engine/classes/AudioEmitter)
- [Asset privacy and permissions](https://create.roblox.com/docs/projects/assets/privacy)
- [Add 2D audio](https://create.roblox.com/docs/tutorials/use-case-tutorials/audio/add-2D-audio)
- [Add 3D audio](https://create.roblox.com/docs/tutorials/use-case-tutorials/audio/add-3D-audio)
- [Creating Perfect Audio Loops](https://devforum.roblox.com/t/creating-perfect-audio-loops/2849057)
