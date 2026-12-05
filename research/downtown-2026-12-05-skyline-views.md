# Downtown skyline checked against photos from three places (5 Dec 2026)

Five photo/game pairs named `skyline` (n = 1..5) were added to `data/downtown/pairs.json`.
Retake them with `tools/downtown/shots.sh skyline`; the joined pictures are
`shots/downtown/pairs/skyline_pair1.jpg` to `skyline_pair5.jpg` (game on the left, photo on the right).

No Google Street View or Google Maps imagery was opened. All five photos come from Wikimedia Commons, were
downloaded as 1920 px thumbnails with a generic User-Agent, and were looked at before use. They are reference
only and stay in the git-ignored folder `private/downtown/photos/skyline/` (`pair1.jpg` to `pair5.jpg`).
The licence of every photo was read from the Commons API (no HTTP 429 on these five, so none is "not checked").

## Sources

All viewed on 5 Dec 2026.

| n | Photo (Wikimedia Commons page) | Author | Photo date | Licence | Taken from, looking |
|---|---|---|---|---|---|
| 1 | https://commons.wikimedia.org/wiki/File:2022_Cleveland_Air_Show_(52340200837).jpg | Erik Drost | 3 Sep 2022, 15:33 | CC BY 2.0 | A boat on Lake Erie outside the breakwater, about 2.3 km north-north-west of the stadium, looking south-south-east (about 19 degrees east of south). Daytime, 120 mm telephoto (EXIF). The Commons geotag (41.514829, -81.711652) does not fit the tower bearings, so the position was solved from the towers. |
| 2 | https://commons.wikimedia.org/wiki/File:GRC-2021-C-00202.jpg | NASA Glenn Research Center (Quentin Schwinn) | 17 Feb 2021, 20:00 | Public domain (NASA) | Voinovich Bicentennial Park at the edge of North Coast Harbor, across the frozen docks, looking south-south-east past the Rock Hall. Night. 29 mm on a Nikon D3200 (EXIF). |
| 3 | https://commons.wikimedia.org/wiki/File:Clevelandskylinefromcsu1.jpg | Cleveland84 | 28 Jul 2009 | Public domain (released by the author) | An upper floor of Rhodes Tower on the CSU campus, looking west over the law school and Chester Avenue. Daytime. No EXIF; lens solved from the towers. |
| 4 | https://commons.wikimedia.org/wiki/File:Cleveland_skyline_from_Edgewater_Park,_May_2025.jpg (from https://www.flickr.com/photos/edrost88/54559384591/) | Erik Drost (Commons spells it "Eric Drost") | 24 May 2025 | CC BY 2.0 | Edgewater Park, about 4 km west-south-west of Public Square, looking east-north-east across the bay. Daytime, telephoto, cropped; lens solved from the towers. |
| 5 | https://commons.wikimedia.org/wiki/File:2025_Pride_in_the_CLE,_Cleveland,_Ohio-07.jpg (from https://www.flickr.com/photos/edrost88/54584007830/) | Erik Drost | 7 Jun 2025, 10:15 | CC BY 2.0 | The edge of the fountain mirror pool in Public Square, camera almost on the ground, looking north-west and up. 12 mm full-frame fisheye (EXIF). There is a crowd in it; it is used only for the towers. |

Pair 4 was meant to be a second view from the campus side. None was found (Commons text, category and
geo searches around campus and Playhouse Square, and Openverse), so the allowed fallback "from the west"
was used.

Photos 1 to 3 are older than the Sherwin-Williams headquarters tower (2024-25); photo 3 (2009) is also older
than the Hilton (2016), The Beacon (2019) and The Lumen (2020). Those towers being in the game and not in the
photo is correct and is not listed as a difference.

## Cameras settled on

World metres, +x east, +y up, +z south. All shots 1280x720, `--server=off --nohud`.

