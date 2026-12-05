# Campus wardrobe · December 2026

## Facial hair follow-up

The first row pairs each clean-shaven face with the same face wearing stubble. The cheek and chin keep their skin lighting. Short growth attenuates the underlying skin colour according to its hair dye. On the deep-skin, blond-haired portrait, the old stubble brightened the affected pixels by an average of 43.5 levels. The revised stubble darkens them by 3.8 levels on the same 0–255 luma scale. [Matched facial-hair portraits](characters/facial-hair.webp)

The pencil, full and chevron moustaches have separate tapered Blender meshes. The goatee adds chin growth and two curved wings. Each fits the lip and jaw of the selected head and shares its neck weights and expression movements. The tips use the scalp dye, and the perimeter reveals skin between the hairs. The three moustaches each use 1,248 triangles up close and 224 at distance. The goatee uses 2,814 and 488. [Original grooming lineup re-rendered](characters/groom-3.webp)

The last row of the new sheet shows native-resolution crops from a 1280 × 720 game viewport, with a 65° vertical field of view and a camera distance of 1.5 m. Against each matching clean-shaven control, the dark pencil changed 67 pixels by at least 16 luma levels, up from 55. The light brown pencil changed 56, up from 28. The headless grooming check also exercises all six head fits at both levels of detail and 144 combinations of skin and hair dye.

To reproduce the sheet, run the following commands from the project root.

```sh
godot --rendering-method gl_compatibility --resolution 1280x720 --script tools/wardrobe2_heads/facial_hair_sheet.gd -- /tmp/facial-hair
python3 tools/wardrobe2_heads/mount_facial_hair.py /tmp/facial-hair docs/wardrobe2/characters/facial-hair.webp
```

## Pre-merge character revision

The 64 named residents each have an authored appearance keyed by resident ID. The cast's names and genders are preserved. Each record pairs face, build, height, hair, beard or makeup, headwear and glasses. Weather and activity still change clothing. Tests check every identity in four settings. [Resident designs](../../data/npc/appearance.json) · [30 resident portraits](characters.md)

Ten hairstyles now use layered Blender clumps. Close models add curved hair cards with cutout edges. The head spring moves their tips, while the distant meshes retain the clumped silhouette. Stubble shades the actual cheek and chin vertices. Fuller beards and moustaches follow a surface sampled from each head. The spring weights pin the scalp and let outer curls and hanging ends trail the head. A moving close-up rig displaced the crowns of the three curl styles by at least 6 mm. Long-hair tips travelled 2.6 cm in a separate run. Distant characters release the spring rig. [Curls and coils](characters/groom-1.webp) · [Long layers](characters/groom-2.webp) · [Beards and stubble](characters/groom-3.webp)

The white bands came from white dye assignments on individual torso vertices. As the renderer interpolated colours across coarse triangles, those assignments produced streaks down the front. Six tops now use their shell dye across that surface. Across both levels of detail, the count of torso triangles mixing white with garment dye fell from 546 to zero. The varsity sleeves keep their contrast. [Matched garment close-ups](characters/garment-fronts.webp)

Distant tops and bottoms now preserve more of their shoulder, hip and hem outlines. Eight coordinated layer palettes supplement the existing colours in both crowd detail levels. The floor-sitting pose previously put the lowest leg vertex 44.4 cm below ground. The seated heels now land on either side of the body. Across 96 combinations of build, clothing and detail level, the lowest outsole sat 9.6–24.6 mm above the ground plane in the short grass. The trouser waistband follows the pelvis, the shoes have closed outsoles behind the tread, and long hems drape on the ground. Residents keep this pose through their seated conversations. The turf is mown short around the five seating circles. [Seated resident at ground level](characters/lawn-seat.webp) · [Lawn at path level](characters/lawn-close.jpg) · [Wide lawn](characters/lawn.jpg) · [Marketplace at lunch](characters/lunch.jpg)

### Chrome on the review build

Foreground Chrome 158 ran at 1280 × 720 on an Apple M4 Pro with 48 GiB. DevTools’ 4× CPU throttle provided the slower-device comparison. Each window covered ten seconds. The lawn count comes from visible pixels for each dressed person. Lunch used the regular Viking Marketplace room at 12:15 p.m. Cleveland time on December 2. [Frame samples and build hashes](characters/grooming-performance.json) · [200 students on the lawn](characters/lawn-200.webp)

