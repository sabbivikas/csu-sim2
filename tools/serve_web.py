#!/usr/bin/env python3
"""Serve build/web like a production host would: precompressed (brotli if the browser offers it, else gzip),
correct MIME types, and a log of the bytes actually sent per file, so the first-download size is measured.

    python3 tools/serve_web.py [port]          # default 8060; serves build/web

Single-threaded Godot web builds need no COOP/COEP headers. Logs "BYTES <path> <encoding> <n>" per request.
"""
import gzip
import http.server
import os
import shutil
import subprocess
import sys
import threading

_LOG = threading.Lock()


def log(msg):
    with _LOG:
        sys.stdout.write(msg + "\n")
        sys.stdout.flush()

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "build", "web")
PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8060
COMPRESS = (".wasm", ".js", ".pck", ".html", ".json")   # .json: data/courses.json (school), precompressed by export_web.sh


def precompress():
    for name in os.listdir(ROOT):
        p = os.path.join(ROOT, name)
        if not name.endswith(COMPRESS):
            continue
        # Only fill in missing files: tools/compress.sh (run by export_web.sh) keeps them current by content hash.
        if not os.path.exists(p + ".gz"):
            with open(p, "rb") as f, gzip.open(p + ".gz", "wb", compresslevel=9) as g:
                shutil.copyfileobj(f, g)
        if shutil.which("brotli") and not os.path.exists(p + ".br"):
            subprocess.run(["brotli", "-f", "-q", "11", "-o", p + ".br", p], check=True)


class Handler(http.server.SimpleHTTPRequestHandler):
    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map,
                      ".wasm": "application/wasm", ".js": "application/javascript", ".pck": "application/octet-stream"}

    def __init__(self, *a, **k):
        super().__init__(*a, directory=ROOT, **k)

    def send_head(self):
        path = self.translate_path(self.path.split("?")[0])
        accept = self.headers.get("Accept-Encoding", "")
        if os.path.isfile(path) and path.endswith(COMPRESS):
            for enc, ext in (("br", ".br"), ("gzip", ".gz")):
                if enc in accept and os.path.exists(path + ext):
                    f = open(path + ext, "rb")
                    n = os.fstat(f.fileno()).st_size
                    self.send_response(200)
                    self.send_header("Content-Type", self.guess_type(path))
                    self.send_header("Content-Encoding", enc)
                    self.send_header("Content-Length", str(n))
                    self.send_header("Cache-Control", "no-store")
                    self.end_headers()
                    log(f"BYTES {self.path} {enc} {n}")
                    return f
        if os.path.isfile(path):
            log(f"BYTES {self.path} identity {os.path.getsize(path)}")
        return super().send_head()

    def log_message(self, fmt, *args):
        log("%s - - [%s] %s" % (self.address_string(), self.log_date_time_string(), fmt % args))

    def end_headers(self):
        if not self._headers_buffer or b"Cache-Control" not in b"".join(self._headers_buffer):
            self.send_header("Cache-Control", "no-store")
        super().end_headers()


if __name__ == "__main__":
    precompress()
    print(f"serving {os.path.abspath(ROOT)} on http://localhost:{PORT}", flush=True)
    http.server.ThreadingHTTPServer(("", PORT), Handler).serve_forever()
