# Downtown interiors: The Arcade, Tower City concourse, two East 4th Street restaurants

Researched 5 December 2026. Numbers are in `data/downtown/interiors.json`. Reference photos are in
`private/downtown/photos/interiors/<place>/` (git-ignored, reference only, never used as textures).

The game is flat-shaded and low-polygon: everything below is to be modelled and flat-coloured, signs are
plain text, no logos, no real people.

## Labels

- **verified**: a named, dated source (measured drawing, owner's or architect's page, or a dated photo that was opened).
- **approximate**: scaled from a drawing or map, or judged from photos that were opened.
- **no reference**: nothing found; a suggested value.

World metres: `x = (lon + 81.6752) * 83370.53224677072`, `z = -(lat - 41.5025) * 110574`, +x east, +z south.

## The flat ground problem (read first)

The game ground is flat, the real sites are not.

- **Arcade**: the Euclid door is 12 ft (3.66 m) above the Superior door (verified, HABS). Inside, the Euclid
  door meets level 2 and the Superior door meets level 1. Level 2 is about 4.5 m above level 1 at the north
  stair, because the lower floor ramps down toward Superior. With both doors at y = 0 the builder must choose:
  put level 1 at y = 0 and add 4.5 m of steps inside the Euclid passage, or put level 2 at y = 0 at the Euclid
  end and sink level 1.
- **Tower City**: street grade on Prospect, Huron, West 2nd and West 3rd is the owner's Level 3. The Public
  Square portico leads to Level 2 and the atrium floor is Level 1, about 9.5 m below Prospect. The lower two
  levels must be sunk below y = 0.

## Sources

Date viewed is 2026-12-05 for every row. "Commons" is Wikimedia Commons (`https://commons.wikimedia.org/wiki/File:<name>`).

