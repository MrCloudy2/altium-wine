# 2026-12-21 — rendering, menus and speed

Measured with synthetic 125 Hz input in the test display, `WINEDEBUG=trace+fps`, with other renders running.

| Symptom | Cause (Wine) | Fix |
|---|---|---|
| Schematic 1-2 fps, broken small text | d2d1 ignored the transform when choosing the text mode: 7 px text was tessellated as 578 px outlines, without antialiasing | 0004: use the size on the target, antialiased runs at 1/4 px, cache per run |
| Schematic still slow | Direct3D state swapped and buffers created for every draw; constants read back from uncached memory | 0004: one swap per BeginDraw/EndDraw, streaming buffers. Pan 1.5 -> 81-93 fps |
| Mouse moves over the PCB rasterise fonts | GetGlyphOutline bitmaps were not cached | 0002: cache per font |
| Home page partial or garbled | dcomp showed buffer 0, which is not the last presented one after the rotation; dirty rectangles were ignored | 0003 |
| WebView2 uses ~90% CPU | dcomp composited constantly | 0003: only on change (6% visible, 1% hidden) |
| WebView2 GPU process crashes at start | software rasterizer fallback | `--disable-software-rasterizer` |
| Black menu shadows, hidden panels | virtual desktop has no compositor | virtual desktop off |
| Black border around tooltips | the tooltip copies the screen, the X root window is black under XWayland | 0002: add the top-level windows to screen copies |
| Closing Messages crashes (notes 2026-12-07 section 8) | focus given to a hidden parent | 0002 (behaviour not compared with Windows) |
| Heads-up display missing or misplaced | layered child windows | 0002 |
| Project given to altium.sh has no documents | Linux path passed to Altium | altium.sh converts paths |

Wine tests, before/after: d2d1 0/0 failures (17505 tests), dcomp 2/0 failures (745 tests).

## Known limits
- The heads-up display background is opaque instead of translucent.
- With the focus inside the Home page, Escape or a click in the page does not close an open menu; a click elsewhere
  in Altium does. Not compared with Windows.
- Only 64-bit modules were rebuilt. Not tested: real desktop with several monitors, other GPUs, output jobs.
- Four dots around wire ends when zoomed out are drawn by Altium.
- The d2d1 state batching assumes that applications do not use the Direct3D context between BeginDraw and
  EndDraw without Flush. This needs discussion before upstreaming.
