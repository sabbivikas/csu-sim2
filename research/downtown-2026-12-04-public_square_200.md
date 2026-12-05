# 200 Public Square (landmark `public_square_200`)

Module: `tools/downtown/landmarks/public_square_200.gd`. Replaces OSM way 112985831 (the outline; its 6 parts go
with it). 730 triangles. Photos used for comparison are in `private/downtown/photos/public_square_200/` (not in
git). Nothing from any photo is in the game: every shape is built from solids in code; the only text is plain
words. No Google Street View or Google Maps imagery was used.

Viewed 2026-12-04 (late evening) and 2026-12-05 (just after midnight).

## Current name and status

- **200 Public Square** is the building's name since 2005. It was built in 1985 as the Sohio Building, then the BP
  America Building / BP Tower (still its common local name). Architects HOK. 45 storeys, 201 m. It stands at an
  angle so that its two wings are parallel to Superior and Euclid avenues. A Huntington sign has been at the top
  since 2011; the building was put up for sale in 2023. Source: https://en.wikipedia.org/wiki/200_Public_Square
  (text, viewed 2026-12-04).
- Names seen on the building in photos: "Huntington" at the top of the west face and on the north low wing, and
  "CLIFFS" on the south low wing (March 2022 photo); the top Huntington sign is still there in an August 2025 photo.
  The model shows these as plain text, plus "200 PUBLIC SQUARE" at the atrium front. **No logos.** Whether the low
  wing signs are unchanged after 2022 was not confirmed.

## Night lighting

- Night photo of 2022-08-26 (May_Company_and_200_Public_Square.png): the granite faces are softly floodlit a warm
  tone and the top band of the tower is lit brighter; office windows lit irregularly.
- Modelled: the pale top band on the west face glows (glow 0.5); windows light through the facade shader. The soft
  floodlighting of the whole face is not modelled.

## Sources opened

All Wikimedia Commons; each is `https://commons.wikimedia.org/wiki/File:<name>`; local copies are 1280 px thumbnails.

| local file | Commons file | author, date, licence | what it shows | used for |
|---|---|---|---|---|
| ps_2022_from_tt.jpg (= pair1.jpg) | 200_Public_Square_2022.png | Cards84664, 2022-11-05, CC BY-SA 4.0 | the whole building from the Terminal Tower deck: bent slab, stepped top, low wings and terraces, atrium roof | massing, steps, terraces, atrium; pair 1 |
| ps_200.jpg (= pair2.jpg) | 200_Public_Square.jpg | EurekaLott, 2011-11-21, CC BY-SA 3.0 | from the west at street level across Public Square: west face, glazed strips at the crease, slots at the top, atrium arch | west face, colour; pair 2 |
| ps_from_mall.jpg | View_of_200_Public_Square_from_The_Mall.jpg | Gatorfan252525, 2025-08-07, CC BY-SA 4.0 | the north end from the Mall: stepped end, three round windows at its foot, the top sign still present | north end, current state |
| ps_huntington2022.jpg | Huntington_Tower_March_2022.jpg | Cards84664, 2022-03, CC BY-SA 4.0 | west face and atrium from the square; "Huntington" and "CLIFFS" signs on the low wings | names, atrium front, arch |
| ps_bp_7382.jpg | BP_Building_(7382095642).jpg | Erik Drost, 2012, CC BY 2.0 | street view from the north-west: the low wing's terraces and the atrium | terraces, ground floor |
| ps_maycompany.jpg | May_Company_and_200_Public_Square.png | Cards84664, 2022-08-26, CC BY-SA 4.0 | night, with the May Company building in front: warm floodlit faces, lit top band | night look |

Downloaded but not opened (not used): ps_200_2.jpg .. ps_200_5.jpg, ps_2022_2.jpg, ps_2022_3.jpg,
ps_fountain2024.jpg, ps_bp_7381.jpg, ps_bp_tower.jpg, ps_bp_building.jpg, ps_13484.jpg, ps_night_48052.jpg.

OpenStreetMap: `python3 tools/downtown/landmarks/osm_parts.py "200 public square"` (outline 112985831 and 6 parts).

## Measurements and how they were made

- Plan from OSM: the west crease of the tower at (-1370.9, 269.3); each wing's west face about 37.5 m long; the slab
  31 m deep; the bend 24 degrees (12 each side); the ends and east corners cut back in steps at 25.5 / 29.4 / 33.5 /
  37.5 m along a wing and 17.4 / 22.2 / 26.4 / 31.1 m across it. OSM parts 333522137 and 333522136 are exactly the
  two upper tiers of the same stepping.
- Heights: 201 m top (Wikipedia, OSM); the three top steps are 10.5 m each (counted from window rows in the deck
  photo), so the full footprint stops at 169.5 m. Low wing terraces 24 / 28.5 / 33 / 38 m (OSM gives 33 and 38 m,
  the rest by proportion). Atrium front 26 m, its glass roof stepping to 52 m at the tower (by proportion).
- Colour by eye from the 2011 and 2022 daylight photos: pink-brown granite, dark glass.

## Verified / approximate / no reference

- **Verified**: the bent slab and its dimensions; ends and east corners cut back in 4 m steps, and the same steps
  in height so the top falls away in three steps to each end; the glazed strips either side of the crease on the
  west face; the three rows of tall dark slots at the top; three round windows at the foot of each end (north end
  seen, south end assumed the same); low wings stepping up in terraces; the dark glass atrium with a stepped glass
  roof and a large clear arch; pink-brown granite; the lit top band at night; the names above.
- **Approximate**: the top steps' heights, terrace heights, the atrium's width, height and roof steps; the arch's
  size (27 m wide, 17 m high); window spacing; ground floor openings; the west face's plan stepping is simplified
  to a single 3.9 m step.
- **No reference**: the east face (no photo of it was viewed): it repeats the west face's window grid without the
  glazed strips.

## Matched pairs

| pair | photo | game screenshot | camera (x, y, z) looking at (x, y, z) |
|---|---|---|---|
| 1 | `private/downtown/photos/public_square_200/pair1.jpg` (200_Public_Square_2022.png, from the Terminal Tower deck) | `shots/downtown/lm/public_square_200_pair1_game.png` | (-1560, 163, 455) to (-1375, 90, 270) |
| 2 | `private/downtown/photos/public_square_200/pair2.jpg` (200_Public_Square.jpg, from the west across the square) | `shots/downtown/lm/public_square_200_pair2_game.png` | (-1640, 1.7, 300) to (-1380, 110, 275) |

Other checks: `public_square_200_night.png` ((-1560, 1.7, 335) to (-1380, 85, 275), 2026-12-04T21:00),
`public_square_200_euclid.png` ((-1180, 1.7, 283) to (-1350, 100, 275)), `public_square_200_mall.png`
((-1500, 1.7, 20) to (-1368, 105, 265)), `public_square_200_west.png` ((-1500, 90, 310) to (-1368, 125, 268)).

## Wrong or unfinished

- The east face is generic (no reference).
- The glazed strips at the crease are subtle; on the real building they read as two strong dark stripes.
- The atrium is a simple stepped dark glass wedge; the real one has a finer stepped glass roof and a framed arch.
  Its arch is a flat pale shape on the glass front, not an opening.
- Terrace and atrium heights are estimates.
- The whole-face warm floodlighting at night is not modelled, only the top band.
- From the middle of Public Square the lower part of the atrium may be partly hidden by what stands in the square
  (another module); not checked with all modules together because the full bake was not run.
