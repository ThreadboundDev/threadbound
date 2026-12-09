using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Text.RegularExpressions;

namespace ThreadboundWorkspace;

internal sealed record Checkpoint(string Id, string Title, string Instructions, bool Complete)
{
    public string Display => $"{Id}  {Title}{(Complete ? "   ✓" : "")}";
}

internal sealed record Milestone(string Title, IReadOnlyList<Checkpoint> Checkpoints)
{
    public int Complete => Checkpoints.Count(item => item.Complete);
}

internal sealed record Evidence(string Title, string Path, DateTimeOffset? At = null, string? Decision = null, string? ReviewId = null)
{
    public override string ToString() => Title;
}

internal sealed record ReviewDecision(string Id, DateTimeOffset At, string Outcome, string Note, string Evidence, string? Hash);

internal sealed record WaitingReview(Checkpoint Checkpoint, string Owner, DateTimeOffset? Updated)
{
    public string Detail => $"{Owner}  ·  {(Updated is { } at ? at.ToLocalTime().ToString("MMM d, HH:mm") : "Ready for review")}";
}

internal sealed record TaskPlan
{
    public string Goal { get; init; } = "";
    public string Plan { get; init; } = "";
    public string Owner { get; init; } = "Chase";
    public string Status { get; init; } = "Planned";
    public DateTimeOffset? UpdatedAt { get; init; }
    public IReadOnlyList<ReviewDecision> Decisions { get; init; } = [];
    public int Revision { get; init; }
}

internal sealed record AreaSessions(string? CodexThread = null, string? FreebuffConversation = null);
internal sealed record WorkspacePosition(string Area = "Gameplay", string? Checkpoint = null);
internal sealed record Activity(DateTimeOffset At, string Title, string? Reference = null);
internal enum ChatSource { Codex, FreebuffCli, FreebuffDesktop }
internal sealed record ChatReference(string Id, string Title, DateTimeOffset Updated, ChatSource Source, bool Cloud = false)
{
    public bool CanResume => Source != ChatSource.FreebuffDesktop;
    public string Detail => $"{Source switch
    {
        ChatSource.Codex => "Codex",
        ChatSource.FreebuffCli => "Freebuff CLI",
        _ when Cloud => "Freebuff Desktop · Cloud",
        _ => "Freebuff Desktop"
    }} · {Updated.ToLocalTime():MMM d, yyyy HH:mm}";

    public static string ShortTitle(string? title, string fallback)
    {
        if (string.IsNullOrWhiteSpace(title)) return fallback;
        var line = title.ReplaceLineEndings(" ").Trim();
        return line.Length <= 120 ? line : line[..117] + "…";
    }
}

internal sealed record ChatPage(string Transcript, string? Earlier = null);

