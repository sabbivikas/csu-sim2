# Landmark research notes

Reference only: no photo is imported or shipped. Each entry lists what was actually viewed and what is inferred.

## Fenn Tower (OSM way 353119792)

Footprint: 4-point quad, about 33 m (E-W) x 58 m (N-S), turned ~8.5 deg. Local x 240.7..274.0, z -16.0..41.7.
Height: 81.1 m (OSM `height`). Built 1929-30 as the National Town and Country Club, Art Deco, NRHP listed
(per the Wikimedia Commons category infobox).

Photos viewed (Wikimedia Commons, Category:Fenn Tower):
- `Fenn_Tower.jpg` — distant view over trees. Shows: slab tower on a much lower, wider podium; the top steps in
  to a narrower crown with a darker window band; uniform buff colour.
- `FennTCSU.jpg` — steep view up from the street corner. Shows: buff / tan brick throughout; paler stone on the
  bottom two storeys; continuous vertical piers with windows stacked in recessed strips between them (about 5
  strips on the narrow face, about 7 on the wide face); the outer bays stop a few storeys short of the top,
  giving a stepped shoulder; a decorated parapet band at the crown; a podium of about 6 storeys with taller
  windows on its second level; a tall entrance opening at the base of the narrow face.
- `FennCSUCLE.jpg` — view across the intersection. Shows: the same massing from further back; podium about a
  quarter of the total height; windows read as dark blue-grey; tower shoulder setbacks on both visible faces.

Inferred, no photo confirms it:
- Which end of the footprint the tower stands on (assumed the south, Euclid Avenue end, with the podium wing
  running north).
- Tower plan dimensions (assumed about 30 m x 24 m), podium height (about 22 m), setback depths.
- The north and east faces: not seen in any photo.

Palette read from the photos (sunlit patches, by eye): brick ~#b79f7c, stone base ~#cdbfa3, glass ~#2a3038.

## Rhodes Tower (OSM way 285558413, `building:part`)

Not a separate building in the baked data: it stands inside the Michael Schwartz Library footprint (way 353119402).
Outline from OSM: near-square with notched corners, about 35.5 m x 36 m overall, faces about 27 m wide, turned
~8.3 deg. Local centre x -27.0, z -76.45. Height 110.6 m (OSM `height`). Brutalist, opened 1971, NRHP listed
(per the Wikimedia Commons category infobox).

Photos viewed (Wikimedia Commons, Category:Rhodes Tower):
- `CLERHODES.jpg` — distant, overcast. Shows: pale warm-grey concrete; about 11 columns of small slot windows; a
  dark band of openings just under a solid crown; green "CSU" letters at the right of the crown; a dark recessed
  level on columns where the shaft meets the podium; a mast on the roof.
- `Rhodes_Tower.jpg` — from the plaza, against the sun. Shows: "CSU" on two adjacent faces; the library podium in
  front as a heavy concrete block with a deep overhanging roof slab, tall fins and dark recessed glass below.
- `RhodesTower.jpg` — from below a concrete walkway. Shows: broad vertical fins running the full height with narrow
  slots between; a blank concrete band at the bottom of the shaft; a recessed level beneath it.
- `RhodesTowerBottomUp.JPG` — straight up one face. Shows: 11 slots, each with one small dark window per storey;
  the bottom several storeys of the shaft are blank concrete.
- `CSU_Rhodes_Tower.jpg` — seen only as a small thumbnail on the category page; not used.

Inferred, no photo confirms it: storey count of the slot zone (16), the heights of the blank band and recessed
level, whether "CSU" is on all four faces (two confirmed), the rooftop plant.

Palette (by eye): concrete ~#ccc4b5, slot shadow ~#8f8a80, sign green ~#056b57.

The library podium itself is not modelled yet; it is the extruded footprint with a concrete style.

## Michael Schwartz Library podium (OSM way 353119402)

Photo viewed: `Rhodes_Tower.jpg` (Commons, Category:Rhodes Tower), which shows one corner of the podium: a heavy
concrete block with a deep overhanging roof slab, tall vertical fins with tall windows between them, brown-grey
panels on the side wall, and dark recessed glass at ground level.

Inferred: everything away from that corner (the same treatment is repeated on every wall of the footprint), the
ground-level height (4.6 m), the fin spacing (3.4 m) and the overhang (2.2 m).

