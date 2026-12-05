"""Serve a local export for Apple Simulator Safari and record frame samples from its actual game canvas.

Run from the checkout after tools/life/export_local.sh. Open /mobile.html?device=iphone&... where the
remaining parameters are normal game query parameters (at, yaw, time). Use simctl io screenshot for captures.
"""
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit
import json
import sys

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'shots/life/mobile'


class Handler(SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(ROOT / 'build/web'), **kwargs)

    def do_GET(self):
        page = urlsplit(self.path).path
        if page == '/finished':
            body = b'<!doctype html><title>Capture saved</title><p>Simulator capture saved.</p>'
        elif page == '/mobile.html':
            body = (ROOT/'tools/life/mobile.html').read_bytes()
        else:
            return super().do_GET()
        self.send_response(200)
        self.send_header('Content-Type', 'text/html; charset=utf-8')
        self.send_header('Cache-Control', 'no-store')
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self):
        if self.path != '/capture' or self.headers.get('Origin') != f'http://127.0.0.1:{self.server.server_port}':
            return self.send_error(403)
        length = int(self.headers.get('Content-Length', '0'))
        if not 0 < length < 20000:
            return self.send_error(400)
        data = json.loads(self.rfile.read(length))
        if data.get('device') not in ('iphone', 'ipad'):
            return self.send_error(400)
        OUT.mkdir(parents=True, exist_ok=True)
        path = OUT / (data['device'] + '.json')
        path.write_text(json.dumps(data, indent=2)+'\n')
        self.send_response(204)
        self.end_headers()


if __name__ == '__main__':
    ThreadingHTTPServer(('127.0.0.1', int(sys.argv[1]) if len(sys.argv)>1 else 18473), Handler).serve_forever()
