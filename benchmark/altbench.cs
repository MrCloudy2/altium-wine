// SPDX-License-Identifier: LGPL-2.1-or-later
// Drives Altium Designer like a user and measures what appears on the screen.
// The same program runs on Windows and in Wine. C# 5 only: built with the csc.exe of .NET Framework 4.
// Usage: altbench SCENARIO RESULTS.csv SYSTEM RUN      (see README.md)
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

static class AltBench
{
    [StructLayout(LayoutKind.Sequential)] struct MOUSEINPUT { public int dx, dy; public uint mouseData, dwFlags, time; public IntPtr extra; }
    [StructLayout(LayoutKind.Sequential)] struct KEYBDINPUT { public ushort wVk, wScan; public uint dwFlags, time; public IntPtr extra; }
    [StructLayout(LayoutKind.Explicit)] struct UNION { [FieldOffset(0)] public MOUSEINPUT mi; [FieldOffset(0)] public KEYBDINPUT ki; }
    [StructLayout(LayoutKind.Sequential)] struct INPUT { public uint type; public UNION u; }
    [StructLayout(LayoutKind.Sequential)] struct RECT { public int l, t, r, b; public int W { get { return r - l; } } public int H { get { return b - t; } } }
    [StructLayout(LayoutKind.Sequential)] struct BITMAPINFO { public int size, w, h; public short planes, bpp; public int comp, img, xp, yp, used, imp, c0; }
    delegate bool EnumProc(IntPtr h, IntPtr l);