## Student Center (OSM way 353119400)

Photo viewed: `Cleveland State University, Cleveland, OH (27420355137).jpg` (Commons). It shows a pale stone-panel
building with a large green-tinted glass curtain wall, small punched windows beside it, a thin projecting roof edge
and Rhodes Tower behind. The file is not labelled as the Student Center; that identification is inferred from where
Rhodes Tower sits in the frame. The Commons media search for the Student Center did not load its results.

Inferred: which walls are glass (long walls get a curtain wall over about 60% of their length, the faceted curve is
all glass), the height (16.5 m against 15.9 m from the mapped four levels), all colours away from that one view.

## Berkman Hall / Main Classroom Building (OSM way 353119401)

Photo viewed: `CSU Main Class Room building.JPG` (Commons). Shows a bowed, green-tinted glass front about five
storeys high with white bands at each floor and a projecting sunshade at the roof, flanked by beige precast walls
with punched windows, facing a lawn.

Inferred: which wall carries the glass bow (placed on the longest west-facing wall, toward the plaza), its length
(46 m) and depth (3 m), and the whole of the other walls. The rooftop plant visible in the photo is not modelled.

## Wolstein Center (OSM way 53639570)

Photo viewed: `Wolstein_Center_Entrance.jpg` (Commons). Shows a curved drum clad in ribbed light-grey metal with
green "WOLSTEIN CENTER" lettering, a sloped glass band beneath it, a glazed entrance behind round concrete columns,
and a brown brick cylindrical stair tower beside it. `Wolstein Center Charge 2024.jpg` and the interior photo were
not viewed.

Inferred: the height (not mapped; 22 m is an estimate), that the drum treatment runs round the whole footprint
including the east wing. Not modelled: the lettering, the slope of the glass band, the brown brick stair towers.

## The other named campus buildings (tools/blender/campus_batch.py)

Built by recipe from each baked footprint and mapped height, all in one model (`models/campus-buildings.glb`).

Photo viewed, one each, on Wikimedia Commons (the recipe and colours follow the photo; walls not in the photo
repeat the same treatment):
- Law Library / Law Building — `Cleveland Marshall College of Law.JPG`: brown brick with wide dark windows, a pale
  stone entrance front with square piers, a glazed bridge and a round drum above. Modelled: brick with wide windows
  and stone base and cornice. Not modelled: the stone entrance front, bridge and drum.
- Music & Communication — `CSU Music Communication Building.JPG`: pale concrete with thin dark horizontal window
  bands, a round concrete stair tower, white pyramid skylights. Modelled: the banded walls only.
- Science & Research Center — `CSU Science and Research Center.JPG`: mostly hidden by trees and a sculpture; a
  pale beige block with a continuous dark window band. Modelled: banded walls.
- Levin College — `Maxine Goodman Levin College Of Urban Affairs.JPG`: blue reflective curtain wall on a pale
  stone base. Modelled as that.
- Monte Ahuja College of Business — `Nance College Of Business Administration1.JPG`: curved blue reflective curtain
  wall, with a plain beige block rising behind. The model follows the mapped outline and includes a setback pale upper block. Its dimensions are inferred.
- Mather Mansion — `University Hall, Cleveland State University.jpg`: dark red brick, three storeys, stone-framed
  windows and bay windows, stone cornice, dark hipped roof, tall chimneys. The model includes projecting stone-framed bays. Bay dimensions and chimney positions are inferred.

No photo viewed — styled from the building's type and mapped data only, so colours and window patterns are
unverified: Washkewicz Hall, Campus International
School, Magnet Innovation Center, Fenn Hall, Parker Hannifin Administration Center, CSU Police Department, Plant
Services, Wallingford Building, Euclid Commons, The Langston, The Edge, and the Central, East, West, South and
Prospect garages (open decks with spandrel bands and columns).

Still plain extruded footprints: four unnamed campus buildings, and everything off campus.

## Class buildings (Dec 2) — models/class-buildings.glb, tools/blender/class_buildings.py
Photos were opened and looked at for four buildings; "seen" below means seen in one of them.
- Center for Innovation in Medical Professions (College of Health), 2112 Euclid, 2015. Seen: 3 storeys, flat roof,
  pale cream panelled boxes, recessed ground-floor glass strip, tall narrow slot windows, a full-height glass corner
  entrance under a thin far-projecting metal roof, a vertical amber panel beside it, a first-floor canopy. Read: at
  Euclid and East 22nd. Guessed: that the glass corner is the footprint's north-east one.
  Photos: pcparch.com (project page, "cleveland-state-university-corner-street.jpg"); csuohio.edu ".../im-ext.jpg".