| Scene | CPU throttle | Average FPS | Lowest one-second engine FPS |
| --- | ---: | ---: | ---: |
| 200 students, distant clothing | 1× | 121.00 | 111 |
| 200 students, distant clothing | 4× | 41.75 | 41 |
| 200 students, 13 in the nearer tier | 4× | 39.76 | 36 |
| Marketplace lunch | 1× | 123.53 | 121 |
| Marketplace lunch | 4× | 34.45 | 32 |

The first run overlapped native fit tests. At 4× it measured 28.77 FPS on the distant lawn, 30.78 FPS on the mixed lawn and 32.84 FPS at lunch, with respective one-second lows of 27, 27 and 29. The table shows the same export after the fit workers stopped. Both runs and their screenshot hashes are in the linked data. On the native animation check the 30-person test measured 432 µs per person per frame under concurrent load and 82 µs in the repeat, against a 150 µs limit.

A second local export of the same runtime confirmed the result. At 4×, the 200-person distant lawn averaged 44.47 FPS (one-second low 41), the mixed-distance lawn 37.04 (low 35), and Marketplace lunch 35.11 (low 33). Both lawn captures verified visible pixels for all 200 people.

The 24-entry repository suite passed on the reviewed runtime, including 708 stair crossings and all animation checks. Its near-person timing was 67 µs per frame. Two local Chrome clients connected to the mock relay also agreed on the positions and activities of all 64 named residents at three clock samples. The mesh validator loaded all 115 selections and checked 165,933 weighted vertices. The supplemental fit run passed 8,320 headwear combinations, 82,140 pairwise cases across four builds, three heights and five poses, and 20,430 sightlines. The refreshed archive contains 120 sheets with 18 views each. [Fit sheets](fit-sheets.zip)

## Previous wardrobe round

The wardrobe has 115 selectable modeled pieces and hairstyles fitted to the game's 22-joint Mixamo rig. The six looks below use the same clothes, dyes and hairstyles players can select. Campus references include a yellow graphic tee with washed denim at Penn, UCLA's dark green crewneck with wide trousers, and a pale jacket with a short dark hem at Princeton. The visual study covers 17 photographs from four US student publications and a dated student-style survey. [Research and photo credits](../../research/wardrobe2-2026-12-05.md)

![Six outfits captured in the character renderer](lookbook.webp)

## Character changes on the shared branch

Players and named residents share six adapted head meshes, eight MPFB-derived body variations, 12 saved skin swatches and a wardrobe of 115 selectable modeled pieces and haircuts. The free Quaternius Standard character download supplied two base bodies and five haircuts. Fourteen adapted hair options use the existing hairstyle IDs. Credits appear in the game. [Character implementation and portraits](characters.md) · [Asset licences](../../research/wardrobe2-assets-2026-12-05.md)

| Material | Evidence |
| --- | --- |
| Thirty fictional residents, each photographed head-on, at three quarters and in profile | [1–6](characters/kit-portraits-1.webp) · [7–12](characters/kit-portraits-2.webp) · [13–18](characters/kit-portraits-3.webp) · [19–24](characters/kit-portraits-4.webp) · [25–30](characters/kit-portraits-5.webp) |
| Earlier faces and the free character base | [Initial comparison](characters/base-comparison.jpg) |
| Before-and-after game scenes with matched clocks and cameras | [Friends in the café](characters/group.jpg) · [Class change on the lawn](characters/lawn.jpg) · [At path level](characters/lawn-close.jpg) · [Marketplace at lunch](characters/lunch.jpg) |
| Garments, haircuts, construction details and styled outfits | [120 fit sheets](fit-sheets.zip) · [Six student outfits](lookbook.webp) · [Construction details](construction.webp) |
| Editor and multiplayer | [Phone portrait](phone-portrait.webp) · [Phone landscape](phone-landscape.webp) · [Multiplayer](multiplayer.webp) |

