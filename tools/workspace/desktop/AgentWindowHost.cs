using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows;
using System.Windows.Interop;

namespace ThreadboundWorkspace;

internal enum DesktopAgent { Codex, Freebuff }
internal sealed record AgentWindow(nint Handle, uint ProcessId, string Title);

internal sealed class AgentWindowHost : HwndHost
{
    private const int WindowStyle = -16, ExtendedStyle = -20;
    private const int Child = 0x40000000, Popup = unchecked((int)0x80000000);
    private const int ClipChildren = 0x02000000, ClipSiblings = 0x04000000, Visible = 0x10000000;
    private const int TopLevelChrome = 0x00cf0000, MinimizedOrMaximized = 0x21000000, AppWindow = 0x00040000;
    private const uint PositionFlags = 0x0004 | 0x0010 | 0x0200; // Keep z-order, activation and owner order.
    private const uint FrameChanged = 0x0020;
    private nint _container;
    private nint _viewport;
    private DockedWindow? _docked;

    public bool Attached => _docked is { } docked && IsOriginalWindow(docked.Window) && GetParent(docked.Window.Handle) == _viewport;

    public static AgentWindow[] Find(DesktopAgent agent)
    {
        var matches = new List<AgentWindow>();
        EnumWindows((handle, _) =>
        {
            if (!IsWindowVisible(handle) || GetWindow(handle, 4) != 0 ||
                (DwmGetWindowAttribute(handle, 14, out var cloaked, sizeof(int)) == 0 && cloaked != 0)) return true;
            var title = new StringBuilder(512);
            if (GetWindowText(handle, title, title.Capacity) == 0) return true;
            GetWindowThreadProcessId(handle, out var processId);
            if (processId == 0) return true;
            try
            {
                using var process = Process.GetProcessById((int)processId);
                var path = process.MainModule?.FileName;
                if (path is not null && IsProvider(agent, path))
                    matches.Add(new AgentWindow(handle, processId, title.ToString()));
            }
            catch (Exception error) when (error is ArgumentException or InvalidOperationException or Win32Exception or NotSupportedException) { }
            return true;
        }, 0);
        return matches.ToArray();
    }

    private static bool IsProvider(DesktopAgent agent, string path)
    {
        var file = Path.GetFileName(path);
        return agent == DesktopAgent.Codex
            ? file.Equals("ChatGPT.exe", StringComparison.OrdinalIgnoreCase) &&
                path.Contains(@"\WindowsApps\OpenAI.Codex_", StringComparison.OrdinalIgnoreCase)
            : file.Equals("Freebuff.exe", StringComparison.OrdinalIgnoreCase) &&
                path.Contains(@"\@codebufffreebuff-desktop\", StringComparison.OrdinalIgnoreCase);
    }

    public static void OpenAgent(DesktopAgent agent)
    {
        if (agent == DesktopAgent.Freebuff)
        {
            var path = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                "Programs", "@codebufffreebuff-desktop", "Freebuff.exe");
            if (!File.Exists(path)) throw new FileNotFoundException("Install Freebuff Desktop or open its window from the Start menu.");
            Process.Start(new ProcessStartInfo(path) { UseShellExecute = true })?.Dispose();
            return;
        }
        var launch = new ProcessStartInfo("explorer.exe") { UseShellExecute = false, CreateNoWindow = true };
        launch.ArgumentList.Add(@"shell:AppsFolder\OpenAI.Codex_2p2nqsd0c76g0!App");
        Process.Start(launch)?.Dispose();
    }

    public static void InitializeWorkspaceWindow(Window window)
    {
        // Mixed hosting supports legacy child windows under a per-monitor-aware parent.
        var previousDpi = SetThreadDpiAwarenessContext(-4);
        var previousHosting = SetThreadDpiHostingBehavior(1);
        try { new WindowInteropHelper(window).EnsureHandle(); }
        finally
        {
            if (previousHosting >= 0) SetThreadDpiHostingBehavior(previousHosting);
            if (previousDpi != 0) SetThreadDpiAwarenessContext(previousDpi);
        }
    }

