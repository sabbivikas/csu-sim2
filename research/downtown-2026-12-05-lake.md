# Stage 3, the lake: sources and checks

Research for Lake Erie as real water: the outer breakwater and its two lights, the water's edge in the walkable
area, the lake's colour, winter ice, lake level, and what floats in the harbour. All sources viewed 2026-12-05.
Photos are reference only; copies are in `private/downtown/photos/lake/` (not in git). Nothing from a photo is in
the game. Photos with brand signs or people in frame were used for the shoreline only.

Labels: **verified** = stated by a named source or plainly visible in a dated photo I opened; **approximate** = my
own measurement or judgement from photos, or a source figure applied to a place it does not exactly describe;
**no reference** = not found, do not treat as fact.

Data files made in this step:
- `tools/downtown/fetch_lake.py` (rerunnable; `--refetch` asks Overpass again; raw reply cached in
  `private/downtown/osm_lake.json`).
- `data/downtown/lake_extra.json`: 25 breakwater ways, 57 piers outside the main extract, 19 lights; OSM data
  timestamp 2026-12-05T07:46:51Z; world metres (+x east, +z south), rounded to 0.1.

## Sources (not photos)
| Source | URL | Date of source | Viewed | Licence | Used for |
|---|---|---|---|---|---|
| OpenStreetMap via Overpass | https://overpass-api.de/api/interpreter (query in `fetch_lake.py`) | data 2026-12-05 | 2026-12-05 | ODbL | Breakwater outlines, lights and their seamark tags, piers, ship outlines, bridge line |
| US Army Corps of Engineers, "Cleveland breakwater offers safe navigation and protection for harbor" | https://www.army.mil/article/143576/cleveland_breakwater_offers_safe_navigation_and_protection_for_harbor | 2015-02-27 | 2026-12-05 | US government work | 24,570 ft of protection, first sections 1827, storm damage of October 2012, dolosse at the east end |
| US Army Corps of Engineers, article 296913 | https://www.army.mil/article/296913 | 2026-11-19 | 2026-12-05 | US government work | East breakwater "five miles long", built 1915; 2016 repair with 16,743 dolosse of 6.5 tons over 4,275 ft at the east end |
| Corps case history of Great Lakes structures (OCR copy) | https://coastalhydraulicslaboratoryfact.tpub.com/TechReport3dF/TechReport3dF0041.htm | report of the 1980s | 2026-12-05 | US government work, third-party copy | Section types, lengths, crib width 32 ft, west cap crest +12 ft above low water datum, rubble crest width 10 ft, armour stone 3 tons minimum |
| US Lighthouse Society archive, Cleveland Harbor Main Entrance | https://archives.uslhs.org/places/cleveland-harbor-main-entrance | undated | 2026-12-05 | not stated | West light: 1911, light 67 ft above water, fog-signal building 1916 |
| Lighthouse Directory (Univ. of North Carolina) | https://www.ibiblio.org/lighthouse/oh.htm | updated regularly | 2026-12-05 | not stated | Both lights: heights, focal planes, colours, characteristics, lens now at the Science Center, sale in 2023 |
| Lighthouse Friends, light 283 | https://www.lighthousefriends.com/light.asp?ID=283 | undated | 2026-12-05 | not stated | History of both lights; east tower 25 ft (disagrees with 31 ft above) |
| Wikipedia, Cleveland West Pierhead Light | https://en.wikipedia.org/wiki/Cleveland_West_Pierhead_Light | 2026 revision | 2026-12-05 | CC BY-SA 4.0 | Cast iron, focal height 63 ft, characteristic Fl R 6 s |
| National Geographic news item on the iced lighthouse (through search summary) and US Coast Guard photo captions on Wikimedia Commons | search: "Cleveland West Pierhead lighthouse encased in ice December 2010" | 2010-12 | 2026-12-05 | n/a | How the 2010 icing happened (gale from 13 Dec 2010, spray freezing in layers) |
| NOAA GLERL, Great Lakes daily ice cover by lake, 1973 to 2026 | https://www.glerl.noaa.gov/data/ice/glicd/daily/eri.txt | through spring 2026 | 2026-12-05 | US government work | First and last ice dates, yearly maxima |
| NOAA GLERL CoastWatch, Lake Erie mean daily ice cover 1973 to 2025 | https://apps.glerl.noaa.gov/coastwatch/webdata/statistic/ice/dat/avg_ice_e_1973-2025.dat | 2025 | 2026-12-05 | US government work | Ice calendar |
| NOAA GLERL CoastWatch, this season's daily ice cover | https://apps.glerl.noaa.gov/coastwatch/webdata/statistic/ice/dat/g2026_2027_ice.dat | through 2026-12-04 | 2026-12-05 | US government work | Whether winter 2026-27 has ice yet |
| NOAA GLERL ice pages | https://www.glerl.noaa.gov/data/ice/ and https://coastwatch.glerl.noaa.gov/statistics/great-lakes-ice-concentration/ | undated | 2026-12-05 | US government work | Peak in mid to late February; record 98.2 % (1994), low 22.8 % (2012) |
| NWS Cleveland, Great Lakes freeze-up outlook | https://tgftp.nws.noaa.gov/data/raw/fz/fzus81.kcle.ice.gl.txt | 2026-11-24 | 2026-12-05 | US government work | Water temperature and outlook for winter 2026-27 |
| USGS 3DEP elevation point query (lidar DEM, NAVD88) | https://epqs.nationalmap.gov/v1/json | survey date not returned | 2026-12-05 | US government work | Height of quays and walkways above the water |
| Lake level bulletin, October 2026 (through search summary) | search: "Lake Erie water level November 2026 monthly mean IGLD 1985" | 2026-10 | 2026-12-05 | n/a | October 2026 mean level 174.23 m |
| Cleveland Metroparks, North Coast Harbor Marina | https://www.clevelandmetroparks.com/parks/visit/parks/lakefront-reservation/north-coast-harbor-marina | page status 2026-12-05 | 2026-12-05 | not stated | 53 slips, boats to 100 ft, "Closed" in December |
| News 5 Cleveland, pedestrian bridge opening | https://www.news5cleveland.com/news/local-news/cleveland-metro/north-coast-harbor-pedestrian-bridge-opens-connecting-great-lakes-science-center-to-voinovich-park | end of 2021 | 2026-12-05 | not stated | Bridge exists, cost, span raised two feet in design |
| 33 CFR 117.848 (Cornell LII) | https://www.law.cornell.edu/cfr/text/33/117.848 | 2024 rule | 2026-12-05 | US government work | The bridge is a drawbridge that opens on signal; 12 hours' notice from 15 Dec to 31 Mar |
| Goodtime III, official site | https://goodtimeiii.com/ | 2026 | 2026-12-05 | not stated | Address 825 East 9th Street Pier, map marker 41.5111983, -81.6965589 (read from the link text; no map imagery opened) |
| USS Cod Submarine Memorial, official site | https://www.usscod.org/ | 2026 | 2026-12-05 | not stated | Where it is docked, opening season |

