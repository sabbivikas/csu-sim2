# Part: home (1900 Euclid Lofts, apartment 301, roommates, sofa and TV), 3 Dec 2026

Matches the old game's `src/lofts.js` (read only) in layout, dimensions, roommate schedule and TV channels.
Sources: `research/lofts-2026-12-03.md` (ForRent photos P0 to P3, Apartments.com and ForRent text, the old game's
note on 301's layout as the person who lived there described it). No logos, no real people.

## What was built

- **Interior chunk `in_LOFTS_1900`** (`tools/interiors/lofts.gd`, a bake tool built with `tools/interiors/kit.gd`),
  in the building's own frame (OSM building 386224962; u east along the Euclid front, v inward, origin at the street
  door). 15,862 triangles, 1,034 collision faces, 25 zones, 9 parts (core + one per floor with `y_range`),
  55 labels, 167 KB. Manifest entry in `world/manifest_parts/lofts.json` (r 74 m, top 30.3 m).
  - **Lobby** (8 x 14 m): VCT checker floor, peach plaster walls, a gold cornice, bowl pendants on chains, a
    granite wall round the elevator with a brass door frame and floor number, bronze-framed glass double doors
    (open), a desk with a stone top, a bench, a bin, a directory, 40 mailboxes, a notice board, a live clock,
    a locked staff door, a STAIRS door. From photo P1, approximate; mailboxes, board, clock: no reference.
  - **Elevator to 8 floors** (`scripts/home/lofts_lift.gd`, extends `scripts/world/elevator.gd`; group
    `lofts_lift`): wood-panelled car, landing doors on every floor, call button at each landing, an 8-button bar
    (keys 1 to 8) shown by `home.gd`. Car and shaft: no reference.
  - **Stairs**: switchback stairwell behind the lobby's west door, every floor (old plan; photo P1 shows the stair
    in the lobby, so the lobby zone says "differs").
  - **Floor-3 corridor** to the west end: carpet tile, beige walls, doors 302 to 306 (locked, say so), 301's door
    (swings), trash chute door, fire extinguisher cabinet, exit sign, ceiling lights, an end window. Other floors
    have a landing and a short corridor stub. No reference (labelled).
  - **Apartment 301** (the old layout): door into the hall; hall with the sofa facing the TV on the east wall,
    coffee table, armchair, floor cushion, rug, corner gas fireplace (diamond-tile surround, glow); open kitchen
    (maple cabinets, granite tops, stainless appliances, island with stools, dishes); in-suite washer and dryer;
    shoes, backpacks; two bedrooms (two bunks; a bunk and a single), two bathrooms (tile, tub, toilet, vanity);
    the player's corner bed in the hall's window corner; a live clock. Tall paired windows with blinds,
    curtains and rods. Finishes from P2/P3/T1 (approximate); sizes and furniture places: no reference.
  - **Real window views**: 301's zones are "open", so the streamed city draws outside (the outdoor facade is
    cull-back, so it does not block the view). Checked in shots 14, 15, 33.
- **Feature `scripts/features/home.gd`**:
  - Door 301 swings open as the player comes near; "Home sweet home." the first time (saved:
    `localStorage['csu.home']` / `user://csu.home`).
  - **Seven roommates** (generic South Indian men; varied build, height, face, skin among six warm brown tones,
    hair, facial hair, glasses, clothes; no one modelled on a real person). The old walking graph, BFS routes and
    activity picker: TV on the sofa, kitchen (drink, talk), meals at the island, phone, nap, wander, sleep.
    Sleep 11:30 pm to 7 am (two night owls stay up until 1 am, as in lofts.js), each in his own bed, lying down.
    They give way to the player. Shown and stepped only while the player is on floor 3 or seated (no cost
    elsewhere).
  - **Sofa**: E to sit (player seated, avatar hidden, a fixed camera at eye height on the TV), E / WASD / Space /
    Esc or "Stand up" to stand.
  - **TV**: channels 1 to 3 are campus cams (SubViewport 480 x 270, updated every 0.25 s while seated): Rhodes
    Tower, Euclid Avenue, Krenzler; 4 is Cleveland weather, drawn from `main.features["weather"].current` (temp,
    sky, wind, cloud; "No reading yet" when there is none) with an Open-Meteo credit; 5 onwards are the live
    channels in `data/tv.json`. On the web the broadcaster's own YouTube player is laid over the screen as an iframe
    (JavaScriptBridge; lined up from the camera's projection of the screen corners, removed on stand-up, mute via
    postMessage); on desktop a card says "Live channels are on the web version". A Sound toggle (M). Arrow keys /
    [ ] change channel. When roommates are watching and the player is not, the screen glows softly.
  - Test args: `--home-at=lobby|lift|corridor|door301|apt|sofa|bed1|bed2|kitchen|window|stairs`,
    `--home-sit`, `--home-hour=H`, `--home-channel=N`.

Every built thing carries a label (verified / approximate / no reference / placed by rule) in its zone's meta text.

- **Fix, 3 Dec 2026 (afternoon): the Euclid Avenue campus cam looks down Euclid.** It looked at a building wall (old
  game coordinates). It now stands 16 m up over the north kerb at x = -20 (westbound carriageway z 87.4, eastbound
  103.3, the HealthLine busway between; from `scripts/traffic/network.res`) and looks west to the street's middle at
  x = -170, past the East 19th Street HealthLine station. The home tour checks a clear view (no collider within 80 m
  ahead), vehicles in the frame and HealthLine platforms in the frame (5 vehicles and 2 platforms at 2 pm), and saves
  the feed itself: `shots/small_fix/home/17b_tv_euclid_feed.png`.

## Parity rows

