using Microsoft.Web.WebView2.Core;
using Microsoft.Win32;
using System.Diagnostics;
using System.IO;
using System.Runtime.Versioning;
using System.Text;
using System.Text.Json;
using System.Text.RegularExpressions;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Threading;

namespace ThreadboundWorkspace;

[SupportedOSPlatform("windows10.0.17763")]
public partial class MainWindow : Window
{
    private const string TerminalAddress = "https://terminal.threadbound.invalid/index.html";
    private readonly Dictionary<string, CodexLane> _codex = new();
    private readonly Dictionary<string, FreebuffLane> _freebuff = new();
    private readonly List<FileSystemWatcher> _watchers = [];
    private readonly CancellationTokenSource _closing = new();
    private readonly DispatcherTimer _reloadTimer = new() { Interval = TimeSpan.FromMilliseconds(450) };
    private readonly DispatcherTimer _clock = new() { Interval = TimeSpan.FromSeconds(30) };
    private readonly Dictionary<string, Control> _answers = new();
    private ProjectStore _store = null!;
    private Milestone? _milestone;
    private Checkpoint? _checkpoint;
    private TaskPlan _loadedPlan = new();
    private IReadOnlyList<Activity> _commits = [];
    private string _launcher = "";
    private string _codexPath = "";
    private string? _freebuffPath;
    private string _area = "Gameplay";
    private bool _ready;
    private bool _loading;
    private bool _planDirty;
    private bool _restoringEvidence;
    private bool _terminalReady;
    private bool _terminalInitializing;
    private int _columns = 100, _rows = 26;
    private int _refreshGeneration;

    public MainWindow()
    {
        InitializeComponent();
        Loaded += (_, _) => Safe(InitializeWorkspace);
        _reloadTimer.Tick += (_, _) =>
        {
            _reloadTimer.Stop();
            Safe(ReloadProject);
        };
        _clock.Tick += (_, _) => Safe(() => { ShowBrief(); _ = RefreshCommitsAsync(); });
        Closing += (_, args) =>
        {
            if (_ready && !Safe(PersistPlan)) args.Cancel = true;
        };
        Closed += (_, _) =>
        {
            _closing.Cancel();
            _clock.Stop();
            _reloadTimer.Stop();
            foreach (var watcher in _watchers) watcher.Dispose();
            foreach (var lane in _codex.Values) lane.Session.Dispose();
            foreach (var lane in _freebuff.Values) lane.Session?.Dispose();
            TerminalView.Dispose();
        };
    }

    private void InitializeWorkspace()
    {
        if (_ready) return;
        var arguments = Environment.GetCommandLineArgs();
        var project = Argument(arguments, "--project") ?? Environment.CurrentDirectory;
        var state = Argument(arguments, "--state") ?? Path.Combine(project, "LocalOnly", "ThreadboundWorkspace");
        _launcher = Argument(arguments, "--launcher") ?? "";
        _store = new ProjectStore(project, state);
        _codexPath = Argument(arguments, "--codex") ?? FindOnPath("codex.exe") ?? "";
        _freebuffPath = Argument(arguments, "--freebuff") ?? PortableFreebuff() ?? FindOnPath("freebuff.exe");
        ProjectLabel.Text = _store.Root;
        var icon = Path.Combine(AppContext.BaseDirectory, "ThreadboundWorkspace.ico");
        if (File.Exists(icon))
        {
            Icon = BitmapFrame.Create(new Uri(icon), BitmapCreateOptions.PreservePixelFormat, BitmapCacheOption.OnLoad);
            Brand.Source = Icon;
        }
        var position = _store.LoadPosition();
        _area = ProjectStore.Areas.Contains(position.Area) ? position.Area : "Gameplay";
        _loading = true;
        Areas.ItemsSource = ProjectStore.Areas;
        Areas.SelectedItem = _area;
        TaskOwner.ItemsSource = ProjectStore.Owners;
        _loading = false;
        _ready = true;
        BindMilestone(position.Checkpoint);
        ShowCodexLane();
        ShowFreebuffLane();
        Watch(Path.GetDirectoryName(_store.WorklistPath)!, Path.GetFileName(_store.WorklistPath), subdirectories: false);
        Directory.CreateDirectory(_store.StateRoot);
        Watch(_store.StateRoot, "*.json", subdirectories: true);
        _clock.Start();
        _ = RefreshCommitsAsync();
    }