Not reached or not usable: US Coast Guard Light List volume 7 (the PDF came down cut short, without the Cleveland
pages); the Corps' Buffalo District page for Cleveland Harbor (certificate error); the National Park Service fact
sheet for the West Pierhead Light (404); Wikipedia's page for the East Pierhead Light (404). Mapillary, Flickr
originals, and the Port of Cleveland, Rock Hall and Science Center sites were not consulted in this step. No Google
Street View or Google Maps imagery was opened.

## Photos opened
All from Wikimedia Commons; URL is `https://commons.wikimedia.org/wiki/File:` plus the title. All viewed 2026-12-05.

| File (private/downtown/photos/lake/) | Commons title | Taken | Licence | What I saw / used for |
|---|---|---|---|---|
| wpl_2012.jpg | Cleveland West Pierhead Lighthouse.jpg | 2012-06-24 | CC BY-SA 3.0 (Mtbangert) | (a) White conical tower on a concrete pier, two galleries with railings, dark lantern with red roof and ball, white gabled fog-signal building with a dark red-brown roof and rooftop monitor, rust-brown sheet-pile cell at the east end, low stone blocks leading away. Used for the proportions |
| wpl_2016.jpg | Cleveland Harbor West Pierhead Lighthouse (30316531223).jpg | 2016-11-17 | CC BY 2.0 | (a) Tower, fog building with dark red roof, sheet-pile wall, pale stone berm, evening light |
| wpl_2021_01_24.jpg | Lake Erie Lighthouse (50874020386).jpg | 2021-01-24 | CC BY 2.0 | (a, d) West light at dawn with a red light lit, concrete-block breakwater, long sheet-pile wall, calm water with a thin ice skin, no ice on the tower |
| wpl_ice_2010_12_29.jpg | Cleveland West Pierhead Light in Ice.jpg | 2010-12-29 | CC BY-SA 3.0 (LeeG7144) | (a, d) Tower and fog building buried in cream-white rime with curtains of icicles, shape rounded and slumped; pancake and brash ice in front |
| wpl_ice_2010_12_14.jpg | Icy lighthouse.jpg | 2010-12-14 | Public domain (US Coast Guard) | (a, c) Same icing, grey-brown rough water, slush in the foreground |
| wpl_ice_2010_12_14c.jpg | Cleveland Harbor West Pierhead Lighthouse C DVIDS1099431.jpg | 2010-12-14 | Public domain (US Coast Guard) | (a, c) Iced tower with spray bursting over it, the concrete breakwater top glazed white with icicles down its face, grey-brown chop, slush band at the near shore |
| epl_2012.jpg | Cleveland East Pierhead Light.JPG | 2012-05-23 | CC BY-SA 3.0 (Wdzinc) | (a) Small white conical tower, black lantern and gallery, green dayboard and solar panel, on a rust-brown steel sheet-pile cell; pale tan stone to the right; teal-green hazy water |
| epl_2016.jpg | Cleveland Harbor East Breakwater Lighthouse (31086979096).jpg | 2016-11-17 | CC BY 2.0 | (a) Same from a distance, low pale stone both sides |
| epl_ice_2010_12_14.jpg | Cleveland Harbor Main Entrance Lights 4 and DVIDS1099429.jpg | 2010-12-14 | Public domain (US Coast Guard) | (a) East light iced over, icicles down the sheet piling, small post light with a red triangle daymark on an iced pier |
| both_loc.jpg | Left to right, West and East Pierhead Lighthouses ... LCCN2011634519.tif | between 1980 and 2006 | Public domain (Carol M. Highsmith, Library of Congress) | (a, d) Both lights across the entrance, flat thin ice inside the harbour, bands of drift ice outside |
| frozen_2013_01_27.jpg | Frozen Lake Erie (8420506717).jpg | 2013-01-27 | CC BY 2.0 (Erik Drost) | (a, d) Both lights partly iced, sheet piling coated, white rubble ice and a piled shelf-ice ridge |
| ice_2013_b.jpg | Frozen Lake Erie (8421603970).jpg | 2013-01-27 | CC BY 2.0 | (d) Rubble ice to the horizon, a ridge of piled ice along the breakwater, snow-capped riprap boulders at the shore, both lights beyond |
| nch_entrance_2015.jpg | North Coast Harbor entrance with boats.jpg | 2015-06-13 | Public domain (Nyttend) | (a, c) Both lights, post light with red daymark between, grey-green hazy water |
| wendy_2021_12_31.jpg | Wendy Park at Whiskey Island (51814230295).jpg | 2021-12-31 | CC BY 2.0 | (d) Open pale-blue water with gulls on 31 December 2021, no ice |
| morrobay_2013.jpg | Coast Guard Cutter Morro Bay sails into Cleveland Harbor 130616-G-VH840-184.jpg | 2013-06-16 | Public domain | (a, c) West light from the lake side, sheet piling, low stone, overcast grey water |
| harbor_2008.jpg | Cleveland Harbor.jpg | 2008-08-18 | CC BY-SA 3.0 (codauber) | (a) West light, pale stone breakwater with shrubs on it, overcast |
| goodtime_2017.jpg | Goodtime III (35664581651).jpg | 2017-07-06 | CC BY 2.0 | (a, c) West light from the lake side, flat grey overcast water |
| bw_whiskey_2018.jpg | Cleveland Harbor Breakwater from Whiskey Island, Cleveland, OH (28569037827).jpg | 2018-07-15 | CC0 (Warren LeMay) | (a, c) Both lights and the low breakwater line on a clear day, green harbour water |
| bw_2019_06.jpg | Lake Erie (48248536031).jpg | 2019-06-22 | CC BY 2.0 | (a, c) Laid stone blocks about 1.5 to 2 m above the water, turbid brown water |
| bw_frozen_2015_03_21.jpg | Frozen Lake Erie (16688849787).jpg | 2015-03-21 | CC BY 2.0 | (a, d) Close view of stacked rough quarry stone (blocks about 1 to 2 m), flat grey-green ice in front |
| bw_dolosse_2015.jpg | Dolosse construction 150107-A-IF251-217.jpg | 2015-01-07 | Public domain (Corps of Engineers) | (a) One pale grey concrete dolos in its casting form: shape only |
| bw_ship_2020.jpg | Ship (50273728912).jpg | 2020-08-22 | CC BY 2.0 | (a, c) Entrance with the west light, flat-topped breakwater, calm blue water |
| burke_airshow_2018.jpg | Cleveland National Air Show (29587454217).jpg | 2018-08-31 | CC BY 2.0 | (a, b) Concrete-capped breakwater in large grey-brown sections about 2 m above the water, a riprap and grass shore behind, dark blue chop |
| burke_airshow_2022.jpg | 2022 Cleveland Air Show (52340132582).jpg | 2022-09-03 | CC BY 2.0 | (a, c) Long low pale stone breakwater across the harbour, grey-green water |
| burke_cockpit_2021.jpg | Cleveland Burke Waterfront Airport from the cockpit.jpg | 2021-07-15 | CC BY-SA 4.0 (GRALISTAIR) | (b) From the air: the airport's straight lake edge, the breakwater as a pale line offshore |
| burke_titans_2015.jpg | Cleveland Browns vs. Tennessee Titans (20967199693).jpg | 2015-09-20 | CC BY 2.0 | (b, c) From the stadium: scrubby grass bank and a spoil mound at the airport's lake side, deep blue-teal lake |
| burke_aerial_1992.jpg | Cleveland Ohio aerial view.jpg | 1992-10-01 | Public domain (Corps of Engineers) | (b, c) Riprap edge on the port fill, turquoise-green lake with a brown river plume |
| burke_2008.jpg, burke_2015.jpg | Cleveland Burke Lakefront Airport.jpg; Cleveland August 2015 42 (Burke Lakefront Airport).jpg | 2008-08-30; 2015-08-20 | CC BY-SA 3.0; CC BY-SA 4.0 | Terminal only; no shoreline information, not used |
| nch_2021_a to nch_2021_k.jpg (11 files) | North Coast Harbor (51155426816), (51156211949), (51156213449), (51154761827), (51155922114), (51155431581), (51155664153), (51155666883), (51155667293), (51156536005), (51156539355) | 2021-05-01 | CC BY 2.0 (Erik Drost) | (b) Park lawn, red-brown brick paver strip along the basin edge, pale concrete bollards with heavy black chain, benches, tall white lamp columns, marina floating docks with dark pile guides, calm brown basin water, bridge leaves raised during building |
| nch_2021_l.jpg | North Coast Harbor (51268018618).jpg | 2021-06-17 | CC BY 2.0 | (b, e) The pier's west face: quay wall faced with horizontal timbers under a concrete cap, bollards about 1 m tall with chain, people for scale, floating docks low to the water with yellow ends |
| nch_bollard.jpg | North Coast bollard.jpg | 2009-07-21 | CC BY 2.0 (gothopotam) | (b) Close-up: exposed-aggregate concrete bollard (mushroom cap, collar, flared base), black anchor chain through a hole, life ring, brick pavers, concrete edge strip |
| nch_2025.jpg | North Coast Harbor 2025.jpg | 2025-12-13 | CC BY 4.0 | (b, d) Night, snow on the paving, bollard and chain, open dark water on 13 December 2025 |
| nch_icefest_2019_01_22.jpg | Downtown Cleveland - North Coast Harbor Ice Fest (45940634775).jpg | 2019-01-22 | CC BY 2.0 | (b, d) Basin frozen flat with snow on the ice, floating docks still in place and frozen in, timber-faced quay, bollards and chain |
| nch_2016_01_02.jpg | Cleveland (24031803892).jpg | 2016-01-02 | CC BY 2.0 | (b, d) Marina docks in the water with no boats and no ice on 2 January 2016 |
| nch_2016_a.jpg, nch_2016_b.jpg | North Coast Harbor (28154912635), (28154972365) | 2016-07-07 | CC BY 2.0 | (b) Brick paving and lamp columns at sunrise; little edge information |
| nch_2008.jpg | North Coast Harbor.JPG | 2008-09-07 | CC BY-SA 3.0 (Crash Underride) | (c) From the stadium: the breakwater as a thin pale line across a blue-grey lake |
| voinovich_2024.jpg | Skyline Cleveland Voinovich (June 2024).jpg | 2024-06-22 | CC BY-SA 4.0 (Geowizical) | (b) Park lawn, stepped stone seat wall and path with a steel railing, basin edge with bollards, bridge lowered |
| voinovich_2018.jpg | Voinovich Bicentennial Park (43232131202).jpg | 2018-07-06 | CC BY 2.0 | Sunset through trees; not used |
| goodtime_2019.jpg | Goodtime III in 2019.jpg | 2019-08-07 | CC BY-SA 4.0 (Susan Barnum) | (b, f) The boat at its berth on the pier's east face, bow to the north; white, broad blue hull band, red boot-top, four decks; bollards and chain plus a black two-rail steel railing at the boarding area; brick pavers |
| goodtime_2021_04_10.jpg | Goodtime III (51111667267).jpg | 2021-04-10 | CC BY 2.0 | (f) Bow close-up, moored at the pier in April |
| goodtime_2020.jpg | Goodtime III (50273636886).jpg | 2020-08-15 | CC BY 2.0 | (f) The boat under way behind the breakwater near the west light |
| ice_frozen_cle_2015.jpg | Frozen Cleveland (16688835427).jpg | 2015-03-21 | CC BY 2.0 | (b, d) Riprap boulders (tan, pink-red and grey-green, 0.5 to 1.2 m), bare grey-green sheet ice with cracks, a white snow-ice band at the shore |
| ice_2015_a.jpg, ice_2015_b.jpg | Frozen Lake Erie (16274179924), (16274187004) | 2015-03-21 | CC BY 2.0 | (d) Flat sheet ice inside the breakwater, pink-white in evening light, one long refrozen crack |
| ice_2015_c.jpg | Frozen Lake Erie (16895560831).jpg | 2015-03-21 | CC BY 2.0 | (d) Smooth blue-green sheet ice with pale wind streaks, the breakwater as a dark line with brush on it |
| ice_sunset_2015.jpg | Frozen Lake Erie Sunset (16895222201).jpg | 2015-03-21 | CC BY 2.0 | (d) Dull grey-green ice with a broken orange sun path and a melt pool; the breakwater a dark line |
| ice_lakeerie_cleveland_frozen.jpg | LakeErie Cleveland frozen.jpg | 2009-03-04 | CC BY-SA 2.0 (Teknorat) | (d) Rubble and brash ice to the skyline at sunset |
| ice_clewinter.jpg | Clewinter.jpg | 2022-01-26 | CC BY-SA 4.0 (Ef5zak) | (d) From the air: the airport under snow, snow-covered ice between shore and breakwater, greyer ice with open leads outside, North Coast Harbor white |
| ice_2014.jpg | Lake Erie Ice (12704938293).jpg | 2014-02-22 | CC BY 2.0 | (d) White floes and a ridge of broken blocks in grey-green water during a thaw |
| ice_winter_skyline_2019_03_02.jpg | Downtown Cleveland - Cleveland Winter Skyline (33393487988).jpg | 2019-03-02 | CC BY 2.0 | (d) Rough pancake ice to the horizon at sunrise |
| cg_neahbay_ice_2015_01_09.jpg | Coast Guard Cutter Neah Bay in ice 150109-G-AW789-006.jpg | 2015-01-09 | Public domain (US Coast Guard) | (b, d) Coast Guard moorings: hull frosted with spray ice, the harbour covered in slushy snow-ice, quay edge with grey round posts and brown chain, a riprap mound beyond |
| cg_icerescue_2014_02_06.jpg | Coast Guard, DNR, local fire departments conduct ice-rescue training 140206-G-VH840-011.jpg | 2014-02-06 | Public domain | (d) Snow-covered harbour ice thick enough to stand on |
| cg_icerescue_2008_02_26.jpg | Ice Rescue at Station Cleveland Harbor (5425695005).jpg | 2008-02-26 | Public domain | (d) The same on 26 February 2008 |
| cg_neahbay_icebreaking.jpg | Neah Bay Ice Breaking DVIDS1099779.jpg | 2011-02-01 | Public domain | (d) The lake off Cleveland covered in snow-dusted floes with grey-green thin ice between |
| col_2025_10.jpg | Lake Erie October 2025.jpg | 2025-10-06 | CC BY-SA 4.0 (Megalibrarygirl) | (c) Clear day, deep blue water |
| col_from_cleveland.jpg | Lake Erie from Cleveland.jpg | 2012-09-30 | CC BY-SA 3.0 (3steph14) | (c) Clear late afternoon from a height: slate blue, darker near the shore, fine wind texture |
| col_2021_07_04.jpg | Cleveland 4th of July (51296917302).jpg | 2021-07-04 | CC BY 2.0 | (c) Sunny near-shore water, green to blue-green with white spray |
| col_2015_49.jpg | Cleveland August 2015 49 (Lake Erie).jpg | 2015-08-20 | CC BY-SA 4.0 (Michael Barera) | (c) Evening, backlit steel-grey chop |
| col_2015_15.jpg | Cleveland August 2015 15 (Lake Erie).jpg | 2015-08-19 | CC BY-SA 4.0 | (c) Dusk, navy water |
| col_storm.jpg | Cleveland Storm - Flickr - EDrost88.jpg | 2018-07-26 | CC BY 2.0 | (c) Shelf cloud, dark slate-teal water with wind streaks |
| col_sunset_2014.jpg | Lake Erie Sunset (14669101977).jpg | 2014-08-06 | CC BY 2.0 | (c) Orange sky, beige-brown calm water with an orange glitter path |
| col_clouds_2017.jpg | Cleveland Clouds (32738218024).jpg | 2017-03-21 | CC BY 2.0 | (c) Fog bank over the lake, pale blue-grey water |