    protected override HandleRef BuildWindowCore(HandleRef parent)
    {
        var previous = SetThreadDpiAwarenessContext(GetWindowDpiAwarenessContext(parent.Handle));
        try
        {
            _container = CreateSurface(parent.Handle);
            return new HandleRef(this, _container);
        }
        finally { if (previous != 0) SetThreadDpiAwarenessContext(previous); }
    }

    public void Attach(AgentWindow window)
    {
        if (_container == 0) throw new InvalidOperationException("Open the desktop agent pane before docking a window.");
        if (_docked is not null) Detach();
        if (!IsOriginalWindow(window) || GetAncestor(window.Handle, 2) != window.Handle || GetWindow(window.Handle, 4) != 0 ||
            (GetWindowLong(window.Handle, WindowStyle) & Child) != 0)
            throw new InvalidOperationException("This desktop window is unavailable. Open the main agent window and try again.");

        var hwnd = window.Handle;
        var placement = new WindowPlacement { Length = Marshal.SizeOf<WindowPlacement>() };
        Check(GetWindowPlacement(hwnd, ref placement));
        var original = new DockedWindow(window, GetWindowLong(hwnd, WindowStyle), GetWindowLong(hwnd, ExtendedStyle), placement);
        var awareness = GetWindowDpiAwarenessContext(hwnd);
        var previous = SetThreadDpiAwarenessContext(awareness);
        try
        {
            _viewport = CreateSurface(_container);
            if (!AreDpiAwarenessContextsEqual(awareness, GetWindowDpiAwarenessContext(_viewport)))
                throw new InvalidOperationException("Windows could not match this app’s display scaling. Use its desktop window at this scale.");
            _docked = original;
            ShowWindow(hwnd, 9); // Restore a minimized or maximized top-level window before it becomes a child.
            SetStyle(hwnd, WindowStyle, (original.Style & ~(TopLevelChrome | Popup | MinimizedOrMaximized)) | Child | ClipSiblings);
            SetStyle(hwnd, ExtendedStyle, original.Extended & ~AppWindow);
            CheckParent(hwnd, _viewport);
            _docked = original with { Hosted = true };
            ResizeWindow(refreshFrame: true);
        }
        catch
        {
            Detach();
            throw;
        }
        finally { if (previous != 0) SetThreadDpiAwarenessContext(previous); }
    }

    public void Detach()
    {
        if (_docked is { } docked && IsOriginalWindow(docked.Window) &&
            (!docked.Hosted || GetParent(docked.Window.Handle) == _viewport))
        {
            var hwnd = docked.Window.Handle;
            if (GetParent(hwnd) == _viewport)
            {
                CheckParent(hwnd, 0);
                _docked = docked with { Hosted = false };
            }
            SetStyle(hwnd, WindowStyle, docked.Style);
            SetStyle(hwnd, ExtendedStyle, docked.Extended);
            SetWindowPos(hwnd, 0, 0, 0, 0, 0, PositionFlags | FrameChanged | 0x0001 | 0x0002);
            var original = docked.Placement;
            Check(SetWindowPlacement(hwnd, ref original));
        }
        _docked = null;
        if (_viewport != 0) DestroyWindow(_viewport);
        _viewport = 0;
    }

    public void ForgetClosedWindow()
    {
        if (_docked is null || Attached) return;
        if (IsOriginalWindow(_docked.Window)) Detach();
        else
        {
            _docked = null;
            if (_viewport != 0) DestroyWindow(_viewport);
            _viewport = 0;
        }
    }

    protected override void DestroyWindowCore(HandleRef window)
    {
        Detach();
        DestroyWindow(window.Handle);
        _container = 0;
    }

    protected override void OnWindowPositionChanged(Rect bounds)
    {
        base.OnWindowPositionChanged(bounds);
        ResizeWindow(refreshFrame: false);
    }

    private void ResizeWindow(bool refreshFrame)
    {
        if (!Attached || _docked is not { } docked || !GetClientRect(_container, out var bounds)) return;
        SetWindowPos(_viewport, 0, 0, 0, bounds.Right, bounds.Bottom, PositionFlags);
        if (GetClientRect(_viewport, out bounds))
            SetWindowPos(docked.Window.Handle, 0, 0, 0, bounds.Right, bounds.Bottom, PositionFlags | (refreshFrame ? FrameChanged : 0));
    }