    private void Watch(string path, string filter, bool subdirectories)
    {
        var watcher = new FileSystemWatcher(path, filter) { IncludeSubdirectories = subdirectories,
            NotifyFilter = NotifyFilters.LastWrite | NotifyFilters.FileName };
        void Changed(object sender, FileSystemEventArgs args)
        {
            var file = args.FullPath;
            if (subdirectories && !file.Contains($"{Path.DirectorySeparatorChar}runs{Path.DirectorySeparatorChar}", StringComparison.OrdinalIgnoreCase)
                && !file.Contains($"{Path.DirectorySeparatorChar}tasks{Path.DirectorySeparatorChar}", StringComparison.OrdinalIgnoreCase)
                && !file.Equals(Path.Combine(_store.StateRoot, "session.json"), StringComparison.OrdinalIgnoreCase))
                return;
            Dispatch(() => { _reloadTimer.Stop(); _reloadTimer.Start(); });
        }
        watcher.Changed += Changed;
        watcher.Created += Changed;
        watcher.Renamed += Changed;
        watcher.Deleted += Changed;
        watcher.EnableRaisingEvents = true;
        _watchers.Add(watcher);
    }

    private void BindMilestone(string? desired)
    {
        var milestone = _store.LoadMilestone();
        var selected = milestone.Checkpoints.FirstOrDefault(item => item.Id == desired)
            ?? milestone.Checkpoints.FirstOrDefault(item => !item.Complete) ?? milestone.Checkpoints[0];
        if (_planDirty && _checkpoint?.Id != selected.Id) PersistPlan();
        _milestone = milestone;
        MilestoneTitle.Text = milestone.Title;
        MilestoneProgress.Text = $"{milestone.Complete} of {milestone.Checkpoints.Count} checkpoints complete";
        _loading = true;
        try
        {
            _checkpoint = selected;
            ShowCheckpointRows();
            if (!_planDirty) DisplayPlan(_store.LoadPlan(selected.Id));
            else ShowCheckpoint();
        }
        finally { _loading = false; }
        ShowBrief();
    }

    private void ReloadProject()
    {
        if (!_ready) return;
        BindMilestone(_checkpoint?.Id);
        _ = RefreshCommitsAsync();
    }

    private void RefreshProject(object sender, RoutedEventArgs e) => Safe(() =>
    {
        PersistPlan();
        ReloadProject();
        SetStatus("Reloaded the project worklist and evidence.");
    });

    private async Task RefreshCommitsAsync()
    {
        var generation = ++_refreshGeneration;
        try
        {
            using var timeout = CancellationTokenSource.CreateLinkedTokenSource(_closing.Token);
            timeout.CancelAfter(TimeSpan.FromSeconds(8));
            var commits = await _store.RecentCommitsAsync(timeout.Token);
            if (generation != _refreshGeneration || _closing.IsCancellationRequested) return;
            _commits = commits;
            Safe(ShowBrief);
        }
        catch (OperationCanceledException) { }
        catch (Exception error) when (!_closing.IsCancellationRequested)
        {
            DateLabel.ToolTip = "Git history was unavailable: " + error.Message;
        }
    }

    private void ShowBrief()
    {
        if (_milestone is null) return;
        var brief = DailyBrief.Create(_milestone, _store.LoadPlan, _store.RecordedActivity(_milestone).Concat(_commits),
            DateTimeOffset.Now, TimeZoneInfo.Local);
        DateLabel.Text = brief.Day.ToString("dddd, MMMM d");
        Yesterday.ItemsSource = brief.Yesterday;
        Yesterday.Visibility = brief.Yesterday.Count > 0 ? Visibility.Visible : Visibility.Collapsed;
        YesterdayText.Visibility = brief.Yesterday.Count > 0 ? Visibility.Collapsed : Visibility.Visible;
        YesterdayText.Text = brief.MostRecent is null ? "No activity recorded yet."
            : $"No updates recorded yesterday. Most recent: {brief.MostRecent.Title}";
        Suggestions.ItemsSource = brief.Suggestions.Count > 0 ? brief.Suggestions : ["Milestone checklist complete."];
    }

    private void CheckpointChanged(object sender, SelectionChangedEventArgs e)
    {
        if (!_ready || _loading || Checkpoints.SelectedItem is not CheckpointRow row) return;
        if (!Safe(PersistPlan))
        {
            ShowCheckpointRows();
            return;
        }
        Safe(() =>
        {
            var item = row.Item;
            _checkpoint = item;
            DisplayPlan(_store.LoadPlan(item.Id));
            ShowCheckpointRows();
            EvidencePath.Clear();
            DecisionNote.Clear();
            SavePosition();
        });
    }

