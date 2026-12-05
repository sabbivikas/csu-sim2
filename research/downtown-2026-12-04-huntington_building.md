# The Centennial, 925 Euclid Avenue (the former Huntington / Union Trust Building): landmark module `huntington_building`

Module: `tools/downtown/landmarks/huntington_building.gd`. `REPLACES` is empty: the building is inside the old
campus map (OSM 4682394, "Huntington Bank Building", a plain box 88.0 m high) and that box cannot be removed. The
model encloses it: ground-storey wall 0.3 m outside the old footprint, everything above the columns 1.6 m outside
it, roof at 88.4 m. So the model is about 1.6 m fatter on every side than the real building.

All sources were opened on 2026-12-05 (`date +%F`; the work began late on the 4th). Photos are saved in
`private/downtown/photos/huntington_building/` as reference only; nothing from them is in the game.

## Name and state now

- Built 1921 to 1924 as the Union Trust Building (Graham, Anderson, Probst & White); later the Union Commerce
  Building, the Huntington Building, The 925 Building. 21 floors, roof 88.09 m (289 ft).
  Source: https://en.wikipedia.org/wiki/The_Centennial_(Cleveland) (CC BY-SA).
- Current name: **The Centennial** (the owner, Millennia Companies, renamed it in November 2018; Wikipedia's
  article carries that title). The receiver's sale material calls it the 925 Euclid Avenue building (search
  result only, page not opened).
