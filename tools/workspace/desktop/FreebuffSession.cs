using Microsoft.Win32.SafeHandles;
using System.ComponentModel;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.Json;
using System.Text.RegularExpressions;
using System.Threading.Channels;
using System.Runtime.Versioning;

namespace ThreadboundWorkspace;

[SupportedOSPlatform("windows10.0.17763")]
internal sealed class FreebuffSession : IDisposable
{
    private readonly Channel<string> _writes = Channel.CreateBounded<string>(new BoundedChannelOptions(256)
    {
        SingleReader = true, SingleWriter = false, FullMode = BoundedChannelFullMode.Wait
    });
    private readonly FileStream _input;
    private readonly FileStream _output;
    private readonly SafeFileHandle _process;
    private readonly object _consoleGate = new();
    private nint _console;
    private int _disposed;

    public FreebuffSession(string executable, IReadOnlyList<string> arguments, string workingDirectory,
        Action<string> output, Action<uint?> exited, int columns = 100, int rows = 26)
    {
        if (!Native.CreatePipe(out var consoleInput, out var hostInput, nint.Zero, 0))
            throw NativeError("Could not create Freebuff input pipe.");
        using (consoleInput)
        using (hostInput)
        {
            if (!Native.CreatePipe(out var hostOutput, out var consoleOutput, nint.Zero, 0))
                throw NativeError("Could not create Freebuff output pipe.");
            using (hostOutput)
            using (consoleOutput)
            {
                var result = Native.CreatePseudoConsole(Dimensions(columns, rows), consoleInput, consoleOutput, 0, out _console);
                if (result < 0) Marshal.ThrowExceptionForHR(result);
                try
                {
                    _process = StartWithConsole(executable, arguments, workingDirectory, _console);
                    _input = OwnPipe(hostInput, FileAccess.Write);
                    _output = OwnPipe(hostOutput, FileAccess.Read);
                }
                catch
                {
                    foreach (var handle in new[] { consoleInput, consoleOutput, hostInput, hostOutput }) handle.Dispose();
                    if (_process is not null)
                    {
                        Native.TerminateProcess(_process, 1);
                        _process.Dispose();
                    }
                    _input?.Dispose();
                    CloseConsole();
                    throw;
                }
            }
        }

        var read = Task.Run(() => ReadOutput(output));
        var write = Task.Run(WriteInputAsync);
        _ = Task.Run(async () =>
        {
            Native.WaitForSingleObject(_process, uint.MaxValue);
            uint? exitCode = Native.GetExitCodeProcess(_process, out var code) ? code : null;
            _writes.Writer.TryComplete();
            CloseConsole();
            await Task.WhenAll(read, write);
            _process.Dispose();
            exited(exitCode);
        });
    }

    public bool Write(string text) => text.Length <= 100_000 && _writes.Writer.TryWrite(text);

    public void Resize(int columns, int rows)
    {
        lock (_consoleGate)
            if (_console != nint.Zero)
                Native.ResizePseudoConsole(_console, Dimensions(columns, rows));
    }

    private static Native.Coord Dimensions(int columns, int rows) => new((short)Math.Clamp(columns, 10, 500),
        (short)Math.Clamp(rows, 4, 300));

    private static FileStream OwnPipe(SafeFileHandle handle, FileAccess access)
    {
        var owned = new SafeFileHandle(handle.DangerousGetHandle(), ownsHandle: true);
        handle.SetHandleAsInvalid();
        try { return new FileStream(owned, access); }
        catch { owned.Dispose(); throw; }
    }

    private void ReadOutput(Action<string> output)
    {
        try
        {
            using var reader = new StreamReader(_output, new UTF8Encoding(false), detectEncodingFromByteOrderMarks: false);
            var buffer = new char[4096];
            int count;
            while ((count = reader.Read(buffer, 0, buffer.Length)) > 0) output(new string(buffer, 0, count));
        }
        catch (IOException) { }
    }

    private async Task WriteInputAsync()
    {
        try
        {
            using var writer = new StreamWriter(_input, new UTF8Encoding(false)) { AutoFlush = true };
            await foreach (var input in _writes.Reader.ReadAllAsync())
                await writer.WriteAsync(input);
        }
        catch (IOException) { }
    }