Also reopened from earlier steps: `photos/rock_hall/c_ncoastharbor.jpg` (bollards and chain on the pier edge, a
timber pile, the riprap mole with bollards at the harbour mouth), `photos/harbor/bridge2021a.jpg` (3 April 2021:
bridge lowered, pale concrete pylons, grey-green beams, glazed green operator's booth, timber-faced quay, the
breakwater a stone line behind), `photos/stadium/air2022.jpg` (the pier: brick, stepped seat walls, lamp columns).

## a. The outer breakwater and the two pierhead lights

**The breakwater**
- verified (OSM): 25 `man_made=breakwater` ways in the box, no groynes; 22 are closed outlines (areas), 3 are open
  lines. Extent of all of them x -4890.4 to 3354.8, z -4503.5 to 1029.9. None carries a name.
- verified (OSM): the two that matter are **way 37926770**, the east breakwater with the east arrowhead (closed
  outline, perimeter 13,853 m, so about 6.9 km long; x -3372 to 2014, z -4504 to -590; `material=rock`), and
  **way 3786595**, the west breakwater (closed, perimeter 4,185 m, about 2.1 km long; x -4508 to -3462, z -730 to
  719). Together about 9.0 km. The harbour entrance is the gap between them; the two lights stand 231 m apart across it.
