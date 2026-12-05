"""Serve an existing local export with an opt-in, foreground Safari benchmark.
Usage: python3 tools/polish/device_server.py /path/to/web-export 8972
Sample records and touch telemetry stay in the ignored shots/polish directory.
"""
import json
import os
import sys
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Lock
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / "shots/polish/device"
OUTPUT.mkdir(parents=True, exist_ok=True)
LOCK = Lock()

class Handler(SimpleHTTPRequestHandler):
    def do_GET(self):
        route = urlsplit(self.path).path
        if route == "/measure.html":
            body = Path("index.html").read_text().replace("</head>", '<script defer src="/measure.js"></script></head>').encode()
        elif route == "/measure.js":
            body = (ROOT / "tools/polish/measure.js").read_bytes()
        elif route == "/views.json":
            body = (ROOT / "shots/polish/views.json").read_bytes()
        else:
            return super().do_GET()
        self.send_response(200)
        self.send_header("Content-Type", {"/measure.html":"text/html", "/measure.js":"application/javascript", "/views.json":"application/json"}[route])
        self.send_header("Content-Length",str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self):
        if self.path != "/observations":
            return self.send_error(404)
        n = int(self.headers.get("Content-Length",0))
        if not 0 < n <= 32000:
            return self.send_error(400)
        data = json.loads(self.rfile.read(n))
        label = data.get("run","")
        if not label.isascii() or not label.replace("-","").isalnum() or len(label)>65:
            return self.send_error(400)
        with LOCK:
            if data.get("type") == "touch":
                target = OUTPUT / (label + "-touch.json")
                temp = target.with_suffix(".tmp")
                temp.write_text(json.dumps(data))
                temp.replace(target)
            else:
                with (OUTPUT / (label + ".jsonl")).open("a") as out:
                    out.write(json.dumps(data)+"\n")
        self.send_response(204)
        self.end_headers()

if __name__ == "__main__":
    os.chdir(sys.argv[1])
    ThreadingHTTPServer(("127.0.0.1",int(sys.argv[2])),Handler).serve_forever()