| # | Source | Date of source | Licence | Used for |
|---|--------|----------------|---------|----------|
| 1 | HABS OH-2119 (HABS OHIO,18-CLEV,6-), Library of Congress, `https://www.loc.gov/item/oh0005/`; data pages `https://tile.loc.gov/storage-services/master/pnp/habshaer/oh/oh0000/oh0005/data/oh0005data.pdf` | text April 1966 | public domain | Arcade lengths, widths, 12 ft level change, 23 degree bend, balcony widths, truss span and rise, gryphon count, stair history |
| 2 | HABS measured drawings, sheets 4, 6, 15, 17, 18, 19 of 22 (Commons: `Cleveland Arcade, 401 Euclid Avenue, Cleveland, Cuyahoga County, OH HABS OHIO,18-CLEV,6- (sheet N of 22).tif`) | drawn 1962 | public domain | Arcade plans of both levels, cross-section heights, dimensioned north stair |
| 3 | Commons, five photos `Cleveland Arcade ... 2026.jpg` (ground level storefronts, atrium symmetrical blue hour, staircase landing, warm elevated, upper gallery) | 2026-05-31 | CC BY 4.0 | Arcade look, signs, railings, lamps, stair, current state |
| 4 | Commons `The Arcade, Cleveland 2022.png` | 2022-11-05 | CC BY-SA 4.0 | Arcade event tables, string lights |
| 5 | Commons `Cleveland Arcade (51761680230).jpg`, `(51759984302).jpg` | 2021-12-14 | CC BY 2.0 | Arcade December garlands and tree |
| 6 | Commons `Cleveland Arcade Chritsmas Tree (8253208529).jpg` | 2012-12-07 | CC BY 2.0 | Arcade tree position |
| 7 | Owner's site `https://www.theclevelandarcade.com/` (`retail.htm`, `food-and-snacks.htm`, `hours.htm`, `at-the-arcade.htm`) | undated, live | owner copyright, facts only | Arcade tenants and hours |
| 8 | `tools/downtown/landmarks/arcade.gd`, `research/downtown-2026-12-04-arcade.md` | 2026-12-04 | project | frame and exterior |
| 9 | Owner's directory maps, `https://www.towercitycenter.com/directory-map` (files dated 240422) | 2024-04-22 | owner copyright, reference only | Tower City plan of each level, entrances, unit numbers |
| 10 | Owner's pages `https://www.towercitycenter.com/directory`, `/hours-location`, `/holidays` | live; holidays page is for 2026 | owner copyright, facts only | Tower City tenants, hours, December 2026 programme |
| 11 | Cleveland Magazine, `https://clevelandmagazine.com/articles/tower-city-is-removing-its-indoor-fountain-to-make-room-for-more-events` | 2026-01-29 | copyright, facts only; three owner's renderings saved for reference | fountain and Skylight Park removed, floor levelled, "nearly 20,000 square feet", bookable from March 2026 |
| 12 | Cleveland Magazine, `https://clevelandmagazine.com/articles/dan-whalen-builds-on-a-solid-foundation-to-direct-bedrocks-downtown-endeavors/` | 2026-04-27 | copyright, facts only | confirms the fountains are gone |
| 13 | Wikipedia, `Tower City Center` | revision 2026-09-06 | CC BY-SA 4.0 | opened 1990-03-26, three storeys, fountain history |
| 14 | Commons, Tower City photos: `Skylight Park.png` and a second view (2023-03-26), `Tower City station atrium.png` (2023-03-26), `Tower City Center 2022.png` and panorama (2022-08-26), `Deactivated fountain, Tower City Center.jpg` (2020-12-30), `Tower City, the Avenue Christmas tree, December 2020.jpg` (2020-12-30), escalators (2018-07-14), `The Avenue skylight.jpg` (2019-06-22) | as dated | CC BY-SA 4.0 | Tower City look, levels, stair, platform, Station Court, tree |
| 15 | Commons `Tower City Center Cleveland (51915434419).jpg` | 2022-02-19 | CC BY 2.0 | Tower City atrium |
| 16 | Esri World Imagery tiles over the block (stitched) | undated | Esri terms, reference only | Tower City glass vault and rotunda size and position |
| 17 | OpenStreetMap building outlines (via `data/downtown`) | 2026 extract | ODbL | Tower City block, Tower Court, restaurant footprints |
| 18 | `tools/downtown/landmarks/terminal_tower.gd`, `research/downtown-2026-12-04-terminal_tower.md` | 2026-12-04 | project | tower frame, portico |
| 19 | Cleveland Scene, `https://www.clevescene.com/food-drink/first-look-cordelia-opening-wednesday-july-20-on-east-4th-street-39298331/` | 2022-07-11, updated 2025-07-16 | copyright; four photos saved for reference | Cordelia rooms, counts, 15 ft ceiling, materials |
| 20 | Cleveland Magazine, `https://clevelandmagazine.com/articles/first-look-cordelia-s-splashy-midwest-nice-concept-opens-today-on-east-fourth-street` | 2022-07-20 | copyright, facts only | Cordelia 8,000 sq ft, 200 seats, booths, basement stair |
| 21 | `https://cordeliacle.com` | live | owner copyright, facts only | Cordelia open, hours |
| 22 | Architect's project page, `https://www.dimitarchitects.com/butcher-and-brewer-e-4th-street/` | published 2018-03-13, modified 2025-07-03 | copyright; ten photos saved for reference | Butcher and the Brewer size, parts, whole interior arrangement |
| 23 | Cleveland Magazine, `https://clevelandmagazine.com/food-drink/butcher-and-the-brewer` | 2017-11-07 | copyright; one photo saved | 13,000 sq ft, tanks below the stair |
| 24 | `https://www.butcherandthebrewer.com`, `https://www.east4thstreet.com/shop-dine-and-experience/the-butcher-and-the-brewer` | live | facts only | address, listed in the district directory |
| 25 | `research/downtown-2026-12-04-east_4th.md`, `tools/downtown/landmarks/east_4th.gd`, `data/downtown/pois.json` | 2026-12-04 | project | tenant list, street frame, POIs |

### Photo files

All under `private/downtown/photos/interiors/`. "Opened" means the image was looked at in this research; only opened photos are described anywhere in this report.

