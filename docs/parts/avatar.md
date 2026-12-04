# Part: avatar (shared rig, looks, crowds, character editor), 3 Dec 2026

## What was built

One shared people system, procedural (no Blender, no imported files, nothing added to the first download):

- **Rig**: eleven bones (pelvis, torso, head, upper arm and forearm, thigh and shin each side), joint positions
  from the old game's campus-people rig. Faces -Z, feet at y = 0 (`scripts/people/anim.gd`).
- **Animations**, computed from the old game's pose maths (stride per metre so feet do not slide, knee on the
  back-swing, arm counter-swing) plus its gesture table laid over the legs: `idle walk run jump sit sit_eat
  carry_tray queue_idle wave`, and `phone talk laugh read drink point raise board adjust door sit_floor sit_drink
  sit_type sit_write sit_read sit_phone sit_talk` (26 in all). Props in the right hand: tray (with plate, food and
  cup), phone, book, cup, pencil, fork.
- **Body mesh from a look** (`scripts/people/body_mesh.gd`): the old Blender script's parts (rings and ovals, same
  sizes) built in GDScript, merged into one skinned mesh with per-vertex colour, so a person is **one draw call**
  (two while holding a prop). Measured over 300 random looks (a third in winter clothes): near detail min 1,612 /
  avg 2,434 / max 3,384 triangles; far detail min 512 / avg 738 / max 1,004.
