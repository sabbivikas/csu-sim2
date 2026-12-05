# Soldiers' and Sailors' Monument, Public Square, Cleveland: landmark research

Module: `tools/downtown/landmarks/soldiers_sailors.gd`. Photos kept in `private/downtown/photos/soldiers_sailors/`
(not in git). Work done 2026-12-04, running past midnight into 2026-12-05. No Google Street View or Google Maps
imagery was used. Nothing from any photo is in the game: the model is plain coloured solids made in code.

## What it is

The Cuyahoga County Soldiers' and Sailors' Monument (architect and sculptor Levi Scofield, dedicated 1894) fills the
south-east quadrant of Public Square. A raised sandstone esplanade about 30 m square carries a square memorial
building; a dark polished granite column rises through the building's roof to a standing figure with a shield and
sword, about 38 m above the ground. Four large bronze battle groups stand on pedestals on the esplanade.

## Sources opened

All Wikimedia Commons files were opened as about 1280 px wide thumbnails. Viewed 2026-12-04 unless noted.

| File in the photo folder | URL | What it shows | Photo date, author | Licence |
|---|---|---|---|---|
| lemay.jpg (= pair1.jpg) | https://commons.wikimedia.org/wiki/File:Soldiers%27_and_Sailors%27_Monument,_Public_Square,_Cleveland,_OH_-_Flickr_-_w_lemay.jpg | Whole monument from the foot of the north corner steps: steps, bastions with globe lamps, two bronze groups, the building's arches and badges, column, flags | 14 May 2023, Warren LeMay | CC BY-SA 2.0 |
| dsc07863.jpg (= pair2.jpg) | https://commons.wikimedia.org/wiki/File:Soldiers%27_and_Sailors%27_Monument_(Cleveland)_-_DSC07863.JPG | North (entrance) side straight on: Infantry group in front, name panel and eagle, column to the top | 2012-09-06, Daderot | CC0 |
| dsc07864.jpg | https://commons.wikimedia.org/wiki/File:Soldiers%27_and_Sailors%27_Monument_(Cleveland)_-_DSC07864.JPG | Side view with a bronze group and the arched windows | 2012-09-06, Daderot | CC0 |
| dsc07869.jpg | https://commons.wikimedia.org/wiki/File:Soldiers%27_and_Sailors%27_Monument_(Cleveland)_-_DSC07869.JPG | Another side: group, pedestal, wall detail | 2012-09-06, Daderot | CC0 |
| dsc07873.jpg | https://commons.wikimedia.org/wiki/File:Soldiers%27_and_Sailors%27_Monument_(Cleveland)_-_DSC07873.JPG | Upright view up the column: shaft bands, capital, figure | 2012-09-06, Daderot | CC0 |
| fig07866.jpg | https://commons.wikimedia.org/wiki/File:Soldiers%27_and_Sailors%27_Monument_(Cleveland),_figures_-_DSC07866.JPG | Close view of the Infantry group (The Color Guard) with its flag, the name panel behind it (viewed 2026-12-05) | 2012-09-06, Daderot | CC0 |
| a2023.jpg | https://commons.wikimedia.org/wiki/File:Soldiers_and_Sailors_Monument,_Cleveland_(2023).jpg | Whole monument across the square after the 2016 rebuild of the square | 2023-09-30, Cards84664 | CC BY-SA 4.0 |
| b2023.jpg | https://commons.wikimedia.org/wiki/File:Soldiers_and_Sailors_Monument,_Cleveland_(2023)_(2).jpg | Second 2023 view, different side | 2023-09-30, Cards84664 | CC BY-SA 4.0 |
| f2021.jpg | https://commons.wikimedia.org/wiki/File:Soldiers%27_and_Sailors%27_Monument_(51240086608).jpg | Monument in June 2021, summer trees round it | 2021-06-06, Erik Drost | CC BY 2.0 |
| f2017.jpg | https://commons.wikimedia.org/wiki/File:Soldiers%27_and_Sailors%27_Monument_(38291104255).jpg | Monument in December 2017 | 2017-12-16, Erik Drost | CC BY 2.0 |
| night.png | https://commons.wikimedia.org/wiki/File:Soldiers_and_Sailors_Monument_Cleveland_at_night.png | Night view: globe lamps lit, stone softly lit, column dark against the sky | 2022-08-26, Cards84664 | CC BY-SA 4.0 |
| aerial.jpg | https://commons.wikimedia.org/wiki/File:Soldiers%27_and_Sailors%27_Monument_(28034663391).jpg | From above (Terminal Tower): the plan. Square esplanade, quarter-round corner steps, bastions, groups in the middle of the sides, low dark roof | 2016-07-03, Erik Drost | CC BY 2.0 |
| aerial2.jpg | https://commons.wikimedia.org/wiki/File:PS_Soldiers_an_Sailors-Monument.jpg | Older view from above, same plan | 2011-10-01, Photoartel | CC BY-SA 3.0 |

Also used:

