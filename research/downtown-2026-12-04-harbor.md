# North Coast Harbor (module `harbor`): sources and checks

Module: `tools/downtown/landmarks/harbor.gd`. Replaces OSM 172623124 (SS William G. Mather, an 18 m box in the
map) and 166174337 (USS Cod Submarine Memorial, a 12 m box). 7,498 triangles (budget 12,000).
All sources viewed 2026-12-05 (the session ran past midnight of 2026-12-04). Photos are reference only; copies are
in `private/downtown/photos/harbor/` (not in git). Nothing from a photo is in the game.

## What the research settled
- **The "Cleveland" script sign is still there**, at the basin edge of Voinovich Bicentennial Park (the north end
  of the East 9th Street pier), facing inland so that visitors photograph it with the Rock Hall and the skyline
  behind. Photos of 1 October 2026 show it with an **exclamation mark** ("Cleveland!") that the December 2025,
  2021, 2020 photos do not have; the game shows the October 2026 state. White, lit at night (December 2025 photo).
- **Where the map puts things**: the brief's (-1634, -912) is not the park. OSM's "Voinovich Park" grass is centred
  about (-1860, -848); its basin edge is the coastline from (-1841.3, -790.8) to (-1733.4, -863.1). The sign sits
  on that edge about 34 m from the bridge end, worked out from the 2026 photo (the Science Center's dome lines up
  under Key Tower, the view is square to the edge): about (-1815, -812), give or take 10 m.
- **The pedestrian bridge exists**: the North Coast Harbor Pedestrian Bridge crosses the harbour mouth between
  the park and the rock mole north of the Science Center (OSM footway (-1829.4, -746.4) to (-1841.9, -792.6),
  48 m). Photos of 2021 show a double-leaf balance-beam drawbridge: pale pylons, overhead beams with cylinder
  counterweights, grey-green leaves, a glazed operator's booth at the park end. Built lowered (walkable).
- **SS William G. Mather**: bow to the south (beside the Science Center), stern to the lake, dock on its west
  side. Black hull, red band from the bow about two thirds aft, white cabins with red deck edges and pilothouse
  forward, red deck and hatch covers, white after cabin and black funnel. 618 ft x 62 ft (188.4 x 18.9 m).
- **USS Cod**: bow to the shore (south-west), stern to the lake, park and gangway on its east side. Grey over black
  hull, black deck, grey sail with "224", periscope shears, deck gun aft of the sail. 312 ft x 27 ft (95 x 8.3 m).

## Photos opened
| File (private/downtown/photos/harbor/) | Source | Shows | Taken | Licence |
|---|---|---|---|---|
| sign2026a.jpg (= pair1.jpg) | https://www.flickr.com/photos/edrost88/55572415817/ | The sign from inland, "Cleveland!", plinth, bollards and chain, Rock Hall and Key Tower behind | 2026-10-01 | CC BY 4.0 (Erik Drost) |
| sign2026b.jpg | https://www.flickr.com/photos/edrost88/55573451466/ | Same, a little to one side | 2026-10-01 | CC BY 4.0 |
| nch2025.jpg | https://commons.wikimedia.org/wiki/File:North_Coast_Harbor_2025-12-13_1.jpg | The sign at night in snow, lit white, no exclamation mark yet | 2025-12-13 | CC BY 4.0 |
| nch2021.jpg | https://www.flickr.com/photos/edrost88/51155429966/ | The whole plaza: brick paving, two tall white lamp columns, red benches, bollards | 2021-05-01 | CC BY 2.0 |
| sign2021.jpg | https://www.flickr.com/photos/edrost88/51113014530/ | The sign from the side with the bridge and the Mather behind (the sign is beside the bridge) | 2021-04-10 | CC BY 2.0 |
| voinovich2020a.jpg | https://www.flickr.com/photos/edrost88/50088971831/ | The sign dressed with flowers, 4 July 2020 | 2020-07-04 | CC BY 2.0 |
| voinovich2020b.jpg | https://www.flickr.com/photos/edrost88/50273635101/ | The sign from the lawn: plinth and bollard in profile | 2020-08-15 | CC BY 2.0 |
| bridge2021a.jpg | https://www.flickr.com/photos/edrost88/51104477374/ | The bridge lowered, from the east, during its 2021 rebuilding | 2021-04-03 | CC BY 2.0 |
| bridge2021c.jpg | https://www.flickr.com/photos/edrost88/51155750093/ | The bridge raised: leaves, balance beams, counterweights, pylons; the Mather and stadium behind | 2021-04-27 | CC BY 2.0 |
| mather2022b.jpg (= pair2.jpg) | https://www.flickr.com/photos/edrost88/52341523135/ | The Mather from astern (north): funnel, after cabin, red band, dock on the west side | 2022-09-03 | CC BY 2.0 |
| mather2022a.jpg | https://www.flickr.com/photos/edrost88/52340137932/ | The forward cabins and pilothouse close up, red deck | 2022-09-03 | CC BY 2.0 |
| mather2022c.jpg | https://www.flickr.com/photos/edrost88/52340213232/ | Hull side: red band, deck rail, funnel | 2022-09-01 | CC BY 2.0 |
| mather2021a.jpg, mather2021b.jpg | https://www.flickr.com/photos/edrost88/51267097492/ , https://www.flickr.com/photos/edrost88/51267833786/ | Whole-ship silhouettes at sunset from across the basin: bow and pilothouse south, funnel aft | 2021-06-17 | CC BY 2.0 |
| (stadium folder) air2022b.jpg, int2013lake.jpg | https://www.flickr.com/photos/edrost88/52341194766/ , https://www.flickr.com/photos/edrost88/11056489556/ | The Mather's bow with the mole's bollards and the bridge; the bow from the stadium | 2022, 2013 | CC BY 2.0 |
| cod2015_30.jpg | https://commons.wikimedia.org/wiki/File:Cleveland_August_2015_30_(USS_Cod).jpg | The Cod's sail from the park: "224", gun platforms, shears, gangway | 2015-08-20 | CC BY-SA 4.0 |
| cod2022h.jpg | https://commons.wikimedia.org/wiki/File:USS_Cod_(2022).jpg | The Cod's bow: grey over black, land on the right | 2022-09-01 | CC BY 2.0 |
| cod2022a.jpg | https://www.flickr.com/photos/friedebach/53056320307/ | Along the deck from the stern towards the city: black deck, deck gun, sail | 2022-09-01 | CC BY 2.0 |
| cod2022b.jpg, cod2022c.jpg, cod2022d.jpg | https://www.flickr.com/photos/friedebach/53056909321/ , .../53057079274/ , .../53056307927/ | Deck plates; an interior; the propeller memorial (not built) | 2022-09-01 | CC BY 2.0 |

