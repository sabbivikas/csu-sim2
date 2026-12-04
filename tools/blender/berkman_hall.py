"""Berkman Hall / Main Classroom Building (OSM way 353119401). Research and inferences: research/landmarks.md."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model, footprint, offset, edges

R, H = footprint(353119401)
m = Model('berkman-hall', {
    'precast': (0.79, 0.73, 0.63), 'precast_dark': (0.63, 0.58, 0.50), 'white': (0.88, 0.88, 0.86),
    'glass_green': (0.09, 0.17, 0.16), 'glass': (0.04, 0.05, 0.06), 'roof': (0.36, 0.36, 0.36),
})
m.prism(R, 0, H, 'precast', top_mat='roof')
m.prism(offset(R, 0.15), H - 0.5, H + 0.4, 'precast', bottom=True, top_mat='roof')       # parapet band
walls = edges(R)
longest_west = max((e for e in walls if e[1][1][0] < -0.7), key=lambda e: e[2])           # faces the plaza
for o, f, w in walls:
    if w < 8:
        continue
    if (o, f, w) == longest_west:                                  # bowed glass atrium front
        L = min(46.0, w * 0.6)
        u0, u1, D = (w - L) / 2, (w + L) / 2, 3.0
        bow = [m.wall_point(o, f, u, d, 0)[:2] for u, d in ((u0, 0), (u0 + L * 0.22, D), (u1 - L * 0.22, D), (u1, 0))]
        m.prism(bow, 0.3, H - 1.2, 'glass_green')
        for k in range(6):                                         # white floor bands
            z = 0.3 + k * (H - 1.5) / 5
            m.prism(offset(bow, 0.18), z, z + 0.4, 'white', bottom=True)
        m.prism(offset(bow, 1.3), H - 1.2, H - 0.9, 'white', bottom=True)                 # roof sunshade
        for part in ((0, u0 - 1.0), (u1 + 1.0, w)):
            width = part[1] - part[0]
            if width > 6:
                m.bays(m.wall_point(o, f, part[0], 0, 0)[:2], f, width, 0.6, H - 0.8, max(1, round(width / 3.6)), 5,
                       win_w=2.3, win_h=1.7, sill=1.0, floor_marks='precast_dark')
    else:
        m.bays(o, f, w, 0.6, H - 0.8, max(1, round(w / 3.6)), 5, win_w=2.3, win_h=1.7, sill=1.0, floor_marks='precast_dark')
m.finish()
