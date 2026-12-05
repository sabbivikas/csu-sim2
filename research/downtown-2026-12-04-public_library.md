# Cleveland Public Library: Main Library and Louis Stokes Wing (landmark module `public_library`)

Module: `tools/downtown/landmarks/public_library.gd`. Replaces OSM 387414100 (Main Library, 34.7 m) and 333522117
(Louis Stokes Wing). The Eastman Reading Garden between them is the map's own lawn and is left alone. The
Metzenbaum U.S. Courthouse next door (OSM 122151932) is not touched: it is still the map's plain box.

All sources were opened on 2026-12-05 (`date +%F`; the work began late on the 4th). Photos are saved in
`private/downtown/photos/public_library/` as reference only; nothing from them is in the game.

## Sources opened

Wikimedia Commons, category "Cleveland Public Library Main Library" and "Eastman Reading Garden" (category
listings read through the Commons API), 1280 px thumbnails:

| File (Commons page) | What it shows | Licence |
|---|---|---|
| https://commons.wikimedia.org/wiki/File:Cleveland_Public_Library_(July_2018).jpg | Superior Avenue front square-on from a high window: steps, arched base windows, door between two small framed windows, ten columns, the carved name, parapet, copper roof. Used for all the storey heights. Cards84664, 2018 | CC BY-SA 4.0 |
| https://commons.wikimedia.org/wiki/File:Cleveland_Public_Library_2.jpg | Superior front from the street, oblique, daytime (pair 1). Spamguy, 2006 | CC BY 2.5 |
| https://commons.wikimedia.org/wiki/File:Cleveland_Public_Library.jpg | Superior front and East 3rd side at night from the south-west corner; Stokes drum behind. Ken Lund, 2012 | CC BY-SA 2.0 |
| https://commons.wikimedia.org/wiki/File:Cleveland_Public_Main_Library,_Cleveland,_OH_(28726176088).jpg | From the Mall: Rockwell front (columns) and East 3rd side (pilasters), Stokes drum and corner block behind. Warren LeMay, 2018 | CC0 |
| https://commons.wikimedia.org/wiki/File:Cleveland_Public_Main_Library,_Cleveland,_OH_(28726179948).jpg | From the Mall, further west, courthouse on the right (pair 2). Warren LeMay, 2018 | CC0 |
| https://commons.wikimedia.org/wiki/File:Metzenbaum_Courthouse_and_Cleveland_Public_Library.png | Aerial from the south-west: copper hipped roof round a central court, Stokes oval roof with round plant housings and two white corner blocks. Cards84664, 2022 | CC BY-SA 4.0 |
| https://commons.wikimedia.org/wiki/File:Stokes_wing.jpg | Stokes Wing from Superior: drum between two stone corner blocks, stone portal with "CLEVELAND PUBLIC LIBRARY" and "LOUIS STOKES WING", lattice bays. justinknabb, 2010 | CC BY-SA 2.0 |
| https://commons.wikimedia.org/wiki/File:Cleveland_Public_Library_Louis_Stokes_Wing,_Cleveland,_OH_(28812477797).jpg | From East 6th and Rockwell: north-east corner block, low stone base on Rockwell, drum above. Warren LeMay, 2018 | CC0 |
| https://commons.wikimedia.org/wiki/File:Cleveland_Public_Library_Louis_Stokes_Wing,_Cleveland,_OH_(28812479127).jpg | East 6th side: the tall stone slab with a glass strip between the corner blocks. Warren LeMay, 2018 | CC0 |
| https://commons.wikimedia.org/wiki/File:Cleveland_Public_Library_Louis_Stokes_Wing,_Cleveland,_OH_(28812479577).jpg | Same corner, looking up: slab a little lower than the drum. Warren LeMay, 2018 | CC0 |
| https://commons.wikimedia.org/wiki/File:Cleveland_Public_Library-Stokes_Annex_(28764466331).jpg | From Rockwell and the garden: north-west corner block, drum, low base. Tim Evanson, 2016 | CC BY-SA 2.0 |
| https://commons.wikimedia.org/wiki/File:Cleveland_Public_Library-Stokes_Annex_and_Fifth_Third_Bank_Blding_-_Cleveland_(28223119464).jpg | From the Mall: drum top and roof plant over the Main Library's corner. Tim Evanson, 2016 | CC BY-SA 2.0 |
| https://commons.wikimedia.org/wiki/File:IDG_20260603_172110_452.jpg | Inside the Eastman Reading Garden, June 2026: Main Library east side on the left, Stokes drum coming down to the garden on the right. Standardpizza | CC BY 4.0 |
| https://commons.wikimedia.org/wiki/File:Huntington_Bank_Building,_Cleveland,_OH_(28726176668).jpg | (Fetched for the other landmark; it is 200 Public Square.) Shows the Main Library's East 3rd side at the left edge: pilasters, not columns. Warren LeMay, 2018 | CC0 |