Also: a web search on 2026-12-05 for the sign's place and status (travel guides and listings put it at the East 9th
Street pier edge of Voinovich Bicentennial Park, across the harbour from the Rock Hall; summaries read, pages not
opened). Commons category lists read: "Cleveland Script Sign (North Coast Harbor)", "North Coast Harbor Pedestrian
Bridge", "William G. Mather (ship, 1925)", "USS Cod (SS-224)". Ship lengths and beams are the published figures.
OSM footprints and the coastline from `osm_parts.py` and `data/downtown/world.json`.

## What is verified, approximate, no reference
- **Verified** (a photo above shows it): both ships' headings and which side the land is on; the Mather's colours,
  red band, forward cabins and pilothouse, masts, after cabin and funnel, hatch covers on a red deck; the Cod's
  colours, sail, shears, "224", after deck gun, gangway from the park; the sign's look, the "!" of October 2026,
  three-step plinth, night lighting; the bollards and chain along the park's basin edge and on the mole; brick
  paving; two tall white lamp columns and red benches by the sign; the bridge's type and parts.
- **Approximate**: deck and cabin heights and sizes on both ships (the Mather's main deck 7.8 m above the
  waterline, forecastle 10.3 m; the Cod's deck 3 m); 18 hatch covers at 7 m; the sign's place along the edge
  (+-10 m), size (5.5 m wide, 2 m tall) and letter shapes (simple strokes, not the real script); bollard spacing
  (2.6 m); the paved strip's width (15 m) and length; lamps three and four along the edge; the bridge's sizes
  (pylons 7.7 m, beams 18.5 m), its deck (0.25 m above the ground with a ramp each end) and the booth.
- **No reference**: the Mather's dock side; the mole lamps' exact places; anything on the East 9th Street pier
  itself (no railings or bollards were added along the pier's long edges: no photo viewed shows them).
- **Left out on purpose**: the owner's name and diamond painted on the Mather's hull and the mark on its funnel
  (brand marks), flags, the marina's boats, the Cod's propeller memorial and visitor building.

## Matched pairs
- `shots/downtown/lm/harbor_pair1_game.png` with `private/downtown/photos/harbor/pair1.jpg` (the sign): camera
  (-1819.9, 1.55, -819.4) looking at (-1813.6, 1.25, -810.0), 2026-12-04T13:00.
- `shots/downtown/lm/harbor_pair2_game.png` with `private/downtown/photos/harbor/pair2.jpg` (the Mather from
  astern). **Taken with the preview module** `tools/downtown/landmarks/_harbor_preview.gd`, which moves the two
  ships into open water ((-142, -205) for the Mather, (-75, 0) for the Cod): at their real moorings the old map
  boxes (an 18 m brick-pattern box round the Mather, a 12 m box round the Cod) still stand until the bake clears
  the ids in `REPLACES`, and they hide the models. Camera (-2099.7, 12, -1107.7) looking at (-2074.1, 6, -991.7);
  the same view at the real mooring is (-1957.7, 12, -902.7) looking at (-1932.1, 6, -786.7).
Other shots: `harbor_a.png` and `harbor_night.png` (the sign, day and 21:00), `harbor_d.png` (the bridge from the
basin's east side, (-1790, 1.7, -770)), `harbor_g.png` (along the park edge to the bridge), `harbor_p1.png` (the
Mather's bow, preview), `harbor_p4.png` (the Cod, preview), `harbor_walk.png`.

## Known differences and open points
- **Neither ship has been seen at its real mooring without the old box.** After the bake clears 172623124 and
  166174337, check both from the harbour walk (for the Mather: from the mole, about (-1826, 1.7, -742)).
- The Mather's bow has no diagonal red slash and the stern is squarer than the real rounded counter.
- The sign's letters are angular strokes; from a few metres they read "Cleveland!" but it is not the real script.
- The bridge deck stands 0.25 m above the flat ground with a ramp at each end; whether the player walks up it
  was not tested (no walking test was run).
- The Rock Hall behind the sign belongs to another module and was not loaded in these shots.
