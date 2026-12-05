# Rocket Arena: research for the landmark model

Module: `tools/downtown/landmarks/rocket_arena.gd`. Photos kept (reference only, not in the game) in
`private/downtown/photos/rocket_arena/`. Sources viewed 2026-12-04 and 2026-12-05 (the work ran past midnight).

## What it is now

Rocket Arena, 1 Center Court, Cleveland: home of the Cleveland Cavaliers. Opened 1994 as Gund Arena; Quicken Loans
Arena from 2005; Rocket Mortgage FieldHouse from 2019, after a renovation that added the glass front along the
north side; **Rocket Arena since 18 February 2025**. The model's signs read ROCKET ARENA as plain text. Every photo
I found is from 2022 or earlier and shows the previous name, so where the new letters sit on the building is
approximate.

## Sources opened

Licences: every photo is on Wikimedia Commons under a free licence shown on its file page. I did not open the
individual file pages (the Commons API was refusing requests), so the exact licence of each photo is **not
checked**; the satellite view is credited to the USGS on Commons. Nothing from any photo is in the game.

Photo URLs are `https://commons.wikimedia.org/wiki/File:<file name>`.

Opened at full size (960 or 1280 px) and compared against:

| Saved as | Commons file name | What it shows |
|---|---|---|
| aerial_tt_2021.jpg (= pair1.jpg) | Terminal_Tower_Observation_Deck_(51240091203).jpg | The arena from the Terminal Tower deck (north-west): glass front on Huron, round drum, white roof visor, wine-red roof panel |
| satellite_usgs.png | Gund_arene_satellite_view.png | USGS vertical view (before 2019): plan, round drum, roof outline |
| se_corner_2022.jpg (= pair2.jpg) | Rocket_Mortgage_FieldHouse_(51914536424).jpg | South-east corner at street level: beige precast, curved upper wall with the name, sharp grey roof eave, banners, glass base |
| glass_plaza_2022.jpg | Rocket_Mortgage_FieldHouse_(51914549419).jpg | The 2019 glass curtain wall from the plaza on Huron Road |
| north_elevated_2019.jpg | Rocket_Mortgage_FieldHouse_(48266164037).jpg | Glass front from a raised viewpoint to the north |
| aerial_old.jpg | Quicken_Loans_Arena_4.jpg | Older aerial: roof form before the glass front |
| west_2022.jpg | Rocket_Mortgage_FieldHouse_(51914214136).jpg | West end at Huron and Ontario: end of the glass hall and the precast wing |

Seen only as 250 px thumbnails on a contact sheet (general impression, no detail taken from them):
from_ballpark.jpg (Rocket_Mortgage_FieldHouse.jpg), east_2019.jpg (Rocket_Mortgage_FieldHouse_(48004067078).jpg),
south_valley_2022.jpg (Rocket_Mortgage_FieldHouse_(51913246987).jpg), glass_corner_2019.jpg
(Rocket_Mortgage_FieldHouse_(48262470857).jpg), e6th_2022.jpg (Rocket_Mortgage_FieldHouse_(51914318398).jpg),
old_north.jpg (Quicken_Loans_Arena.jpg), night_2022.jpg (Rocket_Mortgage_FieldHouse_(51871113113).jpg).

Pages:

- https://commons.wikimedia.org/wiki/Category:Rocket_Arena and
  https://commons.wikimedia.org/wiki/Category:Exterior_of_Rocket_Mortgage_FieldHouse : the lists of photos.
- Web search results (summaries only, the pages themselves were not opened) for
  https://www.nba.com/cavaliers/news/releases-rocket-arena-250218 and
  https://www.rocketarena.com/news/detail/rocket-announcement-250218 : the rename to Rocket Arena on 18 February
  2025, and the history of earlier names.
- OpenStreetMap (ODbL) through `tools/downtown/landmarks/osm_parts.py 25312465`: the old box ring, 19 m, with a
  dome roof (roof:height 4.5) that reaches 23.5 m.

No Google Street View or Google Maps imagery was used.

## What I assumed about the OSM ring

The brief warns that the ring may include plazas or the attached garage. Checked against the satellite view and
the Terminal Tower photo, I took the ring to be **the building itself, glass hall included, and nothing else**:

- Its long straight north-west edge (168 m) lies along Huron Road where the 2019 glass wall stands; its sharp
  63 degree west tip is the end of the glass hall at Huron and Ontario.
