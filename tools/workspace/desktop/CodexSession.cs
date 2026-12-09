using System.Collections.Concurrent;
using System.Diagnostics;
using System.IO;
using System.Text;
using System.Text.Json;

namespace ThreadboundWorkspace;

internal sealed record CodexQuestion(string Id, string Text, IReadOnlyList<string> Options);
internal sealed record CodexPrompt(JsonElement Id, string Title, string Details, IReadOnlyList<CodexQuestion> Questions,
    bool CanApprove, string DeclineDecision);

internal sealed class CodexSession(string executable, string directory) : IDisposable
{
    private readonly ConcurrentDictionary<long, TaskCompletionSource<JsonElement>> _pending = new();
    private readonly SemaphoreSlim _writeGate = new(1, 1);
    private readonly CancellationTokenSource _lifetime = new();
    private Process? _process;
    private long _nextId;
    public string? ThreadId { get; private set; }
    public string? TurnId { get; private set; }
    public event Action<string>? Transcript;
    public event Action<string>? Status;
    public event Action<CodexPrompt>? Prompt;
    public event Action? Closed;

    public async Task OpenAsync()
    {
        if (_process is not null) throw new InvalidOperationException("This Codex server is already connected.");
        var start = new ProcessStartInfo(executable)
        {
            WorkingDirectory = directory, UseShellExecute = false, CreateNoWindow = true,
            RedirectStandardInput = true, RedirectStandardOutput = true, RedirectStandardError = true,
            StandardInputEncoding = new UTF8Encoding(false), StandardOutputEncoding = Encoding.UTF8,
            StandardErrorEncoding = Encoding.UTF8
        };
        start.ArgumentList.Add("app-server");
        _process = Process.Start(start) ?? throw new IOException("Codex App Server did not start.");
        _ = ReadOutputAsync(_process);
        _ = DrainErrorsAsync(_process);
        await RequestAsync("initialize", new
        {
            clientInfo = new { name = "threadbound_workspace", title = "Threadbound Workspace", version = "0.3.0" }
        });
        await WriteAsync(new { method = "initialized" });
    }

    public async Task ConnectAsync(string? savedThread)
    {
        await OpenAsync();
        if (savedThread is null)
        {
            var response = await RequestAsync("thread/start", new { cwd = directory, serviceName = "threadbound-workspace" });
            ThreadId = RequiredString(response.GetProperty("thread"), "id");
        }
        else
        {
            var response = await RequestAsync("thread/resume", new { threadId = savedThread, cwd = directory, excludeTurns = true });
            ThreadId = RequiredString(response.GetProperty("thread"), "id");
            await RestoreHistoryAsync();
        }
        Status?.Invoke("Codex connected");
    }

    private async Task RestoreHistoryAsync()
    {
        try
        {
            if (ThreadId is not null)
            {
                var page = await ReadHistoryAsync(ThreadId);
                if (page.Transcript.Length > 0) Transcript?.Invoke(page.Transcript);
            }
        }
        catch (Exception error) when (error is IOException or JsonException or InvalidOperationException)
        {
            Transcript?.Invoke($"History unavailable for this connection. {error.Message}\r\n\r\n");
        }
    }

    public async Task<IReadOnlyList<ChatReference>> ListHistoryAsync()
    {
        var history = new List<ChatReference>();
        string? cursor = null;
        for (var page = 0; page < 4; page++)
        {
            var result = await RequestAsync("thread/list", new
            {
                cwd = directory, currentAccountOnly = true, sourceKinds = new[] { "appServer", "cli", "vscode", "exec", "unknown" },
                sortKey = "updated_at", sortDirection = "desc", limit = 50, cursor
            });
            foreach (var thread in result.GetProperty("data").EnumerateArray())
            {
                var path = Text(thread, "cwd");
                if (path is null || !ProjectStore.SameFolder(directory, path)) continue;
                var id = RequiredString(thread, "id");
                var title = Text(thread, "name");
                if (string.IsNullOrWhiteSpace(title)) title = Text(thread, "preview");
                var updated = thread.TryGetProperty("updatedAt", out var value) && value.TryGetInt64(out var seconds)
                    ? DateTimeOffset.FromUnixTimeSeconds(seconds) : DateTimeOffset.UnixEpoch;
                history.Add(new ChatReference(id, ChatReference.ShortTitle(title, "Untitled Codex conversation"), updated, ChatSource.Codex));
            }
            var next = Text(result, "nextCursor");
            if (string.IsNullOrEmpty(next) || next == cursor) break;
            cursor = next;
        }
        return history.DistinctBy(item => item.Id).ToArray();
    }

