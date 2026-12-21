// SPDX-License-Identifier: LGPL-2.1-or-later
// Input injection inside the Wine prefix (virtual desktop coords), for testing.
// Usage (via wine):
//   winput move X Y | click X Y [left|right|double] | drag X1 Y1 X2 Y2
//   winput scroll X Y up|down [n] | key SPEC... (e.g. ESCAPE, RETURN, CTRL+O, ALT+F, 3)
//   winput type TEXT | pos
using System;
using System.Runtime.InteropServices;
using System.Threading;

static class WInput
{
    [StructLayout(LayoutKind.Sequential)] struct MOUSEINPUT { public int dx, dy; public uint mouseData, dwFlags, time; public IntPtr extra; }
    [StructLayout(LayoutKind.Sequential)] struct KEYBDINPUT { public ushort wVk, wScan; public uint dwFlags, time; public IntPtr extra; }
    [StructLayout(LayoutKind.Explicit)] struct UNION { [FieldOffset(0)] public MOUSEINPUT mi; [FieldOffset(0)] public KEYBDINPUT ki; }
    [StructLayout(LayoutKind.Sequential)] struct INPUT { public uint type; public UNION u; }
    [StructLayout(LayoutKind.Sequential)] struct POINT { public int x, y; }

    [DllImport("user32.dll")] static extern uint SendInput(uint n, INPUT[] inputs, int size);
    [DllImport("user32.dll")] static extern bool SetCursorPos(int x, int y);
    [DllImport("user32.dll")] static extern bool GetCursorPos(out POINT p);
    delegate bool EnumProc(IntPtr h, IntPtr l);
    [StructLayout(LayoutKind.Sequential)] struct RECT { public int l, t, r, b; }
    [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc f, IntPtr l);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out RECT r);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassNameW(IntPtr h, System.Text.StringBuilder s, int n);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowTextW(IntPtr h, System.Text.StringBuilder s, int n);
    [DllImport("user32.dll")] static extern IntPtr GetWindowLongPtrW(IntPtr h, int i);
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern IntPtr GetWindow(IntPtr h, uint cmd);
    [DllImport("user32.dll")] static extern IntPtr GetParent(IntPtr h);

    const uint MOUSEEVENTF_LEFTDOWN = 2, MOUSEEVENTF_LEFTUP = 4, MOUSEEVENTF_RIGHTDOWN = 8,
               MOUSEEVENTF_RIGHTUP = 16, MOUSEEVENTF_WHEEL = 0x800, KEYEVENTF_KEYUP = 2,
               KEYEVENTF_UNICODE = 4;

    static void Send(params INPUT[] i) { SendInput((uint)i.Length, i, Marshal.SizeOf(typeof(INPUT))); }
    static INPUT M(uint f, uint data = 0) { var i = new INPUT { type = 0 }; i.u.mi.dwFlags = f; i.u.mi.mouseData = data; return i; }
    static INPUT K(ushort vk, bool up) { var i = new INPUT { type = 1 }; i.u.ki.wVk = vk; i.u.ki.dwFlags = up ? KEYEVENTF_KEYUP : 0; return i; }
    static INPUT U(char c, bool up) { var i = new INPUT { type = 1 }; i.u.ki.wScan = c; i.u.ki.dwFlags = KEYEVENTF_UNICODE | (up ? KEYEVENTF_KEYUP : 0); return i; }

    static void Move(int x, int y) { SetCursorPos(x, y); Thread.Sleep(60); }

    static string Info(IntPtr h)
    {
        RECT r; GetWindowRect(h, out r);
        var c = new System.Text.StringBuilder(256); GetClassNameW(h, c, 256);
        var t = new System.Text.StringBuilder(256); GetWindowTextW(h, t, 256);
        return h.ToString("x") + " " + r.l + "," + r.t + " " + (r.r - r.l) + "x" + (r.b - r.t)
            + " ex=" + GetWindowLongPtrW(h, -20).ToInt64().ToString("x") + " style=" + GetWindowLongPtrW(h, -16).ToInt64().ToString("x")
            + (IsWindowVisible(h) ? "" : " HIDDEN") + " [" + c + "] " + t;
    }
    static void Tree(IntPtr h, int depth)
    {
        Console.WriteLine(new string(' ', depth * 2) + Info(h));
        for (IntPtr c = GetWindow(h, 5); c != IntPtr.Zero; c = GetWindow(c, 2)) Tree(c, depth + 1);
    }

    static ushort Vk(string s)
    {
        s = s.ToUpperInvariant(); int fnum;
        switch (s)
        {
            case "CTRL": return 0x11; case "SHIFT": return 0x10; case "ALT": return 0x12;
            case "ESCAPE": case "ESC": return 0x1B; case "RETURN": case "ENTER": return 0x0D;
            case "TAB": return 0x09; case "SPACE": return 0x20; case "BACKSPACE": return 0x08;
            case "DELETE": return 0x2E; case "HOME": return 0x24; case "END": return 0x23;
            case "PAGEUP": return 0x21; case "PAGEDOWN": return 0x22;
            case "LEFT": return 0x25; case "UP": return 0x26; case "RIGHT": return 0x27; case "DOWN": return 0x28;
        }
        if (s.Length >= 2 && s[0] == 'F' && int.TryParse(s.Substring(1), out fnum)) return (ushort)(0x6F + fnum);
        if (s.Length == 1 && ((s[0] >= 'A' && s[0] <= 'Z') || (s[0] >= '0' && s[0] <= '9'))) return s[0];
        throw new ArgumentException("unknown key " + s);
    }

    static int Main(string[] a)
    {
        if (a.Length == 0) { Console.Error.WriteLine("see winput.cs"); return 2; }
        switch (a[0])
        {
            case "list":
            {
                Console.WriteLine("foreground=" + GetForegroundWindow().ToString("x"));
                EnumWindows((h, l) => {
                    if (!IsWindowVisible(h)) return true;
                    RECT r; GetWindowRect(h, out r);
                    var c = new System.Text.StringBuilder(256); GetClassNameW(h, c, 256);
                    var t = new System.Text.StringBuilder(256); GetWindowTextW(h, t, 256);
                    long ex = GetWindowLongPtrW(h, -20).ToInt64();
                    Console.WriteLine(h.ToString("x") + " " + r.l + "," + r.t + " " + (r.r - r.l) + "x" + (r.b - r.t) + " ex=" + ex.ToString("x") + ((ex & 0x80000) != 0 ? " LAYERED" : "") + " owner=" + GetWindow(h, 4).ToString("x") + " parent=" + GetParent(h).ToString("x") + " style=" + GetWindowLongPtrW(h, -16).ToInt64().ToString("x") + " [" + c + "] " + t);
                    return true; }, IntPtr.Zero);
                break;
            }
            case "tree": // tree [HWND-hex]: full child hierarchy, default = foreground window
                Tree(a.Length > 1 ? new IntPtr(Convert.ToInt64(a[1], 16)) : GetForegroundWindow(), 0); break;
            case "pos": { POINT p; GetCursorPos(out p); Console.WriteLine(p.x + " " + p.y); break; }
            case "move": Move(int.Parse(a[1]), int.Parse(a[2])); break;
            case "click":
            {
                Move(int.Parse(a[1]), int.Parse(a[2]));
                string b = a.Length > 3 ? a[3] : "left";
                int n = b == "double" ? 2 : 1;
                for (int k = 0; k < n; k++)
                {
                    Thread.Sleep(250);
                    if (b == "right") { Send(M(MOUSEEVENTF_RIGHTDOWN)); Thread.Sleep(150); Send(M(MOUSEEVENTF_RIGHTUP)); }
                    else { Send(M(MOUSEEVENTF_LEFTDOWN)); Thread.Sleep(150); Send(M(MOUSEEVENTF_LEFTUP)); }
                    Thread.Sleep(n > 1 ? 30 : 60);
                }
                break;
            }
            case "drag":
            {
                int x1 = int.Parse(a[1]), y1 = int.Parse(a[2]), x2 = int.Parse(a[3]), y2 = int.Parse(a[4]);
                Move(x1, y1); Send(M(MOUSEEVENTF_LEFTDOWN)); Thread.Sleep(100);
                for (int k = 1; k <= 15; k++) Move(x1 + (x2 - x1) * k / 15, y1 + (y2 - y1) * k / 15);
                Send(M(MOUSEEVENTF_LEFTUP));
                break;
            }
            case "scroll":
            {
                Move(int.Parse(a[1]), int.Parse(a[2]));
                int n = a.Length > 4 ? int.Parse(a[4]) : 1;
                uint d = a[3] == "up" ? 120u : unchecked((uint)-120);
                for (int k = 0; k < n; k++) { Send(M(MOUSEEVENTF_WHEEL, d)); Thread.Sleep(50); }
                break;
            }
            case "key":
                for (int j = 1; j < a.Length; j++)
                {
                    string[] parts = a[j].Split('+');
                    foreach (var p in parts) Send(K(Vk(p), false));
                    for (int k = parts.Length - 1; k >= 0; k--) Send(K(Vk(parts[k]), true));
                    Thread.Sleep(80);
                }
                break;
            case "type":
                foreach (char c in string.Join(" ", a, 1, a.Length - 1)) { Send(U(c, false), U(c, true)); Thread.Sleep(15); }
                break;
            default: Console.Error.WriteLine("unknown command"); return 2;
        }
        return 0;
    }
}