- verified (Corps): 24,570 ft of protection in total (7.5 km); east breakwater "five miles long", finished 1915;
  first works 1827; damaged by the storm of October 2012; the easternmost 4,275 ft rebuilt in 2016 with 16,743
  concrete dolosse of 6.5 tons each. The OSM outline (9.0 km) is longer than the Corps' 7.5 km because it includes
  the arrowheads and shore arms.
- verified (Corps case history): west breakwater 6,048 ft of stone-filled timber crib 32 ft (9.8 m) wide with a
  concrete superstructure, crest 12 ft (3.66 m) above low water datum. East breakwater: the first 3,000 ft is the
  same crib with a laid stone superstructure; the remaining 17,970 ft is a rubble mound with a crest 10 ft (3.0 m)
  wide. East and west arrowheads 1,250 ft each, rubble mound, crest 10 ft wide. Armour stone 3 tons and up.
- approximate (photos): near the entrance the top is flat, of laid stone blocks or concrete monoliths about 1 to
  2 m across, standing about 2 to 3 m above the water; farther east it is a rough mound of quarry stone about
  1.5 to 2.5 m high, with shrubs growing on it in places. Width at the waterline in OSM about 18 to 22 m (median
  20 m). Stone colour pale buff to grey, #968c86 to #9e8c75, with a darker wet band at the waterline; dolosse pale
  grey concrete.
