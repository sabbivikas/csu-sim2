# Progressive Field: research for the landmark model

Module: `tools/downtown/landmarks/progressive_field.gd`. Photos kept (reference only, not in the game) in
`private/downtown/photos/progressive_field/`. Sources viewed 2026-12-04 and 2026-12-05 (the work ran past midnight).

## What it is now

Progressive Field, 2401 Ontario Street, Cleveland: home of the Cleveland Guardians (the team's name since the 2022
season). Opened 1994 as Jacobs Field, renamed Progressive Field in 2008. The current name is used on every sign, as
plain text; the real sign is a shield-shaped brand mark, which the model does not copy (a plain blue board with the
words instead).

Orientation, worked out from the OSM ring, the OSM pitch (way 245219318) and the satellite view: home plate is at
the south point of the site (Ontario Street and Carnegie Avenue), centre field points north. Third-base side along
Ontario (south-west), first-base side along Carnegie (south-east), right field along East 9th Street (north-east),
left field along Eagle Avenue / Larry Doby Way (north-west).

## Sources opened

Licences: every photo is on Wikimedia Commons under a free licence shown on its file page. I did not open the
individual file pages (the Commons API was refusing requests), so the exact licence of each photo is **not
checked**; the two satellite views are credited to the USGS on Commons. Nothing from any photo is in the game.

Photo URLs are `https://commons.wikimedia.org/wiki/File:<file name>`.

Opened at full size (960 or 1280 px) and compared against:

| Saved as | Commons file name | What it shows |
|---|---|---|
| home_gate_2021.jpg | Cleveland_Guardians_(51728491741).jpg | Home-plate gate close up: white steel frame, pale stone base, concrete canopy, name sign |
| home_wide_2021.jpg (= pair1.jpg) | Cleveland_Guardians_(51728739943).jpg | Home-plate entrance from across Ontario and Carnegie, whole curve with both brick stair towers and light towers |
| ontario_side_2021.jpg | Cleveland_Guardians_(51728740658).jpg | Ontario Street side: brick office block, vaulted pavilion, third-base light towers |
| lf_corner_2021.jpg | Cleveland_Guardians_(51729371635).jpg | Left-field corner: tan brick sign tower, footbridge, glass club front |
| rf_gate_above_a.jpg | Progressive_Field_(26178036671).jpg | Right-field / centre-field gate plaza from above (East 9th and Eagle), low and open, with iron gates |
| aerial_tt.jpg (= pair2.jpg) | Progressive_Field_(26647182372).jpg | Whole park from the Terminal Tower observation deck (north-west): scoreboard, bowl, light towers, field |
| gate_plaza.jpg | Progressive_Field_(26151824002).jpg | Gate plaza at ground level |
| lf_gate_2019.jpg | Progressive_Field_(48262458396).jpg | Left-field gate with the words LEFT FIELD DISTRICT GATE; white truss bridge above |
| carnegie_side.jpg | Progressive_Field_(51104441359).jpg | Carnegie Avenue side: stone base, white steel, first-base light towers rising from the upper deck |
| from_south.jpg | Progressive_Field_(6844616529).jpg | From the south: silhouette, tower heights relative to the stand |
| eagle_garage.jpg | Progressive_Field_(8566920829).jpg | Eagle Avenue side with the back of the scoreboard and its three light towers |
| interior_2019.jpg | Progressive_Field,_June_2019.jpg | Inside: seating colours (dark green), upper deck and canopy, scoreboard, field |
| satellite_usgs.png | Jacobs_Field_satellite_view.png | USGS vertical view: plan, where the upper deck ends, field orientation |

Seen only as 250 px thumbnails on a contact sheet (general impression, no detail taken from them):
lf_tower_2021.jpg (Cleveland_Guardians_(51728481171).jpg), rf_gate_above_b.jpg (Progressive_Field_(26466803996).jpg),
lf_district_gate.jpg (Progressive_Field_(27416315034).jpg), rf_statues.jpg (Progressive_Field_(25037000382).jpg),
lf_tower_gateway.jpg (Progressive_Field_(13647659765).jpg), from_river.jpg (Progressive_Field_(51189892556).jpg),
scoreboard_back.jpg (Progressive_Field_(8568023914).jpg), gate_a_2013.jpg (Progressive_Field_(8566922841).jpg),
night_2020.jpg (Progressive_Field_nighttime_2020-07-23.jpg), night_home.jpg (Progressive_Field_(55573864700).jpg),
structure_close.jpg (Progressivre_Field_(48249903162).jpg), tower_tall.jpg (Cleveland_Guardians_(51729369730).jpg).

Pages:

- https://commons.wikimedia.org/wiki/Category:Exterior_of_Progressive_Field : the list of exterior photos.
- https://en.wikipedia.org/wiki/Progressive_Field (text CC BY-SA 4.0): opened 1994; renamed 2008; 19 light towers
  (three behind the scoreboard, six along each base line, four in right field), 200 ft above the street and 218 ft
  above the field; scoreboard 59 x 221 ft; left-field wall 19 ft; "right field gate, formerly Gate C".
- https://www.mlb.com/guardians/ballpark/information/guide (official; copyright MLB): gate names in current use,
  including the Left Field Gate.
- OpenStreetMap (ODbL) through `tools/downtown/landmarks/osm_parts.py 3421281` and `private/downtown/osm.json`: the
  old box ring (19 m) and the pitch outline.

No Google Street View or Google Maps imagery was used.

## A point where the brief and the sources differ

