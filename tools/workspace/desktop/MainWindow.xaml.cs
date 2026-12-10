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
    private static readonly TimeSpan ChatRefreshInterval = TimeSpan.FromSeconds(6);
    private readonly Dictionary<string, CodexLane> _codex = new();
    private readonly Dictionary<string, (string Id, string Transcript)> _savedCodex = new();
    private readonly Dictionary<string, FreebuffLane> _freebuff = new();
    private readonly List<FileSystemWatcher> _watchers = [];
    private readonly CancellationTokenSource _closing = new();
    private readonly DispatcherTimer _reloadTimer = new() { Interval = TimeSpan.FromMilliseconds(450) };
    private readonly DispatcherTimer _clock = new() { Interval = TimeSpan.FromSeconds(30) };
    private readonly DispatcherTimer _chatClock = new() { Interval = ChatRefreshInterval };
    private readonly Dictionary<string, Control> _answers = new();
    private AgentWindowHost? _codexHost;
    private AgentWindowHost? _freebuffHost;
    private ProjectStore _store = null!;
    private Milestone? _milestone;
    private Checkpoint? _checkpoint;
    private TaskPlan _loadedPlan = new();
    private IReadOnlyList<Activity> _commits = [];
    private string _launcher = "";
    private string _codexPath = "";
    private string? _freebuffPath;
    private CodexSession? _codexReader;
    private bool _readingCodex;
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
        AgentWindowHost.InitializeWorkspaceWindow(this);
        Loaded += (_, _) => Safe(InitializeWorkspace);
        _reloadTimer.Tick += (_, _) =>
        {
            _reloadTimer.Stop();
            Safe(ReloadProject);
        };
        _clock.Tick += (_, _) => Safe(() => { ShowBrief(); _ = RefreshCommitsAsync(); });
        _chatClock.Tick += async (_, _) =>
        {
            Safe(RefreshDockedWindows);
            await RefreshSavedCodexAsync();
        };
        Closing += (_, args) =>
        {
            if (_ready && !Safe(() =>
            {
                PersistPlan();
                Undock(DesktopAgent.Codex);
                Undock(DesktopAgent.Freebuff);
            })) args.Cancel = true;
        };
        Closed += (_, _) =>
        {
            _closing.Cancel();
            _clock.Stop();
            _chatClock.Stop();
            _reloadTimer.Stop();
            foreach (var watcher in _watchers) watcher.Dispose();
            foreach (var lane in _codex.Values) lane.Session.Dispose();
            _codexReader?.Dispose();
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
        ApplyAgentLayout();
        BindMilestone(position.Checkpoint);
        ShowCodexLane();
        ShowFreebuffLane();
        Watch(Path.GetDirectoryName(_store.WorklistPath)!, Path.GetFileName(_store.WorklistPath), subdirectories: false);
        Directory.CreateDirectory(_store.StateRoot);
        Watch(_store.StateRoot, "*.json", subdirectories: true);
        _clock.Start();
        _chatClock.Start();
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
                && !file.Contains($"{Path.DirectorySeparatorChar}markups{Path.DirectorySeparatorChar}", StringComparison.OrdinalIgnoreCase)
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
        var queue = _store.ReviewsWaiting(_milestone);
        if (!ReviewItems.Items.Cast<WaitingReview>().SequenceEqual(queue))
        {
            var selected = (ReviewItems.SelectedItem as WaitingReview)?.Checkpoint.Id;
            ReviewItems.ItemsSource = queue;
            ReviewItems.SelectedItem = queue.FirstOrDefault(item => item.Checkpoint.Id == selected) ?? queue.FirstOrDefault();
        }
        HomeReviewInbox.Content = queue.Count > 0 ? $"Review inbox ({queue.Count})" : "Review inbox";
        ReviewSummary.Text = queue.Count switch
        {
            0 => "You’re caught up. Send a checkpoint here from Plan when it’s ready for your decision.",
            1 => "1 checkpoint waiting for your decision.",
            _ => $"{queue.Count} checkpoints waiting for your decision."
        };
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
        _ = RefreshSavedCodexAsync();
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
        ActiveCheckpointSummary.Text = $"{item.Id}  ·  {(item.Complete ? "Complete" : _loadedPlan.Status)}";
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
    private void OpenReviewInbox(object sender, RoutedEventArgs e) => Views.SelectedItem = ReviewTab;

    private void ToggleProjectPane(object sender, RoutedEventArgs e)
    {
        var show = ProjectPane.Visibility != Visibility.Visible;
        ProjectPane.Visibility = show ? Visibility.Visible : Visibility.Collapsed;
        ProjectColumn.Width = new GridLength(show ? 236 : 0);
        ProjectGutter.Width = new GridLength(show ? 14 : 0);
        ToggleProjectButton.Content = show ? "Hide checkpoints" : "Show checkpoints";
    }

    private void AgentModeChanged(object sender, RoutedEventArgs e)
    {
        if (_ready) ApplyAgentLayout();
    }

    private void ApplyAgentLayout()
    {
        var split = SplitMode.IsChecked == true;
        var showCodex = split || CodexMode.IsChecked == true;
        var showFreebuff = split || FreebuffMode.IsChecked == true;
        CodexDesk.Visibility = showCodex ? Visibility.Visible : Visibility.Collapsed;
        FreebuffDesk.Visibility = showFreebuff ? Visibility.Visible : Visibility.Collapsed;
        AgentSplitter.Visibility = split ? Visibility.Visible : Visibility.Collapsed;
        CodexDeskColumn.Width = showCodex ? new GridLength(1, GridUnitType.Star) : new GridLength(0);
        FreebuffDeskColumn.Width = showFreebuff ? new GridLength(1, GridUnitType.Star) : new GridLength(0);
        CodexDeskColumn.MinWidth = split ? 280 : 0;
        FreebuffDeskColumn.MinWidth = split ? 280 : 0;
        AgentSplitColumn.Width = new GridLength(split ? 8 : 0);
        AgentDesk.Visibility = AgentsTab.IsSelected ? Visibility.Visible : Visibility.Collapsed;
    }

    private void CopyCheckpointBrief(object sender, RoutedEventArgs e) => Safe(() =>
    {
        Clipboard.SetText(CurrentBrief());
        SetStatus("Checkpoint brief copied. Paste it into the agent chat when needed.");
    });

    private async void DockAgentWindow(object sender, RoutedEventArgs e)
    {
        var agent = ReferenceEquals(sender, CodexDockButton) ? DesktopAgent.Codex : DesktopAgent.Freebuff;
        var button = (Button)sender;
        button.IsEnabled = false;
        try
        {
            await SafeAsync(async () =>
            {
                if (DockedHost(agent) is not null)
                {
                    Undock(agent);
                    SetStatus($"{agent} returned to its desktop window.");
                    return;
                }

                var candidates = AgentWindowHost.Find(agent);
                if (candidates.Length == 0)
                {
                    AgentWindowHost.OpenAgent(agent);
                    SetStatus($"Opening {agent} desktop…");
                    for (var attempt = 0; attempt < 30 && candidates.Length == 0; attempt++)
                    {
                        await Task.Delay(400, _closing.Token);
                        candidates = AgentWindowHost.Find(agent);
                    }
                }
                if (candidates.Length == 0)
                    throw new InvalidOperationException($"Open the {agent} desktop window from Start and try docking it again.");
                if (_closing.IsCancellationRequested) return;
                var window = candidates.Length == 1 ? candidates[0] : PickAgentWindow(agent, candidates);
                if (window is null) return;
                if (AgentDesk.Visibility != Visibility.Visible || !DockSlot(agent).IsVisible)
                {
                    SetStatus($"{agent} is open. Select its pane and click Dock when you’re ready.");
                    return;
                }
                DockDesktopWindow(agent, window);
                SetStatus($"{agent} is docked. Its desktop conversations are available in the pane.");
            });
        }
        finally { button.IsEnabled = true; }
    }

    private AgentWindow? PickAgentWindow(DesktopAgent agent, AgentWindow[] windows)
    {
        var list = new ListBox { ItemsSource = windows, DisplayMemberPath = nameof(AgentWindow.Title), SelectedIndex = 0 };
        var button = new Button { Content = "Dock selected window", IsDefault = true, Margin = new Thickness(0, 8, 0, 0) };
        var content = new DockPanel { Margin = new Thickness(14) };
        DockPanel.SetDock(button, Dock.Bottom);
        content.Children.Add(button);
        content.Children.Add(list);
        var dialog = new Window
        {
            Title = $"Choose a {agent} window", Owner = this, Content = content,
            Background = Background, Foreground = Foreground, Resources = Resources,
            WindowStartupLocation = WindowStartupLocation.CenterOwner, Width = 490, Height = 330
        };
        button.Click += (_, _) => { if (list.SelectedItem is AgentWindow) dialog.DialogResult = true; };
        return dialog.ShowDialog() == true ? list.SelectedItem as AgentWindow : null;
    }

    private Border DockSlot(DesktopAgent agent) => agent == DesktopAgent.Codex ? CodexNativeSlot : FreebuffNativeSlot;
    private AgentWindowHost? DockedHost(DesktopAgent agent) => agent == DesktopAgent.Codex ? _codexHost : _freebuffHost;

    private void DockDesktopWindow(DesktopAgent agent, AgentWindow target)
    {
        var slot = DockSlot(agent);
        var host = new AgentWindowHost();
        slot.Child = host;
        try
        {
            slot.UpdateLayout();
            host.Attach(target);
        }
        catch
        {
            slot.Child = null;
            host.Dispose();
            throw;
        }
        SetDockedHost(agent, host);
    }

    private void Undock(DesktopAgent agent)
    {
        if (DockedHost(agent) is not { } host) return;
        host.Detach();
        DockSlot(agent).Child = null;
        host.Dispose();
        SetDockedHost(agent, null);
    }

    private void SetDockedHost(DesktopAgent agent, AgentWindowHost? host)
    {
        var isCodex = agent == DesktopAgent.Codex;
        if (isCodex) _codexHost = host;
        else _freebuffHost = host;
        (isCodex ? CodexDockHelp : FreebuffDockHelp).Visibility = host is null ? Visibility.Visible : Visibility.Collapsed;
        (isCodex ? CodexDockButton : FreebuffDockButton).Content = $"{(host is null ? "Dock" : "Undock")} {agent}";
    }

    private void RefreshDockedWindows()
    {
        foreach (var agent in new[] { DesktopAgent.Codex, DesktopAgent.Freebuff })
        {
            if (DockedHost(agent) is not { Attached: false } host) continue;
            host.ForgetClosedWindow();
            Undock(agent);
        }
    }

    private void QueueReview(object sender, RoutedEventArgs e) => Safe(() =>
    {
        if (_checkpoint is not { Complete: false } checkpoint)
            throw new InvalidOperationException("Choose a checkpoint that’s still open in the worklist.");
        PlanStatus.SelectedItem = "Ready for review";
        PersistPlan();
        Views.SelectedItem = ReviewTab;
        ReviewItems.SelectedItem = ReviewItems.Items.Cast<WaitingReview>().FirstOrDefault(item => item.Checkpoint.Id == checkpoint.Id);
        SetStatus($"{checkpoint.Id} is ready for review.");
    });

    private void OpenQueuedReview(object sender, RoutedEventArgs e) => Safe(() =>
    {
        if (ReviewItems.SelectedItem is not WaitingReview review) return;
        if (_checkpoint?.Id != review.Checkpoint.Id)
            Checkpoints.SelectedItem = Checkpoints.Items.Cast<CheckpointRow>().FirstOrDefault(row => row.Item.Id == review.Checkpoint.Id);
        if (_checkpoint?.Id == review.Checkpoint.Id) Views.SelectedItem = EvidenceTab;
    });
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

    private void MarkUpEvidence(object sender, RoutedEventArgs e) => Safe(() =>
    {
        if (_checkpoint is not { } checkpoint) return;
        var reference = EvidencePath.Text.Trim();
        if (reference.Length == 0 && EvidenceList.SelectedItem is Evidence item) reference = item.Path;
        if (Path.GetExtension(reference).ToLowerInvariant() is not (".png" or ".jpg" or ".jpeg" or ".bmp" or ".gif"))
            throw new ArgumentException("Select or choose a PNG, JPEG, BMP, or GIF image in Evidence.");
        var path = _store.ResolveEvidence(reference);
        string hash;
        BitmapSource image;
        using (var input = File.OpenRead(path))
        {
            hash = ProjectStore.ImageHash(input);
            input.Position = 0;
            image = BitmapFrame.Create(input, BitmapCreateOptions.PreservePixelFormat, BitmapCacheOption.OnLoad);
        }
        var markup = _store.LoadMarkup(checkpoint.Id, path, hash);
        ImageMarkup? saved = null;
        var editor = new ImageMarkupWindow(this, image, markup, (edited, render) =>
            saved = _store.SaveMarkup(checkpoint.Id, edited, render));
        if (editor.ShowDialog() != true || saved is null) return;
        ShowCheckpoint();
        EvidenceList.SelectedItem = EvidenceList.Items.Cast<Evidence>().FirstOrDefault(item => item.Path == saved.Export);
        EvidencePath.Text = saved.Export;
        SetStatus($"Saved {saved.Marks.Count} marks and an annotated copy for {checkpoint.Id}.");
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

    private async void OpenCodexHistory(object sender, RoutedEventArgs e) => await SafeAsync(async () =>
    {
        if (!File.Exists(_codexPath)) throw new FileNotFoundException("Start the workspace from its desktop shortcut to locate Codex.");
        var area = _area;
        SetStatus("Loading Threadbound’s Codex conversations…");
        using var browser = new CodexSession(_codexPath, _store.Root);
        await browser.OpenAsync();
        var entries = await browser.ListHistoryAsync();
        var selection = ShowHistory("Codex history", "Local conversations for this Threadbound checkout.",
            entries, _store.LoadSessions(area).CodexThread, browser.ListHistoryAsync, (entry, earlier) => browser.ReadHistoryAsync(entry.Id, earlier));
        SetStatus("");
        if (selection?.Thread is not { } thread) return;
        LinkCodexThread(area, thread.Id);
    });

    private void LinkCodex(object sender, RoutedEventArgs e) => Safe(() =>
    {
        var id = AskText("Link Codex thread", "Local App Server thread ID for this work area. Leave blank to start a new thread.",
            _store.LoadSessions(_area).CodexThread);
        if (id is null) return;
        if (id.Length > 0 && !Regex.IsMatch(id, "^[A-Za-z0-9][A-Za-z0-9_-]{1,127}$", RegexOptions.CultureInvariant))
            throw new ArgumentException("Enter a Codex thread ID.");
        LinkCodexThread(_area, id.Length == 0 ? null : id);
        SetStatus($"Saved the Codex thread link for {_area}.");
    });

    private void LinkCodexThread(string area, string? id)
    {
        if (_store.LoadSessions(area).CodexThread == id) return;
        if (_codex.ContainsKey(area))
            throw new InvalidOperationException("Finish or stop the current Codex turn before changing the linked thread.");
        _store.SaveSessions(area, previous => previous with { CodexThread = id });
        _savedCodex.Remove(area);
        if (_area == area)
        {
            ShowCodexLane();
            _ = RefreshSavedCodexAsync();
        }
    }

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
                var thread = lane.Session.ThreadId;
                if (thread is not null && _store.LoadSessions(area).CodexThread != thread)
                    _store.SaveSessions(area, previous => previous with { CodexThread = thread });
                if (_area == area && CodexInput.Text.Trim() == request) CodexInput.Clear();
            }
            catch
            {
                if (lane.Session.TurnId is null && lane.Prompts.Count == 0) RetireCodexLane(area, lane);
                throw;
            }
            finally
            {
                lane.Sending = false;
                if (lane.Finished) RetireCodexLane(area, lane);
            }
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
            if (_area == area && ReferenceEquals(_codex.GetValueOrDefault(area), lane)) RenderConversation(lane.Text.ToString());
        });
        lane.Session.Status += text => Dispatch(() =>
        {
            if (!ReferenceEquals(_codex.GetValueOrDefault(area), lane)) return;
            lane.Status = text;
            if (_area == area) CodexStatus.Text = text;
            if (!text.StartsWith("Codex · ", StringComparison.Ordinal)) return;
            lane.Finished = true;
            if (!lane.Sending) RetireCodexLane(area, lane);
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
            RetireCodexLane(area, lane);
            if (_area == area) SetStatus("Codex disconnected. Your saved history can still refresh.");
        });
        ShowCodexLane();
        try
        {
            lane.Connected = lane.Session.ConnectAsync(_store.LoadSessions(area).CodexThread);
            await lane.Connected;
            return lane;
        }
        catch (Exception error)
        {
            if (ReferenceEquals(_codex.GetValueOrDefault(area), lane)) _codex.Remove(area);
            lane.Session.Dispose();
            if (_area == area) ShowCodexLane();
            if (error is IOException && error.Message.StartsWith("no rollout found for thread id", StringComparison.OrdinalIgnoreCase))
                throw new IOException("The linked Codex thread has no saved conversation here. Choose another in History or clear its link to start fresh.", error);
            if (error is IOException && error.Message.Contains("already has an active writer", StringComparison.OrdinalIgnoreCase))
                throw new IOException("Another Codex client is writing to this thread. You can still follow its saved replies here.", error);
            throw;
        }
    }

    private void RetireCodexLane(string area, CodexLane lane)
    {
        if (!ReferenceEquals(_codex.GetValueOrDefault(area), lane)) return;
        _codex.Remove(area);
        lane.Session.Dispose();
        if (lane.Session.ThreadId is { } id && id == _store.LoadSessions(area).CodexThread)
            _savedCodex[area] = (id, lane.Text.ToString());
        if (_area != area) return;
        ShowCodexLane();
        _ = RefreshSavedCodexAsync();
    }

    private void ShowCodexLane()
    {
        var lane = _codex.GetValueOrDefault(_area);
        var link = _store.LoadSessions(_area).CodexThread;
        CodexStatus.Text = lane?.Status ?? (link is null
            ? $"Send a message to start a Codex conversation for {_area}." : $"Following the saved {_area} conversation.");
        var cached = _savedCodex.GetValueOrDefault(_area);
        RenderConversation(lane?.Text.ToString() ?? (cached.Id == link ? cached.Transcript : "") ?? "");
        ShowPrompt(lane);
    }

    private void RenderConversation(string text)
    {
        if (Conversation.Text != text) Conversation.Text = text;
        Conversation.ScrollToEnd();
    }

    private async Task RefreshSavedCodexAsync()
    {
        if (!_ready || _readingCodex || !CodexTab.IsSelected || WindowState == WindowState.Minimized) return;
        var area = _area;
        try
        {
            if (_codex.ContainsKey(area) || !File.Exists(_codexPath) || _store.LoadSessions(area).CodexThread is not { } id) return;
            _readingCodex = true;
            // Reading through an unresumed server leaves this thread available to the other writer.
            if (_codexReader is null)
            {
                var reader = new CodexSession(_codexPath, _store.Root);
                _codexReader = reader;
                reader.Closed += () => Dispatch(() =>
                {
                    if (!ReferenceEquals(_codexReader, reader)) return;
                    _codexReader = null;
                    reader.Dispose();
                });
                try { await reader.OpenAsync(); }
                catch
                {
                    _codexReader = null;
                    reader.Dispose();
                    throw;
                }
            }
            if (_closing.IsCancellationRequested || _codexReader is not { } currentReader) return;
            var page = await currentReader.ReadHistoryAsync(id);
            if (_closing.IsCancellationRequested || !CodexTab.IsSelected || _area != area || _codex.ContainsKey(area) ||
                _store.LoadSessions(area).CodexThread != id) return;
            Conversation.ToolTip = "Saved local messages refresh automatically.";
            if (page.Transcript.Length == 0) return;
            var saved = new StringBuilder();
            AppendBounded(saved, page.Transcript);
            var transcript = saved.ToString();
            _savedCodex[area] = (id, transcript);
            ReplaceTranscript(Conversation, transcript);
        }
        catch (Exception error) when (error is IOException or JsonException or TimeoutException or OperationCanceledException
            or InvalidOperationException or System.ComponentModel.Win32Exception or UnauthorizedAccessException)
        {
            if (!_closing.IsCancellationRequested)
                Conversation.ToolTip = "Saved history will retry automatically. " + error.Message;
        }
        finally { _readingCodex = false; }
    }

    private static void ReplaceTranscript(TextBox textbox, string text)
    {
        if (textbox.Text == text) return;
        var offset = textbox.VerticalOffset;
        var follow = textbox.ExtentHeight - textbox.ViewportHeight - offset < 2;
        textbox.Text = text;
        if (follow) textbox.ScrollToEnd();
        else textbox.ScrollToVerticalOffset(offset);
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
        AgentDesk.Visibility = AgentsTab.IsSelected ? Visibility.Visible : Visibility.Collapsed;
        if (Views.SelectedItem == FreebuffTab) await SafeAsync(InitializeTerminalAsync);
        if (Views.SelectedItem == CodexTab) await RefreshSavedCodexAsync();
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

    private async void StartFreebuff(object sender, RoutedEventArgs e) => await SafeAsync(() =>
        StartFreebuffAsync(_area, _store.LoadSessions(_area).FreebuffConversation));

    private async Task StartFreebuffAsync(string area, string? conversationId)
    {
        await InitializeTerminalAsync();
        if (_freebuff.GetValueOrDefault(area)?.Session is not null)
        {
            TerminalView.Focus();
            return;
        }
        if (!OperatingSystem.IsWindowsVersionAtLeast(10, 0, 17763)) throw new PlatformNotSupportedException("Embedded Freebuff requires Windows 10 version 1809 or later.");
        _freebuffPath ??= PortableFreebuff() ?? FindOnPath("freebuff.exe");
        if (_freebuffPath is null || !File.Exists(_freebuffPath))
            throw new FileNotFoundException("Freebuff CLI was not found. Choose the official freebuff.exe with Choose CLI.");
        if (conversationId is { Length: > 0 } linked &&
            await Task.Run(() => new FreebuffHistory(_store.Root).FindCli(linked)) is null)
            throw new IOException("The linked Freebuff conversation could not be verified for this checkout. Open CLI history to locate it in Freebuff.");
        if (_freebuff.GetValueOrDefault(area)?.Session is not null) return;
        string[] arguments = conversationId is { Length: > 0 } id ? ["--continue", id] : [];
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
    }

    private async void OpenFreebuffHistory(object sender, RoutedEventArgs e) => await SafeAsync(async () =>
    {
        var area = _area;
        var source = new FreebuffHistory(_store.Root);
        SetStatus("Loading Threadbound’s Freebuff conversations…");
        IReadOnlyList<ChatReference> desktop = [];
        string? archiveWarning = null;
        Task<IReadOnlyList<ChatReference>> ReadCatalogAsync() => Task.Run<IReadOnlyList<ChatReference>>(() =>
        {
            var histories = new List<ChatReference>(source.ListCli());
            try { desktop = source.ListDesktop(); archiveWarning = null; }
            catch (Exception error) when (error is IOException or UnauthorizedAccessException or DllNotFoundException or EntryPointNotFoundException)
            {
                archiveWarning = error.Message;
            }
            return histories.Concat(desktop).OrderByDescending(entry => entry.Updated).ToArray();
        });
        var entries = await ReadCatalogAsync();
        SetStatus(archiveWarning ?? "");
        var choice = ShowHistory("Freebuff history", archiveWarning ?? "CLI conversations can resume here. Desktop entries show the history available on this PC.",
            entries, _store.LoadSessions(area).FreebuffConversation, ReadCatalogAsync, (entry, earlier) => entry.Source == ChatSource.FreebuffDesktop
                ? Task.Run(() => source.ReadDesktop(entry, earlier))
                : Task.FromResult(new ChatPage("Choose Resume to load the full conversation in the Freebuff tab.")), showCliHistory: true);
        if (choice?.OpenCliHistory == true)
        {
            var active = _freebuff.GetValueOrDefault(area)?.Session is not null;
            if (!active) await StartFreebuffAsync(area, null);
            var inserted = active && _terminalReady;
            if (inserted) PostTerminal(new { type = "paste", text = "/history" });
            SetStatus(inserted
                ? "Freebuff’s /history is in the terminal input. Press Enter at its message prompt."
                : "When Freebuff reaches its message prompt, enter /history to open its conversation list.");
            return;
        }
        if (choice?.Thread is not { } thread) return;
        if (_freebuff.GetValueOrDefault(area)?.Session is not null)
            throw new InvalidOperationException("Close the current Freebuff session before resuming an earlier conversation.");
        await StartFreebuffAsync(area, thread.Id);
        _store.SaveSessions(area, previous => previous with { FreebuffConversation = thread.Id });
        SetStatus($"Resuming {thread.Title} in {area}.");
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
        if (id.Length > 0 && new FreebuffHistory(_store.Root).FindCli(id) is null)
            throw new ArgumentException("Choose a Freebuff CLI conversation from this checkout’s History.");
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

    private sealed record HistoryChoice(ChatReference? Thread = null, bool OpenCliHistory = false);

    private HistoryChoice? ShowHistory(string title, string caption, IReadOnlyList<ChatReference> entries, string? currentId,
        Func<Task<IReadOnlyList<ChatReference>>> refreshList, Func<ChatReference, string?, Task<ChatPage>> read,
        bool showCliHistory = false)
    {
        Brush ink = (Brush)Resources["Ink"];
        Brush muted = (Brush)Resources["Muted"];
        var panel = new Grid { Margin = new Thickness(17) };
        panel.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        panel.RowDefinitions.Add(new RowDefinition());
        panel.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        panel.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(292) });
        panel.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(12) });
        panel.ColumnDefinitions.Add(new ColumnDefinition());
        var heading = new StackPanel { Margin = new Thickness(0, 0, 0, 12) };
        heading.Children.Add(new TextBlock { Text = title, FontSize = 23, FontWeight = FontWeights.SemiBold });
        heading.Children.Add(new TextBlock { Text = caption, Foreground = muted, Margin = new Thickness(0, 4, 0, 0) });
        var refreshStatus = new TextBlock { Text = "Updates automatically while open.", Foreground = muted, FontSize = 12 };
        heading.Children.Add(refreshStatus);
        panel.Children.Add(heading);
        Grid.SetColumnSpan(heading, 3);
        var list = new ListBox { ToolTip = "Saved project conversations", HorizontalContentAlignment = HorizontalAlignment.Stretch };
        System.Windows.Automation.AutomationProperties.SetName(list, "Saved conversations");
        Grid.SetRow(list, 1);
        panel.Children.Add(list);
        var updatingList = false;
        ListBoxItem? FillList(IEnumerable<ChatReference> references, Func<ChatReference, bool> match)
        {
            list.Items.Clear();
            ListBoxItem? matching = null;
            foreach (var entry in references)
            {
                var row = new StackPanel();
                row.Children.Add(new TextBlock { Text = entry.Title, TextWrapping = TextWrapping.Wrap });
                row.Children.Add(new TextBlock { Text = entry.Detail, Foreground = muted, FontSize = 12, Margin = new Thickness(0, 3, 0, 0) });
                var item = new ListBoxItem { Tag = entry, Content = row };
                list.Items.Add(item);
                if (matching is null && match(entry)) matching = item;
            }
            return matching ?? list.Items.OfType<ListBoxItem>().FirstOrDefault();
        }
        var initialItem = FillList(entries, entry => entry.Id == currentId);
        var preview = new TextBox
        {
            IsReadOnly = true, AcceptsReturn = true, TextWrapping = TextWrapping.Wrap,
            VerticalScrollBarVisibility = ScrollBarVisibility.Auto,
            Text = entries.Count == 0
                ? (showCliHistory ? "Open CLI history to browse any earlier sessions recognized by Freebuff." : "There are no matching local Codex conversations for this checkout.")
                : "Select a conversation."
        };
        System.Windows.Automation.AutomationProperties.SetName(preview, "Conversation transcript");
        Grid.SetRow(preview, 1);
        Grid.SetColumn(preview, 2);
        panel.Children.Add(preview);
        var actions = new WrapPanel { Margin = new Thickness(0, 12, 0, 0) };
        Grid.SetRow(actions, 2);
        Grid.SetColumnSpan(actions, 3);
        panel.Children.Add(actions);
        var resume = new Button { Content = $"{(showCliHistory ? "Resume" : "Open")} in {_area}", Style = (Style)Resources["Primary"], IsEnabled = false };
        var older = new Button { Content = "Earlier messages", IsEnabled = false };
        var latest = new Button { Content = "Latest messages", Visibility = Visibility.Collapsed };
        var close = new Button { Content = "Close", IsCancel = true };
        actions.Children.Add(resume);
        actions.Children.Add(older);
        actions.Children.Add(latest);
        var dialog = new Window
        {
            Owner = this, Title = title, Content = panel, Resources = Resources, Background = Background, Foreground = ink,
            FontFamily = FontFamily, FontSize = FontSize, Width = 900, Height = 610, MinWidth = 680, MinHeight = 420,
            WindowStartupLocation = WindowStartupLocation.CenterOwner
        };
        HistoryChoice? result = null;
        ChatReference? selected = null;
        string? cursor = null;
        var generation = 0;
        var closed = false;
        var reading = false;
        var showingEarlier = false;
        var refreshing = false;
        var clock = new DispatcherTimer { Interval = ChatRefreshInterval };
        dialog.Closed += (_, _) => { closed = true; clock.Stop(); };
        async Task ReadPageAsync(bool previous, bool background = false)
        {
            var entry = selected;
            if (entry is null) return;
            var revision = ++generation;
            var start = previous ? cursor : null;
            reading = true;
            if (!background)
            {
                older.IsEnabled = false;
                if (!previous) preview.Text = "Loading conversation…";
            }
            try
            {
                var page = await read(entry, start);
                if (closed || revision != generation) return;
                cursor = page.Earlier == start ? null : page.Earlier;
                var text = page.Transcript.Length > 0 ? page.Transcript : "There are no stored messages in this view.";
                if (background) ReplaceTranscript(preview, text);
                else
                {
                    preview.Text = previous ? text + "\n" + preview.Text : text;
                    if (!previous) preview.ScrollToEnd();
                }
                older.IsEnabled = cursor is not null;
            }
            catch (Exception error)
            {
                if (closed || revision != generation) return;
                if (background) refreshStatus.Text = "Couldn’t refresh the transcript. Retrying automatically.";
                else preview.Text = error.Message;
            }
            finally { if (revision == generation) reading = false; }
        }
        async Task SelectConversationAsync()
        {
            selected = (list.SelectedItem as ListBoxItem)?.Tag as ChatReference;
            resume.IsEnabled = selected?.CanResume == true;
            cursor = null;
            showingEarlier = false;
            latest.Visibility = Visibility.Collapsed;
            older.IsEnabled = false;
            if (selected is null)
            {
                generation++;
                reading = false;
                preview.Text = "There are no matching saved conversations.";
                return;
            }
            await ReadPageAsync(previous: false);
        }
        list.SelectionChanged += async (_, _) =>
        {
            if (!updatingList) await SelectConversationAsync();
        };
        older.Click += async (_, _) =>
        {
            if (cursor is null) return;
            showingEarlier = true;
            latest.Visibility = Visibility.Visible;
            await ReadPageAsync(previous: true);
        };
        latest.Click += async (_, _) => await SelectConversationAsync();
        clock.Tick += async (_, _) =>
        {
            if (refreshing) return;
            refreshing = true;
            try
            {
                var updated = await refreshList();
                if (closed) return;
                refreshStatus.Text = "Updates automatically while open.";
                if (!entries.SequenceEqual(updated))
                {
                    var previous = selected;
                    updatingList = true;
                    try
                    {
                        list.SelectedItem = FillList(updated, entry => previous is not null && entry.Id == previous.Id && entry.Source == previous.Source);
                        entries = updated;
                    }
                    finally { updatingList = false; }
                    var current = (list.SelectedItem as ListBoxItem)?.Tag as ChatReference;
                    if (current?.Id != previous?.Id || current?.Source != previous?.Source)
                    {
                        await SelectConversationAsync();
                        return;
                    }
                    selected = current;
                }
                if (!reading && !showingEarlier && selected is not null)
                    await ReadPageAsync(previous: false, background: true);
                else if (showingEarlier)
                    refreshStatus.Text = "Conversation list updates automatically. Select Latest messages to follow new messages.";
            }
            catch (Exception)
            {
                if (!closed) refreshStatus.Text = "Couldn’t refresh history. Retrying automatically.";
            }
            finally { refreshing = false; }
        };
        resume.Click += (_, _) =>
        {
            if (selected?.CanResume != true) return;
            result = new HistoryChoice(selected);
            dialog.DialogResult = true;
        };
        if (showCliHistory)
        {
            var cli = new Button { Content = "Open CLI history" };
            cli.Click += (_, _) => { result = new HistoryChoice(OpenCliHistory: true); dialog.DialogResult = true; };
            actions.Children.Add(cli);
        }
        actions.Children.Add(close);
        dialog.Loaded += (_, _) =>
        {
            list.SelectedItem = initialItem;
            clock.Start();
        };
        dialog.ShowDialog();
        return result;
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
        public bool Finished { get; set; }
    }

    private sealed class FreebuffLane
    {
        public FreebuffSession? Session { get; set; }
        public StringBuilder Buffer { get; } = new();
        public string Result { get; set; } = "Starting Freebuff…";
    }

    private sealed record CheckpointRow(Checkpoint Item, string Title, string Status);
}
