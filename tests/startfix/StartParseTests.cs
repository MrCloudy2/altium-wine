// SPDX-License-Identifier: LGPL-2.1-or-later
// Parser tests for tools/startfix/start.cs. Calls StartFix.Parse only; never
// launches anything. Kept to C# 5 like start.cs (prefix .NET 4.8 csc).
// Command lines are written as start.exe receives them. Wine's cmd builtin
// `start "T" x` produces:  start.exe "\"T\"" x
using System;
using System.Diagnostics;

static class StartParseTests
{
    const string Exe = "C:\\windows\\system32\\start.exe ";
    static int pass, fail;

    static void Check(string name, string cmdline, string title, string target,
                      string args, string dir = null, bool wait = false,
                      ProcessWindowStyle style = ProcessWindowStyle.Normal, bool help = false)
    {
        StartArgs s = StartFix.Parse(Exe + cmdline);
        string got = Show(s.Title, s.Target, s.Args, s.Dir, s.Wait, s.Style, s.Help);
        string want = Show(title, target, args, dir, wait, style, help);
        if (got == want) { pass++; Console.WriteLine("ok   - " + name); }
        else { fail++; Console.WriteLine("FAIL - " + name + "\n  cmdline: " + cmdline + "\n  want: " + want + "\n  got:  " + got); }
    }

    static string Show(string t, string tg, string a, string d, bool w, ProcessWindowStyle st, bool h)
    {
        Func<string, string> q = x => x == null ? "<null>" : "[" + x + "]";
        return "title=" + q(t) + " target=" + q(tg) + " args=" + q(a) + " dir=" + q(d)
             + " wait=" + w + " style=" + st + " help=" + h;
    }

    static int Main()
    {
        const string url = "https://auth.altium.com/connect/authorize?client_id=x&scope=a%20b&state=0123456789";

        // Plain targets (the authorizer case: cmd /c start <url>)
        Check("bare url", url, null, url, "");
        Check("long url (>270 chars)", url + new string('a', 300), null, url + new string('a', 300), "");

        // Titles as Wine cmd passes them (literal quotes)
        Check("cmd: empty title + url", "\"\\\"\\\"\" " + url, "", url, "");
        Check("cmd: nonempty title + url", "\"\\\"Sign in\\\"\" " + url, "Sign in", url, "");
        Check("cmd: title + quoted path with spaces + args",
              "\"\\\"My App\\\"\" \"C:\\Program Files\\App\\app.exe\" \"x y\" z",
              "My App", "C:\\Program Files\\App\\app.exe", "\"x y\" z");
        Check("cmd: options before title", "/min \"\\\"T\\\"\" notepad.exe", "T", "notepad.exe", "",
              style: ProcessWindowStyle.Minimized);
        Check("cmd: title then options", "\"\\\"T\\\"\" /wait /max /b /low notepad.exe a", "T", "notepad.exe", "a",
              wait: true, style: ProcessWindowStyle.Maximized);
        Check("cmd: second quoted arg is not a second title",
              "\"\\\"T\\\"\" \"\\\"not-a-title\\\"\"", "T", "\"not-a-title\"", "");

        // Direct start.exe callers (no literal quotes): quoted path is the target
        Check("direct: quoted path, no title", "\"C:\\Program Files\\App\\app.exe\" arg",
              null, "C:\\Program Files\\App\\app.exe", "arg");
        Check("direct: path with spaces and spaced arg", "\"C:\\a b\\c d.exe\" \"e f\" \"\"",
              null, "C:\\a b\\c d.exe", "\"e f\" \"\"");
        Check("direct: empty \"\" title (old stub behaviour)", "\"\" \"C:\\a b\\x.exe\"", "", "C:\\a b\\x.exe", "");

        // Ambiguous / backward compatible: title with nothing after it
        Check("cmd: quoted url only -> launch url (compat)", "\"\\\"" + url + "\\\"\"", url, url, "");
        Check("cmd: quoted path only -> launch path (compat)", "\"\\\"C:\\a b\\x.exe\\\"\"",
              "C:\\a b\\x.exe", "C:\\a b\\x.exe", "");
        Check("cmd: empty title only -> nothing", "\"\\\"\\\"\"", "", null, "");
        Check("nothing", "", null, null, "");

        // Options
        Check("/d dir", "/d C:\\work app.exe", null, "app.exe", "", dir: "C:\\work");
        Check("/dDIR", "/DC:\\work app.exe", null, "app.exe", "", dir: "C:\\work");
        Check("/d quoted by cmd", "/d \"\\\"C:\\a b\\\"\" app.exe", null, "app.exe", "", dir: "C:\\a b");
        Check("/d quoted directly", "/d \"C:\\a b\" app.exe", null, "app.exe", "", dir: "C:\\a b");
        Check("/unix", "/unix /home/u/a b.txt", null, "Z:\\home\\u\\a", "b.txt");
        Check("/unix quoted", "/unix \"/home/u/a b.txt\"", null, "Z:\\home\\u\\a b.txt", "");
        Check("/?", "/?", null, null, "", help: true);
        Check("case-insensitive options", "/WAIT /Min x.exe", null, "x.exe", "", wait: true,
              style: ProcessWindowStyle.Minimized);

        Console.WriteLine("# " + pass + " passed, " + fail + " failed");
        return fail == 0 ? 0 : 1;
    }
}
