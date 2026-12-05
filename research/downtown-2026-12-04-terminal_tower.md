# Terminal Tower and the Tower City front on Public Square (landmark `terminal_tower`)

Module: `tools/downtown/landmarks/terminal_tower.gd`. Replaces OSM way 333475727 (outline; its 8 parts 333475728-34
and 1534906094 go with it). Photos used for comparison are in `private/downtown/photos/terminal_tower/` (not in
git). Nothing from any photo is in the game: every shape is built from solids in code, the only text is the plain
words TOWER / CITY / CENTER. No Google Street View or Google Maps imagery was used.

Viewed 2026-12-04 (evening) and, for the last few, just after midnight on 2026-12-05.

## Sources opened

Wikimedia Commons (category pages `Category:Terminal_Tower`, `Category:Tower_City_Center`,
`Category:Terminal_Tower_at_night`, `Category:Architectural_elements_(Terminal_Tower)`,
`Category:Views_of_Terminal_Tower_from_Public_Square`). Each file is `https://commons.wikimedia.org/wiki/File:<name>`;
the local copy is a 1280 px thumbnail. Licence: the four marked CC BY 2.0 were checked on their file pages; the
others are Commons files whose individual licence was not checked (reference only, not redistributed).

| local file | Commons file | what it shows | used for |
|---|---|---|---|
| c01_ohptc.jpg | Cleveland-Terminal_Tower_(OHPTC).jpg | looking up from Prospect Ave: the two tall rear blocks with columns under their cornices, tower between (scaffolded, c. 2010) | Prospect blocks, their columns |
| c02_cleveland_tt.jpg | Cleveland_-_Terminal_Tower.jpg | whole complex from the south-west at ground level | height of the Prospect blocks (about 82 m by proportion) |
| c03_tower_city.jpg | Ohio,_Cleveland_-_Tower_City.jpg | black-and-white, tower (scaffolded crown) with a stone-fronted building on the right | massing only |
| c04_flanked.jpg (= pair3.jpg) | Flanked_terminal.jpg (2011-04-29, CC BY 2.0) | telephoto of the crown from the north-east: loggia, main cornice, square stage, four turrets, eight-sided stage, round colonnade, drum with round windows, small colonnaded cupola, cone roof, gold finial, flagpole | every stage of the crown |
| c05_pc29.jpg | CleveTermTowerPc290064.jpg | tower over a row of shops, street level | silhouette |
| c06_river.jpg | Terminal_Tower_from_Cuyahoga_River_Cropped.jpg (2021-05-30, CC BY 2.0) | flat-on telephoto elevation of the south face | all vertical proportions (see Measurements) |
| c07_tt_1421.jpg | Terminal_Tower_(14210206151).jpg | distant telephoto at dusk | silhouette |
| c09_ps_tt.jpg | Cleveland_Public_Square,_Terminal_Tower.jpg | from the Public Square fountain: tower, both pavilions, Higbee building left, hotel right | massing of the front |
| c10_ps_3641.jpg | Cleveland_Public_Square_(36418039661).jpg | same view at dusk, crown lit pink-red | night lighting |
| c11_ps_3120.jpg | Cleveland_Public_Square_(31205622715).jpg | from the square's lawn, late 2016 ("JACK CASINO" sign on the Higbee building) | massing |
| c12_ps_2786.jpg (= pair1.jpg) | Cleveland_Public_Square_(27867395276).jpg (2016-06-25, CC BY 2.0) | the whole front from the square, low sun | pair 1 |
| c13_night_2015.jpg | Cleveland_August_2015_06_(Terminal_Tower).jpg | night from the north: crown and loggia lit warm white-pink, portico arches lit | night look |
| c14_night_winterfest.jpg | Cleveland_Public_Square_Winterfest_(51761646460).jpg | night, crown and loggia red-orange (2021) | LED colours vary |
| c15_night_2308.jpg | Cleveland’s_Terminal_Tower_(23089108001).jpg (2015-11-16) | night from Euclid Ave: crown and loggia red, shaft over the Higbee building | Euclid view, what is lit |
| c16_detail.jpg | Terminal_Tower_(16287127418).jpg | looking up from Prospect Ave: low 3-storey front, the two tall blocks, tower between | Prospect side |
| c17_pride2025.jpg | 2025_Pride_in_the_CLE,_Cleveland,_Ohio-08.jpg | the front from the square in 2025 (crowd in front) | the building is unchanged in 2025 |
| c18_entrance_postcard.jpg | Entrance_to_Union_Station_(NBY_5543).jpg | 1930s postcard of the portico: arches, engaged columns, clock | portico layout |
| c19_tt_1585.jpg, c19_portico_crop.jpg (= pair2.jpg) | Terminal_Tower_(15852338004).jpg (2015-02-07, CC BY 2.0) | the front in snow; the crop is the portico: five arches between Ionic engaged columns, one more arch on each angled flank, clock, bronze doors, frieze letters TOWER / CITY / CENTER | portico, sign wording, pair 2 |
| c20_tt_1628.jpg | Terminal_Tower_(16287093708).jpg | not useful (a view out through a patterned window) | none |
| c22_tt_1644.jpg | Terminal_Tower_(16448820406).jpg | downloaded, not opened | none |
| c21_ps_2728.jpg | Cleveland_Public_Square_(27289882474).jpg | downloaded, not opened | none |
| c23_aerial_dpla.jpg | Aerial_view_of_downtown_Cleveland,_ohio,_showing_Terminal_Tower_and_Terminal_Group._-_DPLA_-_0d31bc8653794d67f94248818cb4f583_(page_1).jpg | 1930s colour postcard, aerial from the south | the rear blocks flank the shaft |
| c24_floor_plan.jpg | Cleveland_Union_Terminal_floor_plan.jpg (1928) | station-level plan: the portico (six piers = five openings) as wide as the tower lobby, angled wings to Hotel Cleveland and the department store | portico width, angled flanks |
| c25_2024_final_four.jpg | 2024_NCCA_Women's_Final_Four_Cleveland_(53647275179).jpg | night, April 2024: crown blue and white, loggia red | LED colours vary, still lit in 2024 |
| c26_ps_2017.jpg | Cleveland_Public_Square_(36387938712).jpg | the front at dusk, 2017 | massing |