- State: the planned conversion never started. Huntington Bank left its last branch there on 1 December 2023
  (Wikipedia). Cleveland Magazine, 2 September 2026
  (https://clevelandmagazine.com/articles/former-union-trust-building-heads-to-auction/): the owner, HH Cleveland
  Huntington L.P. (Millennia), is in foreclosure brought by Deutsche Bank; a court-appointed receiver runs a
  court-monitored sale; stalking-horse deadline 15 September, bids due 24 October, auction if needed 3 November
  2026. **I found no report of the result**, and no source I opened says outright whether anyone still occupies
  the building.
- What the model shows: doors shut, friezes blank (the 2024 photo shows no letters where "HUNTINGTON BUILDING"
  stood in 2009), the corner sign box with blank faces, and three small plain-text lines over the middle Euclid
  door: "THE CENTENNIAL", "925 EUCLID AVENUE", "CLOSED". These are the game's own labels, not copies of real
  signs: I saw no photo of any sign with the new name on the building. No bank name or logo anywhere.

## Sources opened

Wikimedia Commons (found by search; there is no category I could list), 1280 px thumbnails:

| File (Commons page) | What it shows | Licence |
|---|---|---|
| https://commons.wikimedia.org/wiki/File:925_Building_Cleveland_(June_2024).jpg | Whole building from the Euclid and East 9th corner, 22 June 2024 (pair 1): both colonnades, corner pier with the brown sign box, belt above the 4th floor, shaft, top storeys, cornice, mast; friezes blank. Geowizical | CC BY-SA 4.0 |
| https://commons.wikimedia.org/wiki/File:Union_Trust_Building,_Cleveland,_OH_(27420310167).jpg | Euclid colonnade from the street, 2018 (pair 2): Ionic columns, three bronze door frames, bank signs of the time. Warren LeMay | CC0 |
| https://commons.wikimedia.org/wiki/File:Huntington_Building.jpg | East 9th colonnade at night, 2009: "HUNTINGTON BUILDING" letters on the frieze (gone by 2024), two bronze doors. Ryan | CC BY 2.0 |
| https://commons.wikimedia.org/wiki/File:Facade_-_925_Euclid_(43224241085).jpg | Looking up along the Euclid columns: capitals, entablature, shaft. Tim Evanson, 2018 | CC BY-SA 2.0 |
| https://commons.wikimedia.org/wiki/File:NW_corner_facade_-_Union_Trust_Building_(46053322842).jpg | Shaft and top from below: paired windows, belt, two-storey top windows between piers, cornice. Tim Evanson, 2018 | CC BY-SA 2.0 |
| https://commons.wikimedia.org/wiki/File:N_corner_main_building_-_Union_Trust_Building_(46103418621).jpg | Chester end from below: same shaft and top; flat piers at the base. Tim Evanson, 2018 | CC BY-SA 2.0 |
| https://commons.wikimedia.org/wiki/File:Break_between_buildings_-_Union_Trust_Building_(32232050578).jpg | Chester Avenue base: flat pilasters, canopies, the alley passage. Tim Evanson, 2018 | CC BY-SA 2.0 |
| https://commons.wikimedia.org/wiki/File:NE_employee_building_facade_-_Union_Trust_Building_(46103497811).jpg | The separate six-storey annex east of the alley (not modelled; it is outside OSM 4682394). Tim Evanson, 2018 | CC BY-SA 2.0 |
| https://commons.wikimedia.org/wiki/File:925_Building_first_floor_plan_(44122574991).jpg | 1924 first-floor plan: the L-shaped plan with Chester, East 9th and Euclid fronts; it matches the OSM outline side for side. Tim Evanson upload | CC BY-SA 2.0 |
| https://commons.wikimedia.org/wiki/File:Huntington_Bank_Building,_Cleveland,_OH_(28726176668).jpg | Wrong building (200 Public Square). Not used here. | CC0 |

Downloaded but not opened, so not used: `Huntington_Bank_Building_..._27732086677_.jpg` (also 200 Public Square by
its caption), `916_Chester_entrance_...jpg`, `Entrance_01_-_925_Euclid_...jpg`, `NE_facade_01_...jpg`.

Other: OpenStreetMap through `tools/downtown/landmarks/osm_parts.py 4682394` (ODbL): the footprint ring and the old
box's height. Web searches (result summaries only) pointed to the Cleveland Magazine article and to NEOtrans,
News 5 Cleveland and CoStar pieces that I did not open.

No Google Street View or Google Maps imagery was used.

## What is verified, approximate, no reference

Verified (a source above shows it):
- Plan shape and the three street fronts (1924 plan against OSM). Height and storey count (Wikipedia).
- Giant fluted Ionic columns on Euclid (eight) and along East 9th, between one-bay corner piers, under a deep plain
  entablature; flat pilasters on Chester.
- One storey above the entablature closed by an ornamental belt; a plain shaft of paired windows; a second belt;
  two-storey windows between piers; heavy cornice; a mast at the Euclid corner.
- Bronze door frames between the columns (three on Euclid in 2018, two on East 9th in 2009). Brown sign box on the
  corner pier. Friezes blank in June 2024.

Approximate (my estimate from the photos):
- All heights below the roof: columns to 14.6 m, cornice of the base 18.6 m, belt 22.5 m, belt under the top
  storeys 76.4 m, top windows to 85.6 m.
- Bay width 4.2 m, from eight columns on the 46 m Euclid front; the East 9th count (sixteen) follows from it and
  was not counted on a photo. Column 1.4 m across; capitals and bases are plain blocks; columns are not fluted.
- Windows are an even grid (two per bay) where the real ones are in pairs; the corner piers are blank where the
  real ones have a window column.
- Which East 9th bays hold the doors. All colours (limestone drawn as 0xb4aea1).

No reference:
- The east (rear) walls: drawn like the street fronts. The real building has light courts above the banking
  halls, but the old 88 m box fills the whole footprint, so they could not be shown anyway.
- The roof (flat grey).

## Matched pairs

- Pair 1: `shots/downtown/lm/huntington_building_pair1_game.png` with
  `private/downtown/photos/huntington_building/pair1.jpg` (= `925_Building_Cleveland_June_2024_.jpg`).
  Camera (-975, 1.7, 272) looking at (-950, 30, 222), 13:00. The photo is a tall wide-angle frame; the game shot
  cuts the top off at the same standpoint.
- Pair 2: `shots/downtown/lm/huntington_building_pair2_game.png` with
  `private/downtown/photos/huntington_building/pair2.jpg` (= `Union_Trust_Building_..._27420310167_.jpg`).
  Camera (-952, 1.7, 258) looking at (-928, 8.5, 228), 13:00.

Other shots: `huntington_building_c.png` (Euclid front square-on at eye height), `_b.png` (from Euclid one block
east, camera (-812, 1.7, 219)), `_d.png` (Chester and East 9th corner), `_e.png` (aerial from the north-east),
`_far.png` (skyline from the south-west), `_n.png` (night, 21:00, corner view).

## Known problems

- At night about four windows in ten are lit, as on every building: the facade shader has no way to mark a
  building dark, so a closed building looks occupied (`huntington_building_n.png`).
- From two blocks east on Euclid (camera (-715, 1.7, 196)) the map's own buildings on the north side of Euclid
  hide all but a sliver of it; `_b.png` is from one block east instead.
- In sunlight the stone reads creamier than the grey-buff of the 2024 photo.
- Fattened by 1.6 m a side (see top), so the columns stand about 1.6 m further into the pavement than the real ones.
