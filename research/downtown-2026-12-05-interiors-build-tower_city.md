# Tower City Center interior: build note (5 Dec 2026)

Built from `research/downtown-2026-12-05-interiors.md` section 2 and `data/downtown/interiors.json` ("tower_city").
Photos and the owner's maps were looked at for reference only; nothing from them is in the game.

## Files

- `tools/downtown/interiors/tower_city.gd`: the bake tool.
  Run `godot --headless --path . --script res://tools/downtown/interiors/tower_city.gd`.
- `world/chunks/in_DT_tower_city.scn`: the chunk (id `in_DT_tower_city`, kind interior). 279 KB before the collision bake.
- `world/manifest_parts/dt_in_tower_city.json`: its manifest part (centre -1564.99, 528.32, radius 112.5 m, top 25.5 m).
  It also carries `tree_spot`.
- `shots/downtown/in/tower_city/`: 8 screenshots.

40,044 triangles in all, MultiMesh copies included (concourse 34,042, tower passage 3,506, lamps 2,496).
The budget was 80,000.

## What is in it

Two parts in one chunk, in the frame of `tools/downtown/landmarks/terminal_tower.gd` (local x = a, local z = -b).

**Concourse** (local x -22..21, z 84.2..150.6):

- Level 1 floor at y 0, open and level (no fountain), cream marble checker with grey bands and maroon diamonds.
- Galleries at y 5.0 and y 9.5 on both sides and both ends, with railings (black pickets, timber rail, gold lattice).
- 14 giant round columns with two gold bands, 8 white arches, the coffered vault with a glazed crown, a glazed
  lunette in each bay, glazed end walls, 14 lantern pendants.
- The north stair round a green marble platform, floor to Level 2.
- Two straight stairs, Level 2 to Level 3, at the north corners.
- The south escalator bank (two escalators between two stairs), floor to Level 2. Static: all four lanes are stairs.
- Shop fronts on three levels, kiosks, The Eatery's tables, benches, bins, planters.

**Tower passage** (local z -29.1..48.3): portico hall, the lobby round the tower's elevator core, Tower Court under
its round skylight. All on one floor at y 0.

## The flat world

- Concourse floor (the real Level 1) is at y 0. The real floor is about 9.5 m below Prospect Avenue.
- The two galleries (the real Levels 2 and 3) are above it. Storey heights 5.0 m and 4.5 m are judged from photos.
- Every street door is at y 0 and opens straight onto the concourse floor. The real doors are on Level 3 (Prospect,
  Huron) and Level 2 (Public Square).
- The portico does not lead to the concourse indoors. The real link (Station Court) runs under West Prospect Avenue.
  A passage at y 0 would wall off the avenue, so the player leaves by a Tower Court door on Prospect, crosses the
  avenue outdoors and enters by a Prospect door of the concourse.

## Entrances (world x, z)

| Entrance | World | Local |
|---|---|---|
| Prospect Avenue west door | -1584.3, 550.2 | -18.0, 84.2 |
| Prospect Avenue east door | -1549.2, 553.0 | 17.2, 84.2 |
| Huron Road west door | -1585.9, 616.7 | -14.4, 150.6 |
| Huron Road east door | -1560.2, 618.7 | 11.4, 150.6 |
| Public Square portico (middle arch) | -1557.5, 439.8 | 0, -28.0 |
| Tower Court door on Prospect Avenue | -1563.5, 515.8 | 0, 48.3 |

All have hours "" (never locked). West 2nd and West 3rd Street doors are not built.

Zones: one for the concourse (y -0.5..26, outdoors drawn, so the tower group shows through the north glass) and
three for the tower passage (portico hall, lobby, Tower Court; outdoors hidden).

## Shop names shown (plain text, from the owner's directory read 2026-12-05)

- Level 1 west, north to south: Dunkin' (115), Rainbow (116), vacant (117), 360 Clothing Studios (118),
  Magic Clothier (119), Kelly's Cajun Grill (120).
- Level 1 east: The English Oak Room (137, closed wood front), The Feet Geeks (135), A Dollar (134), DTLR (133),
  Yihi Japan (132).
- Kiosk: Shoe MGK (161). A bank machine at the south wall (163). "THE EATERY" sign on the south wall.
- Level 2 round the concourse: all vacant (dark glass, papered glass, hoardings, two "NOW LEASING").
  "CASINO ENTRANCE" signs on the north gallery wall over shut doors.
