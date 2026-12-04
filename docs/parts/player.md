# Part: player (movement, camera, bike, Extras, touch controls), 3 Dec 2026

## What was built

- **`scripts/player.gd`**, rewritten. The numbers are the old game's (`src/main.js`), checked by
  `tools/player/test_player.gd`.
  - Speeds: walk 2.3 m/s, run 6.5 m/s (Shift, the touch stick pushed past its rim, or the touch Run toggle).
  - Speed eases toward the target: grip 9 /s on the ground, 1.3 /s in the air, 2.2 /s on the bike. The body turns
    toward where you steer.
  - Jump: 5.2 m/s up against 14 m/s² gravity. Integration is the old game's (gravity applied on the jump frame).
  - New because the world now has real collision:
    - steps up to 0.45 m are climbed (the old "roof counts as floor within 0.45 m" rule);
    - slopes up to 45° are walked.
  - Old rule kept: indoors there is no jumping, no bike and no toys.
  - `player.drive`, `player.frozen`, `yaw`, `pitch`, `cam` and `arm` behave as before. `drive` now stops dead when
    it is cleared.
- **Camera** (in `player.gd`).
  - Third person, 4.6 m back (6.4 m on the bike), target 1.5 m high, over the right shoulder at 0.42 m.
  - Q swaps the shoulder. V switches to first person: eye 1.66 m (1.55 m on the bike), body hidden.
  - Field of view widens with speed (+1.2° per m/s over 5, at most +7°). Pitch runs from -1.2 to 0.5.
  - Indoors: the camera pulls in to 2.6 m, the shoulder offset drops to 70 %, and the near plane is 0.1 m.
  - Walls:
    - SpringArm3D with a 0.25 m probe on the current collision layer;
    - a shoulder ray shortens the side offset so the arm never starts inside a wall;
    - the body hides when the camera is pressed within 0.7 m of it.
  - Portrait: 90° field of view and +0.9 m distance (kept from step 2).
- **Bike** (`scripts/player/bike.gd`, plus state in `player.gd`).
  - The old game's generic bike, built in code: 3 draw calls; the wheels turn and it leans on its stand when parked.
  - It starts parked beside the spawn.
  - Keys: E rides it within 4 m and gets off 0.7 m to the side; B calls it 1.3 m to your side.
  - Speeds: 7 m/s, or 11 m/s with Shift; it turns at most 2.6 rad/s and loses speed when it hits a wall.
  - It rides on any outdoor ground, as in the old game.
  - Walking indoors while riding gets you off; the bike stays at the last outdoor spot.
- **Extras**: behind the Extras toggles, all off by default as in the old game. Old numbers:
  - **Double jump**: 4.8 m/s.
  - **Glider**: hold jump while falling to fall at 1.4 m/s.
  - **Charge jump**: hold Z for up to 1.1 s; you spring at 5.2 + 13 × charge m/s.
  - **Rope swing**: hold R.
    - The line goes to the nearest wall at least 7 m above you, 4–75 m ahead (a fan of 20 rays).
    - It reels in at 13 m/s, swings as a pendulum and bounces off walls.
    - Let go to fly; jump to hop off.
  - **Wall run**: sprint along a wall in the air for up to 1.8 s, with gravity at 4 m/s² and the fall capped at
    0.9 m/s. Jump kicks off at 6.2 m/s up.
  - **Ledge grab**: falling past an edge 0.4–1.95 m above your feet catches it. Jump climbs up; back lets go.
- **Body** (`scripts/features/player_extras.gd` + `scripts/player/body.gd`).
  - Uses the avatar part's `person.gd` in the saved look; makes one itself if `avatar` is off.
  - Animations follow the measured ground speed, grounded state, jumping and seat state: idle, walk, run, jump,
    sit, sit_floor (`player.seat()` / `stand()`).
  - `body.gd` adds the poses the rig has no animation for, blended in and out:
    - riding with pedalling (old numbers);
    - hanging from a ledge or rope (arms up);
    - charge crouch;
    - gliding (arms out; new, the old game had no glider pose);
    - leaning 0.3 rad off a wall on a wall run.