| File(s) | Source row | Date | Licence | Opened |
|---------|-----------|------|---------|--------|
| `arcade/habs_sheet04,06,15,17,18,19_2400.jpg` | 2 | 1962 | public domain | yes |
| `arcade/habs_sheet03,05,07,08,09,16,20,21,22_2400.jpg` | 2 | 1962 | public domain | no |
| `arcade/p2026_ground_storefronts.jpg`, `p2026_symmetrical.jpg`, `p2026_staircase_landing.jpg`, `p2026_warm_elevated.jpg`, `p2026_upper_gallery.jpg` | 3 | 2026-05-31 | CC BY 4.0 (Standardpizza) | yes |
| `arcade/p2022_cards_1.jpg` | 4 | 2022-11-05 | CC BY-SA 4.0 (Cards84664) | yes |
| `arcade/p2022_cards_2..5.jpg` | 4 | 2022-11-05 | CC BY-SA 4.0 | no |
| `arcade/p2021_dec14_a.jpg`, `p2021_dec14_b.jpg` | 5 | 2021-12-14 | CC BY 2.0 (Erik Drost) | yes |
| `arcade/p2012_xmas_tree.jpg` | 6 | 2012-12-07 | CC BY 2.0 (Erik Drost) | yes |
| `arcade/p2024_apk.jpg` (2024-04-08, CC BY 4.0), `p2021_nov27.jpg` (CC BY 2.0), `p2012_xmas_lights.jpg` (CC BY 2.0), `p2020_westmoon.jpg` (2020-02-10, CC BY-SA 4.0), `p1966_habs_stair.jpg` (public domain), `p2006_stair.jpg` (2006-09-19, CC BY 2.0) | Commons | as dated | as listed | no |
| `tower_city/map_owner_level1_concourse.png`, `map_owner_level2_public_square.png`, `map_owner_level3_skylight.png`, `map_owner_level3_tower_court.png` | 9 | 2024-04-22 | owner copyright | yes |
| `tower_city/map_owner_legend.png` | 9 | 2024-04-22 | owner copyright | no |
| `tower_city/render_2026_bedrock_001.jpg`, `_002.jpg` | 11 | 2026-01-27 | owner's rendering, copyright | yes |
| `tower_city/render_2026_bedrock_003.jpg` | 11 | 2026-01-27 | copyright | no |
| `tower_city/aerial_esri_block.jpg` | 16 | undated | Esri terms | yes |
| `tower_city/t2023_skylight_park_1.jpg`, `_2.jpg`, `t2023_station_atrium.jpg`, `t2022_aug_1.jpg`, `t2022_aug_4_pano.jpg`, `t2020_fountain_off.jpg`, `t2020_xmas_tree.jpg`, `t2018_escalators.jpg`, `t2019_skylight.jpg` | 14 | as named | CC BY-SA 4.0 (Cards84664) | yes |
| `tower_city/t2022_feb_drost_b.jpg`, `t2015_fountain.jpg` | 15 | 2022-02-19, 2015-08-07 | CC BY 2.0 (Erik Drost) | yes |
| `tower_city/t2022_aug_2.jpg`, `_3.jpg`, `_5_pano.jpg`, `t2020_avenue_a.jpg`, `_b.jpg`, `t2018_steps.jpg`, `t2019_station_avenue.jpg`, `t2018_avenue.jpg`, `t2021_scaffolds.jpg`, `t2015_skylight.jpg`, `t2022_feb_drost_a.jpg` | Commons | as named | CC BY-SA 4.0 / CC BY 2.0 | no |
| `cordelia/interior_cordelia_2.jpg`, `_3.jpg`, `_4.jpg`, `_5.jpg`, `news_cordelia_front_2022.jpg` | 19 | July 2022 | copyright (Cleveland Scene), reference only | yes |
| `butcher_brewer/dimit_bb_01.jpg` to `_10.jpg` | 22 | undated, page 2018 | copyright (architect), reference only | yes |
| `butcher_brewer/clevmag_2017_kane.jpg` | 23 | 2017-11-07 | copyright, reference only | yes (a close-up of beer glasses; no use for the room) |

---

## 1. The Arcade

**Plan confidence: high.** Measured drawings of 1962 agree with photos of 2021 to 2026. The building has not
changed in plan since the hotel conversion kept the atrium.

Frame: the one in `arcade.gd`. `world = (-1338.3, 202.0) + (0.827, -0.562) * p + (0.562, 0.827) * q`.
`p` runs east along Superior, `q` runs south from the Superior street face, the arcade axis is `p = 31`.

### Shape

Two nine-storey office blocks, one on each street, joined by a five-storey glass-roofed arcade. From the
Superior door: a vestibule, a rotunda holding the 1930 stair, a long straight hall with a well above it, the
grand stair up to the Euclid rotunda, then a passage that bends 23 degrees to reach the Euclid door.

Level 1 (Superior level) is a narrow street of shopfronts, 7.6 m wide. Each level above steps back, so the
space widens upward: 7.1 m well at level 2, 11.1 m void at level 3, 15.2 m at levels 4 and 5 under the roof
trusses.

### Figures

Verified:
- Arcade interior about 233 ft (71.0 m) long, 100 ft (30.5 m) high; whole arcade 300 ft (91.4 m); lot 378 ft deep (source 1).
- Euclid door 12 ft (3.66 m) higher than the Superior door; lower floor "slightly ramped downward toward Superior" (1).
- Superior-level passage 25 ft (7.6 m) wide (1).
- Euclid entrance at 23 degrees to the main axis (1).
- Level-2 balconies set back 3 ft and cantilevered; upper balconies 5 ft (1.5 m) wide on the interior columns (1).
- Roof: three-hinge arches of 49 ft 10 in (15.19 m) span and 23 ft (7.0 m) rise, with a louvre 10 ft high and 20 ft wide on top (1).
- 44 cast-iron gryphons of six kinds at the truss feet (1).
- North stair, dimensioned on sheet 18: side flights 4 ft 0 in wide, 14 risers, to a landing 7 ft 9 in up; then 4 ft 0 in, a flat, and 3 ft 4 in; total 15 ft 1 in (4.60 m). Marble treads of 8 by 16 in blocks, cast-iron railing. Installed 1930 (1, 2).
- Grand stair at the Euclid end rebuilt narrower in 1909 with a passage each side at the lower level (1).
- Superior entrance arch 34 ft wide in a 55 ft tower; Euclid tower 38 ft wide (1).
- Signs "US POSTAL SERVICE" (west side) and "FITNESS CENTER" (east side) on level 1; string lights across the well; flag on the axis; cafe tables on level 2; clock on the bridge (photos of 2026-05-31, source 3).

