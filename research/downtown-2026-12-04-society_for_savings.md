# Society for Savings Building (landmark `society_for_savings`)

Module: `tools/downtown/landmarks/society_for_savings.gd`. Replaces OSM way 150720144. 744 triangles. An optional
third module, done as a simple faithful massing in the time left after Key Tower and 200 Public Square. Photos used
for comparison are in `private/downtown/photos/society_for_savings/` (not in git). Nothing from any photo is in the
game; there is no text or sign on the model. No Google Street View or Google Maps imagery was used.

Viewed 2026-12-05 (just after midnight).

**Not yet in `tools/downtown/landmarks/index.json`** (a shared file, not edited here): the module has to be added
there, with `replaces: [150720144]`, for the bake to pick it up. Until the OSM box is cleared the model encloses it
(walls 0.3 m outside the old footprint, roof at 46.9 m above the old 46.3 m).

## Current name and status

- **Society for Savings Building**, on the north side of Public Square at Ontario Street. Designed by John Wellborn
  Root of Burnham & Root; structurally complete in 1889, opened 23 June 1890; 10 floors, 152 ft (46 m); red sandstone
  with arched window frames; on the National Register since 1976. Today it is part of Key Center: its lobby is
  joined to Key Tower's. Source: https://en.wikipedia.org/wiki/Society_for_Savings_Building (text, viewed 2026-12-05).
- The entrance arch still carries the old "Society for Savings" lettering in its transom (2012 photo). It is not
  reproduced; the model has no sign.

## Sources opened

All Wikimedia Commons; each is `https://commons.wikimedia.org/wiki/File:<name>`; local copies are 1280 px thumbnails.

| local file | Commons file | author, date, licence | what it shows | used for |
|---|---|---|---|---|
| sfs_lemay.jpg (= pair1.jpg) | Society_National_Bank_Building,_Cleveland,_OH_(27732089727).jpg | Warren LeMay, 2018-06-05, CC0 | the Public Square (south) front from the square: red rock-faced sandstone, ten storeys, five bays, round-arched windows on the 2nd, 5th and 9th storeys, paired square-headed windows between, corbelled cornice, round corner turrets, the dark glass link to Key Tower on the right | everything on the front; pair 1 |
| sfs_cleveland.jpg (= pair2.jpg) | Society_for_Savings_Building_-_Cleveland.jpg | Upstateherd, 2019-12-27, CC BY-SA 4.0 | from the south-west across Ontario Street: the Ontario side repeats the front's pattern; a low grey roof slope shows behind the cornice; Old Stone Church at the left | Ontario side, roof; pair 2 |
| sfs_1.jpg | Society_for_Savings_Building,_1.JPG | Elisa Rolle, 2012-03-21, CC BY-SA 3.0 | the entrance arch close up: carved sandstone, lettering in the transom | not modelled (too fine); shows the stone colour in sun |
| sfs_ontario.jpg | Public_Sq_-_Ontario_St.jpg | Chris Light, 2006-12-02, CC BY-SA 4.0 | the square looking east; the building is not clearly in view | not useful |
| (key_tower folder) kt_2022_from_tt.jpg | Key_Tower_2022.png | Cards84664, 2022-11-05, CC BY-SA 4.0 | the roof from above: a dark pyramid skylight on the roof | the roof pyramid |

Downloaded but not opened: sfs_2.jpg (Society_for_Savings_Building,_2.JPG), sfs_lemay2.jpg
(Society_National_Bank_Building,_Cleveland,_OH_(28726255738).jpg).

OpenStreetMap (`osm_parts.py --near`): way 150720144, corners (-1578.0, 170.6) (-1606.0, 188.6) (-1584.8, 221.2)
(-1556.8, 203.3), height 46.3 m. The Public Square front is 33 m, the Ontario side 39 m.

## Verified / approximate / no reference

- **Verified**: red sandstone; ten storeys; five bays on the Public Square front; round-arched windows on the 2nd,
  5th and 9th storeys and square-headed windows between; an arched ground floor; the cornice; round turrets at the
  roof corners; a dark pyramid on the roof; the footprint and height (OSM, Wikipedia 46 m).
- **Approximate**: storey heights (5.6 m ground storey, nine of 4.27 m, 2.9 m cornice); the arched windows are flat
  dark shapes on blank stone bands, sized by eye; the square-headed windows are the shader's even grid, not the real
  pairs; six bays on the Ontario side (five or six in the photo, the church hides the end); turret and skylight
  sizes; the turrets are on all four corners (two seen).
- **No reference**: the north (alley) side and the side against Key Tower (plain window grid, no arches).

## Matched pairs

| pair | photo | game screenshot | camera (x, y, z) looking at (x, y, z) |
|---|---|---|---|
| 1 | `private/downtown/photos/society_for_savings/pair1.jpg` | `shots/downtown/lm/society_for_savings_pair1_game.png` | (-1552, 1.7, 292) to (-1578, 30, 212) |
| 2 | `private/downtown/photos/society_for_savings/pair2.jpg` | `shots/downtown/lm/society_for_savings_pair2_game.png` | (-1650, 1.7, 285) to (-1585, 28, 198) |

Other checks: `society_for_savings_night.png` (pair 1 camera, 2026-12-04T21:00), `society_for_savings_b.png` (from
above, (-1575, 150, 420) to (-1580, 30, 200)).

## Wrong or unfinished

- A simple model: no carved entrance, no granite pillars at the ground floor, no rock-faced texture; the arches
  are flat and dark and do not light up at night.
- Colour is a flat brick red-brown; the real stone goes from deep red (overcast) to orange (sun).
- Screenshots were taken with this module alone, so Key Tower and its glass link are absent from them (the cream
  box behind is the Marriott's OSM shape). The link belongs to `key_tower`; the two overlap by 0.3 m along the
  hidden party wall.