    private void CloseConsole()
    {
        nint previous;
        lock (_consoleGate) { previous = _console; _console = nint.Zero; }
        if (previous != nint.Zero) Native.ClosePseudoConsole(previous);
    }

    public void Dispose()
    {
        if (Interlocked.Exchange(ref _disposed, 1) != 0) return;
        _writes.Writer.TryComplete();
        // Closing on a worker lets the reader drain the pseudoconsole while the UI remains available.
        _ = Task.Run(() =>
        {
            try { if (!_process.IsClosed) Native.TerminateProcess(_process, 1); }
            catch (ObjectDisposedException) { }
            CloseConsole();
        });
    }

    private static SafeFileHandle StartWithConsole(string executable, IReadOnlyList<string> arguments, string cwd, nint console)
    {
        nuint bytes = 0;
        Native.InitializeProcThreadAttributeList(nint.Zero, 1, 0, ref bytes);
        var attributes = Marshal.AllocHGlobal(checked((int)bytes));
        var initialized = false;
        try
        {
            if (!Native.InitializeProcThreadAttributeList(attributes, 1, 0, ref bytes))
                throw NativeError("Could not initialize the Freebuff process.");
            initialized = true;
            const uint pseudoConsoleAttribute = 0x00020016;
            if (!Native.UpdateProcThreadAttribute(attributes, 0, pseudoConsoleAttribute, console, (nuint)nint.Size, nint.Zero, nint.Zero))
                throw NativeError("Could not attach the Freebuff terminal.");
            var info = new Native.StartupInfoEx
            {
                // Empty standard handles force the child to use ConPTY even when the launcher has redirected handles.
                StartupInfo = new Native.StartupInfo { Size = Marshal.SizeOf<Native.StartupInfoEx>(), Flags = 0x00000100 },
                AttributeList = attributes
            };
            const uint extendedStartupInfo = 0x00080000;
            var command = new StringBuilder(string.Join(" ", new[] { executable }.Concat(arguments).Select(Quote)));
            if (!Native.CreateProcess(executable, command, nint.Zero, nint.Zero, false, extendedStartupInfo,
                    nint.Zero, cwd, ref info, out var process))
                throw NativeError("Freebuff could not start.");
            using var thread = new SafeFileHandle(process.Thread, ownsHandle: true);
            return new SafeFileHandle(process.Process, ownsHandle: true);
        }
        finally
        {
            if (initialized) Native.DeleteProcThreadAttributeList(attributes);
            Marshal.FreeHGlobal(attributes);
        }
    }

    internal static string Quote(string argument)
    {
        var result = new StringBuilder("\"");
        var slashes = 0;
        foreach (var character in argument)
        {
            if (character == '\\') { slashes++; continue; }
            result.Append('\\', character == '"' ? slashes * 2 + 1 : slashes);
            result.Append(character);
            slashes = 0;
        }
        return result.Append('\\', slashes * 2).Append('"').ToString();
    }

    private static Win32Exception NativeError(string message) => new(Marshal.GetLastWin32Error(), message);

    private static class Native
    {
        [StructLayout(LayoutKind.Sequential)] internal readonly struct Coord(short x, short y)
        {
            private readonly short X = x;
            private readonly short Y = y;
        }

        [StructLayout(LayoutKind.Sequential)] internal struct StartupInfo
        {
            internal int Size;
            internal nint Reserved, Desktop, Title;
            internal uint X, Y, XSize, YSize, XCountChars, YCountChars, FillAttribute, Flags;
            internal ushort ShowWindow, ReservedSize;
            internal nint ReservedPointer, StandardInput, StandardOutput, StandardError;
        }

        [StructLayout(LayoutKind.Sequential)] internal struct StartupInfoEx
        {
            internal StartupInfo StartupInfo;
            internal nint AttributeList;
        }

        [StructLayout(LayoutKind.Sequential)] internal struct ProcessInfo
        {
            internal nint Process, Thread;
            internal uint ProcessId, ThreadId;
        }