Other pages:

- https://en.wikipedia.org/wiki/Terminal_Tower (wikitext, CC BY-SA): 52 storeys; 708 ft (215.8 m) roof/spire,
  771 ft (235 m) with the flagpole; built 1927, opened 1928, complex dedicated 1930; observation deck on floor 42;
  lighting: 508 LEDs that can be set to any colour scheme, lights on the 44th, 48th and 52nd floors.
- https://en.wikipedia.org/wiki/Tower_City_Center (wikitext): the complex; Bedrock announced plans in July 2021 to turn the
  mall into a "retail marketplace"; Higbee building is JACK Cleveland Casino; Hotel Cleveland to the west.
- https://www.towercitycenter.com/ (official site, title "Tower City Center - Shopping and Dining in Downtown
  Cleveland"): the current name is Tower City Center.
- OpenStreetMap via `tools/downtown/landmarks/osm_parts.py "terminal tower"` and `--near -1557,467,110`.

## What the entrance says

The frieze over the three middle portico arches reads **TOWER · CITY · CENTER** in small bronze capitals, one
word per arch (photo of 2015-02-07). The official site still uses "Tower City Center". I did not find a dated
close-up of the frieze later than 2015, so the wording is verified for 2015 and assumed unchanged; if a newer
photo shows otherwise, change the three `lm.sign` calls. No logo is used.

## Measurements

From c06 (flat telephoto of the south face). Scale fixed by two things that agree: the shaft is 29.6-30.8 m wide in
OSM, and the published 708 ft (215.8 m) to the tip of the gold finial; that gives about 7.6 px/m and 3.6 m per
storey. Heights above Public Square, metres:

| level | height | OSM tag |
|---|---|---|
| loggia arches | 133.9-140.2 | |
| top of main cornice | 149.4 | 147 (part 1534906094), 141 (part 333475728) |
| top of square stage (balustrade) | 159.7 | |
| corner turrets | 159.7-169.3 | |
| top of eight-sided stage | 170.6 | |
| round colonnade | 171.6-180.2, cornice to 182.2 | 180 (part 333475732) |
| drum with round windows | 182.2-188.5 | |
| cupola colonnade | 189.1-195.6, cornice to 196.8 | |
| attic drum, cone roof | 196.8-207.2 | |
| gold finial tip | 215.8 | |
| flagpole top | 235.0 | 235 (part 333475733) |