Downloaded but not opened, so not used: `Stokes.jpg`, `Civic_Center_..._27732083407_.jpg`,
`Cleveland_August_2015_21/23...jpg`, `Cleveland_Public_Library_courtyard.jpg`, `Fountain_and_library.jpg`.

Web pages:
- https://en.wikipedia.org/wiki/Louis_Stokes_Wing (CC BY-SA): 49.68 m (163 ft) to the roof, 10 floors, 525 Superior
  Avenue, built 1994 to 1998.
- OpenStreetMap through `tools/downtown/landmarks/osm_parts.py --near -1350,125,70` (ODbL): both footprints, the
  Main Library's height tag 34.7 m, the garden outline.
- A web search summary (pages not opened) gave the Stokes Wing as 10 or 11 storeys, completed 1997 or 1998.

No Google Street View or Google Maps imagery was used.

## What is verified, approximate, no reference

Verified (a photo above shows it):
- Main Library: square block; rusticated base with a round-arched window in every bay and pavilion; centre door up
  steps on Superior between two small framed windows; ten columns between corner pavilions on the Superior and
  Rockwell fronts; flat pilasters on the East 3rd side; two window
  heights behind the columns with a panel between; plain entablature with "THE CLEVELAND PUBLIC LIBRARY" on the
  Superior frieze; parapet with a crest over each pavilion; green copper hipped roof round a central court; a
  flagpole. Height 34.7 m (OSM).
- Stokes Wing: oval drum of dark bronze glass, a bronze band at each floor; lattice bays round the top floor and
  at mid-height; four rough-marble corner blocks one window wide with a smooth blank top; tall stone slab with a
  glass strip on East 6th; low stone base on Rockwell; stone portal on Superior with the two names; two round
  plant housings on the roof. Height 49.7 m (Wikipedia).

Approximate (my estimate from the photos):
- Every storey height of the Main Library, scaled from the July 2018 photo against the 62.5 m front: base to
  11.8 m, columns 12.5 to 26.4 m, cornice 30.3 m, parapet 33.0 m, crests to 34.7 m. Column, window and arch sizes.
- The oval's axes (18 by 28.3 m radii, fitted to the OSM rectangle), corner blocks 10 m square and 30 m high,
  East 6th slab 44.5 m, Rockwell base 13.5 m, portal 14 m wide and 9.6 m high.
- Where each lattice bay sits round the drum, and the east slab's window pattern (drawn as a regular grid).
- Roof court, skylight and plant sizes. The steps' rise (2.2 m). All colours.
- The garden (east) side is drawn like the East 3rd side; the one garden photo is too dark to confirm pilasters.
- The Rockwell frieze is left blank: no photo close enough to read whether it is inscribed.

No reference:
- The foot of the drum on the garden side (drawn as glass to the ground).
- Left out as too fine or not seen clearly: carving, the bronze lamps and statues by the door, balusters,
  basement windows, the areaway on the other three sides, signs on the stair blocks.

## Matched pairs

- Pair 1: `shots/downtown/lm/public_library_pair1_game.png` with `private/downtown/photos/public_library/pair1.jpg`
  (= `Cleveland_Public_Library_2.jpg`). Camera (-1359, 1.7, 205) looking at (-1369, 15, 171), 13:00.
- Pair 2: `shots/downtown/lm/public_library_pair2_game.png` with `private/downtown/photos/public_library/pair2.jpg`
  (= `..._28726179948_.jpg`). Camera (-1507, 1.7, 109) looking at (-1406, 14, 144), 13:00.

Other shots: `public_library_a.png` (aerial from the south-west), `_d.png` (Stokes Wing from Superior at eye
height, camera (-1281, 1.7, 157)), `_e.png` (East 6th and Rockwell corner), `_f.png` (from the Mall), `_h.png`
(garden mouth on Superior), `_n.png` (night, 21:00, from Superior).

## Known differences from the photos

- The base has thin joint lines only, not the deep rustication and keystones of the real one.
- Column capitals are plain blocks; the columns are smooth, not fluted.
- The Stokes stone is the brick shader in a grey-white tone, which reads smoother and whiter than the real
  rough-faced marble; the real corner blocks also have projecting lintel blocks at the top window.
- The red box west of the library in pair 2 is the courthouse as the map draws it, not part of this module.