    [DllImport("user32.dll")] static extern uint SendInput(uint n, INPUT[] i, int size);
    [DllImport("user32.dll")] static extern bool SetCursorPos(int x, int y);
    [DllImport("user32.dll")] static extern bool SetProcessDPIAware();
    [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc f, IntPtr l);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out RECT r);
    [DllImport("kernel32.dll")] static extern uint SetThreadExecutionState(uint f);
    [DllImport("user32.dll")] static extern bool IsZoomed(IntPtr h);
    [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
    [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int cmd);
    [DllImport("user32.dll")] static extern bool MoveWindow(IntPtr h, int x, int y, int w, int hh, bool repaint);
    [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern bool AttachThreadInput(uint from, uint to, bool attach);
    [DllImport("user32.dll")] static extern bool BringWindowToTop(IntPtr h);
    [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId();
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern IntPtr GetModuleHandleW(string name);
    [DllImport("kernel32.dll", CharSet = CharSet.Ansi)] static extern IntPtr GetProcAddress(IntPtr module, string name);
    [DllImport("user32.dll")] static extern bool SystemParametersInfoW(uint action, uint p, out RECT r, uint f);
    [DllImport("user32.dll")] static extern int GetSystemMetrics(int i);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll")] static extern uint GetGuiResources(IntPtr process, uint what);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowTextW(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll")] static extern IntPtr SendMessageTimeoutW(IntPtr h, uint m, IntPtr w, IntPtr l, uint flags, uint ms, out IntPtr res);
    [DllImport("user32.dll")] static extern IntPtr GetDC(IntPtr h);
    [DllImport("user32.dll")] static extern int ReleaseDC(IntPtr h, IntPtr dc);
    [DllImport("gdi32.dll")] static extern IntPtr CreateCompatibleDC(IntPtr dc);
    [DllImport("gdi32.dll")] static extern bool DeleteDC(IntPtr dc);
    [DllImport("gdi32.dll")] static extern bool DeleteObject(IntPtr o);
    [DllImport("gdi32.dll")] static extern IntPtr SelectObject(IntPtr dc, IntPtr o);
    [DllImport("gdi32.dll")] static extern IntPtr CreateDIBSection(IntPtr dc, ref BITMAPINFO bi, uint use, out IntPtr bits, IntPtr sec, uint off);
    [DllImport("gdi32.dll")] static extern bool BitBlt(IntPtr d, int x, int y, int w, int h, IntPtr s, int sx, int sy, uint rop);
    [DllImport("gdi32.dll")] static extern bool GdiFlush();
    [DllImport("gdi32.dll", CharSet = CharSet.Unicode)] static extern bool TextOutW(IntPtr dc, int x, int y, string s, int n);
    [DllImport("winmm.dll")] static extern uint timeBeginPeriod(uint ms);

    const int QuietMs = 700;            // the screen is "settled" after this long without a change
    const double Threshold = 0.0004;    // part of the sampled pixels that must differ, ignores a blinking caret
    static readonly Stopwatch Clock = Stopwatch.StartNew();
    static double Now { get { return Clock.Elapsed.TotalMilliseconds; } }
    static StreamWriter results;
    static string system, run, workDir = @"C:\altbench";
    static Process altium;
    static IntPtr mainWnd;

    class Skip : Exception { public Skip(string m) : base(m) { } }
    class Stop : Exception { public Stop(string m) : base(m) { } }

    static void Result(string test, string metric, double value, string unit, string note)
    {
        string v = value.ToString("0.##", CultureInfo.InvariantCulture);
        results.WriteLine(string.Join(",", system, run, test, metric, v, unit, (note ?? "").Replace(',', ';').Replace('\n', ' ').Replace('\r', ' ')));
        results.Flush();
        Console.WriteLine("  {0,-34} {1,-14} {2,10} {3,-4} {4}", test, metric, v, unit, note);
    }
    static double Median(IEnumerable<double> v)
    {
        var a = v.OrderBy(x => x).ToArray();
        return a.Length == 0 ? 0 : a.Length % 2 == 1 ? a[a.Length / 2] : (a[a.Length / 2 - 1] + a[a.Length / 2]) / 2;
    }
    static double Percentile(IEnumerable<double> v, double p)
    {
        var a = v.OrderBy(x => x).ToArray();
        return a.Length == 0 ? 0 : a[Math.Min(a.Length - 1, (int)(a.Length * p))];
    }

    // ---- screen capture -------------------------------------------------------------------------
    sealed class Grab : IDisposable
    {
        readonly RECT r; readonly int step; readonly IntPtr screen, mem, bmp, old, bits;
        int[] line; int[] cur, prev; bool first = true;
        public Grab(RECT area, int sampleStep)
        {
            r = area; step = sampleStep;
            screen = GetDC(IntPtr.Zero); mem = CreateCompatibleDC(screen);
            var bi = new BITMAPINFO { size = 40, w = r.W, h = -r.H, planes = 1, bpp = 32 };
            bmp = CreateDIBSection(mem, ref bi, 0, out bits, IntPtr.Zero, 0);
            if (bmp == IntPtr.Zero) throw new Skip("no bitmap for " + r.W + "x" + r.H);
            old = SelectObject(mem, bmp);
            line = new int[r.W];
            int n = ((r.W + step - 1) / step) * ((r.H + step - 1) / step);
            cur = new int[n]; prev = new int[n];
        }
        // Captures and returns the part of sampled pixels that changed since the last capture.
        public double Changed()
        {
            if (!BitBlt(mem, 0, 0, r.W, r.H, screen, r.l, r.t, 0x00CC0020)) throw new Skip("screen capture failed");
            GdiFlush();
            var t = prev; prev = cur; cur = t;
            int k = 0, diff = 0;
            for (int y = 0; y < r.H; y += step)
            {
                Marshal.Copy(new IntPtr(bits.ToInt64() + (long)y * r.W * 4), line, 0, r.W);
                for (int x = 0; x < r.W; x += step, k++) { cur[k] = line[x] & 0xffffff; if (cur[k] != prev[k]) diff++; }
            }
            if (first) { first = false; return 0; }
            return (double)diff / cur.Length;
        }
        // Compares with the very first capture; that one stays the reference.
        public double ChangedFromFirst() { if (keep == null) keep = (int[])cur.Clone(); Changed(); int n = 0; for (int i = 0; i < cur.Length; i++) if (cur[i] != keep[i]) n++; return (double)n / cur.Length; }
        int[] keep;
        public int Colours() { return cur.Distinct().Count(); }
        public void Dispose() { SelectObject(mem, old); DeleteObject(bmp); DeleteDC(mem); ReleaseDC(IntPtr.Zero, screen); }
    }

    // ---- input ----------------------------------------------------------------------------------
    static void Send(params INPUT[] i) { SendInput((uint)i.Length, i, Marshal.SizeOf(typeof(INPUT))); }
    static INPUT M(uint f, int data) { var i = new INPUT { type = 0 }; i.u.mi.dwFlags = f; i.u.mi.mouseData = unchecked((uint)data); return i; }
    static INPUT K(ushort vk, bool up) { var i = new INPUT { type = 1 }; i.u.ki.wVk = vk; i.u.ki.dwFlags = up ? 2u : 0u; return i; }
    static ushort Vk(string s)
    {
        s = s.ToUpperInvariant(); int f;
        switch (s)
        {
            case "CTRL": return 0x11; case "SHIFT": return 0x10; case "ALT": return 0x12; case "ESC": return 0x1B;
            case "ENTER": return 0x0D; case "TAB": return 9; case "SPACE": return 0x20; case "END": return 0x23; case "HOME": return 0x24;
            case "PGUP": return 0x21; case "PGDN": return 0x22; case "LEFT": return 0x25; case "UP": return 0x26; case "RIGHT": return 0x27; case "DOWN": return 0x28;
        }
        if (s.Length >= 2 && s[0] == 'F' && int.TryParse(s.Substring(1), out f)) return (ushort)(0x6F + f);
        if (s.Length == 1 && char.IsLetterOrDigit(s[0])) return s[0];
        throw new Stop("unknown key " + s);
    }
    static void Keys(string spec)
    {
        string[] p = spec.Split('+');
        foreach (var k in p) Send(K(Vk(k), false));
        foreach (var k in p.Reverse()) Send(K(Vk(k), true));
    }
    // "C 0 0" = centre of the Altium window, TL/TR/BL/BR = its corners, plus an offset in pixels
    static void Point(string[] a, int i, out int x, out int y)
    {
        RECT r = Area(); int dx = int.Parse(a[i + 1]), dy = int.Parse(a[i + 2]);
        x = a[i] == "C" ? (r.l + r.r) / 2 : a[i].EndsWith("L") ? r.l : r.r;
        y = a[i] == "C" ? (r.t + r.b) / 2 : a[i].StartsWith("T") ? r.t : r.b;
        x += dx; y += dy;
    }

    // ---- Altium ---------------------------------------------------------------------------------
    static RECT Area()
    {
        RECT r; if (mainWnd == IntPtr.Zero || !GetWindowRect(mainWnd, out r)) throw new Stop("the Altium window is gone");
        // a maximized window reaches a few pixels outside of the screen
        int sw = GetSystemMetrics(0), sh = GetSystemMetrics(1);
        r.l = Math.Max(0, r.l); r.t = Math.Max(0, r.t); r.r = Math.Min(sw, r.r); r.b = Math.Min(sh, r.b);
        RECT wa; // with a taskbar those pixels lie on the taskbar, not outside of the screen
        if (!Wine && IsZoomed(mainWnd) && SystemParametersInfoW(0x30, 0, out wa, 0)) { r.l = Math.Max(wa.l, r.l); r.t = Math.Max(wa.t, r.t); r.r = Math.Min(wa.r, r.r); r.b = Math.Min(wa.b, r.b); }
        return r;
    }
    static RECT Centre(double part)
    {
        RECT r = Area(); int w = (int)(r.W * part / 2), h = (int)(r.H * part / 2), cx = (r.l + r.r) / 2, cy = (r.t + r.b) / 2;
        return new RECT { l = cx - w, t = cy - h, r = cx + w, b = cy + h };
    }
    static HashSet<IntPtr> Windows()
    {
        var s = new HashSet<IntPtr>(); uint me = altium == null ? 0 : (uint)altium.Id;
        EnumWindows((h, l) => { uint p; RECT r; GetWindowThreadProcessId(h, out p);
            if (p == me && IsWindowVisible(h) && GetWindowRect(h, out r) && r.W > 20 && r.H > 20) s.Add(h); return true; }, IntPtr.Zero);
        return s;
    }
    static string Title(IntPtr h) { var s = new StringBuilder(300); GetWindowTextW(h, s, 300); return s.ToString(); }
    static bool Responds(uint ms) { IntPtr x; return SendMessageTimeoutW(mainWnd, 0, IntPtr.Zero, IntPtr.Zero, 2, ms, out x) != IntPtr.Zero; }
    // Windows refuses SetForegroundWindow from a background program; Wine does not. Join the input queue of the
    // active window first. Last resort: hold Alt, with an unassigned key so that no menu opens.
    static readonly bool Wine = GetProcAddress(GetModuleHandleW("ntdll.dll"), "wine_get_version") != IntPtr.Zero;
    static void Activate(IntPtr h, bool alt)
    {
        if (Wine) { SetForegroundWindow(h); return; }
        uint p, me = GetCurrentThreadId(), other = GetWindowThreadProcessId(GetForegroundWindow(), out p);
        bool joined = other != 0 && other != me && AttachThreadInput(me, other, true);
        if (alt) Send(K(0x12, false), K(0xE8, false), K(0xE8, true));
        BringWindowToTop(h); SetForegroundWindow(h);
        if (alt) Send(K(0x12, true));
        if (joined) AttachThreadInput(me, other, false);
    }
    // Never send input to a window that is not Altium.
    static void NeedFocus()
    {
        if (File.Exists(Path.Combine(workDir, "stop"))) throw new Stop("stop file found");
        if (altium == null || altium.HasExited) throw new Stop("Altium is not running");
        if (IsIconic(mainWnd)) { Result("window.minimized", "problem", 1, "", "Altium was minimized; restored"); ShowWindow(mainWnd, 9); Thread.Sleep(1000); }
        for (int i = 0; i < 20; i++)
        {
            uint p; GetWindowThreadProcessId(GetForegroundWindow(), out p);
            if (p == altium.Id) return;
            Activate(mainWnd, i >= 5); Thread.Sleep(100);
        }
        throw new Skip("Altium is not the active window");
    }
    static string Exe()
    {
        var f = new DirectoryInfo(@"C:\Program Files\Altium").GetDirectories().Select(d => Path.Combine(d.FullName, "X2.EXE")).Where(File.Exists).OrderByDescending(File.GetLastWriteTime).FirstOrDefault();
        if (f == null) throw new Stop("Altium not found");
        return f;
    }
    static void Launch(string args) { Process.Start(new ProcessStartInfo(Exe(), args) { UseShellExecute = false, WorkingDirectory = Path.GetDirectoryName(Exe()) }); }

    // Runs an action; measures the first visible reaction and the last change before the screen is quiet.
    static void Timed(string test, Action act, int timeoutMs, bool draw)
    {
        using (var g = new Grab(Area(), 4)) using (var mid = new Grab(Centre(0.5), 4))
        {
            g.Changed(); g.Changed(); mid.Changed(); bool drawn = !draw; int polls = 0;
            double t0 = Now, firstChange = -1, last = -1, cpu0 = Cpu(); act();
            while (Now - t0 < timeoutMs)
            {
                polls++;
                if (g.Changed() > Threshold) { last = Now; if (firstChange < 0) firstChange = last; }
                else if (last > 0 && Now - last > QuietMs)
                {   // "draw": the middle of the window must differ from the picture before, "Loading..." or a tooltip is not enough
                    if (!drawn && !(drawn = mid.ChangedFromFirst() > 0.03)) { Thread.Sleep(20); continue; }
                    if (Responds(50) && Idle()) break;
                }
                else if (last < 0 && Now - t0 > (draw ? timeoutMs : Math.Min(timeoutMs, 15000)) && Idle()) break;
                Thread.Sleep(1);
            }
            double res = (Now - t0) / Math.Max(1, polls);
            if (last < 0) { Result(test, "failed", 1, "", "no visible change"); Shot("failed-" + test); return; }
            string note = "resolution " + res.ToString("0", CultureInfo.InvariantCulture) + " ms" + (Now - t0 >= timeoutMs ? "; TIMEOUT, screen never quiet" : "");
            Result(test, "first_change", firstChange - t0, "ms", note);
            Result(test, "settled", last - t0, "ms", note);
            Result(test, "cpu_time", Cpu() - cpu0, "ms", "");
        }
    }
    // Loading a large board pauses the screen: finished means quiet and no more hard work on the processor.
    static bool Idle() { double c = Cpu(), t = Now; Thread.Sleep(400); return (Cpu() - c) / (Now - t) < 0.7; }
    static double Cpu() { try { altium.Refresh(); return altium.TotalProcessorTime.TotalMilliseconds; } catch { return 0; } }

    // The mouse position changes only the coordinates in the status bar (left, below), in 3D the cursor itself.
    static RECT FpsArea(string test, string kind)
    {
        if (kind != "hover" || test.Contains("3d")) return Centre(0.25);
        RECT r = Area(); return new RECT { l = r.l, t = r.b - 18, r = r.l + 240, b = r.b - 2 };
    }

    // Continuous input at 250 Hz while counting the pictures that really reach the screen.
    static void Fps(string test, string kind, double seconds, double moveMs)
    {
        RECT m = Area(); int cx = (m.l + m.r) / 2, cy = (m.t + m.b) / 2; double amp = Math.Min(m.W, m.H) * 0.15;
        bool stop = false; int sent = 0;
        SetCursorPos(cx, cy); Thread.Sleep(300); NeedFocus();
        uint down = 0, up = 0; string mod = null;
        if (kind == "pan") { down = 8; up = 16; }
        else if (kind == "orbit") { down = 8; up = 16; mod = "SHIFT"; }
        else if (kind == "zoom") mod = "CTRL";
        else if (kind != "hover" && kind != "scroll") throw new Stop("unknown fps kind " + kind);
        double t0 = 0;
        var input = new Thread(() => {
            double next = Now;
            while (!stop)
            {
                double t = (Now - t0) / 1000;
                if (kind == "zoom" || kind == "scroll")
                {   // 8 notches in, 8 out, 100 per second: faster than Altium can draw them
                    Send(M(0x800, ((sent / 8) % 2 == 0) ? 120 : -120)); next += 10;
                }
                else { SetCursorPos(cx + (int)(amp * Math.Sin(t * 2.2)), cy + (int)(amp * 0.6 * Math.Sin(t * 3.1))); next += moveMs; }
                sent++;
                double w = next - Now; if (w > 1) Thread.Sleep((int)w); else if (w < -200) next = Now;
            }
        });
        var gaps = new List<double>(); int frames = 0, shots = 0; double cpu0 = Cpu(), last;
        // small area in the middle, so that reading the screen stays cheap
        using (var g = new Grab(FpsArea(test, kind), 2))
        {
            g.Changed();
            if (mod != null) Send(K(Vk(mod), false));
            if (down != 0) Send(M(down, 0));
            try
            {
                t0 = last = Now; input.Start();
                while (Now - t0 < seconds * 1000)
                {
                    shots++;
                    if (g.Changed() > Threshold) { double n = Now; gaps.Add(n - last); last = n; frames++; }
                }
                gaps.Add(Now - last);
            }
            finally { stop = true; input.Join(); if (up != 0) Send(M(up, 0)); if (mod != null) Send(K(Vk(mod), true)); }
        }
        double sec = (Now - t0) / 1000, fps = frames / sec, cap = shots / sec;
        string note = "screen read " + cap.ToString("0", CultureInfo.InvariantCulture) + "/s" + (fps > cap * 0.8 ? "; LIMIT of the measurement, real value may be higher" : "");
        Result(test, "fps", fps, "fps", note);
        Result(test, "gap_p95", Percentile(gaps, 0.95), "ms", "");
        Result(test, "gap_max", gaps.Max(), "ms", "");
        Result(test, "cpu_cores", (Cpu() - cpu0) / (sec * 1000), "", "sent " + sent);
        Thread.Sleep(400);
    }

    // Time from one single input to the first change on the screen.
    static void Lag(string test, string kind, int count)
    {
        var all = new List<double>(); int missed = 0; RECT m = Area(); int cx = (m.l + m.r) / 2, cy = (m.t + m.b) / 2;
        SetCursorPos(cx, cy); Thread.Sleep(500);
        using (var g = new Grab(Centre(0.25), 2))
            for (int i = 0; i < count; i++)
            {
                NeedFocus(); double q = Now; g.Changed();
                while (Now - q < 200) if (g.Changed() > Threshold) { if (Now - q > 5000) break; }
                double t = Now; bool seen = false;
                if (kind == "zoom") { Send(K(0x11, false)); Send(M(0x800, i % 2 == 0 ? 120 : -120)); Send(K(0x11, true)); }
                else if (kind == "move") SetCursorPos(cx + (i % 2 == 0 ? 60 : 0), cy);
                else Keys(kind);
                while (Now - t < 2000) if (g.Changed() > Threshold) { all.Add(Now - t); seen = true; break; }
                if (!seen) { missed++; Console.WriteLine("  input " + i + " not seen"); if (missed == 1) Shot("missed-" + test); }
                Thread.Sleep(350 + (i * 37) % 60); // not in step with the screen refresh
            }
        Result(test, "never_shown", missed, "", "of " + count + " single inputs");
        if (all.Count == 0) { Result(test, "failed", 1, "", "no visible reaction"); return; }
        Result(test, "lag", Median(all), "ms", "of " + all.Count + ", missed " + missed);
        Result(test, "lag_p95", Percentile(all, 0.95), "ms", "");
    }

    // Time until a new window (menu, dialog, floating panel) is visible. It is closed with Escape.
    static void Popup(string test, Action act, int timeoutMs)
    {
        var before = Windows(); double t0 = Now, shown = -1; IntPtr w = IntPtr.Zero; act();
        while (Now - t0 < timeoutMs)
        {
            foreach (var h in Windows()) if (!before.Contains(h)) { w = h; break; }
            if (w != IntPtr.Zero) { shown = Now; break; }
            Thread.Sleep(2);
        }
        if (shown < 0) { Result(test, "failed", 1, "", "no window appeared"); Shot("failed-" + test); return; }
        Result(test, "window", shown - t0, "ms", Title(w));
        RECT r; GetWindowRect(w, out r);
        r.l = Math.Max(0, r.l); r.t = Math.Max(0, r.t); r.r = Math.Min(GetSystemMetrics(0), r.r); r.b = Math.Min(GetSystemMetrics(1), r.b);
        if (r.W > 8 && r.H > 8)
            using (var g = new Grab(r, 2))
            {
                double last = Now; g.Changed();
                while (Now - last < QuietMs && Now - t0 < timeoutMs) { if (g.Changed() > Threshold) last = Now; Thread.Sleep(1); }
                Result(test, "drawn", last - t0, "ms", g.Colours() < 3 ? "WARNING: window looks empty" : "");
            }
        for (int i = 0; i < 4 && Windows().Any(h => !before.Contains(h)); i++) 
        {
            NeedFocus();
            if (i < 2) Keys("ESC"); else ClosePanels(); // a floating panel does not close with Escape
            Thread.Sleep(400);
        }
        if (Windows().Any(h => !before.Contains(h))) Result(test, "left_open", 1, "", "Escape did not close it");
    }

    // Clicks the X of every floating panel.
    static void ClosePanels()
    {
        foreach (var h in Windows())
        {
            RECT r; if (h == mainWnd || !GetWindowRect(h, out r) || r.W < 200 || r.H < 100) continue;
            Activate(h, false); Thread.Sleep(100); NeedFocus();
            SetCursorPos(r.r - 12, r.t + 10); Thread.Sleep(80); Send(M(2, 0)); Thread.Sleep(40); Send(M(4, 0)); Thread.Sleep(400);
        }
        Activate(mainWnd, false); Thread.Sleep(100);
    }

    static void Start()
    {
        if (Process.GetProcessesByName("X2").Length > 0) throw new Stop("Altium is already running. Save your work and close it first.");
        double t0 = Now; Launch("");
        while (Now - t0 < 300000)
        {
            Thread.Sleep(20);
            if (altium == null) { altium = Process.GetProcessesByName("X2").FirstOrDefault(); continue; }
            foreach (var h in Windows()) if (Title(h).IndexOf("Altium Designer", StringComparison.OrdinalIgnoreCase) >= 0) { RECT r; GetWindowRect(h, out r); if (r.W > 700 && r.H > 500) mainWnd = h; }
            if (mainWnd != IntPtr.Zero) break;
        }
        if (mainWnd == IntPtr.Zero) throw new Stop("Altium did not show its window in 5 minutes");
        Result("app.start", "window", Now - t0, "ms", Title(mainWnd));
        if (!IsZoomed(mainWnd)) ShowWindow(mainWnd, 3);
        Thread.Sleep(200);
        double last = Now;
        using (var g = new Grab(Area(), 8))
            while (Now - last < 4000 && Now - t0 < 300000) { bool ok = Responds(100); if (g.Changed() > Threshold || !ok) last = Now; Thread.Sleep(10); }
        Result("app.start", "ready", last - t0, "ms", Area().W + "x" + Area().H);
    }

    // Closes Altium with a real click on X, like a user, and looks for anything that stays behind.
    static void Quit()
    {
        NeedFocus(); Shot("before-close"); var before = Windows(); int x, y; Point(new[] { "TR", "-9", "12" }, 0, out x, out y);
        double t0 = Now; SetCursorPos(x, y); Thread.Sleep(80); Send(M(2, 0)); Thread.Sleep(60); Send(M(4, 0));
        bool asked = false, pic = false;
        while (Now - t0 < 60000 && !altium.HasExited)
        {
            Thread.Sleep(50);
            if (!pic && Now - t0 > 5000) { pic = true; Shot("closing"); }
            if (!asked && Now - t0 > 3000 && Windows().Any(h => !before.Contains(h)))
            { asked = true; Result("app.close", "question", 1, "", string.Join(" / ", Windows().Where(h => !before.Contains(h)).Select(Title).ToArray())); }
        }
        if (!altium.HasExited)
        {
            Result("app.close", "stuck", 1, "", asked ? "a window was waiting for an answer" : "still running after 60 s");
            altium.Kill(); altium.WaitForExit(10000); // only the instance that we started
        }
        else Result("app.close", "exit", Now - t0, "ms", "");
        Thread.Sleep(10000);
        var rest = Process.GetProcesses().Select(p => { try { return p.ProcessName; } catch { return ""; } }).Where(n => n.StartsWith("Altium", StringComparison.OrdinalIgnoreCase) || n == "X2" || (n == "msedgewebview2" && system == "linux")).ToArray();
        Result("app.close", "left_behind", rest.Length, "", string.Join(" ", rest));
        altium = null; mainWnd = IntPtr.Zero;
    }

    static void Memory(string test)
    {
        altium.Refresh();
        Result(test, "memory", altium.WorkingSet64 / 1048576.0, "MB", "working set");
        Result(test, "gdi_objects", GetGuiResources(altium.Handle, 0), "", "");
        Result(test, "user_objects", GetGuiResources(altium.Handle, 1), "", "");
    }

    // Procedure in AltBench.pas. It writes inner.csv (test,ms) and then inner.done.
    static void Script(string proc, string arg, int timeoutMs)
    {
        string csv = Path.Combine(workDir, "inner.csv"), done = Path.Combine(workDir, "inner.done");
        File.Delete(csv); File.Delete(done); File.WriteAllText(Path.Combine(workDir, "job.txt"), arg + "\r\n");
        Launch("-RScriptingSystem:RunScript(ProjectName=" + workDir + "\\AltBench.PrjScr|ProcName=AltBench.pas>" + proc + ")");
        double t0 = Now;
        while (!File.Exists(done))
        {
            if (altium.HasExited) throw new Stop("Altium ended during script " + proc);
            if (Now - t0 > timeoutMs) { Result("script." + proc, "failed", 1, "", "timeout, a dialog may be open"); break; }
            Thread.Sleep(100);
        }
        Thread.Sleep(200);
        if (File.Exists(csv)) foreach (var l in File.ReadAllLines(csv))
        {
            var p = l.Split(','); double v;
            if (p.Length >= 2 && double.TryParse(p[1], NumberStyles.Float, CultureInfo.InvariantCulture, out v)) Result(p[0], v < 0 ? "failed" : "time", Math.Abs(v), v < 0 ? "" : "ms", p.Length > 2 ? p[2] : "");
        }
    }

    // Work without Altium: tells a slow Wine/driver/disk apart from a slow Altium.
    static void Base()
    {
        double t = Now; double s = 0; for (int i = 1; i < 60000000; i++) s += Math.Sqrt(i);
        Result("base.cpu", "time", Now - t, "ms", s > 0 ? "" : "");
        string d = Path.Combine(workDir, "tmpfiles"); Directory.CreateDirectory(d); var data = new byte[4096];
        t = Now; for (int i = 0; i < 2000; i++) File.WriteAllBytes(Path.Combine(d, i + ".bin"), data);
        for (int i = 0; i < 2000; i++) File.ReadAllBytes(Path.Combine(d, i + ".bin"));
        for (int i = 0; i < 2000; i++) File.Delete(Path.Combine(d, i + ".bin"));
        Result("base.small_files", "time", Now - t, "ms", "2000 files"); Directory.Delete(d);
        IntPtr sc = GetDC(IntPtr.Zero), dc = CreateCompatibleDC(sc), bits; var bi = new BITMAPINFO { size = 40, w = 800, h = -600, planes = 1, bpp = 32 };
        IntPtr b = CreateDIBSection(dc, ref bi, 0, out bits, IntPtr.Zero, 0), o = SelectObject(dc, b);
        t = Now; for (int i = 0; i < 50000; i++) TextOutW(dc, i % 500, i % 580, "Altium 0123456789", 17); GdiFlush();
        Result("base.gdi_text", "time", Now - t, "ms", "50000 lines");
        SelectObject(dc, o); DeleteObject(b); DeleteDC(dc); ReleaseDC(IntPtr.Zero, sc);
        t = Now; for (int i = 0; i < 20; i++) using (var p = Process.Start(new ProcessStartInfo("cmd.exe", "/c exit") { UseShellExecute = false, CreateNoWindow = true })) p.WaitForExit();
        Result("base.process", "time", (Now - t) / 20, "ms", "start and end of cmd.exe");
    }

    // Picture of the Altium window for checking a result by eye: shots\\SYSTEM-RUN-NAME.png
    static void Shot(string name)
    {
        try
        {
            RECT a = Area(); string d = Path.Combine(workDir, "shots"); Directory.CreateDirectory(d);
            using (var b = new System.Drawing.Bitmap(a.W, a.H, System.Drawing.Imaging.PixelFormat.Format32bppRgb))
            using (var g = System.Drawing.Graphics.FromImage(b))
            {
                IntPtr sc = GetDC(IntPtr.Zero), dc = g.GetHdc(); BitBlt(dc, 0, 0, a.W, a.H, sc, a.l, a.t, 0x00CC0020);
                g.ReleaseHdc(dc); ReleaseDC(IntPtr.Zero, sc); b.Save(Path.Combine(d, system + "-" + run + "-" + name + ".png"));
            }
        }
        catch (Exception e) { Console.WriteLine("  no picture: " + e.Message); }
    }

    // ---- scenario -------------------------------------------------------------------------------
    static Action Act(string text)
    {
        var a = text.Split(new[] { ' ' }, StringSplitOptions.RemoveEmptyEntries);
        switch (a[0])
        {
            case "key": return () => { foreach (var k in a.Skip(1)) { Keys(k); Thread.Sleep(20); } };
            case "open": { string f = Path.Combine(workDir, "work", text.Substring(5).Trim()); if (!File.Exists(f)) throw new Skip("missing " + f); return () => Launch("\"" + f + "\""); }
            case "click": return () => { int x, y; Point(a, 1, out x, out y); SetCursorPos(x, y); Thread.Sleep(30); bool r = a.Length > 4 && a[4] == "right"; Send(M(r ? 8u : 2u, 0)); Thread.Sleep(30); Send(M(r ? 16u : 4u, 0)); };
            case "move": return () => { int x, y; Point(a, 1, out x, out y); SetCursorPos(x, y); };
            case "closepanels": return ClosePanels;
            case "maximize": return () => ShowWindow(mainWnd, 3);
            case "restore": return () => ShowWindow(mainWnd, 9);
            case "resize": return () => MoveWindow(mainWnd, 60, 60, int.Parse(a[1]), int.Parse(a[2]), true);
        }
        throw new Stop("unknown action: " + text);
    }
    // LINE = COMMAND [NAME [VALUE]] [| ACTION]
    static void Line(string l)
    {
        string act = null; int bar = l.IndexOf('|'); if (bar >= 0) { act = l.Substring(bar + 1).Trim(); l = l.Substring(0, bar); }
        var a = l.Split(new[] { ' ', '\t' }, StringSplitOptions.RemoveEmptyEntries); string name = a.Length > 1 ? a[1] : "";
        try
        {
            switch (a[0])
            {
                case "base": Base(); return;
                case "start": Start(); return;
                case "attach": // only for trying out single tests by hand
                    altium = Process.GetProcessesByName("X2").First();
                    foreach (var h in Windows()) { RECT r; if (Title(h).Contains("Altium Designer") && GetWindowRect(h, out r) && r.W > 700) mainWnd = h; }
                    return;
                case "wait": Thread.Sleep(int.Parse(name)); return;
            }
            NeedFocus();
            switch (a[0])
            {
                case "do": Act(act)(); Thread.Sleep(600); break;
                case "time": case "draw": Timed(name, Act(act), a.Length > 2 ? int.Parse(a[2]) * 1000 : 60000, a[0] == "draw"); break;
                case "popup": Popup(name, Act(act), a.Length > 2 ? int.Parse(a[2]) * 1000 : 30000); break;
                case "fps": Fps(name, a[2], a.Length > 3 ? double.Parse(a[3], CultureInfo.InvariantCulture) : 3, a.Length > 4 ? 1000.0 / double.Parse(a[4], CultureInfo.InvariantCulture) : 4); break;
                case "lag": Lag(name, a[2], a.Length > 3 ? int.Parse(a[3]) : 12); break;
                case "script": Script(name, act ?? "", a.Length > 2 ? int.Parse(a[2]) * 1000 : 600000); break;
                case "memory": Memory(name); break;
                case "shot": Shot(name); break;
                case "quit": Quit(); break;
                default: throw new Stop("unknown command: " + a[0]);
            }
        }
        catch (Skip e) { Result(name == "" ? a[0] : name, "failed", 1, "", e.Message); Shot("failed-" + name); }
    }

    static int Main(string[] a)
    {
        if (a.Length < 4) { Console.Error.WriteLine("altbench SCENARIO RESULTS.csv SYSTEM RUN"); return 2; }
        SetProcessDPIAware(); timeBeginPeriod(1); SetThreadExecutionState(0x80000003); // screen stays on until this program ends
        system = a[2]; run = a[3];
        bool isNew = !File.Exists(a[1]); results = new StreamWriter(a[1], true, new UTF8Encoding(false));
        if (isNew) results.WriteLine("system,run,test,metric,value,unit,note");
        Result("info.screen", "width", GetSystemMetrics(0), "px", ""); Result("info.screen", "height", GetSystemMetrics(1), "px", "");
        try
        {
            foreach (var raw in File.ReadAllLines(a[0])) { var l = raw.Trim(); if (l != "" && l[0] != '#') { Console.WriteLine(l); Line(l); } }
            return 0;
        }
        catch (Stop e) { Result("run", "aborted", 1, "", e.Message); return 1; }
        finally { results.Close(); }
    }
}