Widths: shaft 29.6 x 30.6 m; square stage 24.9 m; eight-sided stage 16.7 m across; colonnade 15.2 m outside,
12.4 m drum (OSM 12.6); upper drum 10.9 m; cupola 9 m; cone 8.5 m at its base.

Portico (from the 2015 crop, scaled by the 3 m doors): five bays of about 7 m, arches about 4.6 m wide and 11 m
high, columns to 13.3 m, cornice to 15.9 m, attic to 19.5 m (OSM 20 m).

## Verified, approximate, no reference

- **Verified** (a photo above shows it): square limestone shaft; loggia of five arches per face; the whole
  sequence of crown stages and their proportions; gold finial and flagpole; the five-arch portico with engaged
  columns, clock and frieze wording; one large arch on each angled flank; the two taller blocks on the Prospect
  side with columns at the top and a low front between them; crown and loggia lit at night.
- **Approximate**: all footprints are the OSM rings squared to the tower's axes. The 1928 plan and the photos
  suggest the straight part of the portico is about 35 m wide with the flanks angling off directly from its ends;
  OSM draws the portico block 47 m wide, so the model has a 35 m five-arch centre standing 0.7 m forward, a short
  blank bay each side, and the flank arch on the OSM pavilion face. Base heights are from photo proportions:
  links 54 m, pavilions 62 m, Prospect blocks 85 m (OSM tags all of that part 60 m). Window spacing and counts,
  column counts (16 and 12), the shape of the eight-sided stage (a square with cut corners). The night glow is the
  game's warm lamp colour at strength 0.3 (0.5 on the finial); the real LEDs change colour nightly.
- **No reference**: the west wall of the west link, roof surfaces, the skylight dome on the low Prospect part
  (OSM tag `roof:shape=dome` on part 333475731 only).

## Matched pairs (game time 2026-12-04T13:00, 1280x720)

| pair | game screenshot | photo | camera x,y,z -> target x,y,z |
|---|---|---|---|
| 1 | shots/downtown/lm/terminal_tower_pair1_game.png | private/downtown/photos/terminal_tower/pair1.jpg (c12) | -1547.7,1.7,316.2 -> -1559.3,88.0,462.7 (centre of Public Square, eye height) |
| 2 | shots/downtown/lm/terminal_tower_pair2_game.png | private/downtown/photos/terminal_tower/pair2.jpg (c19 crop) | -1557.5,1.7,401.7 -> -1557.5,11.0,439.8 (plaza in front of the portico) |
| 3 | shots/downtown/lm/terminal_tower_pair3_game.png | private/downtown/photos/terminal_tower/pair3.jpg (c04) | -1492.8,150.0,382.7 -> -1559.7,182.0,467.7 (in the air north-east of the crown; the photo is a ground telephoto) |

Other screenshots: `terminal_tower_night.png` (pair 1 camera at 2026-12-04T21:00), `terminal_tower_euclid.png`
(-1392,1.7,323 -> -1560,100,467, Euclid Avenue), `terminal_tower_skyline_1km.png` (-1882.2,25,1375.1 ->
-1559.7,110,467.7, 963 m to the south-south-west), `terminal_tower_aerial_ne.png`, `terminal_tower_aerial_sw.png`.

## Still different from the photos

- The neighbours (JACK Cleveland Casino / Higbee building 154146266, Hotel Cleveland 333475723) are OpenStreetMap
  boxes that the rule-based styling draws as blue curtain glass; both are really buff stone. That is outside this
  module; a style override in the shared bake (limestone) would fix the look of the whole front.
- The game camera is narrower than the photographers' wide lenses, so pair 1 is taken from further back and the
  small building and trees in the square hide the portico in it; pair 2 shows the portico.
- No carved ornament: no Ionic capitals, balustrades, cornice brackets, arch keystones, lamp standards or steps.
  The flank arches are plain dark panels without the bronze grille. The shaft's window grid is uniform (the real
  one has solid corner piers and paired windows).
- Glow colour is warm white only.
