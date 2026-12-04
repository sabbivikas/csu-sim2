#!/usr/bin/env python3
"""Godot side of the parity pairs: one desktop screenshot per view in views.json, same camera, same 55-degree FOV,
1280x720, Dec 2 2026 2 pm Cleveland (night_* views 7:30 pm; snow_* views with --snow).
    python3 tools/parity/godot_shots.py [view ...]"""
import json, os, subprocess, sys
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
V = json.load(open(os.path.join(ROOT, 'tools', 'parity', 'views.json')))
names = sys.argv[1:] or [k for k in V if not k.startswith('_')]
os.makedirs(os.path.join(ROOT, 'shots', 'parity'), exist_ok=True)
for n in names:
    v = V[n]
    t = '2026-12-02T19:30' if n.startswith('night') else '2026-12-02T14:00'
    extra = ['--snow=1'] if n.startswith('snow') else []
    out = subprocess.run([os.path.join(ROOT, 'tools', 'shot.sh'), f'shots/parity/{n}_godot.png', '1280x720', '--',
                          f'--time={t}', '--cam=' + ','.join(str(x) for x in v), '--fov=55', '--nohud'] + extra,
                         capture_output=True, text=True, cwd=ROOT)
    print(n, (out.stdout.strip().splitlines() or ['?'])[-1][:90])
