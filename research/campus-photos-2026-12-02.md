# Campus building photos, 2026-12-02 (the 15 "type" buildings in tools/blender/campus_batch.py)

Each image below was downloaded to a temporary folder and looked at this session. No image is copied into the
project. Labels: **approximate** = a photo of the building was viewed and the recipe follows it, but colours,
window counts, storey heights and the walls the photo does not show are estimated; **no reference** = no photo of
the building was found, so it keeps its building-type recipe. Nothing here is "verified". Signs, lettering and
logos seen in the photos are left out of the models. The same data is in `data/campus_refs.json`.

Heights and footprints are unchanged (from `data/world.json`). The recipes are in `tools/blender/campus_batch.py`.

| OSM id | Building | Label |
|---|---|---|
| 387414102 | The Edge | approximate |
| 5406168 | The Langston (9 parts) | approximate |
| 353120409 | Euclid Commons | approximate |
| 443870878 | Campus International School | approximate |
| 53639569 | South Garage | approximate |
| 120933098 | East Garage | approximate |
| 353119165 | CSU Police Department (Campus Safety Building) | approximate |
| 510784003 | Parker Hannifin Administration Center | approximate |
| 353119811 | Fenn Hall | approximate (archive photos only) |
| 104247593 | Ceramics and Manufacturing (former Magnet Building) | no reference |
| 104247603 | Plant Services | no reference |
| 451583936 | Wallingford Building | no reference |
| 137993275 | Central Garage | no reference |
| 116620435 | West Garage | no reference |
| 363490981 | Prospect Garage | no reference |

## Photos found

**The Edge** (1750 Euclid Ave). Source: https://claycorp.com/project/the-edge-at-cleveland-state-university
(contractor's page; exterior photo `the-edge-at-csu-new-2.jpg`; the other photos there are interiors and a
courtyard). Also viewed: freshwatercleveland.com/breaking-ground/TheEdge072417.aspx (interior lounge only).
Shows: the Euclid front and one end, 11 storeys; red-orange brick with punched windows, single and paired, in a
regular grid; a two-storey pale precast base with large shopfront glazing; a dark grey third storey with windows;
a grey metal-panel stair/corner tower at the west end; the old Euclid storefront building next door.
Not shown: the rear and the far side; exact window count per floor; the roof. Model: precast base, dark band,
brick shaft with uniform single windows (the paired windows and the metal corner tower are not modelled).

**The Langston** (2303 Chester Ave). Source: https://www.csoinc.net/projects/the-langston/ (architect's page,
photos `01_Langston.jpg` to `06_Langston.jpg`, the last one a rendering), and
https://www.freshwatercleveland.com/breaking-ground/thelangston120612.aspx (rendering, not used).
Shows: 4-5 storey blocks on Chester with a red brick ground storey and some full-height brick blocks, upper walls
in vertical blocks of cream, tan and light blue siding, white-framed windows, balconies; inside the site, 3-4
storey rows with gables and dark shingle roofs over a brick base; shops on the corner.
Not shown: which of the 9 OSM parts are the gabled rows and which the flat-roofed Chester blocks; the inner
walls; exact heights. Model: all 9 parts use the same siding recipe with flat roofs (gables, balconies and
shopfronts not modelled).

**Euclid Commons** (2400-2500 Euclid Ave). Source: https://wmf-inc.com/?p=1029 ("CSU Euclid Avenue Mixed-Use",
WMF; photos `CSU-Euclid-Commons-Housing_...jpg`, `Euclid-Commons-B_2.jpg`, `CSU_DORM4_008.jpg`; the CSU
Welcome Center interior from https://wmf-inc.com/?p=1023 was also viewed). The second photo shows the name over an
archway, which identifies the building.
Shows: four storeys; a red brick ground storey (and some brick blocks); upper walls in vertical blocks of
blue-grey, cream, tan and white siding; white-framed punched windows; a two-storey archway through the Euclid
front; a courtyard with cream siding over brick and Fenn Tower behind.
Not shown: the back walls on Prospect; how the colours run round the whole 43-point outline. Model: siding
recipe with a colour cycle; the archway is not cut.

**Campus International School** (2160 Payne Ave, Perkins+Will with ThenDesign). Source:
https://www.architectmagazine.com/?p=198934 (photos `campusinternational-01`, `-05` to `-10`; three are
exteriors). Also listed: educationsnapshots.com/projects/4074 (not needed).
Shows: four storeys; walls of silver ribbed metal panels; a fully glazed, slightly recessed ground storey; upper
windows in dark grey framed groups, staggered between solid panels; thin pale bands at the floor lines; some
glazed corners and a wood-coloured vertical accent.
Not shown: all four walls in full; exact window groupings. Model: silver walls, glazed ground storey, white floor
bands, dark-framed windows with every third bay left solid (the glazed corners and wood accent not modelled).

