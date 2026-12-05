# Key Tower (landmark `key_tower`)

Module: `tools/downtown/landmarks/key_tower.gd`. Replaces OSM way 122844679 (the outline; its 10 parts go with it).
1584 triangles. Photos used for comparison are in `private/downtown/photos/key_tower/` (not in git). Nothing from
any photo is in the game: every shape is built from solids in code and the only text is the plain words KEY TOWER.
No Google Street View or Google Maps imagery was used.

Viewed 2026-12-04 (late evening) and 2026-12-05 (just after midnight).

## Current name and status

- **Key Tower**, 127 Public Square. Opened in 1991 as Society Center / Society Tower (a plaque at the entrance still
  reads "SOCIETY TOWER ... 1991", photo k2 below); renamed after Society merged with KeyCorp. Architect Cesar Pelli.
  57 storeys, 289 m to the spire tip, 271 m to the roof (pyramid apex). Owner since 2017: The Millennia Companies.
  Source: https://en.wikipedia.org/wiki/Key_Tower (text, viewed 2026-12-04).
- It is joined to the Cleveland Marriott Downtown at Key Tower (north-east, OSM 122844681, left as the OSM shape)
  and, by a dark glass link, to the Society for Savings Building (west, see `downtown-2026-12-04-society_for_savings.md`).
- The four illuminated key logos on the pyramid (added 2005, Wikipedia) are brand marks and are **not modelled**.

## Night lighting

- 2016 night photo (n2): the stainless pyramid is floodlit a pale, cool blue-white; a red aircraft beacon shines at
  the foot of the spire; office windows are lit irregularly. 2015 dusk photo (n1) and 2012 photo (n3) agree.
- A web search for a description of the crown's lighting scheme (colours, schedule) found nothing specific, so only
  what the photos show is modelled: the pyramid glows (glow 0.4), the beacon is red (glow 1.0).
- In the game the glowing pyramid comes out cream-white rather than cool blue-white (see "Wrong or unfinished").

## Sources opened

All Wikimedia Commons; each is `https://commons.wikimedia.org/wiki/File:<name>`; local copies are 1280 px thumbnails
(one 1920 px copy, `kt_2022_from_tt_big.png`, and three crops of it, `kt_tt_crop_*.jpg`, for measuring).

| local file | Commons file | author, date, licence | what it shows | used for |
|---|---|---|---|---|
| kt_2022_from_tt.jpg (= pair1.jpg) | Key_Tower_2022.png | Cards84664, 2022-11-05, CC BY-SA 4.0 | the whole tower from the Terminal Tower observation deck (south, about 163 m up): south and west faces, every tier, the base, the forecourt, the Society for Savings roof, the Marriott | all tier heights, base, entrance, crown; pair 1 |
| kt_march2022.jpg (= pair2.jpg) | Key_Tower_(March_2022).jpg | Cards84664, 2022-03, CC BY-SA 4.0 | looking up from Public Square: south and south-west faces | corner tiers, lanterns, colour; pair 2 |
| kt_june2024.jpg | Key_Tower_(June_2024).jpg | Geowizical, 2024-06-21, CC BY-SA 4.0 | south face from Public Square | unchanged in 2024; bay in the middle of the face |
| kt_april2024.jpg | Key_Tower,_April_2024.jpg | Cards84664, 2024-04, CC BY-SA 4.0 | tower from the square | colour in sun |
| kt_aug2015.jpg | Cleveland_August_2015_13_(Key_Tower).jpg | Michael Barera, 2015-08, CC BY-SA 4.0 | from the Mall (north-east): north and east faces, the Marriott beside it | the north side repeats the south |
| kt_hilton.jpg | Key_Tower_and_Hilton_Cleveland_Downtown_(51306392448).jpg | Erik Drost, 2021, CC BY 2.0 | the upper shaft and crown from the north-east | crown steps, ribs on the pyramid |
| kt_keycenter1.jpg .. kt_keycenter4.jpg (k1-k4) | Key_Center,_Cleveland,_OH_(27732080467).jpg, (27732084987), (27732088267), (27732165897) | Warren LeMay, 2018-06-05, CC0 | street level: the red granite base; k2 the plaque "SOCIETY TOWER ... 1991"; k3 the south face with the dark glass link to the Society for Savings Building; k4 the north-west corner | base colour and openings, the link, the name history |
| kt_july2018.jpg | Key_Tower_(July_2018)_(1).jpg | Cards84664, 2018-07, CC BY-SA 4.0 | tower from the south-east | setbacks |
| kt_stclair.jpg | Cleveland_Key_Tower_from_St,_Clair_Ave..jpg | Mike Russell, 2008, CC BY-SA 3.0 | far view along St. Clair Avenue | silhouette; the pyramid is about a seventh of the height |
| kt_from_tt.jpg | Key_Tower_view_from_Terminal_Tower_(13484331253).jpg | Erik Drost, 2014, CC BY 2.0 | through a window, reflections | little use |
| kt_pubsq_27496.jpg | Cleveland_Public_Square_(27496961754).jpg | Erik Drost, 2016, CC BY 2.0 | Public Square with the foot of the tower | forecourt, base |
| kt_night_19040.jpg (n1) | Key_Tower_(19040787075).jpg | Erik Drost, 2015, CC BY 2.0 | dusk: crown lit | night look |
| kt_spires_night.jpg (n2) | Cleveland_skyscraper_spires.jpg | k_e_lewis, 2016-02-03, CC BY 2.0 | night telephoto of the crowns of Key Tower and Terminal Tower | pale blue-white pyramid, red beacon |
| kt_xmas_night.jpg (n3) | Key_Tower_and_Public_Square_Chritsmas_Tree_(8253216431).jpg | Erik Drost, 2012, CC BY 2.0 | night from the square | lit windows, lit crown |