- **Prompt**: on desktop, "E · Ride", "E · Get off", "B · Call bike", "Space · Climb up", "R · Let go" and
  "Space · Kick off", bottom centre (the old game's prompt). It is hidden while the interiors' own button shows.
- **Touch controls** (`scripts/player/touch.gd`). Shown on phones, with `?phone`, with `--touch`, and on the web
  when the pointer is coarse.
  - Stick: floats under the left thumb, with a resting ring; past the rim it runs.
  - Camera: the right thumb drags it (0.005 rad per screen point, as in the old game).
  - Round buttons, bottom right:
    - Jump (hold to glide);
    - Run (toggle);
    - Use: the prompt, so Ride / Get off / Call bike, or "Use" for an elevator or door (`interiors._use()`);
    - View: right shoulder → left shoulder → first person;
    - Swing and Charge appear only with their Extras on.
  - Size follows the short side of the canvas. On a 390 × 844 pt phone a button is about 58 pt across and Jump
    about 76 pt; Apple's minimum touch target is 44 pt.
  - Touches on other HUD buttons are left to them.
- **Settings**: reads `main.features["settings"].values` (the old `csu.settings` names).
  - `keys`: web codes such as "KeyW" or "ShiftLeft", mapped to physical keys; Godot keycodes are accepted too.
  - The six Extras toggles.
  - Reapplied on its `changed` signal. Without settings, the old defaults are used.

Test switches (desktop `--x`, web `?x`): `extras=all|doubleJump,glider,...`, `player-view=first|left`,
`player-ride`, `player-sit=sit|sit_floor`, `touch`.

## Checklist rows (Player)

| Row | New status | Why |
| --- | --- | --- |
| Walk, run, jump, collision (main.js) | **done** | Built to the main.js numbers and checked by `tools/player/test_player.gd`: 44 checks, 0 failed (`shots/player/test_log.txt`).<br>Walk 2.300 m/s, run 6.500 m/s, stop.<br>Jump apex 0.923 m, the old game's own 60 fps result.<br>Steps up 0.4 m but not 0.6 m; walks 30° but not 50°; the wall stops it.<br>Step 3b Berkman tour (`--tour=bh`, `shots/player/tour_bh/tour_log.txt`): 13 checks, 0 failed. |
| Camera: third person, shoulder swap, first person, indoor limits | **done** | Checked in `test_player.gd`: 4.6 m behind, ±0.42 m shoulder, eye 1.66 m with the body hidden, 2.6 m indoors.<br>No clipping with a wall behind, outdoors and indoors (layer 4), or with a wall at the shoulder.<br>Screenshots below. |
| Bike | **done** | Ride, get off, call; 7 and 11 m/s measured; no jumping on the bike, no bike indoors; pedalling pose.<br>Checked in `test_player.gd` and in the real world (`player_tour.gd`: 10.99 m/s riding on campus). |
| Extras: double jump, glider, rope swing, wall run, ledge grab, charge jump | **done** (desktop) | All six built behind the toggles (off by default) and checked on the test course: charge apex 11.68 m (old game: 11.68 m), glider falling at 1.40 m/s, ledge caught and climbed, wall run 3.3 s in the air, swing.<br>Glider and swing also checked in the real world.<br>Two deliberate changes from the old game: the climb's forward part and the wall-run direction (research note). |
| Touch controls and portrait layout | **done** on a desktop emulating a phone; **not tested on a real phone** | Stick, Jump, Run, Use, View (+ Swing, Charge).<br>Checked in 390 × 844 portrait and 844 × 390 landscape with `?phone` and injected touches: past the rim runs (6.5 m/s), the Jump button jumps, release stops (`shots/player/tour_touch_log.txt`).<br>Not yet run in a phone browser: this part may not export. |
| Player: Character editor / old saved looks | unchanged (avatar part) | – |

## Files

- `scripts/player.gd` (rewritten)
- `scripts/player/bike.gd`, `scripts/player/body.gd`, `scripts/player/touch.gd` (new folder)
- `scripts/features/player_extras.gd`
- `tools/player/test_player.gd`: headless checks on a test course
- `tools/player/player_tour.gd`: real-world screenshots and checks (`which` = main, touch or swing)
- `tools/player/probe_tour.gd`: debug walk with contact printout
- `research/player-2026-12-03.md`

No `class_name`, no imports, no chunks, no manifest part, nothing added to the first download.

## How to test

```
godot --headless --path . --fixed-fps 60 --script res://tools/player/test_player.gd       # 44 CHECK lines, exit 1 on a failure
godot --path . --resolution 1280x720 -- --tour=bh --tour-out=shots/player/tour_bh --time=2026-12-03T14:00
godot --path . --resolution 1280x720 -- --tour=main --tour-script=res://tools/player/player_tour.gd --tour-out=shots/player --time=2026-12-03T14:00
godot --path . --resolution 390x844 -- --phone --tour=touch --tour-script=res://tools/player/player_tour.gd --tour-out=shots/player --time=2026-12-03T14:00
godot --path . --resolution 844x390 -- --phone --tour=touch --tour-script=res://tools/player/player_tour.gd --tour-out=shots/player --time=2026-12-03T14:00
```

By hand, desktop:

- Click to capture the mouse. Keys: WASD, Shift, Space, E / B (bike), Q / V (camera).
- `--extras=all` turns the toys on: hold R (swing), hold Z (charge), hold Space while falling (glide).
- `--touch` shows the phone controls on a desktop; mouse clicks act as touches.

## Screenshots (`shots/player/`)

| File | What it shows |
| --- | --- |
| `01_character_walking.png` | The character walking outdoors, third person (with the parked bike) |
| `02_character_standing_right_shoulder.png` | Standing, right shoulder |
| `03_shoulder_swapped_left.png` | The shoulder swapped to the left |
| `04_first_person.png` | First person |
| `05_bike_parked.png` | The bike, parked |
| `06_bike_riding.png` | Riding on the street (Chester Ave bike lane) |
| `07_charge_crouch.png` | The charge crouch |
| `08_glider.png` | Gliding down beside the Student Center, about 10 m up |
| `09_rope_swing.png` | Hanging on the rope |
| `10_touch_portrait.png`, `11_touch_stick_portrait.png` | Touch layout, 390 × 844 |
| `10_touch_landscape.png`, `11_touch_stick_landscape.png` | Touch layout, 844 × 390 |
| `12_sit_floor.png` | Sitting on the ground |
| `tour_bh/01..08` | The step 3b walk with the new player (indoor camera at 2.6 m: `06_floor3_corridor.png`) |

## Measured cost

Desktop bench, 1280 × 720, 14:00, all other modules on. Runs were back to back, in pairs, at load average 4–6.

| Case | Draw calls | Primitives | avg ms |
| --- | --- | --- | --- |
| spawn, without `player_extras` | 731 / 731 | 923,785 / 923,905 | 13.46 / 12.18 |
| spawn, with | 733 / 733 | 923,869 / 923,869 | 12.66 / 12.58 |
| Berkman floor 3, without / with | 201 / 201 | 686,971 / 686,967 | 9.14 / 8.25 |

- `player_extras` costs 2 draw calls (the prompt text); its milliseconds are within noise.
- `player.gd` itself:
  - the bike: 3 meshes, about 1,200 triangles, 180 m view range;
  - 1 shoulder ray per physics frame;
  - in the air with Wall run or Ledge grab on, up to 6 more short rays;
  - the rope-swing fan (20 rays) only when R is pressed.
- No per-frame allocations beyond Godot's ray result dictionaries.
- The player is always drawn by a skeleton (`always_near`), as in the avatar part.

## Sources

`research/player-2026-12-03.md`:
- the old game's `main.js`, `settings.js` and `character.js` (the spec, read this session);
- Apple's HIG minimum touch target (44 pt) and WCAG 2.5.5, viewed 3 Dec 2026;
- the choices made without a source.

## Labels

- Movement, camera, bike and Extras numbers: the old game's.
- The bike's shape: **approximate** (the old game's generic bike, no brand).
- Step-up height, slope limit, indoor camera distance, glider pose, climb and wall-run changes, touch sizes:
  **no reference** (rules, recorded in the research note).

