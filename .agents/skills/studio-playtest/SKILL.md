---
name: studio-playtest
description: >-
  Use this skill when verifying Luau scripts, UI changes, gameplay systems, or
  world edits inside Roblox Studio using the Roblox_Studio MCP tools.
---

# Studio Playtest Verification

Follow this workflow whenever testing changes live in Roblox Studio.

## Steps

1. **Identify the Studio session**
   - Call `list_roblox_studios` to retrieve `studio_id`.
   - Call `get_studio_state` with `studio_id` to check whether Studio is in Edit or Play mode.
2. **Start Play Solo**
   - Call `start_stop_play` with `is_start: true` and `studio_id`.
3. **Exercise the target behavior**
   - Drive gameplay as needed using `character_navigation`, `user_keyboard_input`, `user_mouse_input`, or targeted read/inspection checks via `execute_luau`.
   - Confirm any synced edits from `src/` are active rather than editing synced scripts directly inside Studio.
4. **Inspect console output**
   - Call `get_console_output` with `studio_id` and check for Luau runtime errors, infinite `WaitForChild` yield warnings, or assertion failures.
5. **Capture visual verification**
   - Call `screen_capture` (with a unique `capture_id`, plus optional `camera_position` and `look_at_position`) to verify UI, world placement, or VFX.
   - Use `video_capture` only when evaluating motion, animation smoothness, or timing issues that stills cannot show.
6. **Clean up and exit Play mode**
   - Always call `start_stop_play` with `is_start: false` and `studio_id` before concluding the task.
   - Never call `save_place` unless the user explicitly instructed you to save the place file.