| n | --cam | --fov | --time | Tries | How well the framing matches |
|---|---|---|---|---|---|
| 1 | `-2600,15,-2300,-1785,103,63` | 11.42 | 2026-09-03T15:30 | 2 | Good: every tower within about 15 px of its place in the photo. Camera is 15 m above the water (a boat deck), solved from the tower tops. |
| 2 | `-1798,2.5,-822,-1176,88,1599` | 31.05 | 2026-02-17T20:00 | 1 (after solving with the Rock Hall tower as a near object) | Good: Rock Hall, the dock piles and the towers all line up. |
| 3 | `-65,72,-70,-1544,11,181` | 28.9 | 2026-07-28T14:00 | 2 (92 m up, then 72 m) | Good: towers within a few px. |
| 4 | `-5580,20,1500,-3209,89,708` | 9.75 | 2026-05-24T13:00 | 1 | Towers within about 10 px. The camera is outside the baked map, so the foreground is bare ground with no park, trees or lake. Only the skyline band can be compared. |
| 5 | `-1518,0.5,344,-1575,63,262` | 95 | 2026-06-07T10:15 | 3 | Only loosely matched. The photo is a fisheye (about 180 degrees corner to corner) and the game lens is rectilinear, so no camera can reproduce it. Key Tower, the Society for Savings Building, Old Stone Church and the Sherwin-Williams tower are in frame; 200 Public Square (top-right corner of the photo) and the stone building at the photo's left edge are outside the game frame, and the plaza trees hide the courthouse on the right. |

How the cameras were found: the pixel column of four to seven named towers was measured in each photo, and
a grid search over camera x, z and heading (pinhole model, focal length from EXIF where there was one) picked
the position with the smallest error; camera height and tilt then came from the tower tops and bases.

## Why the distant skyline looks the way it does

Beyond each landmark's own chunk radius the game shows the always-loaded far copy of the city
(`world/chunks/dt_far_city.scn`), built from the OpenStreetMap building-part shapes. Pairs 1 to 4 show these
far copies; only pair 5 shows the near, detailed models. Most of the differences below are far-copy problems.

Note for anyone checking heights: `data/downtown/world.json` holds the heights from before the overrides in
`data/downtown/height_refs.json`. Fifth Third Center, for example, is 102.3 m there and 135.94 m in the bake.

## Skyline differences, most visible first

### Seen in several pairs

1. **Hilton Cleveland Downtown** (pairs 1, 2, 4). The game extrudes the whole podium outline to full height:
   one blue block about 86 to 100 m across. The real tower is a slim blue glass slab about 30 to 41 m across
   from the lake. From the lake the block hides the lower two thirds of the Terminal Tower and closes the
   strip of sky between Key Tower and the Terminal Tower; at night it joins the Justice Center into one wall.
2. **Terminal Tower, far copy** (pairs 1, 2, 3, 4). It reads as a thin white needle: a narrow block with a
   stick about 5 m wide from roughly 180 m to 235 m. The real tower is a broad cream stone shaft with a
   tiered crown that tapers in steps. Colour is too white.
3. **Key Tower, far copy** (pairs 1, 3, 4). The shaft is peach or orange-beige with a dark grey crown. The real
   tower reads silver-grey with a bright white stainless pyramid, so the light/dark contrast is the wrong way
   round. The far copy is also slimmer than in the photos: apparent width 39 m against 46 m in pair 1, 45 against
   58 in pair 3, 43 against 64 in pair 4 (roughly 15 to 30 per cent too narrow).
4. **200 Public Square, far copy** (pairs 1, 2, 3). About 10 m short (parts stop at 191 m; the real building is
   201 m), too slender (apparent width 29 m against 51 m in pair 2, 60 against 78 in pair 3), and dark grey where the real
   building is dark red-brown granite. In pair 2 its outline also looks wavy.
5. **No floodlit crowns at night** (pair 2). In the photo the Key Tower pyramid is lit white and teal with red
   beacons, the upper tiers of the Terminal Tower are floodlit (red that night; the colour changes), and the
   top tiers of 200 Public Square are lit gold. The game shows only lit windows; all three crowns are dark.
