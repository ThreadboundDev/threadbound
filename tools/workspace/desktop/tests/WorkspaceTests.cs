using System.Collections.Concurrent;
using System.Runtime.InteropServices;
using System.Runtime.Versioning;
using System.Text.Json;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using ThreadboundWorkspace;

[SupportedOSPlatform("windows10.0.17763")]
internal static class WorkspaceTests
{
    private static void Assert(bool condition, string label)
    {
        if (!condition) throw new InvalidOperationException(label);
        Console.WriteLine($"PASS {label}");
    }

    private static string? Parameter(string[] args, string key)
    {
        var index = Array.IndexOf(args, key);
        return index >= 0 && index + 1 < args.Length ? args[index + 1] : null;
    }

    private static void VerifyReviewTools(ProjectStore store, Milestone milestone, DateTimeOffset now)
    {
        var task = milestone.Checkpoints[0];
        var plan = store.LoadPlan(task.Id);
        store.SavePlan(task.Id, plan.Revision, plan.Goal, plan.Plan, "Codex", "Ready for review", now);
        store.SavePlan("D2-02", 0, "", "", "Chase", "Ready for review", now);
        Assert(store.ReviewsWaiting(milestone).Single() is { Checkpoint.Id: "D2-01", Owner: "Codex" },
            "The inbox includes open checkpoints waiting for a decision.");

        var original = Path.Combine(store.Root, "concept.png");
        var image = BitmapSource.Create(100, 80, 96, 96, PixelFormats.Bgra32, null, new byte[100 * 80 * 4], 100 * 4);
        var encoder = new PngBitmapEncoder();
        encoder.Frames.Add(BitmapFrame.Create(image));
        using (var output = File.Create(original)) encoder.Save(output);
        var originalBytes = File.ReadAllBytes(original);
        string hash;
        using (var input = File.OpenRead(original)) hash = ProjectStore.ImageHash(input);
        var draft = store.LoadMarkup(task.Id, original, hash) with
        {
            Marks = [new ImageMark(1, .25, .25, 0, 0, "Lift the silhouette"), new ImageMark(2, .5, .5, .3, .2, "Darken this area")]
        };
        var saved = store.SaveMarkup(task.Id, draft, new MarkupSurface(image, draft.Marks).Export);
        using (var output = File.OpenRead(saved.Export))
        {
            var rendered = BitmapFrame.Create(output, BitmapCreateOptions.PreservePixelFormat, BitmapCacheOption.OnLoad);
            var pixels = new byte[100 * 80 * 4];
            rendered.CopyPixels(pixels, 100 * 4, 0);
            Assert(pixels.Any(value => value != 0) && File.ReadAllBytes(original).SequenceEqual(originalBytes),
                "Pin and box overlays render to a real PNG while the original bytes stay intact.");
        }
        Assert(store.LoadMarkup(task.Id, "concept.png", hash).Marks.SequenceEqual(draft.Marks) &&
            store.EvidenceFor(task).Any(item => item.Path == saved.Export) &&
            store.TaskBrief(task, "Art").Contains("Darken this area"),
            "Review notes and the annotated copy reopen and appear in agent context.");
        var stale = false;
        try { store.SaveMarkup(task.Id, draft, new MarkupSurface(image, draft.Marks).Export); }
        catch (IOException) { stale = true; }
        Assert(stale && File.Exists(saved.Export), "A stale editor preserves the prior annotated copy.");
        File.AppendAllText(original, "New revision");
        var changedSource = false;
        try { store.SaveMarkup(task.Id, saved, new MarkupSurface(image, saved.Marks).Export); }
        catch (IOException) { changedSource = true; }
        Assert(changedSource, "Markup cannot be saved against a changed source revision.");

        store.RecordDecision(task.Id, "Changes requested", "See marked image.", saved.Export, now);
        Assert(store.ReviewsWaiting(milestone).Count == 0, "A review decision removes the checkpoint from the inbox.");
    }

    [STAThread]
    public static int Main(string[] args) => RunAsync(args).GetAwaiter().GetResult();

