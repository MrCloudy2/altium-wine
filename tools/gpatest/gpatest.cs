// SPDX-License-Identifier: LGPL-2.1-or-later
using System; using System.Runtime.InteropServices; using System.Text;
static class T {
  [DllImport("kernel32", CharSet=CharSet.Ansi)] static extern IntPtr GetProcAddress(IntPtr h, string n);
  [DllImport("kernel32", CharSet=CharSet.Unicode)] static extern IntPtr GetModuleHandleW(string n);
  [DllImport("kernel32", CharSet=CharSet.Unicode)] static extern IntPtr LoadLibraryW(string n);
  [DllImport("kernel32", CharSet=CharSet.Unicode)] static extern uint GetModuleFileNameW(IntPtr h, StringBuilder b, uint n);
  static int Main() {
    IntPtr h = LoadLibraryW("user32.dll"); var sb = new StringBuilder(512); GetModuleFileNameW(h, sb, 512);
    IntPtr p = GetProcAddress(h, "InheritWindowMonitor");
    Console.WriteLine("user32=" + sb + " InheritWindowMonitor=" + (p == IntPtr.Zero ? "MISSING" : "found"));
    return p == IntPtr.Zero ? 1 : 0; } }