## Open problems

- **Untested in a browser and on a real phone.** Touch is tested with injected events on a desktop. The web-only
  code paths have not run: the `matchMedia('(pointer: coarse)')` check and the touch look scaled by
  `screen_get_scale`.
- **Taking over the body from avatar.gd.** `player_extras.gd` turns off `avatar.gd`'s `_process`, so two modules do
  not fight over the player's animation. It then repeats avatar's chores (winter clothes every 5 s, its test
  walkers) using avatar's internals (`_winter_now`, `_test`, `_move_test`, `_crowd`); see integration request 2.
- **Rope swing range.** The anchor needs a wall 4–75 m away, as in the old rule. From the spawn facing north the
  Student Center is only 2.6 m away, so nothing is hooked; facing west works (5.9 m).
- **One failed run of the Berkman tour.** It ran with every module and while `minimap.gd` (another part) failed to
  parse, so no module was set up. It got stuck at the floor 2 elevator landing. The repeat with only avatar and
  player_extras passed 13 of 13, as did a direct probe of that spot (`probe_tour.gd`). Re-run the tour with every
  module once the others parse.
- **A hidden window can hang a tour.** Screenshots wait for `frame_post_draw`, which never comes while the window
  is hidden (macOS); one run hung like this and was killed.
- **Seated camera.** The camera pivot stays at 1.5 m, so a seated player is seen from above and close.
- **Debug print.** `start_swing` prints its rays only when the environment variable `PLAYER_DEBUG` is set.