The brief asks for "the left-field gate at East 9th and Eagle". In the sources the gate at East 9th and Eagle is
the **right field gate** (Wikipedia: "right field gate, formerly Gate C"; the plaza behind centre and right field).
The **Left Field (District) Gate** is at the other end of Eagle Avenue / Larry Doby Way, by Gateway Plaza and the
brick sign tower, under the footbridge (photo lf_gate_2019.jpg reads LEFT FIELD DISTRICT GATE). The model builds
both and labels them as the sources do. The words RIGHT FIELD GATE on the model are from text sources: I did not
see a sign with those words in a photo.

## The enclosing compromise

The ballpark is inside the old campus map; its plain 19 m box (OSM way 3421281) cannot be removed. The model
therefore wraps it: street walls 0.4 m outside the old ring, at least 19.8 m high, and a continuous top at 19.6 m
or more. What that costs, plainly:

- The playing field is a deck at 19.6 m. The real field is below street level.
- The seating bowl is a shallow dish from the rim (32.5 m) down to 19.6 m, not a deep bowl.
- Eagle Avenue (left field) and the gate plaza at East 9th and Eagle are low and open in reality (a 19 ft wall,
  iron gates, the field visible from the street). In the model they are 20 to 23 m walls, painted dark green above
  a row of iron gates so that they read as a screen rather than a building.
- The brick office blocks on East 9th and Ontario are 19.8 m; the real ones look about 15 to 16 m. The Ontario
  block is one plain mass; the real frontage is more broken up (lower offices, a garden, the vaulted pavilion).

## Verified, approximate, no reference

**Verified** (shown in photos opened at full size):
- White exposed steel frame on a pale banded stone base around home plate, curved about home plate; concrete canopy
  over the gates (home_gate_2021, home_wide_2021, carnegie_side).
- Tan brick stair towers with glass lanterns at both ends of that curve (home_wide_2021).
- Upper deck's sloping underside and the tilted roof canopy with its rafters (home_wide_2021, interior_2019).
- White "toothbrush" light towers: tall paired columns with a narrow vertical lamp bank; count and grouping 6 + 6 +
  4 + 3 = 19 and 61 m height from Wikipedia; positions from aerial_tt and the satellite view.
- White scoreboard box in left field with three light towers behind it (aerial_tt, eagle_garage).
- Tan brick tower carrying the name at the left-field corner, the glass club front beside it, the white truss
  footbridge over the left-field gate (lf_corner_2021, lf_gate_2019).
- Brick blocks along East 9th (rf_gate_above_a, aerial_tt).
- The names: PROGRESSIVE FIELD; INFIELD DISTRICT; LEFT FIELD DISTRICT (photos).
- Dark green seats, green field with a skinned infield (interior_2019, aerial_tt).

**Approximate** (a source shows part; the rest is filled in):
- Every height except the towers' 61 m: rim 32.5 m, canopy to 36.5 m, brick towers 28 to 33 m, scoreboard 23 to
  38 m, stone base to 6.2 m. Read off photos by proportion.
- The plan inside the OSM ring: where the upper deck stops, depth of the office blocks, spacing of the light
  towers along each side, where the scoreboard sits along Eagle.
- The vaulted pavilion on Ontario (seen in one photo, built as a simple vault).
- Field layout: OSM pitch outline with a standard infield, mound and foul lines; foul poles.
- The lamp banks are modelled dark (`LIGHTS_ON := 0.0`): the real ones are lit only on game nights. Set 0.9 for a
  game night.

**No reference**:
- Wall treatment of the forced 20 to 23 m walls on Eagle Avenue and at the centre-field gate plaza.
- The words RIGHT FIELD GATE as a sign.

Left out on purpose: the statues at the gates (real people); every logo and sponsor board; scoreboard content;
individual seats.

## Matched pairs

| Pair | Photo | Game shot | Camera (x, y, z) looking at (x, y, z) |
|---|---|---|---|
| 1 | `private/downtown/photos/progressive_field/pair1.jpg` (home-plate entrance from across Ontario and Carnegie, 2021) | `shots/downtown/lm/progressive_field_pair1_game.png` | (-816, 1.7, 928) looking at (-846, 20, 843), 13:00 |
| 2 | `private/downtown/photos/progressive_field/pair2.jpg` (from the Terminal Tower observation deck) | `shots/downtown/lm/progressive_field_pair2_game.png` | (-1170, 115, 610) looking at (-850, 15, 735), 13:00 |

Pair 2 is taken from nearer and lower than the real deck (which is about 800 m away and 200 m up) so the park
fills the frame the same way.

Other check shots in `shots/downtown/lm/` (all 13:00 unless noted):

- `progressive_field_home.png`: (-824, 1.7, 902) at (-843, 22, 843), eye height, home gate.
- `progressive_field_ontario.png`: (-1020, 1.7, 795) at (-930, 22, 790), eye height from Ontario Street.
- `progressive_field_e9.png`: (-655, 1.7, 640) at (-740, 18, 680), eye height from East 9th Street.
- `progressive_field_lfgate.png`: (-1010, 1.7, 668) at (-930, 16, 712), eye height, left-field gate.
- `progressive_field_north500.png`: (-880, 1.7, 330) at (-840, 40, 700), from about 400 to 500 m north.
- `progressive_field_night.png`: same position as north500 at 2026-12-04T21:00.
- `progressive_field_a.png`: (-835, 60, 960) at (-841, 20, 770); `progressive_field_aerial.png`: overview.

In try mode only one landmark loads, so the arena next door appears in these shots as its old white-domed box.

## What still looks wrong

- Everything listed under "the enclosing compromise".
- From the north at eye height most of the park is hidden by nearer buildings; only the tops of the light towers
  and the scoreboard show, and at night they are dark (lamp banks unlit).
- The light towers are simplified: two columns, a zigzag ladder frame and one lamp bank each. The real ones have
  a denser lattice.
- The white steel at the home-plate curve is a single layer of columns, X bracing and a rim band; the real frame
  is deeper, with ramps visible behind it.
