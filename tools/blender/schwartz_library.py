"""Michael Schwartz Library podium (OSM way 353119402). Rhodes Tower rises through it (rhodes_tower.py).
Research and what is inferred: research/landmarks.md."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model, footprint, offset, edges

R, H = footprint(353119402)
m = Model('schwartz-library', {
    'concrete': (0.76, 0.73, 0.67), 'panel_brown': (0.44, 0.37, 0.31), 'glass': (0.04, 0.05, 0.06),
    'roof': (0.33, 0.33, 0.33),
})
GROUND, SLAB = 4.6, 16.6

m.prism(offset(R, -1.6), 0, GROUND, 'glass')                       # dark recessed ground level
for o, f, w in edges(R):                                           # columns carrying the block above
    n = max(1, round(w / 7.5))
    for k in range(n + 1):
        u = min(max(w * k / n, 0.5), w - 0.5)
        m.rib(o, f, u - 0.5, u + 0.5, 0, GROUND, -1.1, 'concrete')
m.prism(R, GROUND, SLAB, 'concrete', bottom=True)
m.facade(R, GROUND + 0.5, SLAB, bay=3.4, fh=4.0, min_len=10, pier='concrete', pier_w=0.7, pier_d=1.0,
         win_w=1.7, sill=0.7, win_h=2.9, floor_marks='panel_brown')   # deep fins, tall windows, brown panels
m.prism(offset(R, 2.2), SLAB, H, 'concrete', bottom=True, top_mat='roof')   # heavy overhanging roof slab
m.finish()
