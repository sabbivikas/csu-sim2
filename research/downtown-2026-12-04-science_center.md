# Great Lakes Science Center (landmark `science_center`)

Module: `tools/downtown/landmarks/science_center.gd` (2,383 triangles). Replaces OSM way 101458841 (the building
outline, with its atrium part 1535041639), way 615052745 (the dome theatre) and way 925750730 (the narrow walkway
from the building to the steamship William G. Mather: see "What is still wrong"). Comparison photos are in
`private/downtown/photos/science_center/` (not in git). Nothing from any photo is in the game; the only text is
the plain words GREAT LAKES SCIENCE CENTER, NASA GLENN VISITOR CENTER and CLEVELAND CLINIC DOME THEATER. No
emblem or logo. No Google Street View or Google Maps imagery was used.

Dates viewed: searches, articles and Commons category pages on 2026-12-04 (late evening); the photo files were
downloaded and looked at just after midnight, 2026-12-05.

## What is true now

- **The wind turbine still stands, but does not turn.** It is a Vestas V27 (built in Denmark in 1993, put up on
  the south lawn in summer 2006). News 5 Cleveland's investigation reports it has not turned since 2019. It is
  still there in a photo taken from the Rock Hall expansion in November 2026 (Ideastream, Steven Litt, 20 Nov
  2026: the tower and blades show behind the dome). Built, with the rotor parked.
- **The dome theatre's current name** is the Cleveland Clinic DOME Theater (greatscience.com pages for 2026, seen
  in search results). The sign in the model uses that name as plain text.
- **NASA Glenn Visitor Center** is inside the building and lettered on the granite block by the entrance (NASA
  photos of 6 April 2024).

## Sources opened

### Articles and pages

| URL | what it gave | licence |
|---|---|---|
| https://www.news5cleveland.com/news/local-news/investigations/located-in-one-of-the-areas-windiest-parts-why-hasnt-the-science-center-wind-turbine-turned-since-2019 | the turbine: make, age, installed 2006, idle since 2019 (article undated, 2023 or later) | copyrighted |
| https://www.ideastream.org/arts-culture/2026-11-20/commentary-rock-hall-expansion-adds-dynamism-daylight-and-views-to-a-lakefront-icon | photo "litt-10" (saved as `private/downtown/photos/rock_hall/n_litt10_office.jpg`): the dome and the turbine standing, November 2026 | copyrighted news photo, reference only |
| https://commons.wikimedia.org/wiki/Category:Great_Lakes_Science_Center , https://commons.wikimedia.org/wiki/Category:Exterior_of_the_Great_Lakes_Science_Center , https://commons.wikimedia.org/wiki/Category:Great_Lakes_Science_Center_wind_turbine | the lists of photos I picked from | per file, below |

Seen only as search-result snippets, not opened: the English Wikipedia article (dome 79 ft = 24.1 m high, opened
1996); greatscience.com pages (the theatre's current name; "150 feet" to the turbine's blade tip); the Encyclopedia
of Cleveland History entry.

### Photos

Commons files are at `https://commons.wikimedia.org/wiki/File:<name>`; local copies are 960 to 1400 px.

| local file | Commons file, date taken, author, licence | what it shows | used for |
|---|---|---|---|
| c_aug2015_09.jpg (= pair1.jpg) | Cleveland August 2015 09 (Great Lakes Science Center).jpg, 2015-08-19, Michael Barera, CC BY-SA 4.0 | the whole south (city) side from a distance: turbine, long white building, roof pyramid frame, dome at the right | pair 1; all heights by proportion |
| c_aug2015_54.jpg (= pair2.jpg) | Cleveland August 2015 54 (Great Lakes Science Center).jpg, 2015-08-20, Michael Barera, CC BY-SA 4.0 | the harbour (north) side: glass atrium tower with sloped top, white walls, terraces | pair 2; atrium tower |
| c_front_view.jpg | Front View of the Great Lakes Science Center.jpg, 2010-11-26, Kevin Payravi, CC BY-SA 4.0 | close on the sign wall: blue words on white, the frame above it | sign wall |
| c_glsc_rockhall_2016.jpg | Great Lakes Science Center and Rock & Roll Hall of Fame, Cleveland, OH (27420325287).jpg, 2018-05-22, Warren LeMay, CC0 | the dome and east end with the Rock Hall beyond | dome colour and drum |
| c_turbine_v27.jpg | Vestas V27 wind turbine at Great Lakes Science Center.jpg, 2008-08-08, Derek Oyen, CC BY-SA 2.0 | the turbine close: tapered white tubular tower, nacelle, three blades | turbine shape |
| c_glsc.jpg | GLSC.jpg, 2005-09-24, Heather McLaughlin, CC BY 2.0 | dome and entrance from the south-east | dome sitting on its drum, entrance glass |
| c_cleveland_glsc.jpg | Cleveland Great Lakes Science Center.jpg, undated, Mike Sharp, CC BY-SA 4.0 | south side with turbine and the row of solar panels | solar row |
| c_eclipse_02758.jpg | 2024 Total Solar Eclipse (GRC-2024-C-02758).jpg, 2024-04-06, NASA/GRC/Jordan Salkin, public domain | the granite wall lettered NASA Glenn Visitor Center, crowd in front | NASA block and its wording (most recent close view) |
| c_eclipse_02783.jpg | 2024 Total Solar Eclipse (GRC-2024-C-02783).jpg, 2024-04-06, NASA/GRC/Jordan Salkin, public domain | the turbine's base on its round pad, the sign wall behind | turbine position |
| c_17104160576.jpg | Great Lakes Science Center (17104160576).jpg, 2015-04-11, Erik Drost, CC BY 2.0 | harbour side across the water | terraces, tan frames |
| c_GreatLakesScienceCenter.jpg | GreatLakesScienceCenter.jpg, 2006-04-28, User:Mayor Pez, public domain | south elevation before the turbine went up | window pattern, entrance |
| c_ohio0008.jpg | ClevelandScienceCenterOhio0008.jpg, 2007-07-07, Paul Gipe, CC BY-SA 4.0 | the solar canopy and the sign | solar panels on posts |

