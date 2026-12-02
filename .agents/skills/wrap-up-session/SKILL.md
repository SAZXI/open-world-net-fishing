---
name: wrap-up-session
description: >-
  Use this skill when the user says "wrap up session" or asks to close out a
  development session, update the Sprint Board, and log bugs or next steps.
---

# Wrap Up Session

Summarize session progress and update the Obsidian production tracking notes cleanly.

## Steps

1. **Review workspace changes**
   - Run `git status` and `git diff --stat` (and inspect recent commits if relevant) to see all files created or modified during the session.
2. **Read the current Sprint Board**
   - Read `myrobloxgame/docs/05_Production/Sprint Board.md`.
3. **Update `Sprint Board.md`**
   - Move completed tasks to `## Done` as `- [x] ...`.
   - Update `## In Progress` to reflect active work.
   - Add newly discovered bugs, follow-ups, or next tasks to `## Backlog` with `[[Wikilinks]]` to related notes.
   - Preserve the `kanban-plugin: board` YAML frontmatter and the trailing `%% kanban:settings ... %%` block verbatim.
4. **Check technical & system docs for drift**
   - Verify whether `myrobloxgame/docs/04_Tech/RemoteEvent Contracts.md` or any `myrobloxgame/docs/02_Systems/` notes need updates for code changes made this session.
5. **Report to the user**
   - Provide a concise summary of what shipped, any open bugs or blockers, and the recommended next task.
