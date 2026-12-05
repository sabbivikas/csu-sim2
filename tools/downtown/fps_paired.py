#!/usr/bin/env python3
"""Downtown speed table on a machine that other work shares: every measurement is bracketed by a control.

  tools/downtown/fps_paired.py <url> <out.json> <shots dir> [minutes, default 100]

The control is the open-lake view (0.42 M triangles: 60 fps and 44 or more at 4x CPU on this machine when it is
quiet). Views are measured three at a time with tools/downtown/fps.mjs; a batch counts only if the control measured
as it should (60 fps, 40 or more at 4x) both just before and just after it. A batch that does not count is measured
again later. When the time is up, a view that never got a clean batch keeps its best run and is marked "busy" in
the json and with a dagger in the table: its number says more about the machine than the game.
"""
import json, os, subprocess, sys, time

url, out, shots = sys.argv[1:4]
minutes = float(sys.argv[4]) if len(sys.argv) > 4 else 100
here = os.path.dirname(os.path.abspath(__file__))
tmp = os.path.join(shots, '_paired')
os.makedirs(tmp, exist_ok=True)
views = json.load(open(os.path.join(here, 'fps_views.json')))
views = views if isinstance(views, list) else views['views']
names = [v['name'] for v in views]
if os.environ.get('VIEWS'):
    names = [n for n in names if n in os.environ['VIEWS'].split(',')]


def measure(which, tag):
    f = os.path.join(tmp, tag + '.json')
    if os.path.exists(f):
        os.remove(f)
    env = dict(os.environ, VIEWS=','.join(which))
    subprocess.run(['node', os.path.join(here, 'fps.mjs'), url, f, shots], env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        return json.load(open(f))
    except Exception:
        return []


def control():
    r = measure(['lake_open'], 'control')
    r = r[0] if r else {}
    ok = (r.get('fps') or 0) >= 59.5 and (r.get('fps_4x') or 0) >= 40
    print('control: %s fps, %s at 4x: %s' % (r.get('fps'), r.get('fps_4x'), 'quiet' if ok else 'busy'), flush=True)
    return ok, r


def score(r):
    return (r.get('fps') or 0) + (r.get('fps_4x') or 0)


t_end = time.time() + minutes * 60
done, best, pending = {}, {}, [n for n in names if n != 'lake_open']
before, c = control()
log = []
while pending and time.time() < t_end:
    if not before:
        time.sleep(45)
        before, c = control()
        continue
    batch, pending = pending[:3], pending[3:]
    rows = measure(batch, 'batch')
    after, c2 = control()
    stamp = time.strftime('%H:%M')
    for r in rows:
        if before and after:
            r['measured'] = stamp
            done[r['name']] = r
        elif r['name'] not in best or score(r) > score(best[r['name']]):
            best[r['name']] = r
    got = [r['name'] for r in rows]
    if not (before and after):
        pending += batch
    else:
        pending += [n for n in batch if n not in got]
        if 'lake_open' in names and 'lake_open' not in done:
            c2['measured'] = stamp
            done['lake_open'] = c2
    print('%s batch %s: %s; %d left' % (stamp, ','.join(batch), 'counts' if before and after else 'machine busy, again later', len(pending)), flush=True)
    log.append([stamp, batch, bool(before and after)])
    before, c = after, c2

rows = []
for n in names:
    if n in done:
        rows.append(done[n])
    elif n in best:
        rows.append(dict(best[n], busy=True))
    else:
        rows.append({'name': n, 'busy': True})
json.dump(rows, open(out, 'w'), indent=1)
cols = ['fps', 'worst_ms', 'fps_4x', 'worst_ms_4x', 'draw_calls', 'primitives', 'playable_s']
md = ['| View | fps | worst frame ms | fps at 4x CPU | worst ms at 4x | draw calls | primitives | playable s |', '| --- | --- | --- | --- | --- | --- | --- | --- |']
for r in rows:
    md.append('| ' + r['name'] + (' †' if r.get('busy') else '') + ' | ' + ' | '.join(str(r.get(c, '-')) for c in cols) + ' |')
open(out[:-5] + '.md', 'w').write('\n'.join(md) + '\n')
clean = [r for r in rows if not r.get('busy')]
under = [r['name'] for r in clean if not ((r.get('fps') or 0) >= 58 and (r.get('fps_4x') or 0) >= 30)]
print('FINAL: %d views, %d measured with a quiet control, %d of those under a mark%s; %d never got a quiet batch%s' % (
    len(rows), len(clean), len(under), (': ' + ', '.join(under)) if under else '', len(rows) - len(clean),
    (': ' + ', '.join(r['name'] for r in rows if r.get('busy'))) if len(rows) > len(clean) else ''), flush=True)