## Integration requests

1. **DESIGN.md, parity checklist, Player.** Replace the rows with:
   ```
   | Walk, run, jump, collision (main.js) | done (main.js numbers; 0.45 m steps, 45° slopes; tools/player/test_player.gd 44/44; docs/parts/player.md) |
   | Camera: third person, shoulder swap, first person, indoor limits | done (4.6 m / 6.4 m bike / 2.6 m indoors, Q shoulder, V first person, no wall clipping; tested) |
   | Bike | done (E ride / get off, B call, 7 / 11 m/s, outdoors only; tested) |
   | Extras: double jump, glider, rope swing, wall run, ledge grab, charge jump | done on desktop (behind the Extras settings, off by default; tested on a test course and on campus) |
   | Touch controls and portrait layout | in progress (stick + Jump / Run / Use / View (+ Swing, Charge) built and tested with ?phone on a desktop, portrait and landscape; not yet on a real phone) |
   ```
2. **`scripts/features/avatar.gd`** (its owner). Add `var drive_player_body := true`, and in `_process` skip the
   player-body block (from `var pos := _player.global_position` through `person.indoor = ...`) when another
   module sets it to false. `player_extras.gd` would then set `avatar.drive_player_body = false` instead of
   `set_process(false)` and stop repeating avatar's winter and test-walker chores. Until then the current
   take-over works.
3. **`scripts/main.gd` `_load_features()`.** Same as the avatar part's request 2: skip a module that fails to load
   instead of stopping. Today one broken module (minimap.gd at 11:36) stops `player_extras` and every other module
   from being set up.
4. **For other parts.**
   - Seats: `main.player.seat(Transform3D, "sit")` / `stand()`; any move key stands the player up.
   - Viking Run disqualification, as in the old `run.update`: `player.riding`, `player.toy != ""`,
     `player.charge > 0`, `player.air_jump_used`.
   - The touch Use button already triggers `interiors._use()` when its prompt is shown.
   - The settings panel's Extras toggles reach the player through the `changed` signal; nothing else is needed.
