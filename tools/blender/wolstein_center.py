"""Wolstein Center arena (OSM way 53639570). Research and what is inferred: research/landmarks.md.
Height is not mapped: 22 m is an estimate."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model, footprint, offset, edges

R, _ = footprint(53639570)
BASE, BAND, TOP = 7.0, 10.0, 22.0
m = Model('wolstein-center', {
    'concrete': (0.78, 0.76, 0.72), 'metal': (0.74, 0.76, 0.77), 'metal_dark': (0.58, 0.60, 0.62),
    'glass': (0.05, 0.07, 0.08), 'roof': (0.62, 0.63, 0.64),
})
m.prism(offset(R, -0.8), 0, BASE, 'glass')                         # glazed concourse behind columns
for o, f, w in edges(R):
    n = max(1, round(w / 8.0))
    for k in range(n + 1):
        u = min(max(w * k / n, 0.45), w - 0.45)
        m.rib(o, f, u - 0.45, u + 0.45, 0, BASE, -0.9, 'concrete')
m.prism(R, BASE, BAND, 'glass', bottom=True)                       # glass band under the drum
drum = offset(R, 1.4)
m.prism(drum, BAND, TOP, 'metal', bottom=True, top_mat='roof')     # ribbed metal drum
for o, f, w in edges(drum):
    n = max(1, round(w / 2.4))
    for k in range(n):
        u = w * (k + 0.5) / n
        m.rib(o, f, u - 0.07, u + 0.07, BAND, TOP, 0.1, 'metal_dark')
m.prism(offset(drum, 0.25), BAND - 0.3, BAND + 0.2, 'concrete', bottom=True)
m.prism(offset(drum, 0.25), TOP - 0.5, TOP + 0.3, 'metal_dark', bottom=True, top_mat='roof')
m.finish()