        [DllImport("kernel32.dll", SetLastError = true)] internal static extern bool CreatePipe(out SafeFileHandle read, out SafeFileHandle write, nint attributes, uint size);
        [DllImport("kernel32.dll")] internal static extern int CreatePseudoConsole(Coord size, SafeFileHandle input, SafeFileHandle output, uint flags, out nint console);
        [DllImport("kernel32.dll")] internal static extern int ResizePseudoConsole(nint console, Coord size);
        [DllImport("kernel32.dll")] internal static extern void ClosePseudoConsole(nint console);
        [DllImport("kernel32.dll", SetLastError = true)] internal static extern bool InitializeProcThreadAttributeList(nint list, int count, int flags, ref nuint size);
        [DllImport("kernel32.dll", SetLastError = true)] internal static extern bool UpdateProcThreadAttribute(nint list, uint flags, nuint attribute, nint value, nuint size, nint previous, nint returnedSize);
        [DllImport("kernel32.dll")] internal static extern void DeleteProcThreadAttributeList(nint list);
        [DllImport("kernel32.dll", EntryPoint = "CreateProcessW", CharSet = CharSet.Unicode, SetLastError = true)]
        internal static extern bool CreateProcess(string application, StringBuilder command, nint processAttributes, nint threadAttributes, bool inheritHandles,
            uint flags, nint environment, string cwd, ref StartupInfoEx info, out ProcessInfo process);
        [DllImport("kernel32.dll")] internal static extern uint WaitForSingleObject(SafeFileHandle handle, uint milliseconds);
        [DllImport("kernel32.dll")] internal static extern bool TerminateProcess(SafeFileHandle process, uint exitCode);
        [DllImport("kernel32.dll")] internal static extern bool GetExitCodeProcess(SafeFileHandle process, out uint exitCode);
    }
}

internal sealed class FreebuffHistory(string projectRoot, string? cliRoot = null, string? desktopRoot = null)
{
    private static string Profile => Environment.GetFolderPath(Environment.SpecialFolder.UserProfile);
    private string CliProjects => Path.Combine(cliRoot ?? Environment.GetEnvironmentVariable("FREEBUFF_CONFIG_DIR")
        ?? Path.Combine(Profile, ".config", "manicode"), "projects");
    private string CliChats => Path.Combine(CliProjects, Path.GetFileName(Path.TrimEndingDirectorySeparator(projectRoot)), "chats");
    private string DesktopProjects => Path.Combine(desktopRoot ?? DefaultDesktopRoot(), "projects");

    private static string DefaultDesktopRoot()
    {
        var preferred = Environment.GetEnvironmentVariable("FREEBUFF_DESKTOP_STATE_PATH");
        return preferred is not null && Path.IsPathFullyQualified(preferred)
            ? Path.GetDirectoryName(preferred)! : Path.Combine(Profile, ".config", "freebuff-desktop");
    }

    public IReadOnlyList<ChatReference> ListCli()
    {
        var folder = CliChats;
        if (!Path.IsPathFullyQualified(folder) || !Directory.Exists(folder)) return [];
        return new DirectoryInfo(folder).EnumerateDirectories().OrderByDescending(dir => dir.LastWriteTimeUtc).Take(300)
            .Select(ReadCliEntry).Where(entry => entry is not null).Cast<ChatReference>().ToArray();
    }

    public ChatReference? FindCli(string id)
    {
        var folder = CliChats;
        return IsConversationId(id) && Path.IsPathFullyQualified(folder)
            ? ReadCliEntry(new DirectoryInfo(Path.Combine(folder, id))) : null;
    }

    private static bool IsConversationId(string id) =>
        Regex.IsMatch(id, "^[A-Za-z0-9][A-Za-z0-9_-]{1,127}$", RegexOptions.CultureInvariant);