6. **Anthony J. Celebrezze Federal Building** (pairs 3, 4). Too short: 116.7 m (worked out from the storey
   count) against 128 m (419 ft). In the photos its roof is nearly level with One Cleveland Center; in the game
   it sits clearly below.
7. **One Cleveland Center** (pairs 3, 4). Flat roof in the game. The real tower has the silver angled "chisel"
   top that makes it easy to recognise.
8. **Justice Center Courts Tower** (pairs 1, 4). A near-white cream box in the game. The real tower is taupe or
   brown-grey with dark window bands.
9. **Carl B. Stokes U.S. Courthouse** (pairs 1, 4). A plain white box. The real tower has a flared, wider
   crown at the top.
10. **Fifth Third Center** (pairs 3, 4). A flat-topped cream box up to the full 136 m. The real tower ends in a
    stepped glass pyramid, so the game's top is too bulky. The Marriott at Key Center is likewise missing its
    pyramid roof (pairs 3, 5; small).

### Pair 1 only (from the lake)

- **Stadium (Huntington Bank Field), far copy**: a dark blue-grey drum. The real stadium reads pale grey and
  white from the lake. Size and position match.

### Pair 3 only (from the campus)

- **PNC Center** (E 9th and Euclid, about x -1043, z 200): blue glass box in the game; the real tower is pale
  grey-white. There is no colour entry for it in the data.
- **Reserve Square**, both towers (OSM ways 190600107 and 190600108), and the block OSM calls **"Sphere"**
  (way 189749444, E 12th and Chester): medium blue glass in the game; the real buildings are dark brown and
  charcoal slabs. This changes the colour of the whole middle band of the view from campus. **Bohn Tower** is
  blue-grey where the real one is light concrete (small).
- **KeyBank Center (800 Superior)** and **The Statler**: bright brick red in the game, darker red-brown in the
  photo (small).
- **The Lumen** (not in the 2009 photo, so no photo check here): a saturated royal blue slab on the left edge.
- Data note, not visible from this camera: **AT&T Huron Road Building** is 80.7 m in the data (from the storey
  count) against about 111 m for the real building. It is hidden behind The Lumen here.

### Pair 4 only (from the west)

- **North Point Tower** (1001 Lakeside, 20 storeys, about 87 m, dark blue stepped glass, far left in the
  photo): effectively missing. Its single OSM outline (way 111821511) is left at a 19 m guess; the 86.86 m
  height is listed under `_not_applied` in `data/downtown/height_refs.json`.
- **Sherwin-Williams headquarters tower**: position, height (188 m) and width match the photo. Colour is a dull
  grey-blue where the real tower is bright reflective blue glass, and the top is flat where the real one has an
  angled parapet (small). 200 Public Square is hidden behind it in both pictures.
- **Oswald Tower** (the former Ernst & Young Tower, Flats East Bank): present at 85 m, but the same grey-blue
  as the Celebrezze block behind it, so the two merge. The real building is glass in a white frame.
- **Haze**: at 4 km the game's distance haze removes almost all colour and contrast from the skyline. The
  photo, on a clear day, keeps strong colour. This is a rendering choice, not a building error.

### Pair 5 only (inside Public Square, near models)

- **Sherwin-Williams headquarters tower**: a broad plain slate-grey box in the game; the real tower is bright
  reflective blue glass with a sloped top. Its bulk could not be checked because of the fisheye.
- **Key Tower, near model**: wall colour is acceptable; the crown reads blunt and dark against the real bright
  silver pyramid (low confidence from this angle).
- The Society for Savings Building, Old Stone Church, the Standard Building and the towers beside them are in
  the right order with believable colours.

### What was not found

- No tower in the wrong left-to-right order in any pair.
- No demolished or never-built tower in the game.
- In the game but not in the older photos, all correct for 2026: Sherwin-Williams headquarters tower (photos
  1, 2, 3), Hilton, The Beacon and The Lumen (photo 3).

Not reported, as agreed: trees, cars, signs, small buildings, the unlit Rock Hall in pair 2 (the red wash in
the photo is one night's lighting).
