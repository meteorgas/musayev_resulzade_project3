#!/usr/bin/env python3
"""Patch /workspace/server/node-gpac-dash/gpac-dash.js to time out idle segments."""
import sys

PATH = "/workspace/server/node-gpac-dash/gpac-dash.js"
TAB = "\t"

OLD = (
    "function watchFileListener(curr, prev) {\n"
    + TAB + "var boxReadingStatus;\n"
    + TAB + "\n"
    + TAB + "sendFragmentedFile(this.response, this.filename, this);\n"
    + "}"
)

NEW = (
    "var IDLE_TIMEOUT_MS = 250; // segment considered done after this much silence\n"
    "\n"
    "function endResponseDueToIdle(params) {\n"
    + TAB + "if (params.endSent) return;\n"
    + TAB + "reportMessage(logLevels.INFO, 'Idle timeout for ' + params.filename + ', ending response');\n"
    + TAB + "try { params.response.end(); } catch (e) {}\n"
    + TAB + "params.endSent = true;\n"
    + TAB + "if (params.listener) { try { fs.unwatchFile(params.filename); } catch (e) {} params.listener = null; }\n"
    "}\n"
    "\n"
    "function armIdleTimer(params) {\n"
    + TAB + "if (params.endSent) return;\n"
    + TAB + "if (params.idle_timer) { clearTimeout(params.idle_timer); }\n"
    + TAB + "params.idle_timer = setTimeout(endResponseDueToIdle.bind(null, params), IDLE_TIMEOUT_MS);\n"
    "}\n"
    "\n"
    "function watchFileListener(curr, prev) {\n"
    + TAB + "var params = this;\n"
    + TAB + "armIdleTimer(params);  // reset idle timer on each file change\n"
    + TAB + "sendFragmentedFile(params.response, params.filename, params);\n"
    "}"
)

with open(PATH) as f:
    src = f.read()

if "IDLE_POLL_THRESHOLD" in src:
    print("[*] already patched, no-op")
    sys.exit(0)

if OLD not in src:
    print("ERROR: original watchFileListener block not found.")
    # Help: show what's actually there.
    import re
    m = re.search(r"function watchFileListener\(curr, prev\) \{[^}]*\}", src, re.DOTALL)
    if m:
        print("Found this in the file:")
        print(repr(m.group(0)))
    sys.exit(2)

src = src.replace(OLD, NEW)

# Also: wherever fs.watchFile is attached, immediately arm the idle timer.
WATCH_LINE = "params.listener = fs.watchFile(filename, watchFileOptions, watchFileListener.bind(params));"
WATCH_LINE_NEW = (
    WATCH_LINE
    + "\n" + TAB + TAB + TAB + TAB + "armIdleTimer(params);  // PATCH: in case file never changes again"
)
count = src.count(WATCH_LINE)
if count < 1:
    print(f"WARNING: expected to find {WATCH_LINE!r} but found {count} times")
src = src.replace(WATCH_LINE, WATCH_LINE_NEW)

with open(PATH, "w") as f:
    f.write(src)
print(f"[+] patch applied ({count} watchFile attach points wrapped)")