Opened and not kept: Great Lakes Science Center (53883643838).jpg (2024-07-15, Erik Drost, CC BY 2.0): an indoor
exhibit, no use for the outside. Could not download (Wikimedia 429): "Science Center and Rock Hall from
Convention Center.png". **No photo newer than April 2024 shows the outside walls**; the November 2026 photo shows
only the dome and turbine from afar.

## Measurements and how they were got

- Ground plan: the OSM outline 101458841 (62 points), the atrium part 1535041639 and the dome ring 615052745,
  read with `osm_parts.py`; small steps squared off.
- Heights from c_aug2015_09 by proportion, anchored on OSM's 15.9 m roof and the published 24.1 m dome: main
  roof 16 m, west end 9 m, terraces 5.5 and 10.5 m, roof penthouse to 20.5 m, open pyramid frame to 29.5 m, dome
  top 23.5 m (a ball of 14.7 m radius flattened to 85 %, on a 13.5 m radius drum 6.2 m high), atrium tower 22 m
  rising to 27 m at its sloped top (OSM: 27 m).
- Turbine: hub 30.5 m, three 13.5 m blades (the V27 has a 27 m rotor), so 44 m to the tip against the published
  "150 feet" (45.7 m). Position: the round pad drawn in OSM's lawn polygon, about (-1799, -461.5), which agrees
  with c_eclipse_02783 and c_aug2015_09.

## Verified, approximate, no reference

**Verified** (a photo above shows it): white panel walls with grey granite blocks; the bronze-brown dome, wider
than its white drum and flattened at the top, at the south-east corner (c_glsc, c_glsc_rockhall_2016); the glass
atrium tower with a sloped glass top on the harbour side (c_aug2015_54); terraces stepping to the harbour with
tan portal frames (c_17104160576); the open white pyramid frame and glass skylights on the roof (c_aug2015_09);
the sloped glass entrance on the south side (c_glsc, c_GreatLakesScienceCenter); the white sign wall with blue
words and the frame above it (c_front_view); the NASA Glenn Visitor Center granite block (c_eclipse_02758); the
solar panels on posts (c_ohio0008, c_cleveland_glsc); the white three-bladed turbine on its round pad
(c_turbine_v27, c_eclipse_02783, and standing in November 2026 per the Ideastream photo).

**Approximate**: every height (above); the window spacing and how many windows each wall has; which parts of the
outline are high and which are terrace; the positions of the skylights and the pyramid frame on the roof; the
low round pavilion at the west end; the line and count of the solar tables (8 built); the turbine's exact spot
and the way its parked rotor faces; where the dome theatre's name sign sits.

**No reference**: the west end wall; roof plant; the back of the dome's drum; the walkway to the Mather
(OSM 925750730), rebuilt as a plain white 3.8 m covered walk without a photo of it.

## Matched pairs

| game shot | photo | camera (x, y, z -> target), field of view, time |
|---|---|---|
| shots/downtown/lm/science_center_pair1_game.png | private/downtown/photos/science_center/pair1.jpg (Barera, south side, 2015) | (-1748, 15, -270) -> (-1793, 15, -540), fov 21.5, 13:00, 1280x853 (the photo is a telephoto from a raised spot) |
| shots/downtown/lm/science_center_pair2_game.png | private/downtown/photos/science_center/pair2.jpg (Barera, harbour side, 2015) | (-1805, 1.7, -650) -> (-1803, 10, -560), fov 50, 13:00, 1280x853 (camera stands over the harbour water, as the photo was taken from the far quay) |

Other checks kept: `science_center_night.png` (-1760, 1.7, -440 -> -1790, 14, -530, fov 55, 21:00),
`science_center_dome_eye.png` (-1712, 1.7, -505 -> -1745, 10, -535, fov 70), `science_center_f.png` (south front
at eye height: -1795, 1.7, -492 -> -1790, 9, -535, fov 60), `science_center_e.png` (from the street to the
south-east: -1752, 1.7, -438 -> -1790, 17, -520, fov 62), `science_center_d.png` (from the north-east over the
water: -1742, 1.7, -650 -> -1795, 11, -560, fov 45).

## What is still wrong or unfinished

- **OSM way 925750730 was added to `REPLACES` on my own judgement.** It is an unnamed strip 4 m wide running from
  the building's harbour side out to the Mather. The extrusion rule drew it 13.3 m high, a slab that hid the
  harbour front from the walk. I rebuilt it as a plain 3.8 m walkway with no photo of the real thing. The old
  slab still shows in the game shots (grey block at the right of `science_center_d.png` and in pair 2) until the
  final bake clears the id. If the owner would rather keep the map's shape, remove the id and the walkway block
  in `_main()`.
- The dome is a smooth flattened ball. The real one has visible shingle courses and a notch where the entrance
  meets it; neither is modelled.
- The wall pattern is the facade shader's regular window grid; the real walls are mostly blank white panels with
  few, irregular windows. From close up it reads as an office block more than the real building does.
- The emblem beside the words on the sign wall is deliberately left out (no logos).
- The massing between the atrium tower and the dome is simplified to one roof level.
- No outside photo newer than April 2024 was found; I assumed nothing on the outside changed since.
