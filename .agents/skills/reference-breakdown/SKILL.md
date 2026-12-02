---
name: reference-breakdown
description: >-
  Use this skill whenever the user shares a reference image, video, link, or
  Roblox game example to analyze and document in myrobloxgame/docs/06_References/.
---

# Reference Breakdown

Document external game, UI, or visual references in Obsidian so insights feed directly into system design.

## Steps

1. **Create the reference note**
   - Save a new Markdown file at `myrobloxgame/docs/06_References/<Descriptive_Name>.md`.
   - Include standard Obsidian frontmatter:
     ```yaml
     ---
     title: <Descriptive Title>
     status: reference
     area: references
     updated: YYYY-MM-DD
     ---
     ```
2. **Analyze how it works in Roblox**
   - Break down the reference under clear headings:
     - **Source / Overview** (link or description of the reference)
     - **Mechanics** (core loop, inputs, server/client feel)
     - **UI & Feedback** (HUD layout, VFX, SFX, readability)
     - **World & Layout** (sightlines, spacing, landmarking)
     - **Visual Style / Feel** (palette, lighting, silhouette clarity)
3. **Add "Takeaways for My Game"**
   - Write concrete, actionable takeaways tailored to the Open-World Net Fishing game (cozy tone, Easy vs Challenge casting, net/boat progression, showcase UI).
4. **Link to related GDD notes**
   - Add `[[Wikilinks]]` connecting the note to relevant pages in `02_Systems/` and `03_World/`.
