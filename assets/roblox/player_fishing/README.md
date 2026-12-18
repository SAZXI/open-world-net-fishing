# Player fishing animation

The source of the pose library is `build_clips.cjs`. Run
`node assets/roblox/player_fishing/build_clips.cjs` from the workspace root
after changing poses. It regenerates the runtime library and the editable
Roblox model `PlayerFishingClips.rbxmx`.

The model contains R15 KeyframeSequences for NetIdle, Aim, Cast, SoakIdle,
Haul, Retrieve, SeatedIdle, SeatedCast and SeatedHaul. Import the model in
Studio to inspect the sequences in the Animation Editor. The model is a
local source artifact. The game uses the generated pose library directly.

The client layers poses onto the character's joints and follows the existing
NetVisualSync events. Cast windup occupies the first 0.2 seconds of the
existing 0.5 second cast. The net then flies for the remaining time. Haul
poses stretch to the server's haul duration. Seated playback leaves the
legs to the seat animation. Challenge timing feedback and haul weight
change the pose offsets cosmetically.

The editor review covered ready, release and pull poses from the front and
side using a temporary R15 rig. The review rig was removed. Live playback,
contact accuracy across avatar proportions and replication still need
review in a play session. No animation assets were published.