- Level 3: Morton's The Steakhouse (307) on the east gallery; the rest vacant or closed.
- Tower passage: United States Postal Service (228), Gateway Newstands (231), parcel drop and bank machine (229),
  Portico Shoe Shine (232), Darlafoxx (226), Milk + Honey (233), bank machines (234, 235), "CASINO ENTRANCE".

Not shown because no place for them was clear on the maps: Playball Sports & Fashion (110), Exclusive Jewelry (112),
Mixed Greens (127), Tower Pizza (128), Charleys Philly Steaks (131), The Blush Gallery (142), Susy's Soup & Deli
(147), Designer Perfumes (205), The Feet Geeks' second unit (207), Echelon Barbershop (210).

## Labels

**Verified** (dated source in the research):

- Three public levels; the fountain and Skylight Park removed early 2026, floor levelled.
- Tenant names and unit numbers.
- Street doors on Prospect (two) and Huron (two); a Tower Court door on Prospect; the Public Square portico.
- The look, from photos: cream columns with gold bands, white arches, coffered vault glazed along the crown,
  lunettes, the arched glass wall to the north, a double stair round a green marble platform, picket railings with
  gold lattice, lantern pendants, escalators between stairs with lamp posts and black ball finials, "CASINO
  ENTRANCE" signs, Tower Court's round skylight with radial ribs and square piers on brown granite bases.

**Approximate**:

- Every size and height.
- Where each unit sits (owner's map images only).
- Colours (judged from photos).
- The north stair's form: the real one is a smooth curve; here each side is three straight flights of ten risers
  turning 36 degrees at two small landings, so that the stair test can walk it.
- Door places. The Prospect doors stand in the OSM shell's two recesses, not at the research's a -15.5 and 10.5,
  b -79 (those points are not on the shell). The Huron doors are 0.4 m out from the research's a -14 and 11.
- The Level 2 to 3 stairs (the map shows stairs at the void's north corners; their form is not known).
- The Eatery, squeezed into the south bay.
- Tower Court on one floor with a whole floor (the real court is three levels round a void).

**No reference**:

- The south end wall's glazing.
- The tower passage's finishes, ceiling heights and elevator core.
- The inside of every shop.
- The floor after the 2026 works (owner's renderings only).

## Not built

- The December 2026 programme (the 10.7 m tree, snow shows). Clear spots for the tree: the top of the round
  platform, world (-1569.6, 1.2, 573.9), where it stood in the 2020 photo (the platform is 7.2 m across at the
  top); or the open floor centre, world (-1571.0, 0, 592.2).
- Station Court, the RTA station, The Eatery beyond the south bay, the walkways, hotels, casino, office towers.
- West 2nd and West 3rd Street doors: their corridors are on the real Level 3 only and would cut through Level 1
  units here.
- Moving escalators and working elevators.

## Checks run

- Stair test (`tools/test/stair_test.gd`, `STAIRS_ONLY=in_DT_tower_city`): 12 flights, 48 walks, 0 failed,
  0 treads without a ramp.
- Furniture check: run on a scratch copy of the record made from the final chunk (the collision bake was not run
  here): 930 things, 0 failures. The record the main session baked earlier had 44 failures, all the shop doors'
  pull handles; they are now joined to the doors' middle post.
- Bench at 1280x720 on the build machine: 137 to 171 fps in the concourse, 187 to 204 fps in the tower passage,
  62 fps outdoors at the Prospect door (other agents' processes were running at the same time).

## Needed outside these files

1. `tools/downtown/landmarks/terminal_tower.gd` draws solid bronze doors in all five portico arches (a = -14..14,
   y 0..3.2, b 28.85..29.08). The middle one (a = 0) closes the portico entrance: it is not cut by the door
   portal (prop shader) and it is solid. It needs to be left out or drawn open.
2. Outdoor collision gaps (layer 1), local x = a:
   - portico door, a -2..2: walls at b 28.9, 28.2 and 27.0;
   - portico hall to lobby, a -10.2..-5.2 and 5.2..10.2: walls at b 15.3 and 14.9;
   - lobby to Tower Court, a -11..11: walls at b -14.8 and -15.3;
   - Tower Court door, a -1.6..1.6: wall at b -48.5;
   - Prospect doors, a -19.6..-16.4 and 15.6..18.8: shell at b -83.9 / -84.0;
   - Huron doors, a -16..-12.8 and 9.8..13: shell at b -150.9 / -151.2.
3. `data/hours.json` has no Tower City entry. The research gives Mon to Sat 11am to 7pm, Sun 12 to 5pm (verified).
   The entrances use "" until a key exists.
4. `tools/bake_collision.gd` must be run again on the chunk: the last bake of the tool replaced the file.