- Wikimedia Commons category listing for the monument (through the Commons API) to choose the files above.
- `python3 tools/downtown/landmarks/osm_parts.py --near -1478,330,30` (OpenStreetMap, ODbL): esplanade outline
  (way 430783849, height 1.75 m), the building and column parts (1078054875: 12 m and 38 m), the four pedestals
  (1078274608 to 1078274611, 4.5 m), and the names of the four groups as map points: The Color Guard (north),
  At Short Range (east), Mortar Practice (south), The Advanced Guard (west).
- One file could not be downloaded (Commons answered HTTP 429): "Public Sq - Soldiers n Sailors full.jpg". Not used.

## What the model contains and how sure each part is

Verified (a photo above shows it):

- The plan: a square esplanade with a quarter-round flight of steps at each corner between walled bastions, the
  bronze groups on long pedestals in the middle of each side, not at the corners (aerial.jpg, aerial2.jpg).
- The building: rock-faced grey granite walls with yellow-tan sandstone base, arches, frieze, cornice and attic;
  round arches filled with blue stained glass; three openings on the entrance side with the door in the middle,
  four arches on the east and west sides; round badges in the frieze; an arched name panel with an eagle on a ball
  above the entrance; corner posts with flagpoles and United States flags (lemay.jpg, dsc07863.jpg, dsc07864.jpg,
  a2023.jpg).
- The column: a sandstone drum, a dark polished shaft with darker bands, an ornamented neck, a bronze capital and
  dome, a standing figure with a shield on one arm and a raised sword (dsc07873.jpg, dsc07863.jpg).
- Which group is on which side (map points plus photos): Infantry north, Artillery east, Navy (mortar) south,
  Cavalry west.
- Clustered white globe lamps on the bastion piers (lemay.jpg, night.png).

Approximate:

- Every dimension. Anchors are OpenStreetMap's 30 m esplanade, 1.75 m esplanade height, 4.5 m pedestal tops and
  38 m overall height. From those, scaled off the photos: building 13.2 m square, wall top 7.5 m above the ground
  at the attic, arches springing at 4.0 m, dark roof to 9.3 m, shaft from 14.7 m to 27.1 m with a radius of about
  1 m, capital and abacus to 29.5 m, figure from 33.6 m to 38 m.
- The shaft has five bands in the model; the real shaft has six.
- The bronze groups, eagles and the top figure are dark massing only: bodies as tapered posts with ball heads, a
  horse, cannon wheels and barrel, a mortar, a leaning flagstaff. No likeness, no faces, no lettering beyond the
  monument's own name in plain text.
- The south side is assumed to match the north side (door, name panel, eagle). I found no straight-on photo of it.
- The low dark roof round the column is read from the two aerial photos only.
- The pedestals are 0.2 m bigger than mapped so that they cover the old OpenStreetMap boxes.

No reference:

- The esplanade's paving colour (a reddish tile, taken from the map's roof colour tag and the aerial photo's
  general tone) and the inner face of the parapet.
- Anything inside. The doors are shut.

Left out: the interior, the railings' real pattern (one plain centre handrail per flight), the cannonball piles
at the foot of the column drum, the lettering and reliefs, the bronze doors' panels.

## Matched pairs

| Game screenshot | Photo | Camera (x, y, z) looking at (x, y, z), time |
|---|---|---|
| `shots/downtown/lm/soldiers_sailors_pair1_game.png` | `private/downtown/photos/soldiers_sailors/pair1.jpg` (lemay.jpg) | (-1473.2, 1.6, 307) to (-1478, 11, 330), 2026-12-04T13:00 |
| `shots/downtown/lm/soldiers_sailors_pair2_game.png` | `private/downtown/photos/soldiers_sailors/pair2.jpg` (dsc07863.jpg) | (-1493.2, 1.6, 306.6) to (-1478, 10.5, 330), 2026-12-04T13:00 |

Other checks kept: `soldiers_sailors_far.png` from (-1560, 1.7, 300) across the square, `soldiers_sailors_top.png`
from (-1500, 48, 360), `soldiers_sailors_night.png` from (-1513, 1.6, 342) at 2026-12-04T21:00.

## Known problems

- In the `try.sh` views the old OpenStreetMap pedestal boxes 1078274609, 1078274610 and 1078274611 still show as
  white blocks inside my pedestals. They are in `REPLACES`; the final bake should clear them.
- The base map puts eight of its own tall street lamps on the mapped lamp points at the bastion corners, so each
  corner shows a generic street lamp beside my globe lamp. I cannot remove map lamps from a module.
- Base-map trees stand close to the esplanade and hide parts of it from some directions.
- Night: only the globes and the stained glass glow. The real stone is softly floodlit; the model's is not.
- The corner steps are drawn as risers and treads with a smooth ramp added to the collision set (`lm.collide`).
  I did not walk up them in play: untested.
- The figures are very simple. From close up they read as posts with heads.
- Triangles: 10,486 (budget 12,000).
