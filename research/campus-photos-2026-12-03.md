# Campus building photos, 2026-12-03 (follow-up to campus-photos-2026-12-02.md)

This covers the seven buildings left without a current photo on 2026-12-02. Every photo listed below was
opened and looked at on **2026-12-03**. No image is copied into the project. As in the previous file,
**approximate** means a photo was viewed and a recipe can follow it, but colours (hex values are estimates
from the photo), window counts, storey heights and the walls the photo does not show are estimated. **no
reference** means no usable photo was found, so the building keeps its type recipe. Nothing here is
"verified". Signs, lettering, logos and the people in the photos are left out of any model.

| OSM id | Building | Label (suggested) | Photo source |
|---|---|---|---|
| 116620435 | West Garage | approximate | Mapillary street-level images (E 17th St, E 18th St), Waze venue photo (interior) |
| 137993275 | Central Garage | approximate (ground storey only) | Mapillary (E 21st St), Waze venue photos |
| 363490981 | Prospect Garage | approximate | Waze venue photos (5) |
| 104247603 | Plant Services | no reference (county record only) | none |
| 451583936 | Wallingford Building | no reference (county record only) | none |
| 104247593 | Ceramics and Manufacturing (former Magnet Building) | no reference (county record only) | none |
| 353119811 | Fenn Hall | approximate (archive photos only; unchanged) | none current |