    private void AreaChanged(object sender, SelectionChangedEventArgs e)
    {
        if (!_ready || _loading || Areas.SelectedItem is not string area) return;
        Safe(() =>
        {
            _area = area;
            ShowCodexLane();
            ShowFreebuffLane();
            SavePosition();
        });
    }

    private void SavePosition() => _store.SavePosition(new WorkspacePosition(_area, _checkpoint?.Id));

    private void ShowCheckpointRows()
    {
        if (_milestone is null) return;
        var loading = _loading;
        _loading = true;
        try
        {
            var rows = _milestone.Checkpoints.Select(item =>
            {
                var plan = _store.LoadPlan(item.Id);
                return new CheckpointRow(item, item.Display, $"{(item.Complete ? "Complete" : plan.Status)} · {plan.Owner}");
            }).ToArray();
            Checkpoints.ItemsSource = rows;
            Checkpoints.SelectedItem = rows.FirstOrDefault(row => row.Item.Id == _checkpoint?.Id);
        }
        finally { _loading = loading; }
    }

    private void DisplayPlan(TaskPlan plan)
    {
        var loading = _loading;
        _loading = true;
        try
        {
            _loadedPlan = plan;
            TaskOwner.SelectedItem = plan.Owner;
            PlanStatus.ItemsSource = ProjectStore.Statuses.Where(status => status != "Accepted" || plan.Status == "Accepted");
            PlanStatus.SelectedItem = plan.Status;
            Goal.Text = plan.Goal;
            Plan.Text = plan.Plan;
            _planDirty = false;
            ShowCheckpoint();
        }
        finally { _loading = loading; }
    }

    private void ShowCheckpoint()
    {
        if (_checkpoint is not { } item) return;
        PlanTitle.Text = $"{item.Id} · {item.Title}";
        PlanInstructions.Text = item.Instructions;
        HomeCheckpoint.Text = PlanTitle.Text;
        HomeGoal.Text = $"{(item.Complete ? "Completed in worklist" : _loadedPlan.Status)}  ·  {_loadedPlan.Owner}\n" +
            (_loadedPlan.Goal.Length > 0 ? _loadedPlan.Goal : item.Instructions);
        PlaytestButtons.Visibility = item.Id == "D2-01" ? Visibility.Visible : Visibility.Collapsed;
        var selected = EvidenceList.SelectedItem as Evidence;
        var evidence = _store.EvidenceFor(item);
        _restoringEvidence = true;
        try
        {
            EvidenceList.ItemsSource = evidence;
            EvidenceList.SelectedItem = evidence.FirstOrDefault(entry => entry.ReviewId is not null
                ? entry.ReviewId == selected?.ReviewId : entry.Path == selected?.Path) ?? evidence.FirstOrDefault();
        }
        finally { _restoringEvidence = false; }
    }

    private void PlanChanged(object sender, RoutedEventArgs e)
    {
        if (_ready && !_loading) _planDirty = true;
    }

    private void SavePlan(object sender, RoutedEventArgs e) => Safe(() =>
    {
        PersistPlan();
        SetStatus("Plan saved on this checkpoint.");
    });

    private void PersistPlan()
    {
        if (!_planDirty || _checkpoint is not { } item) return;
        _loadedPlan = _store.SavePlan(item.Id, _loadedPlan.Revision, Goal.Text, Plan.Text,
            TaskOwner.SelectedItem as string ?? "Chase", PlanStatus.SelectedItem as string ?? "Planned", DateTimeOffset.Now);
        _planDirty = false;
        ShowCheckpoint();
        ShowCheckpointRows();
        ShowBrief();
    }

    private string CurrentBrief()
    {
        PersistPlan();
        return _checkpoint is { } item ? _store.TaskBrief(item, _area) : throw new InvalidOperationException("Select a checkpoint first.");
    }

    private void OpenPlan(object sender, RoutedEventArgs e) => Views.SelectedItem = PlanTab;
    private void OpenEvidenceTab(object sender, RoutedEventArgs e) => Views.SelectedItem = EvidenceTab;
    private void OpenWorklist(object sender, RoutedEventArgs e) => Safe(() => OpenPath(_store.WorklistPath));

    private void OpenActivity(object sender, MouseButtonEventArgs e) => Safe(() =>
    {
        if (Yesterday.SelectedItem is not Activity { Reference: { Length: > 0 } reference }) return;
        if (Regex.IsMatch(reference, "^[0-9a-f]{40}$", RegexOptions.CultureInvariant))
        {
            Process.Start(new ProcessStartInfo($"https://github.com/ThreadboundDev/threadbound/commit/{reference}") { UseShellExecute = true })?.Dispose();
        }
        else OpenPath(_store.ResolveEvidence(reference));
    });

