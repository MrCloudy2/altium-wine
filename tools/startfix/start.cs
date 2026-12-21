// SPDX-License-Identifier: LGPL-2.1-or-later
// Minimal replacement for Wine's start.exe, for the Altium prefix only.
//
// Why: Wine 11.23's builtin start.exe has a stack buffer overflow when its
// target argument is longer than ~270 chars (crash address = bytes of the
// argument). Altium's authorizer.exe opens its OAuth sign-in URL with
// `cmd /c start <url>`, and that URL is longer than that, so the browser
// never opens. ShellExecute itself handles long URLs fine, so this stub just
// parses the common start options and calls ShellExecute.
//
// Supported: start ["title"] [/d dir] [/wait] [/b] [/min] [/max] [/unix path]
//            [/high|/low|/normal|/realtime|/abovenormal|/belownormal]
//            target [args...]
//
// Title detection follows Wine's cmd.exe + start.exe protocol (programs/cmd/
// builtins.c WCMD_start, programs/start/start.c): cmd re-quotes the title as
// "\"title\"", so after argv splitting it arrives WITH literal quote chars.
// A quoted target passed straight to start.exe ("C:\a b\x.exe") arrives
// without them and stays the target. A zero-length arg ("" passed directly)
// is also accepted as an empty title (earlier stub behaviour).
// Ambiguous: a nonempty title and no target (e.g. `cmd /c start "https://.."`)
// launches the title text, as the earlier stub did (real start opens cmd).
using System;
using System.Diagnostics;
using System.Text;

sealed class StartArgs
{
    public string Title;            // null = no title given
    public string Target;           // null = nothing to launch
    public string Args = "";        // re-quoted remaining arguments
    public string Dir;
    public bool Wait, Help;
    public ProcessWindowStyle Style = ProcessWindowStyle.Normal;
}

static class StartFix
{
    static int Main()
    {
        StartArgs s = Parse(Environment.CommandLine);
        if (s.Help) { Console.WriteLine("start (altium-wine stub): see tools/startfix/start.cs"); return 0; }
        if (s.Target == null) return 1;

        try
        {
            var psi = new ProcessStartInfo(s.Target, s.Args)
            {
                UseShellExecute = true,
                WindowStyle = s.Style,
            };
            if (s.Dir != null) psi.WorkingDirectory = s.Dir;
            Process p = Process.Start(psi);
            if (s.Wait && p != null) { p.WaitForExit(); return p.ExitCode; }
            return 0;
        }
        catch (Exception e)
        {
            Console.Error.WriteLine("start: " + e.Message);
            return 1;
        }
    }

    // Parses a full command line (argv[0] = our own exe). Launches nothing.
    internal static StartArgs Parse(string commandLine)
    {
        string[] a = SplitArgs(commandLine);
        var s = new StartArgs();
        int i = 1;
        bool unix = false;

        for (; i < a.Length; i++)
        {
            // cmd's built-in `start` passes the title as "\"title\"" (literal quotes)
            if (s.Title == null && (a[i].Length == 0 || a[i][0] == '"'))
            {
                s.Title = a[i].Replace("\"", "");
                continue;
            }
            if (!a[i].StartsWith("/")) break;
            string o = a[i].ToLowerInvariant();
            if (o == "/wait") s.Wait = true;
            else if (o == "/unix") { unix = true; i++; break; }
            else if (o == "/d" && i + 1 < a.Length) s.Dir = Unquote(a[++i]);
            else if (o.StartsWith("/d") && o.Length > 2) s.Dir = Unquote(a[i].Substring(2));
            else if (o == "/min") s.Style = ProcessWindowStyle.Minimized;
            else if (o == "/max") s.Style = ProcessWindowStyle.Maximized;
            else if (o == "/?") { s.Help = true; return s; }
            // /b, priority classes, /node, /affinity...: accepted and ignored
        }

        if (i < a.Length) s.Target = a[i++];
        else if (!unix && !string.IsNullOrEmpty(s.Title)) s.Target = s.Title;  // see header
        if (s.Target == null) return s;
        if (unix) s.Target = "Z:" + s.Target.Replace('/', '\\');

        var rest = new StringBuilder();
        for (; i < a.Length; i++)
        {
            if (rest.Length > 0) rest.Append(' ');
            rest.Append(Quote(a[i]));
        }
        s.Args = rest.ToString();
        return s;
    }

    // `start /d "C:\a b"` via cmd arrives as "C:\a b" with literal quotes.
    static string Unquote(string s)
    {
        return (s.Length > 1 && s[0] == '"' && s[s.Length - 1] == '"') ? s.Substring(1, s.Length - 2) : s;
    }

    static string Quote(string s)
    {
        return (s.Length == 0 || s.IndexOfAny(new[] { ' ', '\t', '"' }) >= 0)
            ? "\"" + s.Replace("\"", "\\\"") + "\"" : s;
    }

    // Windows command-line splitting (CommandLineToArgvW rules, simplified),
    // keeping empty quoted args ("") so a cmd-supplied title can be detected.
    static string[] SplitArgs(string cl)
    {
        var res = new System.Collections.Generic.List<string>();
        var cur = new StringBuilder();
        bool inQ = false, have = false;
        for (int k = 0; k < cl.Length; k++)
        {
            char c = cl[k];
            if (c == '\\')
            {
                int n = 0; while (k < cl.Length && cl[k] == '\\') { n++; k++; }
                if (k < cl.Length && cl[k] == '"')
                {
                    cur.Append('\\', n / 2);
                    if (n % 2 == 1) { cur.Append('"'); have = true; continue; }
                    k--; // let the quote be processed below
                    have = true; continue;
                }
                cur.Append('\\', n); k--; have = true;
            }
            else if (c == '"') { inQ = !inQ; have = true; }
            else if ((c == ' ' || c == '\t') && !inQ)
            {
                if (have) { res.Add(cur.ToString()); cur.Clear(); have = false; }
            }
            else { cur.Append(c); have = true; }
        }
        if (have) res.Add(cur.ToString());
        return res.ToArray();
    }
}
