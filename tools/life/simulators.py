"""Profile the actual Web export on booted Apple simulators. Start simulator_server.py first.

Original two-device usage keeps the Browns iPhone and Rocket iPad gate captures.
Use --views all for seven cases per selected simulator, or --list for individual names.
"""
import argparse
import contextlib
import hashlib
import json
import shutil
import subprocess
import sys
import threading
import time
import uuid
from http.server import ThreadingHTTPServer
from urllib.parse import urlencode

from simulator_server import DEVICES, Handler, OUT, ROOT, capture_path, profiles, write_record

LEGACY = {
    'iphone': ('browns_outside', {'time': '2026-12-06T12:35', 'yaw': 1.1}),
    'ipad': ('rocket_outside', {'time': '2026-12-06T17:15', 'yaw': -2.05}),
}


def sim(*args):
    return subprocess.check_output(['xcrun', 'simctl', *args], text=True)


@contextlib.contextmanager
def fresh_origin():
    # Safari retains the offline wallet by origin. Isolate purchase runs from old
    # tickets and the operator's main save without resetting either.
    with ThreadingHTTPServer(('127.0.0.1', 0), Handler) as server:
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        try:
            yield f'http://127.0.0.1:{server.server_port}'
        finally:
            server.shutdown()
            thread.join()


def check(device, kind, base, name, view, args, run, digest):
    params = dict(device=kind, view=name, run=run)
    if args.views is None:
        params.update(LEGACY[kind][1])
    if args.quick:
        params['quick'] = 1
    if args.quality:
        params['quality'] = args.quality
    path = capture_path(params)
    origin = fresh_origin() if view['room'] == 'seat' else contextlib.nullcontext(base)
    with origin as url:
        try:
            sim('openurl', device['udid'], url + '/mobile.html?' + urlencode(params))
            deadline = time.monotonic() + (420 if view['room'] == 'seat' else 180)
            while not path.is_file():
                if time.monotonic() >= deadline:
                    raise RuntimeError(f'Timed out waiting for {path}')
                time.sleep(0.5)
            result = json.loads(path.read_text())
            result.update(deviceModel=device['name'], runtime=device['runtime'], indexPckSha256=digest)
            write_record(path, result)
            sim('io', device['udid'], 'screenshot', '--type=jpeg', str(path.with_suffix('.jpg')))
            if result.get('error'):
                raise RuntimeError(result['error'])
            arena = result['components']['arenas']
            if (result['run'] != run or arena['room'] != view['room'] or arena['venue'] != view['venue']
                    or arena['team'] != view['team'] or not result['touchPoints']):
                raise RuntimeError('Wrong room, event, device, or capture ID')
            if args.views is not None and not result.get('quality'):
                raise RuntimeError('Export lacks inspector quality data. Re-export the current game.')
            fps = result['renderedFps']
            if args.min_fps is not None:
                result['fpsGate'] = {'minimum': args.min_fps, 'passed': fps >= args.min_fps}
                write_record(path, result)
            if args.views is None:
                shutil.copyfile(path.with_suffix('.jpg'), OUT / f'{kind}.jpg')
                write_record(OUT / f'{kind}.json', result)
            frames = result['frames']
            print(f"{kind} {name}: Godot {fps:.1f} FPS, rAF {frames['fps']:.1f} FPS, "
                  f"p95 {frames['p95ms']:.1f} ms, {result['drawCalls']} draws → {path}", flush=True)
            if args.min_fps is not None and fps < args.min_fps:
                raise RuntimeError(f'Drawn FPS below {args.min_fps}')
        finally:
            sim('openurl', device['udid'], base + '/finished')


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for kind in DEVICES:
        parser.add_argument('--' + kind, metavar='UDID', help='booted ' + kind + ' simulator')
    parser.add_argument('--views', '--view', metavar='NAME', nargs='+', help='all, or one or more named profiles')
    parser.add_argument('--list', action='store_true', help='print available profiles and exit')
    parser.add_argument('--quick', action='store_true', help='four-second sample with shorter settling time')
    parser.add_argument('--port', type=int, default=18473)
    parser.add_argument('--quality', choices=['auto', 'low', 'medium', 'high'], help='game quality query override')
    parser.add_argument('--min-fps', type=float, help='fail if measured engine drawn FPS falls below this value')
    args = parser.parse_args()
    catalog = profiles()
    if args.list:
        print('\n'.join(catalog))
        return 0
    if not any(getattr(args, kind) for kind in DEVICES):
        parser.error('supply at least one --iphone or --ipad UDID')
    if args.views == ['all']:
        args.views = list(catalog)
    if args.views and (set(args.views) - catalog.keys() or len(set(args.views)) != len(args.views)):
        parser.error('unknown or repeated view. Use --list for names')
    if args.min_fps is not None and not 0 < args.min_fps < float('inf'):
        parser.error('--min-fps must be positive and finite')
    devices = {d['udid']: {**d, 'runtime': runtime}
               for runtime, group in json.loads(sim('list', 'devices', 'booted', '-j'))['devices'].items()
               for d in group}
    targets = []
    for kind in DEVICES:
        udid = getattr(args, kind)
        if udid:
            if udid not in devices or kind not in devices[udid].get('deviceTypeIdentifier', devices[udid]['name']).lower():
                parser.error(f'{udid} is not a booted {kind}')
            targets.append((kind, devices[udid]))
    digest = hashlib.sha256((ROOT / 'build/web/index.pck').read_bytes()).hexdigest()
    run = uuid.uuid4().hex
    print('Simulator profiles:', OUT / run, flush=True)
    errors = []
    for kind, device in targets:
        for name in args.views or [LEGACY[kind][0]]:
            try:
                check(device, kind, f'http://127.0.0.1:{args.port}', name, catalog[name], args, run, digest)
            except (RuntimeError, subprocess.CalledProcessError) as exc:
                errors.append(f'{kind}/{name}: {exc}')
                print(errors[-1], file=sys.stderr, flush=True)
    return int(bool(errors))


if __name__ == '__main__':
    sys.exit(main())