The crowd test counted 77 seated diners in Viking Marketplace at 12:15 on Wednesday, December 2, plus 11 in retail dining. Dining rooms had inherited a 12-person lounge cap and the named population reserved more chairs than it used. Room-specific limits and paired reservations restore the lunchtime population. Chrome also exposed distorted limbs in the dining room. Its dining atlas now takes the pose rows directly from CPU memory. [Matched dining views](characters/lunch.jpg)

The ordinary-week run passed all 433,776 checks, including 91 class meetings and 22 shifts. There were zero closed-venue samples. The motion run recorded zero overlaps in 5,040 frames. Two Chrome clients with different cameras and visitor limits matched all 64 named positions and activities at three clock samples. All 84 Chrome legacy-save checks passed. The asset validator checked 115 selections, 155,759 weighted vertices and the near and medium face meshes. The coat-over-gown repair passed all 270 layer sightlines. Across four builds and eight body profiles, all 8,910 sightlines passed. Additional checks covered 82,140 pairwise pose, height and build samples. The seated-and-standing pose check across the named cast found a maximum edge extension of 0.153 m.

The 11:25 class-change contact test completed 19 player approaches with 0.60 m minimum separation. In 21 other approaches the walker left the scene before the probe could finish. The Marketplace contact test completed 32 approaches with zero failures.

### Character integration run

A separate export ran in foreground Chrome 158 at 1280 × 720 on this Apple M4 Pro Mac with 48 GiB. The lawn fixture verified each person's visible pixels before reporting speed. All 200 dressed people were visible in the distance-tier run and in the mixed run with 13 nearer actors. All four browser cases passed. The mixed-distance 4× run averaged 35.86 FPS and its slowest one-second sample was 34 FPS. [Chrome samples and per-person pixel counts](characters/crowd-benchmark.json)

| Scene | Visible people | Throttle | Mean FPS | Lowest one-second sample |
| --- | ---: | ---: | ---: | ---: |
| Lawn | 200 | 1× | 126.83 | 122 |
| Lawn | 200 | 4× | 36.79 | 35 |
| Mixed-distance lawn | 200 | 4× | 35.86 | 34 |
| Rec Center | 16 | 1× | 120.30 | 119 |

The optional character stream totals 6,303,772 bytes including motion, meshes, faces, textures and the wardrobe manifest. The initial raw download shrank by 406,644 bytes relative to merged main. The Brotli download shrank by 405,086 bytes. The startup pack inspection found the streamed assets excluded. [Byte measurements](characters/downloads.json)

## The models

| Family | Pieces | Close triangles per piece | Distance triangles |
| --- | ---: | ---: | ---: |
| Tops, dresses and outerwear | 25 | 2,386–3,508 | 264–492 |
| Bottoms | 12 | 2,008–2,392 | 228–492 |
| Footwear | 7 | 1,672–2,696 | 216–312 |
| Hair | 31 | 830–3,600 | 96–690 |
| Headwear | 12 | 1,200–2,376 | 48–240 |
| Bags, jewelry, facial hair and other details | 28 | Varies by item | Separate distance mesh |

The median close mesh has 2,168 triangles. The construction budget follows the silhouette. The hoodie uses 3,190 triangles for its hood, pouch, cuffs and cords. The long puffer uses 3,508 for its longer run of baffles. Small jewelry uses much less geometry. Plaid overshirts, quilt channels, trouser hems, boot treads, bag straps and braided locks have modeled depth. Seven textile tiles distinguish denim, knit, fleece, nylon, leather, canvas and cotton. Washes, artwork and colour blocking use the same dye system. [Per-piece triangle counts](../../tools/wardrobe2/statistics.json)

![Six Blender close-ups showing puffer baffles, pouch construction, cargo pockets, braids, sock slides and headphone cups](construction.webp)

The editable Blender file includes all 115 original cuts and the 14 alternatives used by the character update. The adapted cuts preserve their saved hairstyle IDs. Longer styles share weights with the upper body at the nape. Each piece has close and distant geometry, normalized bone groups, textile materials, UVs and point attributes for dye, region, textile and spring movement. An independent export from the saved Blender scene reproduced all 258 source surfaces with identical vertex positions, indices and material codes. Maximum deviations in normals and joint weights were below 0.00000012. The active hairstyle set combines original work with adapted CC0 geometry. [Character asset provenance](../../research/wardrobe2-assets-2026-12-05.md)