Approximate (scaled from sheets 4, 6 and 15, about plus or minus 0.5 m):
- Bay and column spacing 4.8 m; 15 skylight bays.
- Level 2: 12.7 m between shopfronts, walkways 2.7 m, well 7.1 m, bridge 1.9 m wide at q = 50.8.
- Level heights above the level-1 floor: level 2 +4.5 m, level 3 +9.0 m, level 4 +13.4 m, level 5 +17.3 m, eaves +20.4 m, ridge +27.4 m, louvre top +30.5 m.
- Level 3: 15.3 m between room fronts, balcony about 2.1 m, void 11.1 m. Levels 4 and 5: 18.3 m between fronts.
- Along the axis (q, metres): vestibule 0 to 4.3; north rotunda centre 20.2 (floor ring 11.7 m, column horseshoe radius 8.2 m); hall and well 27.8 to 74.5; grand stair foot 74.5, head 86.0 (11.5 m long, 5.3 m wide, four flights, three landings); Euclid rotunda centre 91.0 (inner circle 10.7 m, outer 12.9 m); Euclid passage 7.0 m wide and 26.6 m long.
- North stair position: feet of the side flights near q = 18.5, bowed landing front near q = 24.5.

No reference:
- Which unit each named tenant occupies.
- Colour of the end walls and of the level-1 ceiling under the walkways.

### Entrances

| Door | Street, end | World x, z | Meets | Label |
|------|-------------|------------|-------|-------|
| Superior Avenue door | Superior Avenue East, north end | (-1312.7, 184.6) | level 1 | approximate |
| Euclid Avenue door | Euclid Avenue, south end | (-1257.2, 286.8) | level 2 | approximate |

Other world points: north rotunda (-1301.3, 201.3); bridge (-1284.1, 226.6); grand stair foot (-1270.8, 246.2)
and head (-1264.3, 255.7); Euclid rotunda (-1261.5, 259.8).

### The north stair (how it actually goes)

Sheet 18 and the 2026 photo from the top agree. From the level-2 gallery over the Superior entrance one wide
central flight goes down toward the hall to a landing with a bowed front and a scroll railing. From that
landing two narrow flights turn back and go down toward Superior, one each side, ending in curled newels. Tall
lantern lamp standards stand on the newels. In 1962 a jewellery shop and a half-round cigar stand with a
marble counter sat under the landing facing the hall. From the Superior door this stair blocks the long view,
as HABS notes.

### Materials and colours (approximate, from photos)

| Part | Colour |
|------|--------|
| Floor, pale speckled terrazzo | `#cfc9bd` |
| Stair marble | `#e3ded2` |
| Level-1 shopfront frames, bronze-gold | `#a8843f` |
| Shopfront stone base | `#8d8478` |
| Sign panels, dark with gold letters | `#2b2622`, `#c9a24a` |
| Railings, scroll ironwork | `#3a2f2a` |
| Lamp standards, brass | `#b8923e` |
| Lantern glow | `#ffcf7a` |
| Upper columns and brackets, aubergine-black | `#2f2530` |
| Oak window and door frames, upper levels | `#9a6b3c` |
| Off-white lower panels | `#ece6d6` |
| Balcony soffits, cream with round downlights | `#efe8d8` |
| Roof trusses | `#e9e4d6` |
| Glass by day / at blue hour | `#cfe0ea` / `#3f5f8f` |

Level-1 shopfronts are glass in bronze frames on low stone bases with recessed, splayed doorways. Level-2
shopfronts have arched heads and dark fascia signs. Upper levels are rows of oak-framed windows and doors
(hotel rooms).

### Light and sound

Day: daylight from the whole roof. Night: amber lanterns on brass standards at every bay of level 2, downlights
in the balcony soffits, warm string lights zigzagging across the well. The roof goes dark blue.
Sound: long echo, footsteps on stone, low voices, cafe noise. All approximate.

### Use of the floors, December 2026

