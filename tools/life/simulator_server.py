"""Serve the local Web export and Simulator Safari profile picker on loopback."""
import json
import math
import os
import re
import sys
import tempfile
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlsplit

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'shots/life/mobile'
DEVICES = ('iphone', 'ipad')


def profiles():
    views = json.loads((ROOT / 'tools/life/views.json').read_text())
    venues = json.loads((ROOT / 'data/life/venues.json').read_text())
    tour = (ROOT / 'tools/life/home-game.json').read_text()
    result = {}
    for view in views:
        name = view['name']
        if not (name.endswith('_outside') or view.get('tour') == 'home-game'):
            continue
        team = name.split('_')[0]
        venue = 'rocket' if team == 'monsters' else team
        outside = name.endswith('_outside')
        x, z = venues[venue]['entrance'] if outside else view['at']
        # Reuse the tour camera heading even when moving from its arrival view to the gate.
        vx, vz = view['at']
        yaw = (math.atan2(vx - view['look'][0], vz - view['look'][1])
               if 'look' in view else view.get('yaw', 0))
        steps = [] if outside else json.loads(tour.replace('{team}', team))
        result[name] = dict(at=f'{x},{z}', yaw=yaw, time=view['time'], venue=venue,
                            team='cavaliers' if team == 'rocket' else team,
                            room='street' if outside else 'seat', steps=steps)
    return result


def capture_path(data):
    device = data.get('device')
    if device not in DEVICES:
        raise ValueError('Unknown device')
    run = data.get('run')
    if run is None and data.get('view') is None:
        return OUT / (device + '.json')
    if not isinstance(run, str) or not re.fullmatch(r'[0-9a-f]{32}', run) or data.get('view') not in profiles():
        raise ValueError('Invalid profile or run identifier')
    return OUT / run / device / (data['view'] + '.json')


def write_record(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode='w', dir=path.parent, delete=False) as tmp:
        try:
            json.dump(data, tmp, indent=2, allow_nan=False)
            tmp.write('\n')
            tmp.close()
            os.replace(tmp.name, path)
        finally:
            Path(tmp.name).unlink(missing_ok=True)


class Handler(SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(ROOT / 'build/web'), **kwargs)

    def do_GET(self):
        url = urlsplit(self.path)
        page = url.path
        mime = 'text/html; charset=utf-8'
        if page == '/protocol':
            body = b'{"singleTab":1}'
            mime = 'application/json'
        elif page in ('/next', '/finished') and url.query:
            query = parse_qs(url.query)
            try:
                key = {k: query[k][0] for k in ('run', 'device', 'view')}
                path = capture_path(key)
            except (KeyError, TypeError, ValueError):
                return self.send_error(400, 'Invalid capture identifier')
            if page == '/next':
                command = path.with_suffix('.next.json')
                body = command.read_bytes() if command.is_file() else b'{}'
                mime = 'application/json'
            else:
                write_record(path.with_suffix('.finished.json'), key)
                body = b'<!doctype html><title>Capture finished</title><p>Simulator profile finished.</p>'
        elif page == '/finished':
            body = b'<!doctype html><title>Capture finished</title><p>Simulator profile finished.</p>'
        elif page == '/mobile.html':
            body = (ROOT / 'tools/life/mobile.html').read_bytes()
        elif page == '/profiles.json':
            body = json.dumps(profiles()).encode()
            mime = 'application/json'
        else:
            return super().do_GET()
        self.send_response(200)
        self.send_header('Content-Type', mime)
        self.send_header('Cache-Control', 'no-store')
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self):
        if self.path != '/capture' or self.headers.get('Origin') != f'http://127.0.0.1:{self.server.server_port}':
            return self.send_error(403)
        try:
            length = int(self.headers.get('Content-Length', '0'))
            if not 0 < length <= 128_000:
                raise ValueError('Invalid capture size')
            data = json.loads(self.rfile.read(length))
            if not isinstance(data, dict):
                raise ValueError('Expected an object')
            write_record(capture_path(data), data)
        except (ValueError, TypeError) as exc:
            return self.send_error(400, str(exc))
        self.send_response(204)
        self.end_headers()


if __name__ == '__main__':
    ThreadingHTTPServer(('127.0.0.1', int(sys.argv[1]) if len(sys.argv) > 1 else 18473), Handler).serve_forever()