- no reference: the crest height of the rubble-mound parts (missing from the OCR copy); the lidar elevation model
  shows only the water surface there.

**West Pierhead Light** (official name Cleveland Harbor Main Entrance Light; OSM way 414659280; world -3545.1, -716.6)
- verified: lit 1911; white conical tower of cast iron lined with brick; black lantern, red roof; a steel
  fog-signal building of 1916 joined to it; light 63 ft (19.2 m) above the water; horn two blasts every 30 s; on
  the National Register (83001950); the original lens is in the Great Lakes Science Center; sold at auction in 2023.
- verified with disagreement: tower height is given as 67 ft (Lighthouse Directory), 50 ft (Wikipedia) and 15.2 m
  (OSM). The light is given as flashing red every 6 s (OSM, Wikipedia) and as alternating red and white every 5 s
  (Lighthouse Directory). A photo of January 2021 shows red. Draw a red flash every 6 s.
- approximate (measured on wpl_2012.jpg, scaled by the 19.2 m focal height): pier top about 4.0 m above the water;
  tower about 17.4 m from the pier to the ball on the roof; base diameter about 7.3 m, tapering to about 5.7 m
  under the main gallery, which is about 10.9 m above the pier; watch room about 3.5 m across; lantern about 2.6 m
  across. Fog-signal building about 7.4 m long, eaves about 5.7 m, ridge about 7.8 m, gable end to the lake, roof
  dark red. A rust-brown steel sheet-pile cell extends about 8 m beyond, 4 to 5 m above the water.

**East Pierhead Light** (charted as Cleveland Harbor Main Entrance Light 1; OSM way 414659021; world -3357.0, -851.5)
- verified: 1911; white conical cast-iron tower with a black lantern; light 39 ft (12 m) above the water; green,
  3 s on and 3 s off; privately owned since 2009; National Register 91001855. Height 31 ft (9.4 to 9.5 m; Lighthouse
  Directory and OSM) or 25 ft (Lighthouse Friends).
- verified (photos): a green square dayboard and a solar panel on the gallery; it stands on a round rust-brown steel
  sheet-pile cell; pale stone runs away to the east.
- approximate (photos): the cell is about 30 m across and 4 to 5 m above the water.

