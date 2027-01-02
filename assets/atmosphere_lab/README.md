# Coastal atmosphere comparison

An isolated, in-memory Edit preview in local Place1. No place was saved or published.

## Views

- [Clear](Clear.jpg) — bright daylight and relatively crisp island.
- [Coastal mist](CoastalMist.jpg) — softer island and horizon with a readable dock.
- [Rough storm](RoughStorm.jpg) — slate cloud cover and a warm marker against cool water.

The images are actual Studio Edit viewport captures. Native clouds and water can change between captures. All three use the same camera position and look target, geometry, clock time and exposure compensation.

## Source

Presets.luau contains the independent numeric looks. Scene.luau contains the scene builder and preset application function. These files are outside the production sync tree.

For a verified blank local Place1 Edit session, use the explicitly selected Studio MCP instance. Wrap each file in a function and call it to obtain the returned table. Call `lab.build()` once, then `lab.apply("Clear", presets.Clear)`. To switch looks, call `lab.apply("CoastalMist", presets.CoastalMist)` or `lab.apply("RoughStorm", presets.RoughStorm)` with the same returned tables. Each MCP execution can recreate the tables from the files. Do not rebuild an existing lab.

The original default baseplate and spawn are retained in ServerStorage/AtmosphereLabTemplate. The scene lives in Workspace/AtmosphereLab, with clouds under Terrain and a correction effect under Lighting. The builder also fills a bounded native water volume and changes lighting and water settings. This preview has no runtime controller or automatic restoration of the original environment.

## Review

The reference notes emphasize clear foregrounds, softened distant silhouettes and cool storm skies with warm local lights. The mist separates the island from the near dock. The storm shows cloud structure and a warm marker, although the sky remains fairly uniform near the horizon. The island is deliberately a simple angular depth marker. The water remains the native baseline throughout.

No rain particles, sunshower, gameplay, production integration, playtest, device testing or performance measurements were added. Visual approval remains with Felix. Reference observations came from the existing research notes; the linked clips were not independently replayed in this pass.
