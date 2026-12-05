# Huntington Bank Field (module `stadium`): sources and checks

Module: `tools/downtown/landmarks/stadium.gd`. Replaces OSM outline 2305349. 5,123 triangles (budget 25,000).
All sources viewed 2026-12-05 (the session ran past midnight of 2026-12-04). Photos are reference only; copies are
in `private/downtown/photos/stadium/` (not in git). Nothing from a photo is in the game.

## The name
Opened 1999 as Cleveland Browns Stadium; FirstEnergy Stadium 2013 to 2023; Cleveland Browns Stadium again in 2023;
**Huntington Bank Field** since 3 September 2024 (20-year naming deal). Still the name in 2026: a web search on
2026-12-05 returned the team's and NFL.com's September 2024 announcements and Wikipedia's "Huntington Bank Field"
article (which also says a replacement stadium in Brook Park broke ground in April 2026 and that the name moves
there when it opens). I read the search summaries, not the full pages.
The sign in the game is plain text, "HUNTINGTON BANK FIELD". **I found no photo of the building taken after the
September 2024 renaming**, so the lettering's colour and exact place are approximate (placed where the
"FirstEnergy Stadium" letters were in the 2016 to 2023 photos).

## Photos opened
| File (private/downtown/photos/stadium/) | Source | Shows | Taken | Licence |
|---|---|---|---|---|
| fe2021a.jpg (= pair1.jpg) | https://commons.wikimedia.org/wiki/File:FirstEnergy_Stadium_(51306195176).jpg | The whole south side, square on: upper deck with white raking frames, name block, glazed wings with banners | 2021-07-10 | CC BY 2.0 (Erik Drost) |
| ext2016.jpg (= pair2.jpg) | https://commons.wikimedia.org/wiki/File:FirstEnergy_Stadium_exterior_2016.jpg | From the south-east: south stand, the open south-east corner with orange seats and the long stair, the east end with the scoreboard's back | 2016-10-06 | CC BY-SA 4.0 |
| convcenter2023.jpg | https://commons.wikimedia.org/wiki/File:Cleveland_Browns_stadium_from_Convention_Center.png | Same view from the Convention Center, most recent exterior viewed | 2023-03-26 | CC BY-SA 4.0 |
| fe2021b.jpg | https://commons.wikimedia.org/wiki/File:FirstEnergy_Stadium_(51156659185).jpg | From the south-east in fog: red stair, east end | 2021-04-29 | CC BY 2.0 (Erik Drost) |
| fe2021c.jpg | https://www.flickr.com/photos/edrost88/51306917674/ | Close view of the south-east corner: frames, grey ribbed underside, truss band, light racks, orange seats through the gap, red stair | 2021-07-10 | CC BY 2.0 |
| fe2021d.jpg | https://www.flickr.com/photos/edrost88/51345785573/ | A south wing close up: blue-green glass bays, brown/orange/white banner panels | 2021-07-24 | CC BY 2.0 |
| fe2021e.jpg | https://www.flickr.com/photos/edrost88/51306390718/ | South side, wide | 2021-07-10 | CC BY 2.0 |
| fe2020.jpg | https://www.flickr.com/photos/edrost88/50001498896/ | From the south-east at sunset: silhouette | 2020-05-26 | CC BY 2.0 |
| fe2019.jpg | https://www.flickr.com/photos/edrost88/33649482138/ | From the south-east in snow: orange top of the east end | 2019-03-31 | CC BY 2.0 |
| air2022.jpg | https://www.flickr.com/photos/edrost88/52340173312/ | From the East 9th Street pier (north-east): glass north wall, north deck's end, east end with orange scoreboard back | 2022-09-03 | CC BY 2.0 |
| air2022b.jpg | https://www.flickr.com/photos/edrost88/52341194766/ | North side close: glass wall, frames, light racks (with the Mather's bow in front) | 2022-09-03 | CC BY 2.0 |
| air2018.jpg | https://www.flickr.com/photos/edrost88/44474483612/ | The rim's light racks and orange seats from above | 2018-09-01 | CC BY 2.0 |
| int2014a.jpg | https://www.flickr.com/photos/edrost88/15275386482/ | From the north deck's west end: the west scoreboard's pale structure, upper seats at the west end, deck end frames | 2014-09-14 | CC BY 2.0 |
| int2014b.jpg | https://www.flickr.com/photos/edrost88/16038885461/ | The east (Dawg Pound) scoreboard from inside: wide board, orange box behind | 2014-12-14 | CC BY 2.0 |
| int2013lake.jpg | https://www.flickr.com/photos/edrost88/11056489556/ | View out of the stadium to the Mather | 2013-11-24 | CC BY 2.0 |
| air2021.jpg | https://www.flickr.com/photos/edrost88/51444226105/ | Skyline from the lake; the stadium is tiny (no use) | 2021-09-06 | CC BY 2.0 |