- Open to the public daily 7am to 7pm; may close early for a private event (source 7).
- Levels 1 and 2: shops and food. Owner's lists (source 7, undated, no unit numbers): Marengo Luxury Spa; an
  Erie Insurance agency; Cuyahoga County Soldiers and Sailors; United States Post Office; The Library Shop; The
  Arcade Chiropractic; Cilia Lash and Brow Academy; Pizza216; Flight Social; Rising Star Coffee; Zen Cuisine;
  1890 Restaurant; Pammy's Ice Cream Shop.
- Hotel (Hyatt Regency Cleveland at The Arcade): the two towers and gallery levels 3 to 5, lobby at the
  Superior end. Those galleries are not public.
- The level-1 hall is set with round banquet tables on event days (photo 2022-11-05).

### December only

- Garlands with warm lights and red bows on stair and gallery railings (photo dated 2021-12-14).
- A decorated tree at the head of the grand stair in the Euclid rotunda, with lit stair risers and garlands on
  every gallery (photo dated 2012-12-07); gold and champagne baubles and warm lights (2021-12-14).
- No source dated 2025 or 2026 was found. The owner's hours page mentions only live holiday music.

---

## 2. Tower City Center: Skylight Concourse

**Plan confidence: medium.** The owner's maps give the arrangement and unit numbers. Sizes come from scaling
those maps against OSM and aerial imagery. No measured drawings were found, and storey heights are judged.

Frame: the one in `terminal_tower.gd`. `world = (-1559.7, 467.7) + (0.99689, 0.07879) * a + (0.07879, -0.99689) * b`.
`a` runs east, `b` runs north toward Public Square; the concourse is at negative `b`, on the tower axis.

### Sequence from Public Square going south

1. Portico (five arches) and tower lobby, b = +28 to -15.
2. Tower Court, b = -15 to -48: a three-level void, 29 m wide, with a stair and escalator pair each side, under a round glass dome 17.6 m across.
3. Station Court, b about -50 to -76, under West Prospect Avenue: the RTA station hall on Level 1.
4. Cross corridor, b about -80: west to the post office plaza and the state office building, east to the Landmark office tower.
5. Skylight Concourse, b = -97 to -153: the three-level atrium under the long glass vault.
6. The Eatery (food court) at the south end on Level 1, with the walkway east to the arena.

### Figures

Verified:
- Three public levels named Concourse Level 1, Public Square Level 2, and Skylight / Tower Court Level 3 (source 9).
- Concourse "nearly 20,000 square feet" (about 1,860 m2) (11).
- Fountain shut 2022 and covered by "Skylight Park"; fountain and park removed from late January 2026; levelled floor bookable from March 2026 (11, 12, 13).
- Holiday tree 35 ft (10.7 m) in the Skylight Concourse in 2026 (10).
- Street doors on Prospect (two), Huron (two), West 2nd and West 3rd, all on Level 3 (9).
- Hours Mon to Sat 11am to 7pm, Sun 12 to 5pm (10).