    public async Task<ChatPage> ReadHistoryAsync(string threadId, string? earlier = null)
    {
        var response = await RequestAsync("thread/turns/list",
            new { threadId, cursor = earlier, limit = 20, sortDirection = "desc", itemsView = "full" });
        var transcript = new StringBuilder();
        foreach (var turn in response.GetProperty("data").EnumerateArray().Reverse())
        {
            if (!turn.TryGetProperty("items", out var items) || items.ValueKind != JsonValueKind.Array) continue;
            foreach (var item in items.EnumerateArray())
            {
                if (Text(item, "type") == "agentMessage" && Text(item, "text") is { Length: > 0 } answer)
                    transcript.AppendLine("Codex").AppendLine(answer).AppendLine();
                if (Text(item, "type") == "userMessage" && item.TryGetProperty("content", out var content) && content.ValueKind == JsonValueKind.Array)
                {
                    var request = string.Join("\r\n", content.EnumerateArray()
                        .Where(message => Text(message, "type") == "text").Select(message => UserText(Text(message, "text") ?? "")));
                    if (request.Length > 0) transcript.AppendLine("You").AppendLine(request).AppendLine();
                }
            }
        }
        return new ChatPage(transcript.ToString(), Text(response, "nextCursor"));
    }

    internal static string UserText(string payload)
    {
        const string divider = "\n\nChase's request:\n";
        var offset = payload.IndexOf(divider, StringComparison.Ordinal);
        return offset < 0 ? payload : payload[(offset + divider.Length)..];
    }

    public async Task SendAsync(string message, string context)
    {
        if (ThreadId is null) throw new InvalidOperationException("Connect Codex before sending a message.");
        if (TurnId is not null) throw new InvalidOperationException("Codex is still working on this conversation.");
        Transcript?.Invoke($"You\r\n{message}\r\n\r\nCodex\r\n");
        Status?.Invoke("Codex is working…");
        await RequestAsync("turn/start", new
        {
            threadId = ThreadId,
            input = new[] { new { type = "text", text = context + "\n\nChase's request:\n" + message, text_elements = Array.Empty<object>() } }
        });
    }

    public Task InterruptAsync() => ThreadId is not null && TurnId is not null
        ? RequestAsync("turn/interrupt", new { threadId = ThreadId, turnId = TurnId })
        : Task.CompletedTask;

    public Task AnswerAsync(CodexPrompt prompt, bool approve, IReadOnlyDictionary<string, string> answers)
    {
        if (prompt.Questions.Count > 0)
        {
            var formatted = prompt.Questions.ToDictionary(item => item.Id, item => new
            {
                answers = approve && answers.TryGetValue(item.Id, out var answer) && !string.IsNullOrWhiteSpace(answer)
                    ? new[] { answer.Trim() } : Array.Empty<string>()
            });
            return WriteAsync(new { id = prompt.Id, result = new { answers = formatted } });
        }
        return WriteAsync(new { id = prompt.Id, result = new { decision = approve && prompt.CanApprove ? "accept" : prompt.DeclineDecision } });
    }

    private async Task<JsonElement> RequestAsync(string method, object parameters)
    {
        var id = Interlocked.Increment(ref _nextId);
        var signal = new TaskCompletionSource<JsonElement>(TaskCreationOptions.RunContinuationsAsynchronously);
        _pending[id] = signal;
        try
        {
            await WriteAsync(new { id, method, @params = parameters });
            return await signal.Task.WaitAsync(TimeSpan.FromSeconds(45), _lifetime.Token);
        }
        finally { _pending.TryRemove(id, out _); }
    }

    private async Task WriteAsync(object message)
    {
        var process = _process ?? throw new IOException("Codex is disconnected.");
        await _writeGate.WaitAsync(_lifetime.Token);
        try
        {
            await process.StandardInput.WriteLineAsync(JsonSerializer.Serialize(message));
            await process.StandardInput.FlushAsync(_lifetime.Token);
        }
        finally { _writeGate.Release(); }
    }

    private static async Task DrainErrorsAsync(Process process)
    {
        try { while (await process.StandardError.ReadLineAsync() is not null) { } }
        catch (Exception error) when (error is IOException or ObjectDisposedException or InvalidOperationException) { }
    }

    private async Task ReadOutputAsync(Process process)
    {
        try
        {
            while (await process.StandardOutput.ReadLineAsync(_lifetime.Token) is { } line)
            {
                if (string.IsNullOrWhiteSpace(line)) continue;
                using var document = JsonDocument.Parse(line);
                await ReceiveAsync(document.RootElement);
            }
        }
        catch (OperationCanceledException) { }
        catch (Exception error) when (error is JsonException or IOException or InvalidOperationException or ObjectDisposedException)
        {
            Status?.Invoke($"Codex connection ended. {error.Message}");
        }
        finally
        {
            TurnId = null;
            foreach (var reply in _pending.Values) reply.TrySetException(new IOException("Codex App Server disconnected."));
            Closed?.Invoke();
        }
    }