**Other lights in the data** (verified from OSM seamark tags; all are small posts or lattice masts, not towers):
"Light 4" (-3384.7, -438.6) red flash 4 s, 9 m, red triangle daymark; "Light 3" (-3171.5, -596.1) green flash 4 s,
9 m, green square daymark; river entrance pair (-3118.2, -121.2) red 2.5 s and (-3025.1, -170.1) green 2.5 s; the
North Coast Harbor mouth light on the mole (-1826.7, -752.5), private, red flash 4 s, 7 m, lit only 15 April to
15 November; an unlit green daymark on a pile at the park's west tip (-1921.7, -875.3); the airport beacon
(-1152.4, -1061.3); and ten more to the east (see the file).

**Ice on the lights**
- verified (photos of 14 and 29 December 2010; Coast Guard captions): a gale from 13 December 2010 threw spray
  over the breakwater in freezing air and it built up in layers. The whole west light and its fog building were
  coated in cream-white rime, the outline rounded and thickened, with curtains of icicles from the galleries and
  eaves; the east light and the sheet piling the same; the breakwater top glazed white with icicles down its face.
- verified (photos): this is not every winter. 27 January 2013 shows a partial coat (lower half and piling);
  24 January 2021 and 31 December 2021 show none.
- approximate: colour of the ice coat #b8a893 to #b0a38c in low sun, near #e6e2da in flat light (my judgement).
- no reference: how thick the ice was.

## b. The water's edge inside the walkable area

**North Coast Harbor basin, East 9th Street Pier, Voinovich Park's basin side**
- verified (photos of 2009, 2019, 2021, 2024, 2025): no continuous railing. The edge is open, guarded by pale
  exposed-aggregate concrete bollards (mushroom cap, collar, flared base) joined by one heavy black chain that sags
  between them. Behind them a concrete edge strip, then red-brown brick pavers. Life rings on posts. Benches and
  tall white lamp columns stand back from the edge.
- verified (photo of 17 June 2021): the pier's west face is a vertical wall faced with horizontal timbers under a
  concrete cap.
- verified (photo of 7 August 2019): at the Goodtime III boarding area on the pier's east face there is a black
  steel railing with two rails in addition to the bollards.
- approximate (photos): bollards about 1.0 m tall and 0.45 m across, about 3 m apart; chain hangs to about 0.5 m.
- verified (photo, older): the mole at the harbour mouth north of the Science Center is a riprap mound with the same
  bollards and chain on top.

**Voinovich Park's lake side (north and west faces)**
- no reference: no close photo of this edge was found. OSM maps a breakwater outline at the west tip (way
  925752572) and the Coast Guard photo shows riprap mounds in this part of the harbour, so a riprap slope is the
  likely form (my judgement).

**Rock and Dock / North Coast Harbor Marina**
- verified (Cleveland Metroparks): North Coast Harbor Marina, 1020 East 9th Street, 53 slips, visiting boats up to
  100 ft; shown as closed on 5 December 2026.
- verified (photos of 2 January 2016 and 22 January 2019): **the floating docks stay in the water all winter**; the
  boats are gone and in January 2019 the docks are frozen into the ice.
- verified (photos): grey decking low to the water on black steel pile guides, yellow markings at the finger ends.
- approximate (photo): dock deck about 0.4 to 0.5 m above the water. OSM maps the docks as piers around x -1800 to
  -1700, z -856 to -736 (they are in the main extract).
- no reference: the marina's opening and closing dates.

**Pedestrian bridge at the harbour mouth**
- verified: it exists (opened at the end of 2021). It is movable: a double-leaf drawbridge that lifts for boats.
  Federal rule 33 CFR 117.848 says it opens on signal, and from 15 December to 31 March only with 12 hours' notice.
  OSM footway (-1829.4, -746.4) to (-1841.9, -792.6), 48 m. Look as in the harbor note (pale pylons, grey-green
  leaves and balance beams, glazed operator's booth at the park end). Draw it lowered.

**Burke Lakefront Airport**
- approximate (aerial and distant photos only): a straight filled edge armoured with riprap, a scrubby grass bank
  behind it, a perimeter fence; no public walkway. Ground at the north edge is 176.9 to 177.3 m (lidar), about 2.7
  to 3.1 m above the water.
- no reference: no close photo of the airport's riprap.

## c. The lake's colour

All approximate: medians of pixel patches from the photos named, checked by eye. Photos differ in exposure and
white balance, so treat these as a palette, not measurements.

| Condition | Near water | Toward the horizon | From |
|---|---|---|---|
| Clear day, open lake, sun high | #1c4973 | #3a95d7 | col_2025_10 |
| Clear day, from above, late afternoon | #20333d (in shadow of the shore) | #41637b to #5d7997 | col_from_cleveland, burke_titans_2015 |
| Clear day inside the breakwater (greener, shallower) | #44616a | #61839d | bw_whiskey_2018 |
| Calm clear morning | #8ba5bf | | bw_ship_2020 |
| Hazy summer day | #7b99a0 | #7f8b90 | epl_2012, nch_entrance_2015 |
| Overcast | #6e7981 | #878e92 | morrobay_2013, goodtime_2017 |
| Bright flat overcast | #aeaba6 | | goodtime_2017 |
| Storm front | #253133 | | col_storm |
| Winter gale | #434348 | #72716f | wpl_ice_2010_12_14, wpl_ice_2010_12_14c |
| After storms, silt in the water | #8a7a5c (by eye) | | bw_2019_06 |
| Basin water, calm, silty | #544532 to #454031 | | nch_2021 set |
| Evening, sun behind | #2b373f | | col_2015_49 |
| Dusk | #172233 | | col_2015_15 |
| Sunset | #736251 with an orange path | | col_sunset_2014 |
| Winter dawn, calm | #8b97a4 | | wpl_2021_01_24 |

Ice and shore colours: snow on harbour ice #f7e8e9; bare sheet ice #bbbebf (duller and bluer at dusk, #7c868e, in
ice_2015_c); white band at the shore #ebe1dc; rubble ice #dad9d8; shelf-ice ridge #bfc0c5; pancake and slush
#a8a8a6; thin grey new ice #9c9c9b; snow-covered ice in shade from the air #909ca9.
Structures: breakwater stone #968c86 to #9e8c75; riprap in warm light #b18158; sheet piling rust #6b4a3c (by eye);
tower white #e9e6dc (by eye); fog-building and lantern roofs dark red #7a3b3b (by eye); quay timber #805d4c;
bollard concrete #b9b0a2 (by eye); chain #2b2d33 (by eye); brick pavers #8b7f79 to #918379; dock decking #aba4a1;
Goodtime III hull band #053160.