    private static async Task<int> RunAsync(string[] args)
    {
        var scratch = Path.Combine(Path.GetTempPath(), "tb-home-" + Guid.NewGuid().ToString("N")[..10]);
        Directory.CreateDirectory(Path.Combine(scratch, "docs"));
        File.WriteAllText(Path.Combine(scratch, "project.godot"), "config_version=5");
        var state = Path.Combine(scratch, "state");
        var store = new ProjectStore(scratch, state);
        File.WriteAllText(store.WorklistPath, """
            # Worklist
            ## Demo 2.0
            - [ ] **D2-01 — Baseline.** Run New Journey.
              Capture the ending.
            - [X] **D2-02 — Player checks.** Verify base gear.
            ## Earlier work
            - [ ] **D2-01 — Old plan.** Archived.
            """);
        var milestone = store.LoadMilestone();
        Assert(milestone.Checkpoints.Count == 2 && milestone.Complete == 1 &&
               milestone.Checkpoints[0].Instructions == "Run New Journey. Capture the ending.", "The current worklist supplies milestones and full checkpoint instructions.");
        File.WriteAllText(store.WorklistPath, File.ReadAllText(store.WorklistPath).Replace("[ ] **D2-01 — Baseline", "[x] **D2-01 — Baseline"));
        Assert(store.LoadMilestone().Complete == 2, "A saved worklist change updates the milestone count.");

        var now = new DateTimeOffset(2026, 12, 9, 0, 30, 0, TimeSpan.Zero);
        var plan = store.SavePlan("D2-01", 0, "Finish the opening route", "1. New Journey\n2. Continue", "Codex", "In progress", now);
        Assert(plan.Revision == 1 && store.TaskBrief(milestone.Checkpoints[0], "Gameplay").Contains(plan.Plan),
            "Both agent inputs can use the saved task brief.");
        var stale = false;
        try { store.SavePlan("D2-01", 0, "stale", "", "Chase", "Planned", now); }
        catch (IOException) { stale = true; }
        Assert(stale && store.LoadPlan("D2-01").Goal == plan.Goal, "A stale editor cannot overwrite an updated plan.");
        var acceptedWithoutFile = false;
        try { store.RecordDecision("D2-01", "Accepted", "Looks good", "", now); }
        catch (ArgumentException) { acceptedWithoutFile = true; }
        Assert(acceptedWithoutFile, "Checkpoint acceptance requires a real evidence file.");
        var evidence = Path.Combine(scratch, "docs", "ending.log");
        File.WriteAllText(evidence, "Godot check passed");
        var decision = store.RecordDecision("D2-01", "Accepted", "Opening route accepted", evidence, now).Decisions.Single();
        Assert(decision.Hash?.Length == 64 && decision.Evidence == "docs/ending.log" &&
               store.LoadPlan("D2-01").Status == "Accepted", "Acceptance stores a decision and the evidence bytes it refers to.");
        Assert(store.LoadMilestone().Checkpoints[1].Complete, "The actual worklist still supplies milestone completion.");
        VerifyReviewTools(store, milestone, now);
        store.SaveSessions("Gameplay", saved => saved with { CodexThread = "codex-gameplay" });
        store.SaveSessions("Gameplay", saved => saved with { FreebuffConversation = "freebuff-gameplay" });
        store.SaveSessions("Art", saved => saved with { CodexThread = "codex-art" });
        store.SavePosition(new WorkspacePosition("Gameplay", "D2-01"));
        var reopened = new ProjectStore(scratch, state);
        Assert(reopened.LoadSessions("Gameplay") == new AreaSessions("codex-gameplay", "freebuff-gameplay") &&
               reopened.LoadSessions("Art").CodexThread == "codex-art" &&
               reopened.LoadPosition() == new WorkspacePosition("Gameplay", "D2-01"),
            "Reopening keeps the task and both provider references scoped to the correct area.");

        var eastern = TimeZoneInfo.FindSystemTimeZoneById("Eastern Standard Time");
        var brief = DailyBrief.Create(milestone, reopened.LoadPlan,
            [new Activity(now.AddHours(-20), "Yesterday's review"), new Activity(now.AddMinutes(-15), "Today's plan")], now, eastern);
        Assert(brief.Day == new DateOnly(2026, 12, 8) && brief.Yesterday.Single().Title == "Yesterday's review" &&
               brief.Suggestions.Single().Contains("D2-01"), "The daily brief uses the local calendar and suggests the next unresolved decision.");
        Assert(CodexSession.UserText("context\n\nChase's request:\nquestion") == "question", "Restored Codex chat shows the user's request.");
        var freebuffConfig = Path.Combine(scratch, "freebuff-fixture");
        var cliChats = Path.Combine(freebuffConfig, "projects", Path.GetFileName(scratch), "chats");
        foreach (var (id, root) in new[] { ("project-chat", scratch), ("different-checkout", Path.Combine(scratch, "elsewhere")) })
        {
            var chat = Path.Combine(cliChats, id);
            Directory.CreateDirectory(chat);
            File.WriteAllText(Path.Combine(chat, "run-state.json"), JsonSerializer.Serialize(new
            {
                title = "Saved chat", sessionState = new { fileContext = new { projectRoot = root } }
            }));
        }
        var freebuffHistory = new FreebuffHistory(scratch, freebuffConfig, Path.Combine(scratch, "unused-desktop"));
        Assert(freebuffHistory.ListCli().Single() is { Id: "project-chat", CanResume: true },
            "Freebuff history offers resumable CLI conversations only from the selected checkout.");
        Assert(new ChatReference("cloud", "Cloud chat", now, ChatSource.FreebuffDesktop, Cloud: true).CanResume == false,
            "A Freebuff Desktop cloud entry cannot be launched as a CLI conversation.");
        VerifyDesktopHistory(scratch, freebuffConfig);
        if (Parameter(args, "--project-history") is { } workspaceProject)
        {
            var catalog = new FreebuffHistory(workspaceProject);
            var desktop = catalog.ListDesktop();
            foreach (var entry in desktop.Take(3)) _ = catalog.ReadDesktop(entry);
            Console.WriteLine($"READ Freebuff Desktop project catalog: {desktop.Count} conversations, {desktop.Count(entry => entry.Cloud)} cloud.");
        }

        if (OperatingSystem.IsWindowsVersionAtLeast(10, 0, 17763))
        {
            var command = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System), "cmd.exe");
            var terminal = await ReadConsole(command, ["/d", "/q"], scratch, "echo THREADBOUND-PTY-OK\rexit\r");
            Assert(terminal.ExitCode == 0 && terminal.Output.Contains("THREADBOUND-PTY-OK", StringComparison.Ordinal),
                "The embedded Windows terminal receives keyboard input and process output.");
            if (Parameter(args, "--freebuff") is { } freebuff)
            {
                var version = await ReadConsole(freebuff, ["--version"], scratch);
                Assert(version.ExitCode == 0 && System.Text.RegularExpressions.Regex.IsMatch(version.Output, @"0\.\d+\.\d+"),
                    "The verified Freebuff binary runs inside the same embedded terminal.");
            }
        }

        if (Parameter(args, "--codex") is { } codex)
        {
            string threadId;
            using (var session = new CodexSession(codex, scratch))
            {
                await session.ConnectAsync(null);
                threadId = session.ThreadId ?? throw new InvalidOperationException("Codex did not start a local thread.");
                Assert(threadId.Length > 0, "The installed Codex App Server created a real local thread.");
                if (args.Contains("--codex-model-smoke"))
                {
                    var transcript = new ConcurrentQueue<string>();
                    var end = new TaskCompletionSource<string>(TaskCreationOptions.RunContinuationsAsynchronously);
                    session.Transcript += transcript.Enqueue;
                    session.Status += status => { if (status.StartsWith("Codex · ")) end.TrySetResult(status); };
                    await session.SendAsync("Reply with only WORKSPACE-CONNECTION-OK. This is a connection smoke test.", "A local workspace integration test.");
                    var status = await end.Task.WaitAsync(TimeSpan.FromSeconds(90));
                    Assert(status == "Codex · completed" && string.Concat(transcript).Contains("Codex\r\nWORKSPACE-CONNECTION-OK"),
                        "The installed Codex model streamed a real answer through the workspace client.");
                }
            }
            if (args.Contains("--codex-model-smoke"))
            {
                using var restored = new CodexSession(codex, scratch);
                var restoredTranscript = new ConcurrentQueue<string>();
                restored.Transcript += restoredTranscript.Enqueue;
                await restored.ConnectAsync(threadId);
                Assert(restored.ThreadId == threadId, "The installed Codex App Server resumed that conversation.");
                Assert(string.Concat(restoredTranscript).Contains("Codex\r\nWORKSPACE-CONNECTION-OK"),
                    "Resuming the Codex thread restores the actual earlier reply.");
                using var browser = new CodexSession(codex, scratch);
                await browser.OpenAsync();
                Assert((await browser.ListHistoryAsync()).Any(entry => entry.Id == threadId),
                    "The real Codex history browser finds the conversation in the selected checkout.");
                Assert((await browser.ReadHistoryAsync(threadId)).Transcript.Contains("Codex\r\nWORKSPACE-CONNECTION-OK"),
                    "Opening the saved Codex conversation previews its transcript without resuming it.");
            }
            if (Parameter(args, "--project-history") is { } project)
            {
                using var browser = new CodexSession(codex, project);
                await browser.OpenAsync();
                var entries = await browser.ListHistoryAsync();
                Console.WriteLine($"READ Codex project catalog: {entries.Count} local conversations.");
            }
        }
        Console.WriteLine("Workspace checks passed.");
        return 0;
    }

    private static async Task<(uint? ExitCode, string Output)> ReadConsole(string executable, IReadOnlyList<string> args, string path, string? input = null)
    {
        var output = new ConcurrentQueue<string>();
        var end = new TaskCompletionSource<uint?>(TaskCreationOptions.RunContinuationsAsynchronously);
        using var terminal = new FreebuffSession(executable, args, path, output.Enqueue, result => end.TrySetResult(result));
        if (input is not null && !terminal.Write(input)) throw new IOException("Test input could not be queued.");
        terminal.Resize(94, 24);
        var code = await end.Task.WaitAsync(TimeSpan.FromSeconds(25));
        return (code, string.Concat(output));
    }

    private static void VerifyDesktopHistory(string project, string cliRoot)
    {
        var marker = Guid.NewGuid().ToString("D");
        var projectMetadata = Path.Combine(project, ".freebuff");
        var desktopRoot = Path.Combine(project, "desktop-fixture");
        var archive = Path.Combine(desktopRoot, "projects", "workspace-" + marker);
        Directory.CreateDirectory(projectMetadata);
        Directory.CreateDirectory(archive);
        File.WriteAllText(Path.Combine(projectMetadata, "project-id"), marker);
        File.WriteAllText(Path.Combine(archive, "project.json"), JsonSerializer.Serialize(new { projectId = marker, projectPath = project }));
        var dbPath = Path.Combine(archive, "desktop-v2.db");
        var root = project.Replace("'", "''");
        if (sqlite3_open_v2(dbPath, out var database, 6, nint.Zero) != 0) throw new IOException("Could not create the fixture database.");
        try
        {
            var sql = $$"""
                CREATE TABLE threads(id TEXT, project_id TEXT, project_path TEXT, title TEXT, updated_at INTEGER, execution_target TEXT, harness_id TEXT);
                CREATE TABLE messages(seq INTEGER, thread_id TEXT, role TEXT, parts_json TEXT);
                INSERT INTO threads VALUES('belongs-here','different-provider-id','{{root}}','Earlier Freebuff review',1765296000000,'local','codebuff');
                INSERT INTO threads VALUES('other','different-provider-id','C:\\elsewhere','Other project',1765296000000,'local','codebuff');
                INSERT INTO messages VALUES(1,'belongs-here','assistant','[{"type":"text","text":"LOCAL ARCHIVE REPLY"}]');
                """;
            if (sqlite3_exec(database, sql, nint.Zero, nint.Zero, nint.Zero) != 0) throw new IOException("Could not write the history fixture.");
        }
        finally { sqlite3_close(database); }
        var history = new FreebuffHistory(project, cliRoot, desktopRoot);
        var entry = history.ListDesktop().Single();
        Assert(entry.Id == "belongs-here" && history.ReadDesktop(entry).Transcript.Contains("LOCAL ARCHIVE REPLY", StringComparison.Ordinal),
            "Desktop history scopes by project path and can preview a locally stored transcript.");
    }

    [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.Cdecl)]
    private static extern int sqlite3_open_v2([MarshalAs(UnmanagedType.LPUTF8Str)] string filename, out nint database, int flags, nint vfs);
    [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.Cdecl)]
    private static extern int sqlite3_exec(nint database, [MarshalAs(UnmanagedType.LPUTF8Str)] string sql, nint callback, nint state, nint error);
    [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.Cdecl)]
    private static extern int sqlite3_close(nint database);
}