**South Garage** (2101 E 21st St). Source:
https://www.osborn-eng.com/OsbornEng/Project/parking-structures/south-parking-garage (engineer's page, two photos
loaded from `/DownloadData.ashx?ID=18710` and `ID=18711`). The page text names it as CSU's South Parking Garage
serving the Wolstein Center, with 90 kW of solar panels on the roof.
Shows: red brick corner piers and top band; the deck levels faced with vertical silver screen panels; a green
glazed bay by a corner; a glazed ground storey with pale concrete columns; a solar-panel canopy on white steel
frames above the roof; a glass stair tower.
Not shown: the rear walls; the canopy's support layout. Model: brick piers and bands, silver screens, glazed
ground storey, a green bay on the longest wall, a flat solar canopy on posts 2.6 m above the roof (the canopy
rises above the mapped height; the glass stair tower and the university sign are not modelled).

**East Garage** (2506 Chester Ave). Source:
https://barberhoffman.com/project/cleveland-state-university-east-parking-garage/ (engineer's page, photos
`CSU-East-Garage-4`, `CSU-East-Garage_cropped`, `CSU-East-Garage-2`).
Shows: open deck levels with pale concrete spandrel bands; red brick end blocks; a glass stair tower with a white
cap; about 4-5 levels.
Not shown: the far walls; which wall faces Chester in the model's terms. Model: the garage recipe in precast,
brick blocks at the corners of the long walls, a glass stair tower on the longest wall (position estimated;
the sign is left out).

**CSU Police Department / Campus Safety Building** (1840 Chester Ave). Source:
https://www.thebluebook.com/iProView/1017929/sterling-professional-group/general-contractors/construction-projects/cleveland-state-s-campus-safety-building-189291/
(contractor's page; one exterior photo, the rest interiors).
Shows: an older tan brick building with few small windows, a blue-painted wall section, a two-storey glazed
entrance volume with a sloping top, brick planters; a darker brick building behind.
Not shown: the other walls; which wall the entrance is on; the building's height. Model: tan brick with small
punched windows, a blue panel and a glazed box on the longest wall (wall choice estimated; the "POLICE"
lettering is left out).

**Parker Hannifin Administration Center** (2300 Euclid Ave, built 2007). Source: CSU Perspective magazine,
Fall/Winter 2007, page 27, https://issuu.com/csuperspective/docs/fallwinter2007/29 (page image
`page_29_social_preview.jpg`, photo captioned "Parker Hannifin Administration Center (C)").
Shows: three storeys of red brick with white/pale stone base, string courses and cornice; white-framed punched
windows, some paired; a glazed bay with white mullions at a corner.
Not shown: the other walls; the photo is small, so the window count is estimated. Model: punched red brick with
stone base, string courses and cornice, and a glazed bay on the longest wall (position estimated).

**Fenn Hall** (1960 E 24th St; the 1924 Ohio Motors building, Stilwell Hall from 1959). Source:
https://clevelandhistorical.org/items/show/529 (archive photos: "Stilwell Hall - Entranceway", about 1959, and
an aerial view of the Fenn campus, early 1960s). The CSU page csuohio.edu/fh-renovation still answers 403.
Also viewed and **not** used: the photo on https://neo-trans.blog/?p=58709 (Euclid Avenue with Fenn Tower; the
building at its left fronts Euclid, so by the OSM footprints it is the Science & Research Center, not Fenn Hall)
and the Biomedical Discovery Complex rendering on the same page (a future design); archdaily.com/941107 site plan
(confirms Fenn Hall's position south of Washkewicz Hall, no exterior photo).
Shows: a large pale block of about four storeys along E 24th with rows of regular framed windows and a rooftop
penthouse (aerial); a stone-clad entrance under a flat canopy (entrance photo).
Not shown: the building today (CSU says the east facade has a failing stone skin and is to be re-clad); colours;
the other walls. Model: pale stone walls with wide punched windows, 4 storeys. Label approximate, but from
60-year-old photos: replace when a current photo is found.

## No photo found

Searched: Wikimedia Commons (category Cleveland State University, text search and a geosearch around each
footprint, which stopped part-way on rate limits), CSU parking and building pages (no images), contractor and
engineer pages, news sites. LoopNet property records for 1768 and 1802 E 25th St refused automated access (403).

- **Former Magnet Building** (1768 E 25th St): CSU's building-address list now calls building "CM" **Ceramics and
  Manufacturing**; the April 2024 inventory still says Magnet Building, built 1928. No photo found.
- **Plant Services** (1802 E 25th St, built 1925): no photo found.
- **Wallingford Building** (2504 Payne Ave): no photo found.
- **Central Garage** (1880 E 21st St; three levels, built 1979 per an OFCC renovation RFQ): no photo found (the
  RFQ PDF could not be rendered here).
- **West Garage** (1851 E 17th St): no photo found; its CSU page answered 403.
- **Prospect Garage** (2350 Prospect Ave; four levels, 291 spaces): no photo found.

These keep their 'type' recipes in `campus_batch.py`.