    private void EvidenceChanged(object sender, SelectionChangedEventArgs e) => Safe(() =>
    {
        EvidenceImage.Source = null;
        EvidenceDetails.Text = "Choose a log, capture, or project file.";
        EvidenceDecision.Text = "";
        if (EvidenceList.SelectedItem is not Evidence item) return;
        EvidenceDecision.Text = item.Decision ?? "";
        if (item.Path.Length == 0)
        {
            EvidenceDetails.Text = item.Title;
            return;
        }
        var path = _store.ResolveEvidence(item.Path);
        EvidenceDetails.Text = item.Title + "\n" + item.Path;
        if (!File.Exists(path)) return;
        if (!_restoringEvidence) EvidencePath.Text = item.Path;
        if (Path.GetExtension(path).ToLowerInvariant() is not (".png" or ".jpg" or ".jpeg" or ".bmp" or ".gif")) return;
        using var stream = File.OpenRead(path);
        var preview = new BitmapImage();
        preview.BeginInit();
        preview.CacheOption = BitmapCacheOption.OnLoad;
        preview.DecodePixelWidth = 1600;
        preview.StreamSource = stream;
        preview.EndInit();
        EvidenceImage.Source = preview;
        EvidenceDetails.Text = "";
    });

    private void BrowseEvidence(object sender, RoutedEventArgs e) => Safe(() =>
    {
        var dialog = new OpenFileDialog { InitialDirectory = _store.Root, Title = "Select checkpoint evidence" };
        if (dialog.ShowDialog(this) == true) EvidencePath.Text = _store.ResolveEvidence(dialog.FileName);
    });

    private void OpenEvidence(object sender, RoutedEventArgs e) => Safe(() =>
    {
        var path = EvidencePath.Text.Trim();
        if (path.Length == 0 && EvidenceList.SelectedItem is Evidence item) path = item.Path;
        if (path.Length > 0) OpenPath(_store.ResolveEvidence(path));
    });

    private static void OpenPath(string path)
    {
        if (Directory.Exists(path))
        {
            Process.Start(new ProcessStartInfo(path) { UseShellExecute = true })?.Dispose();
            return;
        }
        if (!File.Exists(path)) throw new FileNotFoundException("This project file could not be found.", path);
        var extension = Path.GetExtension(path).ToLowerInvariant();
        if (extension is ".md" or ".txt" or ".log" or ".json" or ".tres" or ".tscn" or ".gd")
        {
            var text = new ProcessStartInfo("notepad.exe") { UseShellExecute = false };
            text.ArgumentList.Add(path);
            Process.Start(text)?.Dispose();
        }
        else if (extension is ".png" or ".jpg" or ".jpeg" or ".bmp" or ".gif" or ".kra" or ".blend" or ".mp4" or ".wav" or ".pdf")
            Process.Start(new ProcessStartInfo(path) { UseShellExecute = true })?.Dispose();
        else throw new ArgumentException("Open the containing project folder to use this file type.");
    }

    private void RecordReview(object sender, RoutedEventArgs e) => Safe(() =>
    {
        if (_checkpoint is not { } item) return;
        var evidence = EvidencePath.Text;
        var note = DecisionNote.Text;
        PersistPlan();
        var outcome = sender == AcceptReview ? "Accepted" : sender == RequestReviewChanges ? "Changes requested" : "Note";
        DisplayPlan(_store.RecordDecision(item.Id, outcome, note, evidence, DateTimeOffset.Now));
        DecisionNote.Clear();
        ShowCheckpointRows();
        ShowBrief();
        SetStatus($"Recorded {outcome.ToLowerInvariant()} for {item.Id}. The decision is attached to this checkpoint.");
    });

    private void RunDemo(object sender, RoutedEventArgs e) => QueueRun("demo");
    private void RunEnding(object sender, RoutedEventArgs e) => QueueRun("check");