    private ChatReference? ReadCliEntry(DirectoryInfo directory)
    {
        if (!IsConversationId(directory.Name)) return null;
        var path = Path.Combine(directory.FullName, "run-state.json");
        using var state = ReadJson(path, 32 * 1024 * 1024);
        if (state is null) return null;
        var root = state.RootElement;
        var run = Property(root, "runState") ?? root;
        if (Property(run, "sessionState") is not { } session || Property(session, "fileContext") is not { } context ||
            Text(context, "projectRoot") is not { } savedRoot || !ProjectStore.SameFolder(projectRoot, savedRoot)) return null;
        var date = new DateTimeOffset(File.GetLastWriteTimeUtc(path));
        var title = ChatReference.ShortTitle(Text(root, "title"), $"Freebuff conversation · {date.ToLocalTime():MMM d HH:mm}");
        return new ChatReference(directory.Name, title, date, ChatSource.FreebuffCli);
    }

    public IReadOnlyList<ChatReference> ListDesktop()
    {
        if (LocateDesktop() is not { } archive) return [];
        using var database = new ArchiveDatabase(archive);
        return database.Query("""
            SELECT id, title, updated_at, execution_target FROM threads
            WHERE project_path = ?1 COLLATE NOCASE AND (harness_id IN ('codebuff', 'freebuff') OR harness_id IS NULL)
            ORDER BY updated_at DESC LIMIT 150
            """, ProjectPath)
            .Select(row => new ChatReference(row[0], ChatReference.ShortTitle(row[1], "Untitled Freebuff conversation"),
                ParseDate(row[2]), ChatSource.FreebuffDesktop, Cloud: row[3].StartsWith("cloud", StringComparison.OrdinalIgnoreCase)))
            .ToArray();
    }

    public ChatPage ReadDesktop(ChatReference entry, string? earlier = null)
    {
        if (entry.Source != ChatSource.FreebuffDesktop || LocateDesktop() is not { } archive) return new ChatPage("");
        using var database = new ArchiveDatabase(archive);
        var offset = int.TryParse(earlier, out var previous) && previous >= 0 ? previous : 0;
        var rows = database.Query("""
            SELECT m.role, m.parts_json FROM messages m INNER JOIN threads t ON t.id = m.thread_id
            WHERE t.project_path = ?1 COLLATE NOCASE AND t.id = ?2 AND m.role IN ('user', 'assistant')
            ORDER BY m.seq DESC LIMIT 41 OFFSET CAST(?3 AS INTEGER)
            """, ProjectPath, entry.Id, (offset * 40).ToString(System.Globalization.CultureInfo.InvariantCulture));
        var transcript = new StringBuilder();
        foreach (var row in rows.Take(40).Reverse())
        {
            try
            {
                using var parts = JsonDocument.Parse(row[1]);
                if (parts.RootElement.ValueKind != JsonValueKind.Array) continue;
                var text = string.Join("\n", parts.RootElement.EnumerateArray().Where(part => Text(part, "type") is "text")
                    .Select(part => Text(part, "text")).Where(part => !string.IsNullOrWhiteSpace(part)));
                if (text.Length > 0) transcript.AppendLine(row[0] == "user" ? "You" : "Freebuff").AppendLine(text).AppendLine();
            }
            catch (JsonException) { }
        }
        if (rows.Count == 0 && offset == 0)
            return new ChatPage(entry.Cloud
                ? "This cloud conversation is listed in Freebuff Desktop. Its transcript is stored with the cloud session."
                : "There are no locally stored messages for this conversation.");
        return new ChatPage(transcript.ToString(), rows.Count > 40 ? (offset + 1).ToString(System.Globalization.CultureInfo.InvariantCulture) : null);
    }

    private string ProjectPath => Path.TrimEndingDirectorySeparator(Path.GetFullPath(projectRoot));

    private string? LocateDesktop()
    {
        var idPath = Path.Combine(projectRoot, ".freebuff", "project-id");
        if (!File.Exists(idPath) || !Directory.Exists(DesktopProjects) ||
            !Guid.TryParse(File.ReadAllText(idPath).Trim(), out var projectId)) return null;
        foreach (var folder in Directory.EnumerateDirectories(DesktopProjects, $"*-{projectId:D}"))
        {
            using var metadata = ReadJson(Path.Combine(folder, "project.json"), 65_536);
            if (metadata is null || !Guid.TryParse(Text(metadata.RootElement, "projectId"), out var id) || id != projectId ||
                Text(metadata.RootElement, "projectPath") is not { } root || !ProjectStore.SameFolder(projectRoot, root))
                continue;
            var database = Path.Combine(folder, "desktop-v2.db");
            if (File.Exists(database)) return database;
        }
        return null;
    }