## d. Winter

**When** (verified, NOAA GLERL; these are averages over the whole lake)
- Mean daily ice cover 1973 to 2025: 0.03 % on 1 December, 2.4 % on 15 December; passes 1 % on 12 December, 5 % on
  21 December, 10 % on 26 December, 25 % on 8 January, 40 % on 19 January; peaks at 67 % on 15 February; falls
  below 40 % after 13 March, 25 % after 21 March, 10 % after 3 April, 5 % after 10 April, 1 % after 21 April.
- Year by year (54 winters, 1973 to 2026): the median first day with 10 % cover is 2 January and the median last
  day is 24 March; the earliest first day is 10 December and the latest last day is 22 April. The yearly maximum
  has a median of 93.9 % and a mean of 80.5 %, but swings widely: 14.1 % in 2020, 40.2 % in 2023, 35.7 % in 2024,
  95.8 % in 2025, 96.0 % in 2026.
- approximate (my judgement from dated photos): the sheltered basin freezes before the open lake and stays frozen
  through cold spells (flat snow-covered sheet on 22 January 2019; sheet ice still inside the breakwater on
  21 March 2015), yet in mild winters it is open at New Year (2 January 2016, 31 December 2021, 13 December 2025).
  Open-lake ice at Cleveland comes and goes with the wind.

**Winter 2026-27 so far** (verified)
- NOAA GLERL's daily file gives Lake Erie 0.00 % ice on every day up to 4 December 2026.
- NWS Cleveland's freeze-up outlook of 24 November 2026 expects a below-average ice season: strong El Niño, lake
  surface in the mid 50s °F (upper 40s in the western basin), 5 to 7 °F above normal, no freezing degree days yet
  at Cleveland. **There has been no ice yet this winter**, and none is likely before late December.

**What shore ice looks like** (verified in the dated photos)
- Sheltered water (the basin, inside the breakwater): a flat sheet. Fresh snow on it reads white to faintly pink;
  bare ice is grey-green to blue-green with long thin refrozen cracks and pale wind streaks. Docks, piles and
  moored hulls are frozen in. Thick enough to stand on in February 2008 and 2014.
- Early or thawing ice: grey slush and pancake ice, round plates with raised rims, with dark water between.
- Open lake and the outer face of the breakwater: rubble ice, a field of broken white blocks to the horizon, and a
  ridge of piled blocks (shelf ice) one to a few metres high along the breakwater and the shore.
- At the shore: a white band of snow-ice against the riprap; boulders capped with snow; spray ice and icicles on
  anything the waves reach (quay faces, sheet piling, ship hulls, the lights).
- From the air (26 January 2022): white snow-covered ice between shore and breakwater, greyer ice with open leads
  beyond it.

## e. Lake level and height of the walkways

- verified: chart datum (low water datum) for Lake Erie is 173.5 m IGLD 1985. October 2026 monthly mean 174.23 m
  (bulletin, preliminary), about 0.7 m above datum.
- approximate (from memory, not fetched): the long-term mean is about 174.15 m. The lake also rises and falls
  about 0.3 to 0.5 m through the year (highest in June, lowest in winter) and by more than that for hours in a
  strong wind.
- verified (USGS lidar, NAVD88, which is within a few centimetres of IGLD here): water surface in the elevation
  model 174.55 m (a high-water year). Tops: Voinovich Park basin-edge promenade 176.17; East 9th pier east face at
  the Goodtime dock 176.18; pier centre 176.40; park lawn 176.64; park north edge 176.47; Mather dock 176.15; USS
  Cod park 175.99; south promenade by the Rock Hall 176.23 to 176.63; harbour-mouth mole 175.55; Burke north edge
  176.9 to 177.3. OSM gives Dock 32 `ele=176`.
- So, approximate: **the walkway is about 1.9 to 2.0 m above the water at the autumn 2026 level** (1.6 m at the
  high water of the lidar survey; a photo of 17 June 2021, a high-water summer, shows about 1.4 to 1.5 m). South
  promenade 2.0 to 2.4 m. Mole about 1.3 m. Burke 2.7 to 3.1 m. Floating docks 0.4 to 0.5 m at any level.
- verified (Corps): west breakwater cap 3.66 m above datum, so about 2.9 m above the autumn 2026 water.

## f. On the water

- **SS William G. Mather**: verified, there all year (museum ship). OSM way 172623124, hull axis (-1856.4, -675.9)
  to (-1961.2, -832.1), 188 m. Look as in the harbor note.
