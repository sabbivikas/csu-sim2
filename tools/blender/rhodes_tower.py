"""Rhodes Tower (OSM way 285558413, building:part inside the Michael Schwartz Library footprint).

Plan from OSM: a near-square with notched corners, modelled as two crossed bars. 110.6 m tall (OSM height).
Research and what is inferred: research/landmarks.md.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model, SOUTH, EAST, NORTH, WEST

m = Model('rhodes-tower', {
    'concrete': (0.80, 0.77, 0.71), 'concrete_dark': (0.56, 0.54, 0.50), 'glass': (0.04, 0.05, 0.06),
    'sign': (0.02, 0.42, 0.34), 'roof': (0.33, 0.33, 0.33),
})
AX, AY = 13.9, 18.0          # bar whose long faces look north and south (27.8 m wide)
BX, BY = 17.75, 13.35        # bar whose long faces look east and west (26.7 m wide)
RECESS, BLANK, SLOT_TOP, BAND_TOP, TOP = 24.0, 38.0, 95.0, 99.2, 110.6
N_BAYS, FIN_D = 11, 0.55

# Shaft above the recessed level, and the dark recessed level itself with its columns.
m.box(-AX, AX, -AY, AY, RECESS, TOP, 'concrete', bottom=True)
m.box(-BX, BX, -BY, BY, RECESS, TOP, 'concrete', bottom=True)
m.box(-AX + 1.6, AX - 1.6, -AY + 1.6, AY - 1.6, 0, RECESS, 'glass')
m.box(-BX + 1.6, BX - 1.6, -BY + 1.6, BY - 1.6, 0, RECESS, 'glass')

faces = [((-AX, -AY), SOUTH, 2 * AX), ((AX, AY), NORTH, 2 * AX), ((BX, -BY), EAST, 2 * BY), ((-BX, BY), WEST, 2 * BY)]


def letter(o, f, u, z, ch, w=3.0, h=4.2, s=0.75, d=FIN_D + 0.08):
    bars = {'C': [(0, s, 0, h), (0, w, h - s, h), (0, w, 0, s)],
            'S': [(0, w, h - s, h), (0, w, (h - s) / 2, (h + s) / 2), (0, w, 0, s), (0, s, h / 2, h), (w - s, w, 0, h / 2)],
            'U': [(0, s, 0, h), (w - s, w, 0, h), (0, w, 0, s)]}[ch]
    for u0, u1, z0, z1 in bars:
        m.panel(o, f, u + u0, u + u1, z + z0, z + z1, 'sign', d=d)


for o, f, w in faces:
    bay = w / N_BAYS
    fin_w = bay - 0.9                                        # broad fins leave a 0.9 m slot at each bay centre
    for i in range(4):                                       # columns of the recessed level
        u = 0.8 + i * (w - 1.6) / 3
        m.rib(o, f, u - 0.8, u + 0.8, 0, RECESS, -1.6, 'concrete')
    for k in range(N_BAYS):                                  # shadowed slot behind the windows
        uc = (k + 0.5) * bay
        m.panel(o, f, uc - 0.45, uc + 0.45, BLANK, SLOT_TOP, 'concrete_dark', d=0.02)
        m.panel(o, f, uc - 0.45, uc + 0.45, BAND_TOP, TOP - 0.6, 'concrete_dark', d=0.02)
    m.bays(o, f, w, BLANK, SLOT_TOP, N_BAYS, 16, pier='concrete', pier_w=fin_w, pier_d=FIN_D,
           win_w=0.62, win_h=1.9, sill=0.8)                  # 16 storeys of slot windows
    m.bays(o, f, w, SLOT_TOP, BAND_TOP, N_BAYS, 1, pier='concrete', pier_w=0.5, pier_d=FIN_D,
           win_w=bay - 0.6, win_h=3.5, sill=0.35)            # dark band under the crown
    for k in range(N_BAYS + 1):                              # crown fins
        u = k * bay
        m.rib(o, f, max(0, u - fin_w / 2), min(w, u + fin_w / 2), BAND_TOP, TOP, FIN_D, 'concrete')
    # "CSU" at the right of each crown, plain green letters as they physically appear on the tower (photos:
    # research/landmarks-inherited.md; Commons Rhodes_Tower.jpg, 11 Jun 2014, viewed again 3 Dec 2026). Lettering
    # only: no logo artwork (owner rule of 3 Dec 2026, DESIGN.md).
    u = w - 2.0 - 3 * 3.0 - 2 * 0.9
    for i, ch in enumerate('CSU'):
        letter(o, f, u + i * 3.9, 102.6, ch)

m.box(-AX + 0.6, AX - 0.6, -AY + 0.6, AY - 0.6, TOP, TOP + 0.03, 'roof')
m.box(-BX + 0.6, BX - 0.6, -BY + 0.6, BY - 0.6, TOP, TOP + 0.03, 'roof')
m.box(-6, 6, -7, 7, TOP, TOP + 3.2, 'concrete_dark')         # rooftop plant
m.finish()