Also: OpenStreetMap outline 2305349 (height tag 52.1 m) and the OSM pitch, via `osm_parts.py` and
`data/downtown/world.json`. Commons category lists read: "Exterior of Huntington Bank Field".

## What is verified, approximate, no reference
- **Verified** (a photo above shows it): the footprint (OSM); the field's place and direction (OSM pitch: long axis
  33.9 degrees north of east); two tall upper decks on the long sides only, with white raking frames, a grey sloped
  underside, a white band and light racks on the rim; pale concrete and glass base; taller name block in the middle
  of the south side; blue-green glass wall on the north side; orange seats; the upper deck stops short of all four
  corners; the two south corners are open down to the lower bowl (the OSM outline is notched there) while the north
  corners are closed by the base building (seen at the north-east); a wide scoreboard over each end stand, the east
  one with an orange box behind, the west one pale; the red stair across the south-east corner.
- **Approximate**: every height except the top (base 21 to 24 m, deck front row 22.5 m, top row 48.5 m, read off
  photos against the 52.1 m tag); the bowl's cross-section (lower bowl to 11.5 m, a brown club tier to 18.5 m);
  frame spacing (set by rule, a frame about every 14 m along the outline: the real south stand shows about 15
  frames in the square-on photo; the model's count was not matched one for one);
  the end stands' upper tiers; the scoreboards' sizes (72 x 15 m); the banner panels on the south wings (plain
  brown/orange/white stripes; the real ones carry team marks and change); brown end zones; goal posts; the sign.
- **No reference**: the north-west and south-west corners up close; the west end's outside wall; roofs of the base
  building; the east end's lower angular block and glass tower (left as one grey block).

## Matched pairs
- `shots/downtown/lm/stadium_pair1_game.png` with `private/downtown/photos/stadium/pair1.jpg`: camera
  (-1848, 20, -116) looking at (-2032, 24, -390), 2026-12-04T13:00. The photo was taken from the raised ground
  south of the tracks; the game is flat, so the camera is lifted to 20 m.
- `shots/downtown/lm/stadium_pair2_game.png` with `private/downtown/photos/stadium/pair2.jpg`: camera
  (-1682, 25, -228) looking at (-1990, 22, -370), 13:00.
Other shots: `stadium_lawn.png` (Science Center lawn, eye height, (-1800, 1.7, -490)), `stadium_erieside.png`
((-1740, 1.7, -585)), `stadium_d.png` (from the Mall, (-1640, 1.7, -215)), `stadium_north.png`,
`stadium_bowl.png` (inside, from above), `stadium_night.png` (21:00).

## Known differences from the real building
- The real frames are Y-shaped with cross bracing between them; the model has one raking beam, a column and two
  struts per frame.
- The east end is simpler than the real one (no lower angular block, no glass stair tower at the north-east).
- The scoreboards are dark (off) at night; the real name sign is lit and the game's text is a dark colour that
  does not light up.
- The wings' banners and the name lettering are stand-ins (see above).