    private static nint CreateSurface(nint parent)
    {
        var previous = SetThreadDpiHostingBehavior(1); // Allow a child app with a different DPI context.
        try
        {
            var handle = CreateWindowEx(0, "Static", "", Child | Visible | ClipChildren | ClipSiblings,
                0, 0, 1, 1, parent, 0, 0, 0);
            Check(handle != 0);
            return handle;
        }
        finally { if (previous >= 0) SetThreadDpiHostingBehavior(previous); }
    }

    private static bool IsOriginalWindow(AgentWindow window)
    {
        GetWindowThreadProcessId(window.Handle, out var processId);
        return processId == window.ProcessId;
    }

    private static void SetStyle(nint window, int property, int value)
    {
        var previous = SetWindowLong(window, property, value);
        Check(previous != 0 || Marshal.GetLastPInvokeError() == 0);
    }

    private static void CheckParent(nint window, nint parent)
    {
        var previous = SetParent(window, parent);
        Check(previous != 0 || Marshal.GetLastPInvokeError() == 0);
    }

    private static void Check(bool result)
    {
        if (!result) throw new Win32Exception(Marshal.GetLastPInvokeError());
    }

    private sealed record DockedWindow(AgentWindow Window, int Style, int Extended, WindowPlacement Placement, bool Hosted = false);

    [StructLayout(LayoutKind.Sequential)]
    private struct NativePoint { public int X, Y; }
    [StructLayout(LayoutKind.Sequential)]
    private struct NativeRect { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)]
    private struct WindowPlacement
    {
        public int Length, Flags, Display;
        public NativePoint MinPosition, MaxPosition;
        public NativeRect NormalPosition;
    }

    private delegate bool EnumerateWindow(nint window, nint parameter);
    [DllImport("user32.dll")] private static extern bool EnumWindows(EnumerateWindow callback, nint parameter);
    [DllImport("user32.dll")] private static extern bool IsWindowVisible(nint window);
    [DllImport("dwmapi.dll")] private static extern int DwmGetWindowAttribute(nint window, int attribute, out int value, int size);
    [DllImport("user32.dll")] private static extern nint GetWindow(nint window, uint relationship);
    [DllImport("user32.dll")] private static extern nint GetParent(nint window);
    [DllImport("user32.dll")] private static extern nint GetAncestor(nint window, uint flags);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] private static extern int GetWindowText(nint window, StringBuilder text, int maximum);
    [DllImport("user32.dll")] private static extern uint GetWindowThreadProcessId(nint window, out uint process);
    [DllImport("user32.dll", SetLastError = true)] private static extern bool GetWindowPlacement(nint window, ref WindowPlacement placement);
    [DllImport("user32.dll", SetLastError = true)] private static extern bool SetWindowPlacement(nint window, ref WindowPlacement placement);
    [DllImport("user32.dll", EntryPoint = "GetWindowLongW")] private static extern int GetWindowLong(nint window, int property);
    [DllImport("user32.dll", EntryPoint = "SetWindowLongW", SetLastError = true)] private static extern int SetWindowLong(nint window, int property, int value);
    [DllImport("user32.dll", SetLastError = true)] private static extern nint SetParent(nint window, nint parent);
    [DllImport("user32.dll")] private static extern nint GetWindowDpiAwarenessContext(nint window);
    [DllImport("user32.dll")] private static extern nint SetThreadDpiAwarenessContext(nint context);
    [DllImport("user32.dll")] private static extern int SetThreadDpiHostingBehavior(int behavior);
    [DllImport("user32.dll")] private static extern bool AreDpiAwarenessContextsEqual(nint first, nint second);
    [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    private static extern nint CreateWindowEx(int styleEx, string className, string title, int style, int x, int y,
        int width, int height, nint parent, nint menu, nint instance, nint parameter);
    [DllImport("user32.dll")] private static extern bool DestroyWindow(nint window);
    [DllImport("user32.dll")] private static extern bool ShowWindow(nint window, int command);
    [DllImport("user32.dll")] private static extern bool GetClientRect(nint window, out NativeRect rect);
    [DllImport("user32.dll")] private static extern bool SetWindowPos(nint window, nint after, int x, int y, int width, int height, uint flags);
}