The native asset check verified 155,759 bound vertices and every triangle index. [Blender library](../../tools/wardrobe2/library/Campus%20wardrobe.blend) · [Artist export script](../../tools/wardrobe2/export_blend.py)

Four short Godot spring chains follow the chest, hips and head to move cords, soft hems, hair and straps. Displacement is bounded at 3.2 cm. A moving-character test measured the material displacement during movement (3.2 cm maximum in this run) and verified the spring rig was released when the character moved away.

## Dressing students

The editor has a drag-to-turn preview, categories with model thumbnails, palette swatches, custom colour pickers, randomization, presets and three local outfit slots. On a 393 × 852 touch viewport, Chrome saved an outfit, selected another top, restored the original and changed to a graduation gown. The editor also ran in landscape at 852 × 393. This was browser phone emulation on a Mac. [Portrait](phone-portrait.webp) · [Landscape](phone-landscape.webp)

NPC outfits use repeatable combinations of tops, bottoms, bags and accessories. The outdoor winter pass adds coats, boots and warm layers. Rain, warm weather, the rec centre and work shifts have separate dressing rules. Outfit selection uses the activity, setting, weather and outfit seed. A player's faith headwear persists through weather and graduation changes. All pieces are available in the editor. The optional retail purchase flow is outside this round.

Old save IDs select the corresponding modeled piece. New clients transmit exact custom dyes alongside legacy palette values. Two separate Chrome processes on a local relay loaded one another's outfits, including the niqab and custom dye. The niqab removes identifying face geometry beneath the eye opening. The compatible fallback draws a full-face placeholder. For clients predating even the placeholder, the relay withholds the protected avatar. The old-relay timeout and retry tests also passed. [Two-browser capture](multiplayer.webp)

## Fit and visual evidence

The full-resolution archive has 115 individual-piece sheets and five outfit sheets. Each contains 18 captures across three builds, heights and skin tones, with front, side and back views standing and walking. The six styled outfits above are additional captures. A separate local board pairs three game looks with student photographs. It is saved as `shots/wardrobe2/comparison-local.jpg` in the review checkout. [Download the 120 sheets](fit-sheets.zip)

The fit checks sample the real standing, walking, running, sitting and stair-climbing motion controller. They check joint bindings, headwear clearance, retained geometry beneath hems, accessory visibility and face-cover sightlines. The pairwise matrix covers all option pairs on four builds and three heights. These checks establish fit at the sampled poses and sightlines. They cannot establish zero intersection at every intermediate frame.

| Fit check | Verified cases |
| --- | ---: |
| Top × bottom × outerwear × footwear × cut, four builds and both LODs | 604,800 |
| Upper garments, cuts and six accessory choices | 384,000 |
| Headwear × hairstyle × texture × academic cap at both LODs | 8,320 |
| Paired options across builds, heights and poses | 82,140 |
| Coverings with five facial accessories | 1,248 |
| Hip sightlines on eight body profiles × four builds | 8,640 |
| Animated face-cover sightlines | 11,520 |

All fit groups passed. The 24-entry Mac suite, 84 Chromium save checks and both local relay protocol suites (42 single-shard and 46 zoned checks) passed. One earlier suite run under concurrent fit load measured 190 µs against the 150 µs near-animation budget. The isolated rerun passed the original threshold. The stairs tour also exceeded a 20-minute wall-clock timeout during concurrent checks. Its separate run completed all 708 crossings. A subsequent 24-entry run on the benchmarked code passed in one invocation. It completed all 708 stair crossings in 635 seconds and averaged 110 µs per near-person animation frame against the 150 µs budget. A dedicated first-draw regression also verified protected avatars omit the underlying facial mesh while assets arrive.

The clothing cross-product examined 2,621,024,672 bound vertices and 15,917,760 posed hem vertices. [Per-group fit results](characters/fit-results.json)

## Web delivery

On a clean title screen Chrome made zero requests under `/wardrobe/`. After entry, the loader requests the individual piece files the scene needs. The thumbnail atlas loads when the editor opens. Moving the existing animation library behind Play also reduces the initial download. Desktop exports package the models locally.