Approximate:
- Concourse block 104 by 74 m (OSM), a = -52 to +52, b = -152 to -78.
- Atrium void 21 by 52 m, a = -12 to +9, b = -151 to -99; 35 m between shopfronts; gallery walkways 6 to 8 m (owner's Level 2 map scaled at about 0.128 m per pixel).
- Glass vault 57 m long; central barrel 19 m wide; glazing about 32 m wide overall (aerial).
- Half-round glass rotunda at the Prospect doors, 17 m across, centre world (-1569.0, 553.2) (aerial).
- Levels: Level 3 at y = 0 (street), Level 2 at -4.5 m, Level 1 at -9.5 m; vault springing about +6 m and crown about +15.5 m above Level 3, so about 25 m above the atrium floor (judged from photos).
- Columns: about eight per side at about 7.4 m, 1.2 m across (judged).
- Round platform at the north stair about 8 m across (judged).

No reference:
- Platform level below Station Court.
- A source confirming ramps from the portico down to Level 2.
- A photograph of the concourse after the fountain was removed.

### Entrances

| Door | Street, side | World x, z | Meets | Label |
|------|--------------|------------|-------|-------|
| Public Square portico | Public Square, north | (-1557.4, 438.9) | Level 2 | approximate |
| Prospect west | West Prospect Avenue, north face of the concourse block | (-1581.4, 545.2) | Level 3 | approximate |
| Prospect east | West Prospect Avenue | (-1555.5, 547.3) | Level 3 | approximate |
| Huron west | West Huron Road, south | (-1585.7, 619.1) | Level 3 | approximate |
| Huron east ("250 Huron Road") | West Huron Road, south | (-1560.8, 621.1) | Level 3 | approximate |
| West 2nd Street | east side | (-1517.2, 589.4) | Level 3 | approximate |
| West 3rd Street (by the hotel) | west side | (-1620.8, 581.2) | Level 3 | approximate |

Other world points: Tower Court dome (-1562.5, 495.1); Station Court (-1564.7, 530.5); north stair and round
platform (-1569.4, 571.3); atrium centre (-1571.0, 592.2); The Eatery (-1572.7, 613.1).

### What is there (from opened photos)

- **Atrium**: floor on Level 1, galleries on Levels 2 and 3 all round. Giant round cream columns with gold
  bands rise through all three levels and carry white semicircular arches across the hall. Between the arches
  the vault is coffered grey-beige panels with a glazed strip along the crown and an arched glazed lunette in
  each bay. The north end is a big arched glass wall; the tower group shows through it.
- **North stair**: a double curved marble stair from Level 1 to Level 2 wrapping a round green-marble platform
  (a stage, and the tree stand in December). "CASINO ENTRANCE" signs at Level 2. Kept in the 2026 works (renderings).
- **Floor**: since March 2026 an open, level marble floor. Do not model the fountain or the turf mounds,
  boardwalks and white chairs of Skylight Park (2022 to 2025).
- **Railings**: black pickets, timber and brass top rail, gold lattice panels.
- **Lights**: Art Deco cylindrical lantern pendants in the atrium; bowl pendants in the corridors.
- **Station Court** (2023): RTA "Customer Service" booth on the axis, fare gates to the Blue and Green lines on
  one side and the Red Line on the other, ticket machines, tall glowing lamp pylons, a round floor medallion,
  brown granite pier bases, galleries above.
- **Escalators** (2018): pairs flanked by stairs, with lamp posts and black granite ball finials.
- **Tower Court dome** (2019): round skylight with radial ribs in a coffered ring.
- **Shops**: many Level 2 units were behind "NOW LEASING" hoardings in 2023, and many unit numbers have no
  tenant on the 2026 directory. Show a mix of open plain-text shopfronts and blank hoardings.

### Colours (approximate)

| Part | Colour |
|------|--------|
| Columns, cream | `#e8dcc4` |
| Column bands, gold | `#c9a646` |
| Arches | `#f2efe8` |
| Vault coffers | `#b9b1a3` |
| Floor marble, cream | `#e6dccb` |
| Floor bands, grey and maroon | `#9a9690`, `#7a3b3b` |
| Railings | `#1c1c1c`, top rail `#8a5a2b`, lattice `#c8a24a` |
| Round platform, green marble | `#2f5a48` |
| Pier bases, brown granite | `#6b4b3e` |
| Ball finials, black granite | `#1f1f1f` |
| Lantern glow | `#ffd98a` |

### Light and sound

Day: daylight from the crown strip, the lunettes and the north glass wall; lanterns always on. Night: lantern
pendants, lamp posts at stairs and escalators, glowing pylons in Station Court. Sound: a large hard echo,
escalator hum, station announcements and train rumble, food-court noise from the south. No fountain sound.

### Tenants (owner's directory, read 2026-12-05; plain text)

- Level 1: Playball Sports & Fashion (110), Exclusive Jewelry (112), Dunkin' (115), Rainbow (116), 360 Clothing Studios (118), Magic Clothier (119), Kelly's Cajun Grill (120), Mixed Greens (127), Tower Pizza (128), Charleys Philly Steaks (131), Yihi Japan (132), DTLR (133), A Dollar (134), The Feet Geeks (135), The English Oak Room (137, event room), The Blush Gallery (142), Susy's Soup & Deli (147), Shoe MGK (161), bank machine (163).
- Level 2: Designer Perfumes (205), The Feet Geeks (207), Echelon Barbershop (210), Darlafoxx (226), United States Postal Service (228), parcel drop box and bank machine (229), Gateway Newstands (231), Portico Shoe Shine (232), Milk + Honey (233), bank machines (234, 235).
- Level 3: Morton's The Steakhouse (307); the casino, two hotels and a sushi bar are reached from the complex.
- Unit numbers are verified. Where each unit sits is only on the owner's map images.

### December only (owner's holidays page, 2026: verified)

- WinterLand opening 28 November 2026 in the Skylight Concourse.
- A 35 ft tree in the Skylight Concourse. In the 2020-12-30 photo the tree stands on the round platform at the
  north stair with teal, gold, silver and white ornaments and a starburst topper; that position is not
  confirmed for 2026.
- Snow Shows at 12pm and 4pm on weekends: indoor snowfall, music and lighting effects round the tree.
- A talking holiday tree in Tower Court, weekends 28 November to 31 December (look: no reference).
- Holiday Headquarters photo set in the Portico, weekends 28 November to 19 December (no real person in the game).
- Pop-up bar carts on 4, 11 and 18 December. Balloon drop of 6,000 balloons at noon on 31 December.

---

## 3 and 4. East 4th Street restaurants

Street frame from `east_4th.gd`: `world = (-1259.75, 318.2) + (0.2026, 0.9793) * s + (0.9793, -0.2026) * t`;
`s` runs from Euclid toward Prospect, building faces at `t = -6.4` (west) and `t = +6.4` (east).

### Choice

1. **Butcher and the Brewer**, 2043 East 4th Street, east side. Chosen because it is the most readable room on
   the street: one long hall with a 15 m bar down one side, an open kitchen beyond it, long communal tables,
   and a green-tiled brewhouse closing the view from the door. The architect publishes ten clear photos.
2. **Cordelia**, 2058 East 4th Street, west side. Chosen because it is across the street and looks nothing like
   the first: a 20-stool wraparound bar on rough brick, a white coffered dining room with navy banquettes and
   floral wallpaper, and an open kitchen with a 12-seat counter. Two dated first-look articles give counts and
   a ceiling height, with photos.

**Reserve: Mabel's BBQ**, 2050 East 4th Street, west side, door about world (-1250.8, 393.1), footprint about
10.2 by 22.4 m (OSM). One plain rectangular hall, in the district directory on 2026-12-05. No interior photo
was opened, so nothing inside is described here. Jolene's Honky Tonk (2038) was passed over: four floors, a
rooftop, and a mural of a real person.

### Butcher and the Brewer

**Plan confidence: medium.** The arrangement is fixed by the photos. Width is from OSM. Depth and bays are judged.

Local frame: origin at the street door, world (-1242.3, 371.0); `x` into the building (east), axis
(0.9793, -0.2026); `y` along the street toward Prospect, axis (0.2026, 0.9793).

Verified:
- 13,657 sq ft over two levels (ground and basement); former department store; original carved timber stair
  kept; brew pub, kitchen, butcher shop and market, brewing plant, basement event room, street patio and a
  cocktail lounge; reclaimed steel-and-glass window walls (source 22).
- Brewing vessels upstairs, fermenting tanks at the bottom of the stair (23).
- Front: black steel-and-glass window walls between cream terracotta piers; recessed double door at the
  centre; growler jugs on shelves in the windows; dark green fascia, dark grey sign panel with cream block
  letters, side panels "OLD-WORLD CUTS" and "HAND-BUILT BREWS"; crimson window frames above (22, photos).

Approximate:
- Frontage 11.6 m (OSM), y = -5.8 to +5.8. Hall depth about 36 m. Ceiling about 4.4 m.
- Bar: straight, along the north side, x = 4 to 19, counter at y about -3; about 22 stools.
- Open kitchen: x = 19 to 28 on the north side, straight after the bar.
- Brewhouse: x = 30 to 36 on a platform about 0.6 m up, behind a black iron railing, green-tiled walls.
- High communal tables along the south side of the aisle, x = 5 to 18.
- Front south corner: two high tables under a wall-size chalkboard; the stair is beside it.
- Dining area opposite the kitchen: long communal tables with cross-back chairs, grey tufted leather booths behind a half wall.
- Two rows of square raw concrete columns, about 5.5 m apart along the hall.
- Basement at about -3.5 m: horizontal stainless tanks behind green tile, a long table, teal light.

No reference: exact stair position; where the butcher shop and cocktail lounge are; true depth.

Colours (approximate): floor reclaimed timber `#6b4a32`; concrete columns `#b9b2a3`; ceiling `#e6e0d2`; white
subway tile `#eeeeea`; rusted steel beam `#5a4335`; bar top `#2e2c2b`; bar stools steel `#8c8c8c` with seats
`#3d2a1e`; high stools legs `#7d8f7c`, seats `#d9a25e`; communal tables `#5b3a29`; booths `#5f5d57`; brewhouse
tile `#3f8f3a`; tanks `#c9ccd0`; chandelier shades `#f1e3b8`; ironwork `#1d1d1d`; fan cages `#b5b5b5`;
chalkboard `#2f3331`; fascia `#2f4a36`; sign panel `#4b4a48`; letters `#e9e2cf`; upper frames `#a33a48`;
terracotta `#e9dfcf`.

Light fittings: ring chandeliers about 1.2 m across on chains, large wire-cage ceiling fans, ribbed-glass
pendants over the back bar, cage pendants, track spots, a row of dark screens over the bar beam.

Light and sound: opens at 4pm, so it is an evening room; warm chandeliers, bright white kitchen, the brewhouse
as the lit focus. Loud: a hard room where people at shared tables raise their voices.

Open in December 2026: listed in the district directory (read 2026-12-05); own site live at 2043 East 4th
Street. An event listing for 15 February 2026 appeared in search results (page not opened). One listing site
marks it "closed", most likely an hours flag. No closure news found. Hours: OSM gives Tue to Thu 4pm to 10pm,
Fri and Sat 4pm to midnight; the restaurant's own page shows a different line ("6pm to 2am") beside template
placeholder text, so hours are not verified.

### Cordelia

**Plan confidence: low to medium.** What is in each room is well recorded. Where the rooms sit is not.

Local frame: origin at the street door, world (-1247.5, 408.9); `x` into the building (west), axis
(-0.9793, 0.2026); `y` along the street toward Prospect, axis (0.2026, 0.9793).

Verified:
- 8,000 sq ft, 200 seats, tall ceilings, open kitchen; navy velvet booths against floral wallpaper and exposed
  columns; a stair down to the basement lined with framed pictures; a screen in a gold frame over the bar; a
  60-seat patio (source 20).
- Opened 20 July 2022 in a former restaurant space. Hydraulic garage-door windows in the bar and in the second
  dining room open to the patio. Original terrazzo at the entrance. 20-stool wraparound bar with a penny-tile
  mosaic floor at its base. Exposed original brick and open shelving behind the bar. 12-seat communal table in
  the bar. Dining room with a 15 ft (4.57 m) coffered ceiling painted white and banquettes on a slightly raised
  platform round the room. Open kitchen with a 12-seat counter (19).
- Front: white-painted brick ground floor under buff brick; a wide dark garage-door window with raw timber
  jambs; door numbered 2058 beside it; the words FOOD and SPIRITS in dark letters; a projecting teal and gold
  speech-bubble sign edged with bulbs (19, front photo).
- Open: own site live with hours Tue to Sat 4pm to 10pm, Sun brunch 11am to 3pm, closed Monday (21).

Approximate:
- Frontage 18.2 m (y = -11.1 to +7.1), depth 22.3 m (OSM).
- Bar about 9 m on its long side with a return. Facing the back bar, the street is on the left.
- Platform about 0.15 m.

No reference (suggested arrangement, in the JSON): bar room at the north end of the front, dining room at the
south, kitchen and counter across the back; basement stair position.

Colours (approximate, from the 2022 photos): bar top `#1b1b1b`; bar stools blue leather `#2f7fb0`; counter
stools light blue `#9cc3d6`; banquettes navy `#1f2a44`; wallpaper sage `#b9c7b1` with white blossom `#f1efe6`;
ceiling `#f4f3ee`; brick `#b08a6e`; ochre plaster `#c9a24f`; concrete piers `#a9a498`; timber floor `#8a6240`;
mosaic `#efeee8` and `#1a1a1a` (Greek-key border); terrazzo `#8b8b84`; walnut `#5a3b28`; brass `#b9954a`; hood
`#bfc3c6`; dark kitchen tile `#2d3436`; milk-glass pendants `#f6f1e3`; white brick front `#e9e7e1`; sign teal
`#1fa37a` and gold `#c9a24a`.

Furniture and fittings: tufted bar stools with nail-head trim, dark legs with brass tips; cane-back timber
chairs; black tables; channel-tufted banquettes; schoolhouse milk-glass pendants on long cords at the kitchen
counter; globe pendants in the dining room; exposed spiral ducts; stainless hood.

Light and sound: an evening room, warm and low; bar chatter, glassware, calls from the open kitchen, music.

---

## What could not be found, and what was not done

- **Arcade**: unit positions of named tenants; a 2025 or 2026 dated source for December decorations. HABS sheet
  17 (long section) gives storey heights that disagree with sheets 15 and 18; its vertical scale looks
  compressed, so sheets 15 and 18 were used. HABS sheets 3, 5, 7, 8, 9, 16, 20, 21 and 22 were saved but not opened.
- **Tower City**: no measured drawings; no photo after the fountain removal (only January 2026 renderings); the
  Axios report of 2 February 2026 returned an access error; the owner's events pages returned "not found";
  storey heights, column count and vault height are judged; the route from the portico down to Level 2 is not
  confirmed.
- **Restaurants**: no floor plans for either. Cordelia's room arrangement is suggested. Butcher and the Brewer's
  depth is judged, its photos are undated, and its hours are not verified. No 2026 interior photo of either was
  opened. No December decoration source for either.
- **Mapillary** was not used (no indoor coverage was sought). **Flickr** was used only through photos already
  transferred to Wikimedia Commons. No Google imagery was opened.
- No personal names are needed in the game. Photographers are named above only as licence credits.