- Its curved parts on the east and south fit a circle of radius 57 m centred (-1071, 659), which I used for the
  round drum.
- The garage and the walkway to it are separate OSM buildings and are not part of this model.

This is an assumption from two overhead views, not a survey. If the ring in fact includes some plaza at the west
tip, the glass hall in the model is a little too long there.

## The enclosing compromise

The arena is inside the old campus map; its box (walls 19 m, dome to 23.5 m) cannot be removed. The model wraps it:
walls 0.3 m outside the old ring and a flat roof at 24.0 m over all of it. So the podium is 24 m high everywhere,
set by the old dome rather than by the real building, and the real step between a lower rectangular base and the
set-back curved drum wall above it (clear in se_corner_2022.jpg) is flattened into one wall that follows the ring.

## Verified, approximate, no reference

**Verified** (shown in photos opened at full size):
- Sheer glass curtain wall along the whole Huron Road side with a thin dark cap (glass_plaza_2022,
  north_elevated_2019, aerial_tt_2021).
- Round beige drum with a lower, recessed white roof (aerial_tt_2021, satellite view).
- Large white roof "visor" over the south-east side of the drum, curving down towards both ends, pointed at the
  north corner and overhanging as a sharp grey-edged eave at the south-east (aerial_tt_2021, se_corner_2022).
- Beige precast walls with a darker glazed base; a squared wing carrying the name on the Ontario side
  (se_corner_2022, west_2022).
- A wine-red panel field on the roof (aerial_tt_2021).

**Approximate**:
- All heights: podium 24 m (forced), glass 27 m, drum wall to 27.6 m, visor 28.2 to 34.2 m. Read off photos by
  proportion.
- Drum centre and radius (fitted to the ring); the visor's inner edge and its exact curve.
- Entrance canopies (positions and sizes).
- Where the ROCKET ARENA letters sit (photos predate the rename).
- The window pattern on the precast walls comes from the game's facade shader: a regular grid of small windows,
  where the real walls have a few large dark glazed panels.

**No reference**:
- Roof plant boxes.
- The blank wine-red banner panels: the real building carries large pictures of players there, which the model
  does not reproduce (no real people, no brand marks).

## Matched pairs

| Pair | Photo | Game shot | Camera (x, y, z) looking at (x, y, z) |
|---|---|---|---|
| 1 | `private/downtown/photos/rocket_arena/pair1.jpg` (from the Terminal Tower observation deck, 2021) | `shots/downtown/lm/rocket_arena_pair1_game.png` | (-1300, 130, 500) looking at (-1080, 10, 660), 13:00 |
| 2 | `private/downtown/photos/rocket_arena/pair2.jpg` (south-east corner at street level, 2022) | `shots/downtown/lm/rocket_arena_pair2_game.png` | (-1012, 1.7, 778) looking at (-1040, 17, 695), 13:00 |

Pair 1 is taken from nearer and lower than the real deck so the arena fills the frame the same way.

Other check shots in `shots/downtown/lm/` (13:00 unless noted):

- `rocket_arena_glass.png`: (-1265, 1.7, 610) at (-1150, 14, 592), eye height along the glass front.
- `rocket_arena_night.png`: the same position at 2026-12-04T21:00.
- `rocket_arena_huron.png`: (-1110, 1.7, 470) at (-1120, 14, 580), eye height from the Huron / Prospect side.
- `rocket_arena_ontario.png`: (-1150, 1.7, 760) at (-1090, 16, 690), eye height from Ontario Street.
- `rocket_arena_west.png`: (-1250, 1.7, 735) at (-1130, 15, 672), eye height, west end.
- `rocket_arena_a.png`: (-1330, 150, 430) at (-1080, 15, 650), overview.

In try mode only one landmark loads, so the ballpark next door appears in these shots as its old red-brick box.

## What still looks wrong

- From the street on the south-east (pair 2) the real building reads as a low rectangular base with a curved drum
  wall set back above it. The model has one faceted 24 m wall with the roof eave above: right colour and right
  roof edge, but not the stepped, curved profile.
- The glass front is a flat band of dark blue glass with a regular grid. The real wall is clearer, slightly
  faceted, and the concourse floors show through it. At night it lights up as a scatter of lit rooms, not as one
  glowing hall.
- The model is simple (1,446 triangles): no doors, no bollards, no ticket windows, canopies as plain slabs.
- No view was found of the east (East 6th Street) side at full size; that wall is plain precast with the shader's
  window grid.