| Local web export | Main at 17be985 | Wardrobe2 |
| --- | ---: | ---: |
| Initial game pack, uncompressed | 3,167,976 B | 2,761,332 B |
| Initial game pack, Brotli | 2,287,046 B | 1,882,198 B |
| HTML, script, engine, pack and both audio worklets, Brotli | 9,253,951 B | 8,849,101 B |

The complete optional stream directory is 6,303,772 bytes. That includes 4,826,393 bytes of modeled geometry, 385,677 bytes of textures and thumbnails, 594,281 bytes of sculpted faces, the 465,788-byte motion library and 31,633 bytes of compatibility data. The startup pack directory was inspected independently. [Byte comparison script](../../tools/wardrobe2/downloads.py)

## December lawn

![200 dressed people on the December main lawn](lawn-1x.webp)

The final wardrobe verification used the merged main branch’s campus chunks and this branch’s client pack and streamed wardrobe. The lawn fixture places students in rows to make occlusion measurable. The foreground Chrome 158 test counted visible people from an ID-colour render, then sampled ten seconds of animation at 1280 × 720 on an Apple M4 Pro with 48 GiB RAM. 80 distinct Blender assets had loaded on the lawn. The engine sustained at least 36 fps in every one-second interval at 4× CPU throttle. Individual frames varied. [Machine-readable timing and size measurements](verification.json)

| Scene | Visible people | CPU throttle | Mean fps | Lowest one-second engine fps | 95th-percentile frame |
| --- | ---: | ---: | ---: | ---: | ---: |
| December main lawn | 200 | 1× | 120.9 | 119 | 9.8 ms |
| December main lawn | 200 | 4× | 36.9 | 36 | 34.4 ms |
| Rec centre | 16 | 1× | 120.8 | 120 | 9.7 ms |

The production crowd switches to the silhouette mesh at 18 m. In this overhead lawn view, 0 of the 200 actors used close meshes. The rec-centre camera put 16 of 16 in the close tier. An additional 200-person stress run restored the earlier 25 m threshold at 4×. It drew 13 close and 187 distant people at 36.4 fps, with a lowest one-second engine reading of 35 fps. During development, the earlier 25 m setting measured 29.9 fps under simultaneous CPU work on the Mac.

## Reproduce the checks

From the project root, use Godot 4.7.2, Blender 5.3, Python with Pillow, and Chrome. The local test tools used Playwright 1.65.2, Miniflare 5.20261201.0-beta and esbuild 0.28.2. Set `NODE_PATH` to the module directories if they are installed outside the checkout. The web checks below use a locally served release export. The browser commands accept a loopback base URL.

```sh
godot --headless --path . -s tools/wardrobe2/check.gd
godot --headless --path . -s tools/wardrobe2/test_groom_and_fronts.gd
godot --headless --path . -s tools/wardrobe2/test_lawn_seats.gd
godot --headless --path . -s tools/wardrobe2_heads/test_residents.gd
python3 tools/wardrobe2/fit.py
tools/test/all.sh
CHROME_CHANNEL=chrome tools/test/web_saves/run.sh
godot --headless --path . -s tools/wardrobe/test_cover.gd
node tools/wardrobe/relay_test.cjs
STYLES_QA_OUTPUT=shots/wardrobe2/web node tools/wardrobe/benchmark.cjs http://127.0.0.1:18654
node tools/food/chrome-bench.mjs http://127.0.0.1:18654/ wardrobe2-lunch --paired viking_marketplace
STYLES_QA_OUTPUT=shots/wardrobe2/web node tools/wardrobe/phone.cjs http://127.0.0.1:18654
node tools/wardrobe2/peers.cjs http://127.0.0.1:18654
godot --path . -s tools/wardrobe2/lookbook.gd
godot --path . -s tools/wardrobe2/sheets.gd
```

To export hand edits, open the supplied library in Blender, edit the meshes or weights, save, then run the following with Blender on the command path. Rebuild the thumbnail atlas after changing silhouettes.

```sh
blender -b 'tools/wardrobe2/library/Campus wardrobe.blend' --python-exit-code 1 -P tools/wardrobe2/export_blend.py -- assets/wardrobe2
python3 tools/wardrobe2/atlas.py
blender -b 'tools/wardrobe2/library/Campus wardrobe.blend' --python-exit-code 1 -P tools/wardrobe2/details.py
```