| Feature | Status | Note |
| --- | --- | --- |
| Lofts lobby | done | P1 finishes, approximate; kit fittings |
| Elevator to 8 floors | done | own lift script, 8-button bar; tested 1 to 8 to 3 |
| Stairs | done | stairwell, every floor; placement differs from P1 (labelled) |
| Floor-3 corridor | done | no reference, labelled; locked doors 302 to 306 |
| Apartment 301 hall + kitchen | done | old layout as described; listing finishes |
| Two bedrooms, two bathrooms | done | bunks + single + corner bed (sleeps 8) |
| Fireplace | done | corner gas fireplace (P3), glow |
| Player's bed | done | corner bed in the hall's window corner |
| Real window views | done | open zones, streamed city visible, day and night |
| Seven roommates | done | TV, kitchen, rest, wander, sleep 11:30 pm to 7 am |
| Sofa sit / stand | done | fixed TV camera, all exits tested |
| TV campus cams (3) | done | SubViewport cameras |
| TV weather channel | done | from the weather feature |
| TV live embeds (web) | built, untested | iframe over the screen; no web export allowed in this task |
| Desktop live card | done | shot 20 |
| TV sound toggle | done (web only effect) | postMessage mute/unMute |

## Files

- `tools/interiors/lofts.gd` (bake), `world/chunks/in_LOFTS_1900.scn` (baked), `world/manifest_parts/lofts.json`
- `scripts/features/home.gd`, `scripts/home/lofts_lift.gd`
- `data/tv.json` (copied from the old game)
- `tools/test/home_tour.gd` (day and night tours with checks)
- `research/lofts-2026-12-03.md`
- `shots/home/*`

## How to test

```
godot --headless --path . --script res://tools/interiors/lofts.gd        # rebake the chunk
godot --path . --resolution 1280x720 -- --tour=day --tour-script=res://tools/test/home_tour.gd --tour-out=shots/home --time=2026-12-03T14:00
godot --path . --resolution 1280x720 -- --tour=night --tour-script=res://tools/test/home_tour.gd --tour-out=shots/home --time=2026-12-03T23:55
godot --path . -- --home-at=sofa --home-sit       # straight onto the sofa
```

Day tour: walks in from the street, stair to floor 2 (3.80 m), lift to floor 8 (26.51 m) and back to 3 (7.58 m),
corridor, 301, all rooms, windows, sofa through every channel kind, stand: 0 checks failed. Night tour: 5 of 7
asleep at 11:54 pm, 7 of 7 at 1:30 am, none at 7:30 am: 0 checks failed.

## Screenshots (shots/home/)

00 street door, 02 lobby, 03 lobby elevator, 04 stair, 05 elevator riding, 06 corridor floor 3, 08 301 hall and
kitchen, 09 hall from the door, 10/11 bedrooms, 12 bathroom, 13 fireplace, 14/15 window views, 16 to 18 sofa and
TV cams, 19 weather channel, 20 live card, 21 roommates by day, 30/31/34 roommates asleep, 32 night hall (night owls
on the sofa, TV glow), 33 night window view, bench.png.

## Cost (bench, 1280 x 720, 5 s, 2:00 pm, this Mac)

| Where | Module | fps | avg ms | draw calls | primitives |
| --- | --- | --- | --- | --- | --- |
| Spawn | on | 65 | 14.9 | 778 | 1,188,891 |
| Spawn | off (`--nofeature=home`) | 68 | 14.6 | 778 | 1,189,851 |
| In 301 (`--home-at=apt`) | on | 52 | 18.9 | 1,152 | 1,609,812 |

At the spawn the module costs nothing (same draw calls; the chunk streams only near the building). Inside 301 the
cost is the apartment, seven roommates with skeletons and the city through the windows: +374 draw calls over the
spawn. The "off" run cannot be indoors (no way in without the module), so the indoor figure is against the spawn.
First download: +167 KB chunk, +4 KB tv.json (if packed).

## Open problems

- Live YouTube embeds and the sound toggle are untested in a browser (no web export allowed in this task).
- Indoors in 301 the bench is 52 fps on this Mac (below 60); the city through the windows plus seven skeletons
  are the main cost. Possible fix: hide roommates beyond the hall when the player is in a bedroom, or fewer
  far chunks while inside.
- 301's ceiling lights do not dim at night: the kit shader has no `hours_light` (integration request 2).
- The places.gd plain door panel at the Lofts street door is drawn over the open glass doors (integration request 1).
- Corridors, upper floors, car, mailboxes: no reference (labelled). The stair placement differs from photo P1.
- `data/tv.json` stream ids can go stale (checked by the old game on 2 Dec 2026, not re-checked).
- The outdoor facade's generic window grid does not line up with 301's windows (from outside only).

## Integration requests

1. `scripts/world/places.gd` (or wherever the plain door panels are made): skip the door panel for
   "1900 Euclid Lofts", whose interior has its own doors. Patch: in the loop that adds a door panel per place,
   `if String(p.get("name", "")) == "1900 Euclid Lofts": continue`.
2. `shaders/interior_kit.gdshader`: add `instance uniform float hours_light = 1.0;` and multiply the emission by it,
   so `home.gd` can dim 301's lights from 1:00 to 6:30 am (`set_instance_shader_parameter("hours_light", 0.15)`).
3. `scripts/world/interiors.gd` lift bar (optional): build buttons from `stops.size()` instead of four, so the
   Lofts lift could share it; until then `home.gd` shows its own 8-button bar.
4. `DESIGN.md` parity checklist: mark the rows above.
5. `tools/pack_chunks.gd` / export include filter: include `world/chunks/in_LOFTS_1900.scn` and `data/tv.json`.
6. `scripts/main.gd` `--inside-at` waits only for `in_BH`; the home module has its own `--home-at`, so no change is
   needed unless `--inside-at` should cover the Lofts.