Downloaded but not opened (not used): kt_sept2021.jpg, kt_mallA.jpg, kt_pubsq_bldgs.jpg, kt_2018_from_tt.jpg,
kt_night_25163.jpg, kt_night_7914.jpg, kt_rockwell_society.jpg.

OpenStreetMap: `python3 tools/downtown/landmarks/osm_parts.py "key tower"` (outline 122844679 and 10 parts): the
square footprint, 44.8 m a side, turned 33.9 degrees with the downtown grid, centre (-1554.5, 160.3).

## Measurements and how they were made

- Plan: from the OSM parts. Shaft half-width 22.4 m; the middle bay of each face is 20 m wide.
- Heights: OSM's part heights put the shaft top at 248 m, which did not agree with the photos. The Terminal Tower
  deck photo was fitted instead (camera about (-1560, 163, 455), focal length about 2370 px on the 1920 px copy,
  checked against the Society for Savings footprint and height): red base to 12 m; big corner blocks to 40 m; the
  glassier corner tier to 68 m; the bay's two finned parapets at about 108 m and 200 m; corner lanterns at 176-184 m
  and 220-228 m; shaft top 232 m; pyramid 232 m to 271 m (Wikipedia roof height); spire tip 289 m (Wikipedia, OSM).
  Each is good to about +-5 m; plan setbacks (0.9 to 1.8 m per tier) to about +-1.5 m.
- Colours by eye from the 2022 and 2024 daylight photos: warm pink-tan granite shaft, darker red granite base,
  pale stainless crown.

## Verified / approximate / no reference

- **Verified** (photos above): the square shaft on the turned grid; a wide flat bay in the middle of each face that
  runs to the top; corners stepping back in tiers, the two upper corner tiers ending in pale glass lantern storeys;
  the big low corner blocks with sparser windows and the glassier tier over them; the dark red granite base; the
  stepped stainless pyramid on a cross plan with ribs on the faces; the spire and its red beacon; the crown lit at
  night; apex 271 m, tip 289 m; the dark glass link on the west side.
- **Approximate**: every tier height and half-width (above); the pyramid as five steps (the real one has more,
  finer steps); window spacing (the shader's regular grid); the entrance (a wide double-height glazed opening with
  a flat canopy and two side doors, placed from the deck photo's crop); the link's height (36 m).
- **No reference**: the setback roof surfaces; the north, east and west ground floors (they repeat the base grid).

## Matched pairs

| pair | photo | game screenshot | camera (x, y, z) looking at (x, y, z) |
|---|---|---|---|
| 1 | `private/downtown/photos/key_tower/pair1.jpg` (Key_Tower_2022.png, from the Terminal Tower deck) | `shots/downtown/lm/key_tower_pair1_game.png` | (-1560, 163, 455) to (-1554, 150, 160) |
| 2 | `private/downtown/photos/key_tower/pair2.jpg` (Key_Tower_(March_2022).jpg, from Public Square) | `shots/downtown/lm/key_tower_pair2_game.png` | (-1575, 1.7, 335) to (-1554, 135, 160) |

Other checks: `key_tower_night.png` ((-1700, 150, 420) to (-1554, 215, 160), 2026-12-04T21:00), `key_tower_lake.png`
((-1750, 3, -750) to (-1554, 130, 160)), `key_tower_mall.png` ((-1490, 1.7, 60) to (-1554, 120, 160)),
`key_tower_e.png` (street level, (-1532, 1.7, 222) to (-1554, 10, 182)).

## Wrong or unfinished

- The setbacks are small (1 to 2 m) and read weakly from far away; the tier heights are photo estimates.
- The pyramid has five coarse steps and glows cream-white at night, not the real cool blue-white.
- No key logos (on purpose).
- Only the Public Square side has an entrance; the other three ground floors are the plain base grid.
- A clean street-level skyline view from 1 km east could not be had (`key_tower_east1km.png` is blocked by other
  buildings); the far views checked are from the lake, the Mall and from above.
- The Marriott next door is still the plain OSM box.
