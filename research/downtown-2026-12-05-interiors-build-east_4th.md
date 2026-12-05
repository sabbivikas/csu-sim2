# East 4th Street interiors: build note (5 Dec 2026)

Two restaurants to walk into, built by `tools/downtown/interiors/east_4th.gd` from the research in
`research/downtown-2026-12-05-interiors.md` and `data/downtown/interiors.json`. No jobs, no shift spots.
Photos were looked at only; nothing here is a photo or a texture (kit boxes, flat colours, the kit's finishes).

    godot --headless --path . --script res://tools/downtown/interiors/east_4th.gd

| Chunk | Triangles (MultiMesh copies included) | File |
|---|---|---|
| `in_DT_butcher_brewer` | 17,860 | 117,649 bytes |
| `in_DT_cordelia` | 16,984 | 97,670 bytes |

Manifest part: `world/manifest_parts/dt_in_east_4th.json` (chunks, camera views, proposed hours entries).
Screenshots: `shots/downtown/in/east_4th/` (8).

## Frames and doors

Each room is built in a local frame: origin at the street door on the building line, +x along the street,
+z into the building, floor at y 0. The front wall stands 0.25 m inside the building line.

| | Door (world x, z) | Door | Faces | Local +x / +z |
|---|---|---|---|---|
| Butcher and the Brewer | -1242.3, 371.0 (wall plane at -1242.06, 370.95) | double glass, 1.8 m wide, 2.5 m high | west, onto East 4th | north / east |
| Cordelia | -1247.5, 408.9 (wall plane at -1247.74, 408.95) | double glass, 1.7 m wide, 2.4 m high | east, onto East 4th | south / west |

One zone each (closed: the outdoor world is hidden inside, as in the campus restaurants), y -0.5 to ceiling + 0.5.

- Butcher and the Brewer: hall 11.1 m wide (x -5.55 to 5.55), z 0.25 to 30, plus the brewhouse alcove
  x -3.6 to 4.0, z 30 to 36. Ceiling 4.4 m.
- Cordelia: L shape, x -10.75 to 6.6; bar room (x -1.3 to 6.6) z 0.25 to 13.6; dining room and kitchen
  (x -10.75 to -1.3) z 0.25 to 21.95. Ceiling 4.57 m.

## Butcher and the Brewer

Verified (architect's project page and its photos): one long hall; bar on the north side with the open kitchen
straight after it; long high communal tables of reclaimed timber on the south side; grey booths and dining tables
further back; the green-tiled brewhouse with stainless vessels closing the view; timber floor, raw concrete
columns, white subway tile behind the bar, a rusted steel beam with a row of dark screens over the bar, ring
chandeliers, wire-cage fans, a chalkboard wall in the front south corner, shelves of bottles in the north window.

Approximate: every size. Frontage 11.6 m (OpenStreetMap), depth 36 m and ceiling 4.4 m (the brief's figures), bar
15 m with 22 stools, brewhouse platform 0.6 m, column rows (north row in the back-bar wall, south row 3.4 m south
of centre: judged from the photos, not the research's "2 m either side"), kitchen equipment, colours.

No reference: the true depth, the stair (a shut timber enclosure on the south wall stands for it), the butcher
shop, the cocktail lounge, the basement (none modelled). Beer signs are generic styles, the chalkboard is a plain
drawing, framed pictures and screens are plain panels.

**Footprint.** The OpenStreetMap outline that holds the door (way 366390728) is only about 19.5 m deep. The 36 m
hall asked for does not fit in it: its rear 16.5 m lies under the neighbouring outline (way 129436677, the Euclid
Block wing that wraps behind 2043). All of it is under solid building, so nothing shows outdoors, but the room is
deeper than its own outline.

## Cordelia

**Layout approximate: no floor plan was found.** Rooms are placed by guess: the bar room at the SOUTH end behind
the wide garage-door window, the dining room at the north, the open kitchen across the back of the dining room.
This differs from the suggestion in interiors.json (bar at the north): one source puts the street on the left when
facing the back bar, and the front photo shows the garage-door window south of door 2058.

Verified (first-look articles and photos, July 2022): a 20-stool wraparound bar (16 + 4 here) on black-and-white
penny tile with a key border; exposed brick, ochre plaster and open shelves behind it; a 12-seat communal table in
the bar room; terrazzo at the entrance; a dining room with a white coffered ceiling at 4.57 m and navy banquettes
on a slightly raised platform; cane-back chairs and black tables; an open kitchen with a 12-seat counter, blue
stools, milk-glass pendants, a stainless hood and dark wall tile.

Approximate: the outline 18.2 x 22.3 m (OpenStreetMap; the room uses 17.35 x 21.7 m inside it), the bar's length,
the platform height (0.15 m), every colour.

No reference: back of house, the basement stair. The wallpaper is a plain blossom pattern of small boxes, the
screen over the bar is a plain panel with the name, the letter board is blank.

## Hours

`data/hours.json` has no downtown entries and this tool does not write it. The entrances and zones carry the keys
`dt_cordelia` and `dt_butcher_brewer`; until entries exist the doors count as open (one warning per key at start).
Proposed entries are in the manifest part under `hours_proposed`:

- `dt_cordelia` (verified, own site read 2026-12-05): Tue to Sat 16:00-22:00, Sun 11:00-15:00, Mon closed.
- `dt_butcher_brewer` (NOT verified; OpenStreetMap and the restaurant's own page disagree): 11:00-23:00 daily as
  an approximate rule, marked approximate.

## Checks

- Furniture rules (`tools/test/furniture_check.gd`): that test reads `world/furniture/*.bin`, which only
  `tools/bake_collision.gd` writes. A scratch copy that reads the same records straight from the two chunks gave
  0 failures (774 and 497 things). The real test still has to run after the collision bake.
- Bench (desktop, 1280x720, player indoors): 136 to 240 fps over 20 runs, 3 to 23 draw calls.

## Known limits

- The kit's wood floor finish lays planks along world x; both rooms sit about 12 degrees off the world axes, so
  the planks run at a slight angle to the walls.
- Street views through the front glass show sky and passers-by only (closed zones hide the outdoor buildings).
- Collision, the street doorway gaps and the hours gates come from the main session's bakes.