    private void QueueRun(string kind) => Safe(() =>
    {
        if (!File.Exists(_launcher)) throw new FileNotFoundException("Start the workspace from its desktop shortcut to run Godot.");
        var powershell = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System), "WindowsPowerShell", "v1.0", "powershell.exe");
        var start = new ProcessStartInfo(powershell) { UseShellExecute = false, CreateNoWindow = true,
            RedirectStandardOutput = true, RedirectStandardError = true };
        foreach (var argument in new[] { "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "RemoteSigned", "-File", _launcher,
                     "-ProjectRoot", _store.Root, "-StateDirectory", _store.StateRoot, "-QueueRun", kind })
            start.ArgumentList.Add(argument);
        _ = ObserveRunQueueAsync(start);
    });

    private async Task ObserveRunQueueAsync(ProcessStartInfo start)
    {
        await SafeAsync(async () =>
        {
            using var queue = Process.Start(start) ?? throw new IOException("The Godot launcher did not start.");
            var output = queue.StandardOutput.ReadToEndAsync();
            var error = queue.StandardError.ReadToEndAsync();
            await queue.WaitForExitAsync(_closing.Token);
            if (queue.ExitCode != 0) throw new IOException((await error).Trim());
            SetStatus((await output).Trim());
        });
    }

    private void ConnectCodex(object sender, RoutedEventArgs e) => _ = SafeAsync(() => GetCodexLaneAsync(_area));
    private void LinkCodex(object sender, RoutedEventArgs e) => Safe(() =>
    {
        var id = AskText("Link Codex thread", "Local App Server thread ID for this work area. Leave blank to start a new thread.",
            _store.LoadSessions(_area).CodexThread);
        if (id is null) return;
        if (id.Length > 0 && !Regex.IsMatch(id, "^[A-Za-z0-9][A-Za-z0-9_-]{1,127}$", RegexOptions.CultureInvariant))
            throw new ArgumentException("Enter a Codex thread ID.");
        if (_codex.TryGetValue(_area, out var session) && (session.Sending || session.Session.TurnId is not null || session.Prompts.Count > 0))
            throw new InvalidOperationException("Finish or stop the current Codex turn before changing the linked thread.");
        _store.SaveSessions(_area, previous => previous with { CodexThread = id.Length == 0 ? null : id });
        if (_codex.Remove(_area, out var old)) old.Session.Dispose();
        ShowCodexLane();
        SetStatus($"Saved the Codex thread link for {_area}.");
    });

    private void InterruptCodex(object sender, RoutedEventArgs e) => _ = SafeAsync(() =>
        _codex.TryGetValue(_area, out var lane) ? lane.Session.InterruptAsync() : Task.CompletedTask);

    private async void SendCodex(object sender, RoutedEventArgs e)
    {
        await SafeAsync(async () =>
        {
            var request = CodexInput.Text.Trim();
            if (request.Length == 0) return;
            var area = _area;
            var context = CurrentBrief();
            var lane = await GetCodexLaneAsync(area);
            if (lane.Sending || lane.Session.TurnId is not null) throw new InvalidOperationException("Codex is already working in this area.");
            lane.Sending = true;
            try
            {
                await lane.Session.SendAsync(request, context);
                if (_area == area && CodexInput.Text.Trim() == request) CodexInput.Clear();
            }
            finally { lane.Sending = false; }
        });
    }

    private async Task<CodexLane> GetCodexLaneAsync(string area)
    {
        if (_codex.TryGetValue(area, out var old))
        {
            await old.Connected;
            return old;
        }
        if (!File.Exists(_codexPath)) throw new FileNotFoundException("Codex CLI was not found. Start the workspace from its desktop shortcut after installing Codex.");
        var lane = new CodexLane(new CodexSession(_codexPath, _store.Root));
        _codex.Add(area, lane);
        lane.Status = "Connecting to Codex…";
        lane.Session.Transcript += text => Dispatch(() =>
        {
            AppendBounded(lane.Text, text);
            if (_area == area && ReferenceEquals(_codex.GetValueOrDefault(area), lane)) RenderConversation(lane);
        });
        lane.Session.Status += text => Dispatch(() =>
        {
            lane.Status = text;
            if (_area == area) CodexStatus.Text = text;
        });
        lane.Session.Prompt += prompt => Dispatch(() =>
        {
            lane.Prompts.Enqueue(prompt);
            if (_area == area) ShowPrompt(lane);
            else SetStatus($"Codex in {area} is waiting for your decision.");
        });
        lane.Session.Closed += () => Dispatch(() =>
        {
            if (!ReferenceEquals(_codex.GetValueOrDefault(area), lane)) return;
            _codex.Remove(area);
            lane.Session.Dispose();
            if (_area == area) CodexStatus.Text = "Codex disconnected. Connect to resume this conversation.";
        });
        ShowCodexLane();
        try
        {
            lane.Connected = lane.Session.ConnectAsync(_store.LoadSessions(area).CodexThread);
            await lane.Connected;
            _store.SaveSessions(area, previous => previous with { CodexThread = lane.Session.ThreadId });
            return lane;
        }
        catch
        {
            if (ReferenceEquals(_codex.GetValueOrDefault(area), lane)) _codex.Remove(area);
            lane.Session.Dispose();
            if (_area == area) ShowCodexLane();
            throw;
        }
    }

    private void ShowCodexLane()
    {
        var lane = _codex.GetValueOrDefault(_area);
        CodexStatus.Text = lane?.Status ?? (_store.LoadSessions(_area).CodexThread is null
            ? $"Connect Codex for {_area}." : $"Resume the saved {_area} conversation.");
        RenderConversation(lane);
        ShowPrompt(lane);
    }

    private void RenderConversation(CodexLane? lane)
    {
        var text = lane?.Text.ToString() ?? "";
        if (Conversation.Text != text) Conversation.Text = text;
        Conversation.ScrollToEnd();
    }

    private CodexPrompt? _displayedPrompt;
    private void ShowPrompt(CodexLane? lane)
    {
        var prompt = lane?.Prompts.TryPeek(out var first) == true ? first : null;
        if (ReferenceEquals(prompt, _displayedPrompt)) return;
        _displayedPrompt = prompt;
        PromptBox.Visibility = prompt is null ? Visibility.Collapsed : Visibility.Visible;
        PromptAnswers.Children.Clear();
        _answers.Clear();
        if (prompt is null) return;
        PromptTitle.Text = prompt.Title;
        PromptDetails.Text = prompt.Details;
        ApprovePrompt.Content = prompt.Questions.Count > 0 ? "Send answers" : "Approve once";
        ApprovePrompt.IsEnabled = prompt.CanApprove;
        DeclinePrompt.Content = prompt.Questions.Count > 0 ? "Skip" : "Decline";
        foreach (var question in prompt.Questions)
        {
            PromptAnswers.Children.Add(new TextBlock { Text = question.Text, Margin = new Thickness(0, 4, 0, 4) });
            Control input = question.Options.Count == 0 ? new TextBox() : new ComboBox { ItemsSource = question.Options, IsEditable = true };
            _answers.Add(question.Id, input);
            PromptAnswers.Children.Add(input);
        }
    }

    private async void AnswerCodex(object sender, RoutedEventArgs e) => await SafeAsync(async () =>
    {
        if (_displayedPrompt is not { } prompt || !_codex.TryGetValue(_area, out var lane)) return;
        var answers = _answers.ToDictionary(pair => pair.Key, pair => pair.Value is TextBox box ? box.Text : ((ComboBox)pair.Value).Text);
        await lane.Session.AnswerAsync(prompt, sender == ApprovePrompt, answers);
        lane.Prompts.Dequeue();
        if (ReferenceEquals(_codex.GetValueOrDefault(_area), lane)) ShowPrompt(lane);
    });

    private async void ViewChanged(object sender, SelectionChangedEventArgs e)
    {
        if (!_ready || e.Source != Views) return;
        if (Views.SelectedItem == FreebuffTab) await SafeAsync(InitializeTerminalAsync);
        if (Views.SelectedItem == CodexTab && _store.LoadSessions(_area).CodexThread is not null)
            await SafeAsync(() => GetCodexLaneAsync(_area));
    }

    private async Task InitializeTerminalAsync()
    {
        if (_terminalInitializing || TerminalView.CoreWebView2 is not null) return;
        _terminalInitializing = true;
        try
        {
            var environment = await CoreWebView2Environment.CreateAsync(userDataFolder: Path.Combine(_store.HomeRoot, "WebView"));
            await TerminalView.EnsureCoreWebView2Async(environment);
            var web = TerminalView.CoreWebView2 ?? throw new InvalidOperationException("The terminal WebView could not start.");
            web.Settings.AreDefaultContextMenusEnabled = false;
            web.Settings.AreDevToolsEnabled = false;
            web.Settings.AreHostObjectsAllowed = false;
            web.SetVirtualHostNameToFolderMapping("terminal.threadbound.invalid", Path.Combine(AppContext.BaseDirectory, "Terminal"),
                CoreWebView2HostResourceAccessKind.Deny);
            web.NavigationStarting += (_, e) => { if (e.Uri != TerminalAddress) e.Cancel = true; };
            web.FrameNavigationStarting += (_, e) => e.Cancel = true;
            web.NewWindowRequested += (_, e) => e.Handled = true;
            web.PermissionRequested += (_, e) => e.State = CoreWebView2PermissionState.Deny;
            web.WebMessageReceived += TerminalMessage;
            web.Navigate(TerminalAddress);
        }
        finally { _terminalInitializing = false; }
    }

    private void TerminalMessage(object? sender, CoreWebView2WebMessageReceivedEventArgs e) => Safe(() =>
    {
        if (e.Source != TerminalAddress) return;
        using var message = JsonDocument.Parse(e.WebMessageAsJson);
        var payload = message.RootElement;
        var lane = _freebuff.GetValueOrDefault(_area);
        switch (payload.GetProperty("type").GetString())
        {
            case "ready": _terminalReady = true; ShowFreebuffLane(); break;
            case "input" when Views.SelectedItem == FreebuffTab:
                if (payload.GetProperty("text").GetString() is { } text) lane?.Session?.Write(text);
                break;
            case "resize":
                _columns = Math.Clamp(payload.GetProperty("columns").GetInt32(), 10, 500);
                _rows = Math.Clamp(payload.GetProperty("rows").GetInt32(), 4, 300);
                lane?.Session?.Resize(_columns, _rows);
                break;
        }
    });

    private async void StartFreebuff(object sender, RoutedEventArgs e) => await SafeAsync(async () =>
    {
        await InitializeTerminalAsync();
        var area = _area;
        if (_freebuff.GetValueOrDefault(area)?.Session is not null)
        {
            TerminalView.Focus();
            return;
        }
        if (!OperatingSystem.IsWindowsVersionAtLeast(10, 0, 17763)) throw new PlatformNotSupportedException("Embedded Freebuff requires Windows 10 version 1809 or later.");
        _freebuffPath ??= PortableFreebuff() ?? FindOnPath("freebuff.exe");
        if (_freebuffPath is null || !File.Exists(_freebuffPath))
            throw new FileNotFoundException("Freebuff CLI was not found. Choose the official freebuff.exe with Choose CLI.");
        var saved = _store.LoadSessions(area);
        string[] arguments = saved.FreebuffConversation is { Length: > 0 } id ? ["--continue", id] : [];
        var lane = new FreebuffLane();
        _freebuff[area] = lane;
        ShowFreebuffLane();
        try
        {
            lane.Session = new FreebuffSession(_freebuffPath, arguments, _store.Root,
                text => Dispatch(() =>
                {
                    AppendBounded(lane.Buffer, text);
                    if (_area == area && ReferenceEquals(_freebuff.GetValueOrDefault(area), lane))
                        PostTerminal(new { type = "output", text });
                }),
                code => Dispatch(() =>
                {
                    lane.Session = null;
                    lane.Result = $"Freebuff session ended (code {code?.ToString() ?? "unknown"}).";
                    if (_area == area && ReferenceEquals(_freebuff.GetValueOrDefault(area), lane)) ShowFreebuffLane();
                }), _columns, _rows);
            lane.Result = $"Freebuff · {area} · {_store.Root}";
            ShowFreebuffLane();
            TerminalView.Focus();
        }
        catch { _freebuff.Remove(area); ShowFreebuffLane(); throw; }
    });

    private void ShowFreebuffLane()
    {
        var lane = _freebuff.GetValueOrDefault(_area);
        var id = _store.LoadSessions(_area).FreebuffConversation;
        FreebuffStatus.Text = lane?.Result ?? (id is null
            ? $"Start Freebuff for {_area}. Use /history inside the tab to find earlier conversations."
            : $"Resume the linked Freebuff conversation for {_area}.");
        PostTerminal(new { type = "reset", text = lane?.Buffer.ToString() ?? "" });
        lane?.Session?.Resize(_columns, _rows);
    }

    private void PasteFreebuff(object sender, RoutedEventArgs e) => Safe(() =>
    {
        if (!_terminalReady || _freebuff.GetValueOrDefault(_area)?.Session is null)
            throw new InvalidOperationException("Start Freebuff and wait for its message prompt before inserting the brief.");
        // Keep insertion as editable text even when the terminal is outside bracketed paste mode.
        var brief = Regex.Replace(CurrentBrief(), @"[\x00-\x1F\x7F-\x9F]+", " ").Trim();
        PostTerminal(new { type = "paste", text = brief });
    });

    private void StopFreebuff(object sender, RoutedEventArgs e) => _freebuff.GetValueOrDefault(_area)?.Session?.Dispose();

    private void ChooseFreebuff(object sender, RoutedEventArgs e) => Safe(() =>
    {
        var dialog = new OpenFileDialog { Filter = "Freebuff CLI (freebuff.exe)|freebuff.exe", Title = "Locate the Freebuff CLI" };
        if (dialog.ShowDialog(this) != true) return;
        if (!Path.GetFileName(dialog.FileName).Equals("freebuff.exe", StringComparison.OrdinalIgnoreCase))
            throw new ArgumentException("Choose the official CLI executable named freebuff.exe.");
        _freebuffPath = dialog.FileName;
        SetStatus($"Freebuff CLI selected: {_freebuffPath}");
    });

    private void LinkFreebuff(object sender, RoutedEventArgs e) => Safe(() =>
    {
        var id = AskText("Link Freebuff conversation", "Conversation ID for this work area. Leave blank to clear the link.",
            _store.LoadSessions(_area).FreebuffConversation);
        if (id is null) return;
        if (id.Length > 0 && !Regex.IsMatch(id, "^[A-Za-z0-9][A-Za-z0-9_-]{1,127}$", RegexOptions.CultureInvariant))
            throw new ArgumentException("Enter a Freebuff conversation ID from its history.");
        _store.SaveSessions(_area, previous => previous with { FreebuffConversation = id.Length == 0 ? null : id });
        ShowFreebuffLane();
        SetStatus($"Saved the Freebuff conversation link for {_area}.");
    });

    private string? AskText(string title, string label, string? current)
    {
        var stack = new StackPanel { Margin = new Thickness(15) };
        stack.Children.Add(new TextBlock { Text = label, TextWrapping = TextWrapping.Wrap });
        var input = new TextBox { Text = current ?? "", Margin = new Thickness(0, 8, 0, 8) };
        stack.Children.Add(input);
        var dialog = new Window { Owner = this, Title = title, Content = stack, Width = 420,
            SizeToContent = SizeToContent.Height, WindowStartupLocation = WindowStartupLocation.CenterOwner, ResizeMode = ResizeMode.NoResize };
        var save = new Button { Content = "Save", IsDefault = true, HorizontalAlignment = HorizontalAlignment.Right, Padding = new Thickness(12, 5, 12, 5) };
        save.Click += (_, _) => dialog.DialogResult = true;
        stack.Children.Add(save);
        dialog.Loaded += (_, _) => { input.Focus(); input.SelectAll(); };
        return dialog.ShowDialog() == true ? input.Text.Trim() : null;
    }

    private void PostTerminal(object message)
    {
        if (_terminalReady) TerminalView.CoreWebView2?.PostWebMessageAsJson(JsonSerializer.Serialize(message));
    }

    private void Dispatch(Action action)
    {
        if (!_closing.IsCancellationRequested) Dispatcher.BeginInvoke(new Action(() =>
        {
            if (!_closing.IsCancellationRequested) Safe(action);
        }));
    }

    private static void AppendBounded(StringBuilder buffer, string text)
    {
        buffer.Append(text);
        const int limit = 384_000;
        if (buffer.Length > limit) buffer.Remove(0, buffer.Length - limit);
    }

    private string? PortableFreebuff()
    {
        var path = Path.Combine(_store.StateRoot, "Agents", "Freebuff", "freebuff.exe");
        return File.Exists(path) ? path : null;
    }

    private static string? FindOnPath(string file)
    {
        foreach (var folder in (Environment.GetEnvironmentVariable("PATH") ?? "").Split(Path.PathSeparator, StringSplitOptions.RemoveEmptyEntries))
        {
            var candidate = Path.Combine(folder.Trim('"'), file);
            if (File.Exists(candidate)) return candidate;
        }
        return null;
    }

    private static string? Argument(string[] args, string name)
    {
        var index = Array.IndexOf(args, name);
        return index >= 0 && index < args.Length - 1 ? args[index + 1] : null;
    }

    private bool Safe(Action action)
    {
        try { action(); return true; }
        catch (Exception error) { SetStatus(error.Message); return false; }
    }

    private async Task SafeAsync(Func<Task> action)
    {
        try { await action(); }
        catch (OperationCanceledException) when (_closing.IsCancellationRequested) { }
        catch (Exception error) { SetStatus(error.Message); }
    }

    private void SetStatus(string status) => StatusLine.Text = status;

    private sealed class CodexLane(CodexSession session)
    {
        public CodexSession Session { get; } = session;
        public Task Connected { get; set; } = Task.CompletedTask;
        public StringBuilder Text { get; } = new();
        public Queue<CodexPrompt> Prompts { get; } = new();
        public string Status { get; set; } = "";
        public bool Sending { get; set; }
    }

    private sealed class FreebuffLane
    {
        public FreebuffSession? Session { get; set; }
        public StringBuilder Buffer { get; } = new();
        public string Result { get; set; } = "Starting Freebuff…";
    }

    private sealed record CheckpointRow(Checkpoint Item, string Title, string Status);
}