- Middough Building (Theater Arts), 1901 East 13th, 1912 (Knox & Elliot, read). Seen: 5 storeys, long block about
  8 bays, white glazed terra cotta with ornamented piers and a modest parapet, dark shopfront glass on a dark base,
  groups of narrow windows on floor 2, wide dark-framed multi-pane industrial windows on floors 3 to 5, a plainer
  second face. Guessed: that the ornate face is the East 13th (west) side; the south and east walls.
  Photos: artsandsciences.csuohio.edu "_dsc0848_2_0.jpg" and "14541998604_3ca4f4ce96_k-1.jpg"; freshwatercleveland.com
  "Middough_Building.jpg".
- Idea Center (Film & Media Arts), 1375 Euclid, 1912-13 (Walker & Weeks, read). Seen, Euclid front only: 6 storeys,
  white terra cotta, shopfront glass between cream piers, five wide near-square dark windows on each of five upper
  floors, a projecting cornice with dentils. The full-front photo predates the renovation. Not seen: sides and back
  (left as plain walls). Photos: clevelandhistorical.org "ae405b6b160e613b61acc27c52382949.jpg"; ideastream.org
  directions page.
- Julka Hall, 2485 Euclid, 2010 (NBBJ, read). Seen: 3 storeys, flat cream fibre-cement panels, some volumes warm
  yellow-tan, dark grey metal and a small rust-brown area, tall narrow dark slot windows at uneven spacing, a mostly
  continuous ground-floor glass strip, a glass stair tower rising above the roof at one corner, dark metal canopies,
  a large blue glass box on the courtyard side under a thin overhanging roof. Guessed: which walls are tan, grey or
  rust; the stair tower at the south-east corner; the blue glass on the long north wall.
  Photos: smbhinc.com "Cleveland-State-University-Julka-Hall.jpg"; engagecsu.com/visit; claddingcorp.com (two).
- 1768 East 25th (Ceramics and Manufacturing; "Magnet Building", 1928 / 1994 in CSU's inventory, read): NO street
  photo found, so no new model was made. It keeps the generic red-brick recipe in campus-buildings.glb, which is
  unverified. A 2023 report said it was due for demolition for an arena; whether it still stands is unconfirmed.


## Exterior reference updates

The Student Center model follows the mapped footprint. The Euclid Avenue entrance, projecting facade, window bands and street number follow Figure 4.1 of the university master plan. The architects describe three levels with the dining and student government spaces on level two. Door bay dimensions, window spacing and canopy depth are estimates. [CSU master plan](https://www.csuohio.edu/sites/default/files/Master%20Plan%20-%20Part%202%20Final.pdf) · [Architects’ description](https://www.gwathmey-siegel.com/2007/07/cleveland-state-university-announces-plans-for-a-new-student-center/)

The Recreation Center materials and raised glass volume follow the contractor’s exterior photograph. The tower placement and height are estimates. [Dunlop and Johnston project portfolio](https://www.dunlopandjohnston.com/wp-content/uploads/2020/04/Dunlop-and-Johnston-Project-Portfolio-snapshot-2020.pdf#page=40)

Mather Mansion’s projecting windows and the pale sections behind Ahuja Hall’s curved glass frontage are documented in archival descriptions and CSU’s photographic campus tour. [Mather Mansion](https://case.edu/ech/articles/s/samuel-mather-mansion) · [CSU campus tour](https://www.csuohio.edu/sites/default/files/180217_SelfGuidedTourUpdate_R5.pdf#page=7)

## Rhodes Tower lettering re-check (3 Dec 2026)
Viewed again in this session: Commons `File:Rhodes_Tower.jpg` (Eli Pousson, Flickr, taken 11 Jun 2014) and the Commons category infobox photo: green "CSU" letters near the right end of the crown on two adjacent faces. Built as plain modelled letters (`tools/blender/rhodes_tower.py`), on all four faces as in the three.js game. No photo newer than 2014 was found in this session, so whether the letters are there today is not confirmed.