    private static JsonDocument? ReadJson(string path, long limit)
    {
        try
        {
            using var stream = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete);
            return stream.Length <= limit ? JsonDocument.Parse(stream) : null;
        }
        catch (Exception error) when (error is IOException or UnauthorizedAccessException or JsonException) { return null; }
    }

    private static DateTimeOffset ParseDate(string value)
    {
        if (!long.TryParse(value, out var timestamp)) return DateTimeOffset.UnixEpoch;
        try { return timestamp >= 100_000_000_000 ? DateTimeOffset.FromUnixTimeMilliseconds(timestamp) : DateTimeOffset.FromUnixTimeSeconds(timestamp); }
        catch (ArgumentOutOfRangeException) { return DateTimeOffset.UnixEpoch; }
    }

    private static JsonElement? Property(JsonElement item, string name) =>
        item.ValueKind == JsonValueKind.Object && item.TryGetProperty(name, out var property) ? property : null;
    private static string? Text(JsonElement item, string name) =>
        Property(item, name) is { ValueKind: JsonValueKind.String } property ? property.GetString() : null;

    private sealed class ArchiveDatabase : IDisposable
    {
        private nint _database;

        public ArchiveDatabase(string filename)
        {
            const int readOnly = 1;
            if (sqlite3_open_v2(filename, out _database, readOnly, nint.Zero) != 0)
            {
                Dispose();
                throw new IOException("The local Freebuff Desktop history could not be opened.");
            }
            sqlite3_busy_timeout(_database, 800);
        }

        public IReadOnlyList<string[]> Query(string sql, params string[] values)
        {
            if (sqlite3_prepare_v2(_database, sql, -1, out var query, nint.Zero) != 0)
                throw new IOException("This Freebuff Desktop history format is unavailable.");
            try
            {
                for (var i = 0; i < values.Length; i++)
                    if (sqlite3_bind_text(query, i + 1, values[i], -1, new nint(-1)) != 0)
                        throw new IOException("Could not select this Freebuff Desktop conversation.");
                var rows = new List<string[]>();
                var columns = sqlite3_column_count(query);
                int code;
                while ((code = sqlite3_step(query)) == 100)
                    rows.Add(Enumerable.Range(0, columns)
                        .Select(column => Marshal.PtrToStringUTF8(sqlite3_column_text(query, column)) ?? "").ToArray());
                if (code != 101) throw new IOException("Freebuff Desktop history is busy. Try History again.");
                return rows;
            }
            finally { sqlite3_finalize(query); }
        }

        public void Dispose()
        {
            if (_database == nint.Zero) return;
            sqlite3_close(_database);
            _database = nint.Zero;
        }

        [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.Cdecl)]
        private static extern int sqlite3_open_v2([MarshalAs(UnmanagedType.LPUTF8Str)] string filename, out nint database, int flags, nint vfs);
        [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.Cdecl)]
        private static extern int sqlite3_prepare_v2(nint database, [MarshalAs(UnmanagedType.LPUTF8Str)] string sql, int length, out nint statement, nint tail);
        [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.Cdecl)]
        private static extern int sqlite3_bind_text(nint statement, int index, [MarshalAs(UnmanagedType.LPUTF8Str)] string text, int length, nint destructor);
        [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.Cdecl)]
        private static extern int sqlite3_step(nint statement);
        [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.Cdecl)]
        private static extern int sqlite3_column_count(nint statement);
        [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.Cdecl)]
        private static extern nint sqlite3_column_text(nint statement, int index);
        [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.Cdecl)]
        private static extern int sqlite3_finalize(nint statement);
        [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.Cdecl)]
        private static extern int sqlite3_busy_timeout(nint database, int milliseconds);
        [DllImport("winsqlite3.dll", CallingConvention = CallingConvention.Cdecl)]
        private static extern int sqlite3_close(nint database);
    }
}