- **Looks** (`scripts/people/look.gd`): the old `csu.look` JSON exactly (same field names, ids and colour ints), so
  old saves and old relay messages load; unknown values fall back to defaults as in the old `cleanLook`.
  Choices: build (4: classic, narrow shoulders, slim, broad), height (3), face shape (6: the old 4 + square, heart),
  face details (8 nose/brow/eye-spacing/lip variants), eye colour (6), facial hair (5: none, beard, moustache,
  stubble, goatee), skin (12 tones), hair (13: short, long, ponytail, buzz, wavy, curly, coily, fade, bob, bun,
  braids, locs, bald) and colour (10), head covering (cap, beanie, turban, hijab) and colour (6, also the scarf's),
  eyewear (sunglasses, frames), top (hoodie, T-shirt, jacket, sweater, shirt + winter coat, puffer, long coat)
  and colour (16), bottoms (trousers,
  shorts, skirt) and colour (5), shoes (sneakers, high-tops, boots) and colour (6), backpack, lanyard, scarf, name.
  `random_look(seed)` (deterministic; every option open to every build and skin tone), `from_old_json`, `to_json`,
  `winter_dress` (coat, scarf, boots, tights under skirts, a beanie for the bareheaded; hijabs, turbans and caps
  kept), `is_winter(month, snow)`, `load_saved` / `save` (web: `localStorage['csu.look']` through
  `JavaScriptBridge`; desktop: `user://csu.look.json`).
- **Person** (`scripts/people/person.gd`, Node3D): `set_look(look)`, `play(anim, blend)`, `set_speed(m/s)`,
  `indoor`, `winter`. A Skeleton3D with procedural bone poses and 0.2 s blends between animations. Only the
  `max_near` people nearest the camera (8 desktop, 4 phone; the player always) keep a skeleton; anyone else, or
  anyone past 25 m, is handed to a shared crowd (below) automatically. Measured reason: a Skeleton3D person costs
  about 0.5 ms of render CPU each on the desktop bench (50 all-skeleton: +23 ms render CPU), a crowd person
  practically nothing.
- **Crowd** (`scripts/people/crowd_mm.gd`): MultiMeshes skinned in the vertex shader
  (`shaders/people_crowd.gdshader`) from a 33 x 512 float texture of bone matrices baked at start from the same
  poses (16 animations x 32 frames). Per-instance palette indices give each person their own colours on a shared
  shape; `wardrobe_look(seed)` draws crowd looks from 24 shared shapes, so a crowd of any size is at most 48 draw
  calls (near + far detail per shape). Near (< 25 m) instances use the detailed mesh with props and cast shadows;
  far ones use the light mesh without shadows and update at half rate. API: `add(look, xform, anim, speed) -> id`,
  `set_xform`, `set_anim`, `set_speed`, `set_look`, `remove`, `winter`, `indoor`.
- **Lighting**: outdoors people use the look's two tones like everything else (`shaders/look.gdshaderinc`);
  `indoor = true` lights them like the rooms (`shaders/interior.gdshader` formula). The player's body switches
  with `interiors.inside`.
- **Character editor** (`scripts/people/editor.gd`, Control): every row of the old editor in the old order, plus
  face details, eye colour, scarf; a live 3D preview (own little world, turns slowly, drag to turn) with buttons
  to preview stand / walk / wave / sit / tray and winter clothes; Random, Reset, Done; Esc closes. Every click saves.
  Landscape: preview left, panel right; portrait (phone): preview on top.
- **Feature module** `scripts/features/avatar.gd`: gives the player a body in the saved look (hides player.gd's
  capsule at run time), turns it to face where it walks, plays idle / walk / run / jump from its motion, dresses
  it for winter by the game date (re-checked every 5 s), C opens the editor (old binding), `open_editor()`,
  `make_person(look)`, `make_crowd()`, `look`, `winter`, signal `look_changed` (for multiplayer's `look` message).

## Clothing variety and seated poses (second pass, 3 Dec 2026)

Owner's requests: CSU green on at most 1 in 6; more colours and styles; winter coats on most people outdoors
from November to March; seated students not raising arms. All **placed by rule** (no survey of what CSU students
wear); no logos, no prints of any brand.

- **Colours** (`look.gd`): five more tops (burgundy, olive, denim, camel, lavender; 16 in all), three more trousers
  (denim, light denim, khaki), two more hat and shoe colours (grey, camel). Lists only grow at the end, so old
  saves keep their colours; an old client shown a new colour falls back to its default. Random looks draw colours
  by weight (`TOP_W`, `HAT_W`, `PANTS_W`, `COAT_W`): neutrals and dark colours most, CSU green 6% of tops and hats,
  3% of coats. Measured over 2000 crowd looks: green on 10% outdoors in December, 7% indoors, 8% in summer.
- **Styles** (`body_mesh.gd`): sweater (ribbed hem, cuffs, crew neck), shirt (collar, placket, rolled sleeves),
  puffer (bulkier, quilted bands), long coat (to the knee, hanging round each thigh so it follows the legs, belt).
  The crowd draws stripes (on some tees and sweaters), checks (half the shirts) and the puffer's bands per pixel
  in `people_crowd.gdshader` (pattern in `INSTANCE_CUSTOM.a`); Person meshes stay plain.
- **Winter**: `is_winter` is now November to March (or deep snow). The crowd's wardrobe gives each of its 24
  shapes a coat style (`wcoat`: puffer, parka, long coat, or none for 1 in 6, who wear a warm top and a scarf) and
  each person a coat colour (`wcoatColor`), so the crowd stays at 24 shapes: 83% in coats outdoors in December. A
  quarter keep the coat on indoors in the cold months (`indoorCoat`). The player's look and the editor's Random
  have none of these fields: the player's winter coat is the plain coat in their top colour, as before.
- **Seated poses** (`anim.gd` `SEAT`): seated gestures are absolute (the old standing gesture plus the sitting arm
  offset put the forearm straight up). `sit` (listen: hands resting, head front), `sit_write` (pen moving),
  `sit_type` (laptop prop), `sit_read`, `sit_phone` (at the chest), `sit_eat` (fork to the mouth once per 8 s, about
  1 s), `sit_talk`, `sit_raise` (only when `Rules.hands_up` picks someone). Baked rows 16 to 18 added
  (`sit_write`, `sit_raise`, `sit_talk`); crowd props add pencil, laptop and fork.
- Checks in `tools/people/test_people.gd` (`_clothes_checks`, `_seated_checks`).

## Checklist rows

| Row | New status | Why |
| --- | --- | --- |
| People: Shared rig, looks from body, height, skin, face, hair, headwear, clothing | **done** | built, tested (`tools/people/test_people.gd` 0 fails), screenshots below, cost measured |
| People: Varied faces, skin tones, hair, head coverings, all genders, no stereotypes; winter clothes in winter | **done** (the system); the crowds that use it are other parts | 6 face shapes x 8 details x 6 eye colours, 12 skins, 13 hair styles, 4 head coverings; random looks independent of build and skin; winter dressing by date, shown in `lineup_winter.png` |
| Player: Character editor (old options + height, face, facial hair, lanyard) | **done** on desktop | all old rows + new ones, live preview, saves; tested by pressing controls in `test_people.gd`. Web save through `localStorage` runs in headless Chromium (`tools/test/web_saves/run.sh`) |
| Player: Old saved looks load (`csu.look`) | **done** in a browser test | `tools/test/web_saves/run.sh`: three.js-written looks load from `localStorage` in headless Chromium and round-trip back to the three.js reader; not yet seen with a real save on csusimulator.com |
| Multiplayer: 50 players at once | **in progress** (drawing side only) | 50 Person players + 200 crowd at the spawn in phone mode: +62 draw calls, +278k primitives, about +1 ms; networking is the multiplayer part |
| Player: Walk, run, jump, collision | unchanged (in progress) | the body now animates walk / run / jump from the player's motion; the row's own checks belong to the player part |
| Dining: Students queue, carry trays, sit and eat | unchanged (not started) | the animations exist (`queue_idle`, `carry_tray`, `sit_eat`, tray prop); the dining part places them |

## Files

- `scripts/people/look.gd`, `anim.gd`, `body_mesh.gd`, `person.gd`, `crowd_mm.gd`, `editor.gd` (new folder)
- `shaders/people_skin.gdshader`, `shaders/people_crowd.gdshader`
- `scripts/features/avatar.gd`
- `tools/people/test_people.gd` (checks), `tools/people/shot.sh` (screenshots with only this module loaded)
- `research/people-2026-12-03.md`

No `class_name`, no imports, no baked chunks, no manifest part, nothing added to the first download.

## How to test

```
godot --headless --path . --script res://tools/people/test_people.gd      # PASS/FAIL lines, exits 1 on a failure
godot --headless --path . --quit-after 300 -- --avatar-crowd=100 --avatar-players=20 --avatar-anims
tools/people/shot.sh shots/avatar/lineup_summer.png --nohud --avatar-lineup --avatar-winter=0 --cam=-3.2,1.5,66.6,-3.2,1.0,72.5
tools/people/shot.sh shots/avatar/anims.png --nohud --avatar-anims --avatar-winter=0 --cam=-3.2,1.5,66.6,-3.2,1.0,72.5
tools/people/shot.sh shots/avatar/editor.png --avatar-editor
```

Switches (desktop `--x`, web `?x`): `avatar-lineup`, `avatar-anims`, `avatar-crowd=N`, `avatar-players=N`
(`avatar-lod=M`), `avatar-editor`, `avatar-winter=0|1`. In play: C opens the editor.

## Screenshots (`shots/avatar/`)

- `lineup_summer.png`: twelve varied people (hijab, turban, long, curly, braids, bald, cap, beanie, locs, bun,
  coily, ponytail; skin tones from the lightest to the darkest; all builds and heights).
- `lineup_winter.png`: the same twelve on 3 Dec in winter clothes (coats, scarves, boots, beanies; hijab and turban kept).
- `anims.png`: walk, run, idle, sit, sit_eat (fork), carry_tray (tray), queue_idle, jump, wave, phone, talk, sit_floor.
- `faces_a.png`: close-up of faces, frames, sunglasses, lanyard badge.
- `editor.png` (desktop) and `editor_phone.png` (390 x 844 portrait).
- `crowd200.png`: 200 crowd walkers round the spawn (crowd_mm.gd).
- `indoor_berkman.png`: people in Berkman's floor-1 corridor, lit like the rooms.
- `bench.png`, `bench_crowd200_players50.png`.

## Measured cost (desktop bench at the spawn, 1280 x 720, 14:00, other modules off, back to back)

| Case | Draw calls | Primitives | avg ms |
| --- | --- | --- | --- |
| without avatar | 657 | 814,382 | 10.3 |
| with avatar (the player's body replaces the capsule) | 657 | 810,842 | 11.8 |
| + 200 crowd + 50 players | 716 | 1,084,408 | 15.0 |
| phone mode, without | 638 | 698,468 | 11.5 |
| phone mode, with | 638 | 694,928 | 11.8 |
| phone mode, + 200 crowd + 50 players | 700 | 976,462 | 12.7 |
| indoors (Berkman corridor), without / with | 32 / 32 | 45,456 / 44,276 | 3.4 / 3.8 |

The machine is shared, so compare draw calls and primitives; ms only within a pair. The 200 + 50 case is a stress
case placed within 120 m of the spawn. Building the mesh for one look takes about 3.4 ms (cached by shape); the
bone texture is built once at start.

## Sources

`research/people-2026-12-03.md`: the old game's files read (the spec), written references for the hijab and the
dastar (approximate shapes), and the choices made without a source.

## Labels

- Rig, animations, clothing shapes: the old game's (approximate; generic people, not anyone real).
- Hijab and turban shapes: **approximate** (written descriptions, no photo used).
- New face shapes, face details, eye colours, stubble, goatee, scarf, random-look rates, winter rule:
  **no reference** (generic, recorded in the research note).

## Open problems

- Web: `localStorage` save/load and the editor on touch screens are written but not run in a browser here.
- Skeleton3D people cost about 0.5 ms render CPU each in this renderer; the budget (8 desktop / 4 phone) hides
  it. If more close-up people are needed (a full classroom seen from the front), give them crowd_mm.gd directly.
- Faces are simple (eyes, brows, nose, lips on an egg); no hands' fingers; arms are tubes. Collision is not part
  of a person (crowd and players modules decide).
- Crowd far instances update at half rate: a person crossing the 25 m line can vanish for one frame.
- A few headless runs print RID errors at exit; they also appear with this module turned off (6 and 10 errors in
  2 of 6 runs without it), so they are not from this part.
- While another module failed to parse, `main.gd` stopped loading every module (see integration request 2).

## Integration requests

1. `scripts/player.gd` — drop the placeholder capsule (avatar.gd hides it at run time today). In `_ready()`,
   delete the block from `var body := MeshInstance3D.new()` through `add_child(body)` (the CapsuleMesh and its
   solid.gdshader material), and change the header line "The body is a placeholder capsule until step 7 (rigged
   characters)." to "The body is drawn by scripts/features/avatar.gd (scripts/people/person.gd)."
2. `scripts/main.gd` `_load_features()` — keep going when one module fails to load:
   ```gdscript
   		var scr = load("res://scripts/features/%s.gd" % n)
   		if scr == null or not scr.can_instantiate():
   			push_error("feature %s failed to load" % n)
   			continue
   		var node: Node = scr.new()
   ```
   (replacing `var node: Node = load("res://scripts/features/%s.gd" % n).new()`).
3. `DESIGN.md` parity checklist, People: "Shared rig, looks ..." → done (`docs/parts/avatar.md`); "Varied faces,
   skin tones ... winter clothes in winter" → done (system; crowds use it). Player: "Character editor ..." → done
   on desktop (web save untested); "Old saved looks load" → in progress (format loads; browser read untested).
   Multiplayer "50 players at once" → in progress (drawing measured: +62 draw calls, about +1 ms in phone mode).
   Content table: add a row "People (rig, looks, clothes) | approximate / no reference | docs/parts/avatar.md".
4. For other parts: make people with `main.features["avatar"].make_person(look)` (few, close: player-like) or
   `make_crowd()` + `CrowdMM.wardrobe_look(seed)` (many). Multiplayer: send `look` on `avatar.look_changed`;
   draw peers with `make_person(Look.clean(msg.look))` (they fall back to the crowd past 25 m by themselves).
   Settings (key rebinding): the editor key is C (`KEY_C` in avatar.gd `_unhandled_key_input`).
   Title screen "Customize": call `main.features["avatar"].open_editor()`.
