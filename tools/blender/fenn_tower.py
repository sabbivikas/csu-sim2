"""Fenn Tower (OSM way 353119792). Research and what is inferred: research/landmarks.md.

Footprint 25.5 m (E-W) x 54.5 m (N-S), 81.1 m tall. Tower assumed at the south (Euclid Avenue) end.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model

m = Model('fenn-tower', {
    'brick': (0.77, 0.69, 0.57), 'brick_dark': (0.66, 0.58, 0.47), 'stone': (0.84, 0.80, 0.71),
    'glass': (0.05, 0.065, 0.085), 'roof': (0.30, 0.30, 0.31),
})
HW, HL = 12.75, 27.25                 # half width, half length of the footprint
BASE, POD, SHOULDER, UPPER, TOP = 7.6, 22.0, 64.0, 75.0, 81.1
TY1 = -HL + 21.0                      # north face of the tower shaft

# --- Podium: stone base two storeys, brick above, stone coping -------------------------------------------
m.box(-HW - 0.15, HW + 0.15, -HL - 0.15, HL + 0.15, 0, BASE, 'stone')
m.box(-HW, HW, TY1, HL, BASE, POD, 'brick')
m.box(-HW - 0.12, HW + 0.12, TY1, HL + 0.12, POD - 0.5, POD + 0.35, 'stone')
m.box(-HW + 0.6, HW - 0.6, TY1, HL - 0.6, POD + 0.35, POD + 0.4, 'roof')

base = m.block_faces(-HW - 0.15, HW + 0.15, -HL - 0.15, HL + 0.15)
for key, n in (('S', 7), ('N', 7), ('E', 15), ('W', 15)):
    o, f, w = base[key]
    m.bays(o, f, w, 0.0, 3.8, n, 1, sill=1.0, win_h=2.3, win_w=1.9)             # street level
    m.bays(o, f, w, 3.8, BASE, n, 1, sill=0.5, win_h=2.9, win_w=1.7)            # tall club-floor windows
o, f, w = base['S']
m.panel(o, f, w / 2 - 2.0, w / 2 + 2.0, 0, 6.6, 'stone', d=0.25)                 # entrance surround
m.panel(o, f, w / 2 - 1.5, w / 2 + 1.5, 0, 6.0, 'glass', d=0.30)                 # tall entrance opening

wing = m.block_faces(-HW, HW, TY1, HL)
for key, n in (('N', 7), ('E', 9), ('W', 9)):
    o, f, w = wing[key]
    m.bays(o, f, w, BASE, POD - 0.5, n, 4, win_h=1.9, win_w=1.5)

# --- Tower shaft: piers with recessed window strips ------------------------------------------------------
m.box(-HW, HW, -HL, TY1, BASE, SHOULDER, 'brick')
shaft = m.block_faces(-HW, HW, -HL, TY1)
for key, n in (('S', 7), ('E', 5), ('W', 5)):
    o, f, w = shaft[key]
    m.bays(o, f, w, BASE, SHOULDER, n, 16, pier='brick', floor_marks='brick_dark', win_h=1.75, win_w=1.3)
o, f, w = shaft['N']
m.bays(o, f, w, POD + 0.4, SHOULDER, 7, 12, pier='brick', floor_marks='brick_dark', win_h=1.75, win_w=1.3)
m.box(-HW - 0.1, HW + 0.1, -HL - 0.1, TY1 + 0.1, SHOULDER - 0.4, SHOULDER + 0.45, 'stone')     # shoulder coping
m.box(-HW + 0.5, HW - 0.5, -HL + 0.5, TY1 - 0.5, SHOULDER + 0.45, SHOULDER + 0.5, 'roof')

# --- Upper shaft: the outer bays stop, the middle five carry on -------------------------------------------
UX, UY0, UY1 = 25.5 / 7 * 2.5, -HL + 1.4, TY1 - 1.4
m.box(-UX, UX, UY0, UY1, SHOULDER, UPPER, 'brick')
upper = m.block_faces(-UX, UX, UY0, UY1)
for key in 'SENW':
    o, f, w = upper[key]
    m.bays(o, f, w, SHOULDER + 0.45, UPPER, 5, 3, pier='brick', floor_marks='brick_dark', win_h=1.75, win_w=1.3)
m.box(-UX - 0.1, UX + 0.1, UY0 - 0.1, UY1 + 0.1, UPPER - 0.4, UPPER + 0.5, 'stone')
m.box(-UX + 0.5, UX - 0.5, UY0 + 0.5, UY1 - 0.5, UPPER + 0.5, UPPER + 0.55, 'roof')

# --- Crown: narrower block with tall openings and a stone parapet band ------------------------------------
CX, CY, CC = 6.2, 6.4, (UY0 + UY1) / 2
m.box(-CX, CX, CC - CY, CC + CY, UPPER, TOP - 0.9, 'brick')
crown = m.block_faces(-CX, CX, CC - CY, CC + CY)
for key in 'SENW':
    o, f, w = crown[key]
    m.bays(o, f, w, UPPER + 0.5, TOP - 0.9, 3, 1, pier='brick', sill=0.6, win_h=3.6, pier_w=1.3, win_w=1.6)
m.box(-CX - 0.15, CX + 0.15, CC - CY - 0.15, CC + CY + 0.15, TOP - 0.9, TOP, 'stone')
m.box(-CX + 0.4, CX - 0.4, CC - CY + 0.4, CC + CY - 0.4, TOP, TOP + 0.02, 'roof')

m.finish()
