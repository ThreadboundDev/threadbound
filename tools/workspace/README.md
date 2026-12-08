# Threadbound Workspace

A local Windows workspace for picking up the current Threadbound task,
opening working files, reviewing image revisions, and passing the results
to a Codex or Freebuff chat.

## Open the workspace

From the Threadbound checkout containing these files, run this with the
Windows PowerShell included with Windows.

```powershell
powershell.exe -NoProfile -STA -ExecutionPolicy RemoteSigned -File .\tools\workspace\Start-Workspace.ps1
```

If the workspace is in a separate checkout, pass the live Threadbound project
with `-ProjectRoot 'C:\path\to\threadbound'`. The launcher also recognizes a
Threadbound project in a parent directory, including a sparse checkout nested
under its `LocalOnly` folder. The command's execution policy applies to that
process. The local state defaults to
`LocalOnly/ThreadboundWorkspace/` in the selected project.

## Resume a task

- **Review** reopens the last selected card, step, and candidate. Start on
  **Demo 2.0 baseline** for the saved D2-01 evidence. The project worklist owns
  priority and completion. An approval on a playtest image records image feedback.
- **Files & links** has the documentation index, actual demo credits resource,
  active Chamber Krita paint, shared Blender fitting, Godot scene and prior
  reports. Expand the file tree and use **Pin to links** to keep a file or folder
  handy. Images and common text formats preview inside the window. The asset
  launchers use Windows file associations for Krita and Blender.
- **Chats & runs** prepares a handoff with the current card, decisions,
  filenames and the latest Godot result for that card. **Open Codex** and **Open Freebuff**
  launch those apps from the Windows Start menu. Use **Copy for Codex** or
  **Copy for Freebuff**, then paste the prepared text into the intended chat.
  The Freebuff handoff asks for a read-only audit with evidence and a next
  check. Both handoffs are also saved as Markdown under the local state folder.

## Review a sprite

1. Create a **New sprite review**, or explore the Eave Runner example.
2. Use **Add images** to reference PNG, JPEG, GIF or BMP files inside the
   selected project. Pick a candidate to see it over a checkerboard. GIFs
   display a still in the workspace and can be opened externally for playback.
3. Add your feedback and select **Request changes**, **Save note**, or
   **Approve**. Use **Next step** to move from concept to sprite to Godot test
   to final acceptance. Each sprite stage can advance after its predecessor
   has a valid approval. A changed image or changed upstream approval requires
   a fresh decision.
4. For the Godot step, attach a capture from the relevant isolated test scene.
   Record the exact scene and revision in the note. Follow AGENTS.md and the
   project approval process for any protected implementation.

The starter steps and checklist text live in `workflows.json`. Cards reference
files in place. A typed note autosaves as a draft for that exact image revision
and returns when you reopen the candidate. Select **Save note**, **Request
changes**, or **Approve** to record the feedback and include it in the handoff.
You can use **Refresh from disk** to reload externally updated workspace files.

The workspace keeps the previous readable session snapshot beside its current
file. If the current snapshot is damaged, it opens the readable copy and
reports the recovery. The next save preserves the damaged original alongside
the backup. Keep `session.json`, `position.json`, `drafts/`, and `runs/`
together when backing up the workspace.

## Run the demo

**Run demo** reuses the workspace playtest profile for Continue. **Fresh
profile** creates a new workspace profile for New Journey. **Check ending**
runs the existing headless demo-ending verification in its own profile. A local
worker records results even if you close the workspace. Reopen the same card to
see the latest result, or choose a run under **Chats & runs** and select
**Open run log**. If Windows stops the worker before it can record a result,
the history reports the interruption. The headless ending check covers the
ending UI and scene verification. Complete the full route in the interactive
demo to close D2-01.

The workspace looks for the configured Godot version under Program Files,
then falls back to `godot` on PATH. It routes the game's user data through
per-run or per-playtest app-data folders under the workspace state directory.

Use `-Check` to load the workspace controls and configuration without showing
the window. Use `-StateDirectory <path>` when testing with separate review data.

To exercise the session and run recovery checks from this folder:

```powershell
powershell.exe -NoProfile -STA -ExecutionPolicy RemoteSigned -File .\Test-WorkspaceState.ps1
```

Add `-LiveProject 'C:\path\to\threadbound'` to start the real ending check,
close its initiating workspace, and verify the recovered draft, result, and log
through a fresh workspace instance. The live check uses separate test state and
an isolated Godot profile.
