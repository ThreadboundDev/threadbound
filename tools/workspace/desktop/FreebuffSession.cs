using Microsoft.Win32.SafeHandles;
using System.ComponentModel;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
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