- **USS Cod**: verified, stays at its dock all year (the memorial's site says it is docked in North Coast Harbor
  between East 9th Street and the airport, open daily 1 April to 30 November and most winter days). OSM way
  166174337: centre lat 41.51014, lon -81.69159 = world (-1366.0, -844.9); hull axis from (-1389.3, -795.4) at the
  shore end to (-1350.3, -880.7) at the lake end, 93.8 m. It left for dry dock in Erie for part of 2021.
- **Coast Guard cutters** (verified, OSM nodes): Morro Bay berth (-1504.0, -812.6), Neah Bay berth (-1457.3,
  -796.6). In winter they are out breaking ice or moored with spray ice on the hull (photo of 9 January 2015).
- **Goodtime III**: verified, berths at the East 9th Street Pier (825 East 9th Street Pier). The official site's
  map marker is lat 41.5111983, lon -81.6965589 = world (-1780.7, -961.7), which is on the pier just inside the
  north-east corner. The 2019 photo shows it along the pier's east face with the bow to the north. Approximate
  (mine): hull centre about (-1757, -969), lying along the face in the direction (-0.558, -0.830), give or take
  20 m along the face. Ship 151 x 40 ft (46 x 12.2 m), four decks, 1,000 passengers, built 1990 (search summary).
  White, a broad dark blue band along the hull, red at the waterline.
  Season: approximate. Listings show summer cruises in June and July 2026, and a photo shows it at the pier on
  10 April 2021. No reference for the exact first and last cruise dates or for where it spends the winter.
- **Marina boats**: seasonal (verified by the January photos: docks empty). **Harbour-mouth light**: lit 15 April
  to 15 November only (verified, OSM seamark tags). **Buoys**: left out of the data; they are lifted for winter.
- **Nautica Queen**: no reference (not researched here). It works from the west bank of the Cuyahoga, outside this
  area; do not draw it at the lakefront.

## What the game should draw

1. **Breakwater**: follow the outlines in `lake_extra.json`, mainly ways 37926770 and 3786595 (skip or merge the
   three flagged `in_extract`). Near the entrance (within about 900 m of the lights): flat-topped wall of large
   blocks, top 3.0 m above the water, 10 m wide, colour #968c86 with a darker wet band (#5f5852) in the lowest
   0.5 m. Elsewhere: rough stone mound, crest 2.5 m above the water and 3 m wide, base 20 m wide at the waterline,
   colour #9e8c75 to #968c86, a few low shrubs. East end (the last 1,300 m): pale grey (#a9a7a2) jumbled concrete
   armour units.
2. **West light** at (-3545.1, -716.6): concrete pier top 4.0 m above the water; white (#e9e6dc) conical tower
   7.3 m across at the base, 5.7 m at the main gallery 10.9 m up, 17.4 m to the top; black gallery rails and
   lantern, dark red (#7a3b3b) lantern roof; white gabled fog-signal building 7.4 x 6 m joined on the lake side,
   eaves 5.7 m, ridge 7.8 m, dark red roof; rust (#6b4a3c) sheet-pile cell 8 m across at the east end. Light: red
   flash every 6 s at 19 m above the water.
3. **East light** at (-3357.0, -851.5): rust sheet-pile cell 30 m across, top 4.5 m above the water; white conical
   tower 9.5 m tall, about 3 m across at the base, black lantern, green dayboard. Light: green, 3 s on and 3 s off,
   at 12 m.
4. **Small lights**: "Light 4" and "Light 3" as 9 m posts with a red triangle and a green square; the harbour-mouth
   light on the mole as a 7 m post, red flash every 4 s, dark from 16 November to 14 April.
5. **Walkway edge** (basin, pier, park's basin side): deck 1.9 m above the water (use 2.0); vertical wall with
   brown-grey timber facing (#805d4c) under a 0.3 m concrete cap; bollards 1.0 m tall and 0.45 m across every 3 m
   (#b9b0a2), one black chain (#2b2d33) sagging to 0.5 m; brick pavers #8b7f79. A black two-rail railing 1.1 m high
   only along the Goodtime III boarding length (about 50 m of the pier's east face). No railing anywhere else.
6. **Riprap** for the park's lake side, the mole and the airport edge: boulders 0.5 to 1.2 m, tan, pink and
   grey-green, sloping about 1 in 1.5 from the deck to the water (the park's lake side is a judgement).
7. **Floating docks**: 0.45 m above the water at all times, grey decking #aba4a1, black pile guides 3 m tall,
   yellow finger ends; in place all year, boats only from May to October (dates are a judgement).
8. **Water colour** by weather: clear #1c4973 near, #3a95d7 far; inside the breakwater greener, #44616a; hazy
   #7b99a0; overcast #6e7981; storm #253133; winter gale #434348; basin silty brown #544532; dusk #172233.
9. **Ice calendar** for an average winter: none before mid December; slush and pancake ice in the basin from late
   December; flat sheet in the basin and inside the breakwater from early January to mid March (white with snow
   #f7e8e9, bare patches #bbbebf); rubble ice and a shelf ridge 1 to 3 m high on the lake side of the breakwater
   from mid January to early March; break-up in the second half of March; all gone by mid April. For the real
   date in the game's present (5 December 2026): open water, no ice.
10. **Iced lights**: only as a special state after a December or January gale, not the winter default. Winter
    default is a bare tower with a white collar of ice on the pier and piling.
11. **Ships**: Mather and Cod all year at the outlines above; Goodtime III on the pier's east face, centre about
    (-1757, -969), bow north (its winter place is not known; leaving it at the pier is a judgement); bridge lowered.