    private async Task ReceiveAsync(JsonElement item)
    {
        var hasId = item.TryGetProperty("id", out var requestId);
        var method = Text(item, "method");
        if (method is null && hasId && requestId.ValueKind == JsonValueKind.Number &&
            requestId.TryGetInt64(out var id) && _pending.TryGetValue(id, out var reply))
        {
            if (item.TryGetProperty("error", out var error)) reply.TrySetException(new IOException(Text(error, "message") ?? "Codex rejected the request."));
            else if (item.TryGetProperty("result", out var result)) reply.TrySetResult(result.Clone());
            return;
        }
        if (method is null || !item.TryGetProperty("params", out var parameters)) return;
        if (hasId)
        {
            await ReceiveRequestAsync(method, requestId.Clone(), parameters);
            return;
        }
        if (Text(parameters, "threadId") is { } thread && thread != ThreadId) return;
        switch (method)
        {
            case "item/agentMessage/delta":
                Transcript?.Invoke(Text(parameters, "delta") ?? "");
                break;
            case "turn/started":
                TurnId = Text(parameters.GetProperty("turn"), "id");
                break;
            case "turn/completed":
                var turn = parameters.GetProperty("turn");
                if (turn.TryGetProperty("error", out var failure) && failure.ValueKind == JsonValueKind.Object)
                    Transcript?.Invoke($"\r\n{Text(failure, "message") ?? "The turn ended with an error."}");
                Transcript?.Invoke("\r\n\r\n");
                TurnId = null;
                Status?.Invoke($"Codex · {Text(turn, "status") ?? "turn ended"}");
                break;
            case "item/started":
                if (parameters.TryGetProperty("item", out var started) && Text(started, "type") is "commandExecution" or "fileChange")
                    Status?.Invoke("Codex is working in the project…");
                break;
        }
    }

    private Task ReceiveRequestAsync(string method, JsonElement id, JsonElement parameters)
    {
        if (method is "item/commandExecution/requestApproval" or "item/fileChange/requestApproval")
        {
            var isCommand = method == "item/commandExecution/requestApproval";
            var description = Text(parameters, "reason") ?? "";
            if (Text(parameters, "command") is { } command) description += "\r\n" + command;
            if (Text(parameters, "cwd") is { } cwd) description += "\r\nWorking folder: " + cwd;
            if (Text(parameters, "grantRoot") is { } path) description += "\r\nRequested path: " + path;
            var choices = parameters.TryGetProperty("availableDecisions", out var available) && available.ValueKind == JsonValueKind.Array
                ? available.EnumerateArray().Where(choice => choice.ValueKind == JsonValueKind.String)
                    .Select(choice => choice.GetString()).ToArray() : null;
            Prompt?.Invoke(new CodexPrompt(id, isCommand ? "Approve Codex command?" : "Approve Codex file changes?",
                description.Trim(), [], choices is null || choices.Contains("accept"),
                choices is null || choices.Contains("decline") ? "decline" : "cancel"));
            return Task.CompletedTask;
        }
        if (method == "item/tool/requestUserInput" && parameters.TryGetProperty("questions", out var list))
        {
            var questions = list.EnumerateArray().Select(question => new CodexQuestion(RequiredString(question, "id"),
                Text(question, "question") ?? "Codex question", question.TryGetProperty("options", out var options) && options.ValueKind == JsonValueKind.Array
                    ? options.EnumerateArray().Select(option => Text(option, "label") ?? "").ToArray() : [])).ToArray();
            Prompt?.Invoke(new CodexPrompt(id, "Codex needs your input", "", questions, true, ""));
            return Task.CompletedTask;
        }
        Transcript?.Invoke($"\r\nCodex requested an action this workspace version cannot present: {method}.\r\n");
        return WriteAsync(new { id, error = new { code = -32601, message = "This workspace client does not support the request." } });
    }

    private static string? Text(JsonElement item, string name) => item.ValueKind == JsonValueKind.Object &&
        item.TryGetProperty(name, out var value) && value.ValueKind == JsonValueKind.String ? value.GetString() : null;
    private static string RequiredString(JsonElement item, string name) => Text(item, name) ?? throw new JsonException($"Missing Codex field '{name}'.");

    public void Dispose()
    {
        if (_lifetime.IsCancellationRequested) return;
        _lifetime.Cancel();
        if (_process is not { } process) return;
        try
        {
            process.StandardInput.Close();
            if (!process.WaitForExit(400)) process.Kill(entireProcessTree: true);
        }
        catch (Exception error) when (error is IOException or InvalidOperationException or System.ComponentModel.Win32Exception) { }
        finally { process.Dispose(); }
    }
}
