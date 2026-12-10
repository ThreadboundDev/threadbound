# Threadbound Workspace

Threadbound's Windows project home brings the worklist, project planning, Codex,
Freebuff, and checkpoint evidence into one window. The active milestone comes
from `docs/project_status_and_worklist.md` and refreshes when that file is saved.

## Use desktop agents

- **Agents** opens first. Choose **Codex**, **Freebuff**, or **Side by side**.
  Click **Dock Codex** to bring in the ChatGPT desktop window, then choose
  Codex there. **Dock Freebuff** brings in Freebuff Desktop. With several
  windows open, the workspace lets you pick one. The desktop apps keep
  their own sign-in, threads, and message controls.
- The checkpoint pane stays alongside the active conversation. Use
  **Hide checkpoints** to give the agents more room, or **Copy checkpoint brief**
  to paste the active goal, plan, and evidence references into a conversation.
- **Undock** returns an app to its original desktop window. Closing the
  Workspace also returns both docked windows to the desktop. If Windows
  cannot dock a window at the current display scale, use the provider’s
  desktop window. The **Codex CLI** and **Freebuff CLI** tabs also offer
  the existing workspace chat tools.

## Work a checkpoint

1. Open **Home** for yesterday's recorded activity and today's suggested
   checkpoints. The daily brief uses this PC's local calendar and draws from
   Git commits, saved plans, review decisions, and completed workspace Godot
   runs.
2. Pick a work area and a checkpoint. Use **Plan** to set the goal, owner,
   status, and next steps. Plan changes are saved when you send context to an
   agent, change checkpoints, or close the window. **Save plan** saves immediately.
3. Send a message in **Codex CLI** to start or continue a conversation. The tab streams replies and
   surfaces supported command, file-change, and question prompts. Each area
   remembers its local App Server thread. **History** lists conversations for
   the current checkout and signed-in Codex profile. Open a transcript, load
   earlier messages if available, or open it in the selected work area.
   The Codex tab checks for new saved messages in its linked local thread
   every six seconds while idle and uses write access while running a turn.
   If you continue the same local thread through
   remote access to this computer, saved messages appear here automatically.
   Tasks running in a separate Codex Cloud environment have their own history.
   **Link thread ID** can also attach an existing local thread.
4. In **Freebuff CLI**, start the embedded CLI and respond to its own sign-in,
   permission, and message prompts. **Insert task brief** inserts the selected
   plan and checkpoint context at the terminal prompt. **History** offers
   local CLI conversations that can be matched to this project and shows
   existing Freebuff Desktop entries from Threadbound's read-only catalog.
   Freebuff Desktop cloud conversations store their messages in the provider
   cloud session. **Open CLI history** takes you to Freebuff's own `/history`
   command for any additional CLI conversations. **Link conversation ID**
   also binds a CLI conversation to the selected area.
5. Use **Send to review inbox** in **Plan** when a checkpoint is ready for
   a decision. Open it in **Review inbox** to see its evidence. Accepting it or
   requesting changes clears it from the inbox. Completion totals are read from
   the worklist.
6. In **Evidence**, choose an image and select **Mark up image**. Click to
   place a numbered pin or drag a box, then write a note for each mark.
   Saving adds an annotated PNG and the notes to the checkpoint and its agent
   brief. You can reopen the source image to edit its marks. Attach a file
   and a decision note to accept a checkpoint. The workspace records the
   file's SHA-256 with that decision.

Both **History** windows refresh their local conversation lists automatically.
Choose **Latest messages** after browsing earlier pages to follow saved replies.

The workspace stores the current area, checkpoint, task plans, review
decisions, markup, and provider links in `LocalOnly/ThreadboundWorkspace/ProjectHome/`.
Agent conversations are handled by their own local clients. The installed
Codex CLI and Freebuff CLI use their respective account sign-in. Browser-based
account sign-in may open a browser.

## Build and launch the project home

The Windows build uses the .NET 8 desktop runtime and Microsoft Edge WebView2.
From the workspace checkout, build it into the selected project's local
workspace folder. The first build restores the pinned WebView2 SDK.

```powershell
powershell.exe -NoProfile -STA -ExecutionPolicy RemoteSigned -File .\tools\workspace\Start-Workspace.ps1 -BuildDesktop
```

Open **Threadbound Workspace** from the existing desktop shortcut after
building. New builds become active on the next launch, and the launcher
locates the installed Codex CLI. The Freebuff tab looks for `freebuff.exe` under
`LocalOnly/ThreadboundWorkspace/Agents/Freebuff/` and then on PATH. **Choose CLI**
can select the official standalone Freebuff executable for the current
workspace session. Keep its `tree-sitter.wasm` beside it. See the
[Freebuff CLI docs](https://docs.freebuff.page/cli/) for provider setup.

The bundled terminal assets are from the official `@xterm/xterm` 6.0.0 package.
Its license is in `desktop/Terminal/LICENSE`. Neither agent is bundled into
the desktop build.

Run the project-home checks from `tools/workspace/desktop`:

```powershell
dotnet run --project .\tests\ThreadboundWorkspace.Tests.csproj
```

The test executable also accepts `--freebuff <path-to-freebuff.exe>` and
`--codex <path-to-codex.exe>` for local provider checks. Adding
`--codex-model-smoke` sends a short connectivity request in a test thread and
checks the saved transcript. `--project-history <project-folder>` reports
conversation counts for the selected checkout.

## Legacy image review workspace

The original image approval workflow is available when launching with
`-Legacy`. It continues to use its original session, drafts, and durable
Godot runs.

### Open the legacy workspace

From the Threadbound checkout containing these files, run this with the
Windows PowerShell included with Windows.

```powershell
powershell.exe -NoProfile -STA -ExecutionPolicy RemoteSigned -File .\tools\workspace\Start-Workspace.ps1 -Legacy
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