internal sealed partial class ProjectStore
{
    internal static readonly string[] Areas = ["Art", "Gameplay", "Planning", "Discussion"];
    internal static readonly string[] Statuses = ["Planned", "In progress", "Ready for review", "Blocked", "Accepted"];
    internal static readonly string[] Owners = ["Chase", "Codex", "Freebuff"];
    public const string WorklistRelativePath = "docs/project_status_and_worklist.md";
    private static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web) { WriteIndented = true };

    public ProjectStore(string root, string stateRoot)
    {
        Root = Path.GetFullPath(root);
        StateRoot = Path.GetFullPath(stateRoot);
        HomeRoot = Path.Combine(StateRoot, "ProjectHome");
        if (!File.Exists(Path.Combine(Root, "project.godot")))
            throw new DirectoryNotFoundException($"No project.godot in {Root}.");
    }

    public string Root { get; }
    public string StateRoot { get; }
    public string HomeRoot { get; }
    public string WorklistPath => Path.Combine(Root, WorklistRelativePath);

    public Milestone LoadMilestone() => ParseMilestone(File.ReadAllText(WorklistPath));

    public static Milestone ParseMilestone(string markdown)
    {
        var heading = "";
        var selectedHeading = "";
        var tasks = new List<Checkpoint>();
        var instructions = new List<string>();
        Match? current = null;

        void Finish()
        {
            if (current is null) return;
            tasks.Add(new Checkpoint(current.Groups[2].Value, current.Groups[3].Value.Trim().TrimEnd('.'),
                string.Join(" ", instructions).Trim(), !string.IsNullOrWhiteSpace(current.Groups[1].Value)));
            current = null;
            instructions.Clear();
        }

        foreach (var line in markdown.Replace("\r\n", "\n").Split('\n'))
        {
            if (line.StartsWith("## ", StringComparison.Ordinal))
            {
                Finish();
                if (tasks.Count > 0) break;
                heading = line[3..].Trim();
            }
            var match = ChecklistEntry().Match(line);
            if (match.Success)
            {
                Finish();
                if (selectedHeading.Length == 0) selectedHeading = heading;
                current = match;
                instructions.Add(match.Groups[4].Value.Trim());
            }
            else if (current is not null && line.StartsWith("  ", StringComparison.Ordinal))
                instructions.Add(line.Trim());
            else
                Finish();
        }
        Finish();
        if (tasks.Count == 0) throw new InvalidDataException("The project worklist has no D2 checkpoint checklist.");
        if (tasks.Select(task => task.Id).Distinct(StringComparer.Ordinal).Count() != tasks.Count)
            throw new InvalidDataException("The current worklist contains duplicate checkpoint IDs.");
        return new Milestone(selectedHeading.Length > 0 ? selectedHeading : "Demo 2.0", tasks);
    }

    [GeneratedRegex(@"^- \[([ xX])\] \*\*(D2-\d{2})\s*[—–-]\s*(.*?)\*\*\s*(.*)$", RegexOptions.CultureInvariant)]
    private static partial Regex ChecklistEntry();

    public string TaskPath(string id)
    {
        if (!Regex.IsMatch(id, @"^D2-\d{2}$", RegexOptions.CultureInvariant)) throw new ArgumentException("Invalid checkpoint.");
        return Path.Combine(HomeRoot, "tasks", id + ".json");
    }

    public TaskPlan LoadPlan(string id) => Read(TaskPath(id), new TaskPlan());

    public IReadOnlyList<WaitingReview> ReviewsWaiting(Milestone milestone)
    {
        var queue = new List<WaitingReview>();
        foreach (var checkpoint in milestone.Checkpoints.Where(item => !item.Complete))
        {
            var plan = LoadPlan(checkpoint.Id);
            if (plan.Status == "Ready for review")
                queue.Add(new WaitingReview(checkpoint, plan.Owner, plan.UpdatedAt));
        }
        return queue.OrderBy(item => item.Updated).ToArray();
    }

    public TaskPlan SavePlan(string id, int revision, string goal, string plan, string owner, string status, DateTimeOffset now)
    {
        if (!Owners.Contains(owner) || !Statuses.Contains(status)) throw new ArgumentException("Choose a workspace owner and task status.");
        return Update(TaskPath(id), new TaskPlan(), previous =>
        {
            if (previous.Revision != revision) throw new IOException("This checkpoint changed on disk. Reload it before saving your edits.");
            if (status == "Accepted" && previous.Status != "Accepted")
                throw new ArgumentException("Accept this checkpoint from its evidence review.");
            return previous with
            {
                Goal = goal.Trim(), Plan = plan.Trim(), Owner = owner, Status = status,
                UpdatedAt = now, Revision = checked(revision + 1)
            };
        });
    }

    public TaskPlan RecordDecision(string id, string outcome, string note, string evidencePath, DateTimeOffset now)
    {
        if (outcome is not ("Accepted" or "Changes requested" or "Note")) throw new ArgumentException("Choose a review decision.");
        if (string.IsNullOrWhiteSpace(note)) throw new ArgumentException("Write a short decision note.");
        string? hash = null;
        var evidence = evidencePath.Trim();
        if (evidence.Length > 0)
        {
            evidence = ResolveEvidence(evidence);
            if (!File.Exists(evidence)) throw new FileNotFoundException("Choose an evidence file that exists.", evidence);
            using var stream = File.OpenRead(evidence);
            hash = Convert.ToHexString(SHA256.HashData(stream)).ToLowerInvariant();
            if (IsInside(evidence, Root)) evidence = Path.GetRelativePath(Root, evidence).Replace('\\', '/');
        }
        else if (outcome == "Accepted")
            throw new ArgumentException("Attach evidence before accepting this checkpoint.");
        var decision = new ReviewDecision(Guid.NewGuid().ToString("N"), now, outcome, note.Trim(), evidence, hash);
        return Update(TaskPath(id), new TaskPlan(), previous => previous with
        {
            Decisions = previous.Decisions.Append(decision).ToArray(), Revision = checked(previous.Revision + 1),
            Status = outcome switch { "Accepted" => "Accepted", "Changes requested" => "In progress", _ => previous.Status }
        });
    }

    public AreaSessions LoadSessions(string area) => Read(SessionPath(area), new AreaSessions());

    public void SaveSessions(string area, Func<AreaSessions, AreaSessions> changes) =>
        Update(SessionPath(area), new AreaSessions(), changes);

    public WorkspacePosition LoadPosition() => Read(Path.Combine(HomeRoot, "position.json"), new WorkspacePosition());
    public void SavePosition(WorkspacePosition position) =>
        Update(Path.Combine(HomeRoot, "position.json"), new WorkspacePosition(), _ => position);

    private string SessionPath(string area)
    {
        if (!Areas.Contains(area)) throw new ArgumentException("Choose a work area.");
        return Path.Combine(HomeRoot, "areas", area.ToLowerInvariant() + ".json");
    }

    public string TaskBrief(Checkpoint checkpoint, string area)
    {
        var saved = LoadPlan(checkpoint.Id);
        var files = string.Join("\n", EvidenceFor(checkpoint).Where(item => item.Path.Length > 0).Take(8).Select(item => $"- {item.Path}"));
        var markups = string.Join("\n", MarkupsFor(checkpoint.Id).Take(5)
            .Select(markup => $"- {markup.Export}\n{markup.Notes}"));
        return $"""
            Threadbound / {area} / {checkpoint.Id} — {checkpoint.Title}
            Working folder: {Root}
            Follow AGENTS.md and the project worklist at {WorklistRelativePath}.
            Checkpoint: {checkpoint.Instructions}
            Task plan: {TaskPath(checkpoint.Id)}
            Goal: {(saved.Goal.Length > 0 ? saved.Goal : checkpoint.Title)}
            Plan: {(saved.Plan.Length > 0 ? saved.Plan : "Discuss the first step with Chase.")}
            Review decisions and evidence, when available, are in the task plan file.
            Project references:
            {files}
            {(!string.IsNullOrEmpty(markups) ? $"Image markup (coordinates are percentages of the image):\n{markups}" : "")}
            """;
    }

    public string ResolveEvidence(string path)
    {
        var full = Path.GetFullPath(Path.IsPathFullyQualified(path) ? path : Path.Combine(Root, path));
        if (!IsInside(full, Root) && !IsInside(full, StateRoot))
            throw new ArgumentException("Choose evidence inside the project or its workspace state folder.");
        return full;
    }

    private static bool IsInside(string file, string root) =>
        file.StartsWith(Path.TrimEndingDirectorySeparator(root) + Path.DirectorySeparatorChar, StringComparison.OrdinalIgnoreCase);

    internal static bool SameFolder(string expected, string candidate)
    {
        if (!Path.IsPathFullyQualified(candidate)) return false;
        try
        {
            return Path.TrimEndingDirectorySeparator(Path.GetFullPath(expected)).Equals(
                Path.TrimEndingDirectorySeparator(Path.GetFullPath(candidate)), StringComparison.OrdinalIgnoreCase);
        }
        catch (Exception error) when (error is ArgumentException or NotSupportedException or PathTooLongException) { return false; }
    }

    public IReadOnlyList<Evidence> EvidenceFor(Checkpoint checkpoint)
    {
        var items = new List<Evidence> { new("Project worklist", WorklistRelativePath) };
        var plan = LoadPlan(checkpoint.Id);
        items.AddRange(plan.Decisions.Reverse().Select(d => new Evidence(
            d.Evidence.Length > 0 ? $"{d.Outcome} · {Path.GetFileName(d.Evidence)}" : d.Outcome, d.Evidence, d.At,
            d.Hash is null ? d.Note : $"{d.Note}\nSHA-256 {d.Hash}", d.Id)));
        foreach (var markup in MarkupsFor(checkpoint.Id))
        {
            items.Add(new Evidence($"Markup · {Path.GetFileName(markup.Source)}", markup.Export, markup.SavedAt, markup.Notes));
            items.Add(new Evidence(Path.GetFileName(markup.Source), markup.Source));
        }
        if (checkpoint.Id == "D2-01")
        {
            items.AddRange(RunActivity().Where(entry => entry.Reference is not null)
                .OrderByDescending(entry => entry.At).Take(10).Select(entry => new Evidence(entry.Title, entry.Reference!, entry.At)));
            var config = Path.Combine(AppContext.BaseDirectory, "workflows.json");
            if (File.Exists(config) && TryJson(config) is { } root)
            {
                foreach (var card in root.GetProperty("cards").EnumerateArray())
                {
                    if (Text(card, "id") != "demo-baseline") continue;
                    items.AddRange(card.GetProperty("candidates").EnumerateArray()
                        .Select(candidate => new Evidence(Text(candidate, "title") ?? "Playtest capture", Text(candidate, "path") ?? "")));
                }
                foreach (var link in root.GetProperty("links").EnumerateArray())
                    if (Text(link, "path") is { } path && path != WorklistRelativePath)
                        items.Add(new Evidence(Text(link, "title") ?? path, path));
            }
        }
        return items.Where(item => item.Path.Length > 0 || item.ReviewId is not null)
            .DistinctBy(item => item.ReviewId ?? item.Path, StringComparer.OrdinalIgnoreCase).ToArray();
    }

    private string MarkupFolder(string id) => Path.Combine(HomeRoot, "markups", Path.GetFileNameWithoutExtension(TaskPath(id)));

    public ImageMarkup LoadMarkup(string id, string path, string hash)
    {
        var source = ResolveEvidence(path);
        return Read(MarkupIndex(id, source, hash), new ImageMarkup(source, hash));
    }

    public ImageMarkup SaveMarkup(string id, ImageMarkup edited, Action<Stream> render)
    {
        var source = ResolveEvidence(edited.Source);
        if (edited.Marks.Count == 0 || edited.Marks.Any(mark => string.IsNullOrWhiteSpace(mark.Note)))
            throw new ArgumentException("Add at least one pin or box and write a note for each mark.");
        using var original = File.OpenRead(source);
        if (ImageHash(original) != edited.Hash) throw new IOException("The source image changed. Reopen it to mark up the latest version.");
        var index = MarkupIndex(id, source, edited.Hash);
        var export = Path.Combine(MarkupFolder(id), $"{Guid.NewGuid():N}.png");
        try
        {
            return Update(index, new ImageMarkup(source, edited.Hash), previous =>
            {
                if (edited.Revision != previous.Revision)
                    throw new IOException("Someone already saved markup for this image. Reopen it to load their marks.");
                using (var output = new FileStream(export, FileMode.CreateNew, FileAccess.Write))
                    render(output);
                return edited with { Source = source, Export = export, SavedAt = DateTimeOffset.Now, Revision = previous.Revision + 1 };
            });
        }
        catch
        {
            if (File.Exists(export)) File.Delete(export);
            throw;
        }
    }

    public static string ImageHash(Stream input) => Convert.ToHexString(SHA256.HashData(input));

    private string MarkupIndex(string id, string source, string hash)
    {
        var key = SHA256.HashData(Encoding.UTF8.GetBytes(source.ToUpperInvariant() + "\n" + hash));
        return Path.Combine(MarkupFolder(id), Convert.ToHexString(key) + ".json");
    }

    private IEnumerable<ImageMarkup> MarkupsFor(string id)
    {
        var folder = MarkupFolder(id);
        return Directory.Exists(folder)
            ? Directory.EnumerateFiles(folder, "*.json").Select(file => Read<ImageMarkup?>(file, null))
                .OfType<ImageMarkup>().OrderByDescending(markup => markup.SavedAt)
            : [];
    }

    public IEnumerable<Activity> RecordedActivity(Milestone milestone)
    {
        foreach (var checkpoint in milestone.Checkpoints)
        {
            var plan = LoadPlan(checkpoint.Id);
            if (plan.UpdatedAt is { } updated) yield return new Activity(updated, $"{checkpoint.Id} plan saved", TaskPath(checkpoint.Id));
            foreach (var decision in plan.Decisions)
                yield return new Activity(decision.At, $"{checkpoint.Id} · {decision.Outcome}: {decision.Note}", decision.Evidence);
        }
        if (TryJson(Path.Combine(StateRoot, "session.json")) is { } legacy && legacy.TryGetProperty("reviews", out var reviews) && reviews.ValueKind == JsonValueKind.Array)
            foreach (var review in reviews.EnumerateArray())
                if (Timestamp(review, "at") is { } at && Text(review, "path") is { } path)
                    yield return new Activity(at, $"Image review · {Text(review, "decision")} · {Path.GetFileName(path)}", path);
        foreach (var run in RunActivity()) yield return run;
    }

    private IEnumerable<Activity> RunActivity()
    {
        var directory = Path.Combine(StateRoot, "runs");
        if (!Directory.Exists(directory)) yield break;
        foreach (var file in Directory.EnumerateFiles(directory, "*.json"))
        {
            if (TryJson(file) is not { } run || Timestamp(run, "finishedAt") is not { } at) continue;
            var id = Path.GetFileNameWithoutExtension(file);
            var kind = Text(run, "kind");
            if (kind is not ("check" or "demo" or "fresh") || Text(run, "id") != id) continue;
            var log = Path.Combine(directory, $"{kind}-{id}.log");
            yield return new Activity(at, Text(run, "result") ?? "Godot run recorded", File.Exists(log) ? log : file);
        }
    }

    public async Task<IReadOnlyList<Activity>> RecentCommitsAsync(CancellationToken cancellation)
    {
        var start = new ProcessStartInfo("git.exe") { WorkingDirectory = Root, RedirectStandardOutput = true,
            RedirectStandardError = true, CreateNoWindow = true, UseShellExecute = false, StandardOutputEncoding = Encoding.UTF8 };
        foreach (var arg in new[] { "log", "-80", "--format=%cI%x09%H%x09%s" }) start.ArgumentList.Add(arg);
        using var git = Process.Start(start) ?? throw new IOException("Git did not start.");
        var output = git.StandardOutput.ReadToEndAsync(cancellation);
        var errors = git.StandardError.ReadToEndAsync(cancellation);
        try { await git.WaitForExitAsync(cancellation); }
        catch (OperationCanceledException) { if (!git.HasExited) git.Kill(); throw; }
        if (git.ExitCode != 0) throw new IOException((await errors).Trim());
        var lines = (await output).Split('\n');
        var activity = new List<Activity>();
        foreach (var line in lines)
        {
            var parts = line.TrimEnd('\r').Split('\t', 3);
            if (parts.Length == 3 && DateTimeOffset.TryParse(parts[0], CultureInfo.InvariantCulture, DateTimeStyles.None, out var date))
                activity.Add(new Activity(date, $"{parts[1][..Math.Min(8, parts[1].Length)]} · {parts[2]}", parts[1]));
        }
        return activity;
    }

    private static T Read<T>(string path, T defaultValue)
    {
        if (!File.Exists(path)) return defaultValue;
        using var stream = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete);
        return JsonSerializer.Deserialize<T>(stream, Json) ?? throw new InvalidDataException($"Empty workspace state: {path}");
    }

    private static T Update<T>(string path, T fallback, Func<T, T> changes)
    {
        var directory = Path.GetDirectoryName(path)!;
        Directory.CreateDirectory(directory);
        using var gate = new FileStream(path + ".lock", FileMode.OpenOrCreate, FileAccess.ReadWrite, FileShare.None);
        var value = changes(Read(path, fallback));
        var temporary = Path.Combine(directory, $".{Guid.NewGuid():N}.tmp");
        try
        {
            using (var output = new FileStream(temporary, FileMode.CreateNew, FileAccess.Write))
                JsonSerializer.Serialize(output, value, Json);
            if (File.Exists(path)) File.Replace(temporary, path, path + ".previous");
            else File.Move(temporary, path);
            return value;
        }
        finally { if (File.Exists(temporary)) File.Delete(temporary); }
    }

    private static JsonElement? TryJson(string path)
    {
        if (!File.Exists(path)) return null;
        try
        {
            using var stream = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete);
            using var value = JsonDocument.Parse(stream);
            return value.RootElement.ValueKind == JsonValueKind.Object ? value.RootElement.Clone() : null;
        }
        catch (IOException) { return null; }
        catch (JsonException) { return null; }
    }

    private static string? Text(JsonElement item, string name) => item.ValueKind == JsonValueKind.Object &&
        item.TryGetProperty(name, out var value) && value.ValueKind == JsonValueKind.String ? value.GetString() : null;
    private static DateTimeOffset? Timestamp(JsonElement item, string name) =>
        DateTimeOffset.TryParse(Text(item, name), CultureInfo.InvariantCulture, DateTimeStyles.None, out var date) ? date : null;
}