The OSM ids are the ones already used in `data/campus_refs.json`. Centroids worked out from `data/world.json`
(used to check each photo's location): West Garage 41.50275, -81.67994; Central Garage 41.50282, -81.67712;
Prospect Garage 41.50090, -81.67272; Plant Services 41.50602, -81.67212; Magnet 41.50544, -81.67199;
Wallingford 41.50677, -81.67173; Fenn Hall 41.50321, -81.67301.

## Photos found

**West Garage** (OSM 116620435; 1851 E 17th St, between Euclid and Chester; CSU's fall 2014 parking notice says
cars enter it off E 18th St, https://www.csuohio.edu/sites/default/files/CG%20Construction%20fall%202014.pdf).

- Viewed: Mapillary image https://www.mapillary.com/app/?pKey=523158732019890 (by skorasaurus, 1 Dec 2016),
  taken on E 17th St at 41.50266, -81.68032 looking south-east. The garage is on the east side of E 17th, the
  footprint position matches `world.json`.
  Shows the **E 17th St (west) face**: tan/buff brick end piers and a brick stair block (about #c4ad84);
  across the deck levels a large screen of horizontal silver-grey aluminium louvres (about #c9ccd0) hung on
  tall, slightly tilted fin brackets; a dark maroon steel edge beam along the top of the screen (about
  #7a3038); open deck levels behind it with pale precast spandrels (about #b9b2a4); about 4 to 5 levels
  counting the ground storey. At street level a deep flat canopy (dark red-brown fascia) runs over a
  **vehicle entrance on E 17th** with several lanes and gate equipment; green signs hang under the canopy
  (lettering left out). To the south (beyond) a glass curtain-wall building. A second frame of the same
  sequence, looking north to Chester, shows the garage's pale wall at the right edge only.
- Viewed: Mapillary image at 41.50284, -81.67924 on E 18th St (by skorasaurus, 19 Jul 2024), looking west
  across a planted plaza with low tan brick walls. Shows the **east (E 18th) side** mostly hidden by trees:
  the top deck edge with a dark maroon rail on short posts (same colour as the E 17th beam) and a plain
  pale grey box (stair/elevator tower, about #c4c2bb) at the south end.
- Viewed: Waze venue photo https://venue-image.waze.com/thumbs/thumb700_425fc25a-e33d-42dc-a5d7-b1b1ccbeee8a
  (listed on Waze under "West Garage (WG)", 1851 E 17th St). Interior, Level 1: pale concrete beams and square
  columns, a teal column marker band ("LEVEL 1 ROW B", lettering left out), perimeter openings filled partly
  with grey ribbed panels and partly with white-framed grid glazing.
- Not shown: the Chester (north) and south ends; the exact number of levels (CSU says four); how far the
  louvre screen runs along E 17th; the E 18th entrance named in the 2014 notice (it is behind trees).
- Model suggestion: garage recipe with tan brick piers/stair blocks, a silver louvre screen on the E 17th
  face with a maroon top beam, a ground canopy over an entrance on E 17th. Label approximate.

**Central Garage** (OSM 137993275; 1880-1919 E 21st St; three levels, built 1979 per OFCC RFQ 202301514,
https://dam.assets.ohio.gov/image/upload/ofcc.ohio.gov/Project_Opportunities/RFQs/2026/RFQ-202301514-DB.pdf,
which is text only).

- Viewed: Mapillary image https://www.mapillary.com/app/?pKey=896961175747046 (by skorasaurus, 12 Mar 2025)
  on E 21st St at 41.50260, -81.67600, at the garage's **E 21st (east) side**. Shows close up: heavy
  cast-in-place concrete in a warm beige-grey (about #b5a98f), a deep overhanging upper deck on square
  concrete columns, a ground-storey opening with "DO NOT ENTER" signs (an exit lane), and a fenced area
  under the deck with university vans parked behind a low concrete wall and black steel fence. Adjacent
  frames in the sequence show the same deep soffit, drainage pipes and ceiling lights.
- Viewed: Waze venue photos for "Central Garage - Cleveland State University", 1891 E 21st St (venue id
  182387103.1824002102.3625529):
  `thumb700_ab7d10f1-6806-4d7c-93a0-2a17ee2ef8d7` shows two open deck levels of pale board-marked concrete
  (horizontal spandrel bands, round columns, a cantilevered upper slab) beside a pale stone-clad building
  with a curved glass stair/entrance bay, seen from a paved plaza with a bench. The stone-and-glass neighbour
  fits the Student Center, which adjoins the garage, but that is an inference from the Waze tag.
  `thumb700_aa2b25c2-c73e-4b19-8aac-6df8d0731cc4` is an interior deck with a pink and blue patterned mesh
  screen across the openings (tagged to this garage; not otherwise checked).
  `thumb700_ce3ba1c1-...` (a street corner with a 1960s concrete-framed building) and `thumb700_80c459c6-...`
  (a campus sign) do not clearly show the garage and are not used.
  URL form: https://venue-image.waze.com/thumbs/thumb700_<id>
- Not shown: the full street elevations (Chester and E 21st are seen only at ground level or in part); the
  number of openings per level; the roof. CSU's 2014 master plan called it a demolition candidate; the 2026
  RFQ is for restoration, so the structure is current.
- Model suggestion: garage recipe in beige-grey cast concrete with deep horizontal spandrel bands and round
  or square columns, ground storey set back under a deep overhang, an exit opening on E 21st. Label
  approximate.

**Prospect Garage** (OSM 363490981; 2350 Prospect Ave, between E 22nd and E 24th; four levels, 291 spaces; CSU
says traffic enters from Euclid and exits onto Prospect, https://www.csuohio.edu/parking/prospect-parking-garage).

- Viewed: Waze venue photos for "Prospect Garage", 2350 Prospect Ave E (venue id
  182387103.1824067638.749548), five photos, all showing the garage's own blade sign ("CSU Prospect Garage",
  lettering left out), which identifies it:
  `thumb700_0a9db15a-7421-4cf2-a719-c645cb3e8eff`, `thumb700_0d4bc1ca-d1ba-4724-8714-534207245d82`,
  `thumb700_77167d82-fd4d-4035-95ea-32919471514c`, `thumb700_e0f9be35-a4a9-4381-b6d6-cce230bce3c4`,
  `thumb700_e59b1bb4-7265-4d31-9270-e1bdaf93658c` (URL form https://venue-image.waze.com/thumbs/thumb700_<id>).
- Shows: a corner tower about 5 storeys tall in **tan/buff brick** (about #c9a865) with small punched windows
  and a vertical strip of glazing; a red-brown brick base about one storey high (about #8b4a3c); a block of
  smooth grey panels (about #a7a9a6) with large square windows next to the tower; the parking decks along the
  side with pale grey-beige precast spandrels (about #c4bdae), square columns, open bays and red-painted
  pipes inside; white metal louvred sunshade canopies on tie rods over the pedestrian doors; a
  **vehicle entrance/exit lane** along the side of the building with gate arms and yellow pay stations,
  planted with grasses; a dark green blade sign on the tower. The street in front has a yellow centre line;
  a red brick multi-storey building stands across the drive (probably Euclid Commons) and an older
  multi-storey brick building with a cornice is down the street.
- Not shown: which street the photos face (probably Prospect, the exit side, but not confirmed); the
  Euclid-side entrance; the far walls; the roof.
- Model suggestion: garage recipe with a tan brick stair tower at one corner over a red brick base, grey panel
  block beside it, precast deck spandrels, white louvred door canopies, a gated lane on the longest wall.
  Label approximate.

## No photo found

**Plant Services** (OSM 104247603; 1802 E 25th St). No photo found. Cuyahoga County MyPlace record (parcel
102-33-012, viewed 2026-12-03, https://myplace.cuyahogacounty.gov/, address search "1802 E 25"): built 1925,
**5 storeys**, brick exterior walls, fire-resistant frame, flat composition roof, 133,395 sq ft usable area; no
building photo (the county shows no sketch for commercial buildings). `world.json` gives it 17.2 m, which is
low for 5 storeys; the height is not changed here. Label: no reference (county facts only).

**Ceramics and Manufacturing, former Magnet Building** (OSM 104247593; 1768 E 25th St). No photo found. CSU's
studio page https://artsandsciences.csuohio.edu/art/sculpture-and-ceramics-studios shows only an interior
(glaze test tiles by room 111B "Clay Mixing"). County record (parcel 102-33-011): built 1930, **3 storeys**,
brick exterior, reinforced concrete frame, flat roof, 63,570 sq ft. Label: no reference (county facts only).

**Wallingford Building** (OSM 451583936; 2504 Payne Ave). No photo found. County record (parcel 102-33-003):
built 1945, **1 storey**, brick and block walls, flat roof, 8,910 sq ft. `world.json` gives it 13.5 m, which is
far too tall for one storey; not changed here. A Mapillary image on Payne Ave at 41.50712, -81.67174
(skorasaurus, 13 Jan 2017) looking west shows a low arched-roof shed at the left edge, but it cannot be tied to
this building, so it is not used. Label: no reference.

**Fenn Hall** (OSM 353119811; 1960 E 24th St). No current exterior photo found. Its east face is on the
pedestrian section of E 24th, which has no Mapillary coverage; its north side is joined to Washkewicz Hall.
Viewed and not used: ArchDaily's Washkewicz Hall photos (https://www.archdaily.com/941107, photos by Brian
Hart, e.g. `2014_10051_000_N21.jpg`, `_N17.jpg`), which show Washkewicz Hall on Chester with Fenn Tower and
Rhodes Tower behind, not Fenn Hall's walls; the Cleveland Magazine article
https://clevelandmagazine.com/articles/csu-to-give-fenn-tower-and-fenn-hall-a-100m-glow-up/ (Euclid Avenue
photo of Fenn Tower and the Science and Research Center, plus a rendering of the future Biomedical Discovery
Complex, which is a design, not the building); a Mapillary image at the E 24th spur off Euclid (kbiddle,
2 Oct 2017), which shows Fenn Tower's base, not Fenn Hall. csuohio.edu/fh-renovation still answers 403. Keep the
2026-12-02 entry (approximate, from 1959-62 archive photos).

## Where else was searched (nothing usable)

- CSU parking pages: central-garage and prospect-parking-garage only show pay-station close-ups (`Entry
  Lane.jpg`, `Exit PIL.jpg`, card readers); west-garage answers 403; parking-maps has map images only.
- CSU 2014 Campus Master Plan Parts 1 and 2 (PDFs on csuohio.edu): 3D massing diagrams and a few campus
  photos, none of these seven buildings.
- Wikimedia Commons geosearch (150 m around each centroid) and Openverse (Flickr and Commons) text searches:
  nothing of these buildings (East 17th Street photos are of a terra-cotta building close up; East 25th
  Street photos are houses; the Distillata aerial looks away from campus). The Commons search API then
  rate-limited.
- Flickr site search (results page does not list real search results without its API); Cleveland Memory
  neighbourhood survey (historic, API did not answer); news sites (no garage exterior photos).
- Waze place search found no venue entries with photos for Fenn Hall, Plant Services, Wallingford or Magnet.
