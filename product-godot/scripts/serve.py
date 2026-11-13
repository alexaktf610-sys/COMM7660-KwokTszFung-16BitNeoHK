#!/usr/bin/env python3
"""Serve build/web with caching switched off.

`python3 -m http.server` advertises Last-Modified and says nothing about caching, so a
tab that reloads keeps the .wasm and the .pck it already has: a recording was made of a
build from nine minutes before the fix it was reporting, and the only evidence was the
server log showing index.html fetched and index.pck not.

    python3 scripts/serve.py [port]        # default 4176, serving build/web

Every response carries `Cache-Control: no-store`, so a reload always loads the pack on
disk. The state bridge also publishes a `stamp` string and the build draws it small in the
corner, so the running build can be identified without a log.
"""
import functools
import glob
import http.server
import os
import sys


class NoCache(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header("Cache-Control", "no-store, must-revalidate")
        self.send_header("Pragma", "no-cache")
        self.send_header("Expires", "0")
        super().end_headers()

    def log_message(self, format, *args):
        sys.stderr.write("%s  %s\n" % (self.log_date_time_string(), format % args))


def main() -> int:
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 4176
    base = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    # serve a *versioned* copy when one exists: a browser will happily keep the wasm and pck
    # it cached before this server existed, and a changed path is the only thing that
    # reliably misses that cache.
    root = sys.argv[2] if len(sys.argv) > 2 else os.path.join(base, "build", "publish")
    packs = [os.path.join(root, "index.pck")] + sorted(glob.glob(os.path.join(root, "*", "index.pck")))
    if not any(os.path.exists(q) for q in packs):
        print("no build under %s — export first" % root, file=sys.stderr)
        return 1
    handler = functools.partial(NoCache, directory=root)
    with http.server.ThreadingHTTPServer(("127.0.0.1", port), handler) as srv:
        pack = next(q for q in packs if os.path.exists(q))
        print("serving %s on http://127.0.0.1:%d/ (newest pack %s, %d bytes, no-store)"
              % (root, port, os.path.relpath(pack, root), os.path.getsize(pack)), file=sys.stderr)
        srv.serve_forever()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
