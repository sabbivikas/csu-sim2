# Phase 0: movement and animation (anim agent, 4 Dec 2026)

## What was built

- **Retargeting, done offline** (`tools/anim/retarget.gd`, `tools/anim/bake.gd`). 14 Mixamo clips from
  `~/Documents/heatmap-assets/mixamo/` are copied to `assets/anim_src/`. That folder is gitignored and has a
  `.gdignore`, so the clips are never imported, exported or committed. They are read at bake time with
  `FBXDocument`; only the animation is used and the meshes are dropped. Bones are mapped through Godot's
  `BoneMap` with `SkeletonProfileHumanoid` (Mixamo names → profile names). The motion is then baked onto our own
  eleven-bone rig (`scripts/people/anim.gd`) using world-space delta retargeting:
  - `G_ours = M·G_src·G_src_rest⁻¹·M⁻¹ · A_b`, where M is a 180° turn and A_b turns our arms-down rest pose
    into Mixamo's T-pose.
  - Local rotation = `parent⁻¹ · global`.
  - Pelvis offset = the hips' motion × the hip-height ratio (0.974), with root motion removed.
  - Gait loops are rotated so that cycle 0 starts as the left foot lands. Walk and run therefore phase-sync when
    blended.
  - Speed per clip is measured from our rig's planted foot.
- **Output: `assets/anim/clips.res`**, an AnimationLibrary of 14 compressed Animations (`Animation.compress()`
  plus a compressed resource file). Each has one rotation track per bone and a pelvis position track.
  **128,373 bytes** in total (budget 3 MB).
- **Runtime** (`scripts/people/clips.gd`, new): `ResourceLoader.load_threaded_request` runs the first time anyone
  animates. Until it lands (about 14 ms on desktop), the old procedural animation is used. Each clip is decoded
  once to a flat array, so sampling is two array reads and an nlerp per bone. There are also quaternion pose
  helpers, FK, and the crowd's baked rows.
- **Per-person controller** (`scripts/people/person.gd`). This replaces an AnimationTree; the reasons are under
  Decisions.
  - **Locomotion:** the speed drives the blend from idle to walk (0.05–0.5 m/s) and from walk to run
    (2.8–3.8 m/s). Playback rate is matched to the speed: the stride per metre comes from the clips. Walking
    with `phone` uses Walking While Texting.
  - **Foot locking:** a two-bone leg IK pins a foot where it lands and lets it go as the clip lifts it (fully at
    10 cm). It re-plants if the foot is stretched more than 30 cm.
  - **Other layers:**
    - Landing dip after a jump, deeper for harder landings.
    - Rising and falling air poses, driven by the measured vertical speed.
    - Stairs: leaning in going up, softer knees going down. The person measures its own vertical speed, so no
      calls are needed from player.gd.
    - Leaning into turns, from the measured turn rate.
    - 0.5 s blends when sitting down or standing up.
    - Standing up from the floor uses the Getting Up clip.
  - **Sitting:** Sitting Idle for `sit`, Sitting Talking for `sit_talk`, and Seated Idle (desk) for type, write,
    read, eat, drink, phone and raise. The procedural seated arms (`SEAT`) are laid over the desk clip, so props
    stay in the hands. Seated clips are shifted so the pelvis sits at -0.40 m, as before, so existing seats still
    fit.
  - **Standing gestures:**
    - `phone` uses Texting While Standing; `talk` uses Standing Arguing, damped to 55%.
    - `lean_wall` (new) uses Leaning.
    - Every prop gesture (tray, door, point, raise, board, queue, drink…) keeps anim.gd's arms over the clip's legs.
  - **Idle variety:** after 7–16 s standing still, NPCs look around, text (with the phone prop), take a call or
    yawn. The player's own body only looks around or yawns. Nobody does this while lying down.
  - **Emotes:** `play_emote(name)` takes `wave`, `dance1`, `dance2`, `dance3` (`dance` means dance1) and `yawn`.
    There is also `stop_emote()`, `emote_length(e)` (wave 2.6 s, dances 8 s) and `emote()`. These match what
    net.gd already calls. Emotes stop when the person moves.
    - The emotes are **procedural**: the clips are missing (see the download list below). Wave and yawn move
      only the arms and head; dances move the whole body at 120 bpm.
    - New: `emote_local(e)` is for the local player's own emote. It plays the emote and calls
      `main.features.net.send_emote(e)` when that exists (net agent's request).
  - **Sleep:** new animation `sleep` (procedural, lying on the back, breathing). Its origin is on the mattress
    top, with the head toward +Z.
- **Crowds** (`crowd_mm.gd`):
  - The bone texture is baked procedurally at start. When the clips land it is re-baked from them in place, once
    (12 ms):
    - Walk and run cover one clip gait cycle.
    - The idle and seated rows use the clips.
    - Gesture rows keep their procedural arms.
    - New row: `sleep`.
  - The crowd's stride per metre switches to the clips' stride, so far walkers don't slide either (clip-only
    slide is about 2 cm, below).
  - LOD is unchanged: clips plus IK only for the `max_near` skeletons (8 desktop, 4 phone; the player always);
    everyone else is drawn from the baked texture in the MultiMesh.
- **Net agent's request:** `_rank_all` now skips people who are not visible in the tree, so hidden indoor NPCs
  no longer hold full-character slots.
- **`scripts/player/body.gd`**: unchanged. It still lays the ride, hang, crouch and glide poses over the
  skeleton after person.gd, and works with the new poses.

## Files

| File | What |
| --- | --- |
| New: `scripts/people/clips.gd` | loader, sampler, pose helpers, crowd rows |
| Changed: `scripts/people/person.gd` | controller, emotes, foot IK |
| Changed: `scripts/people/anim.gd` | `sleep`, `lean_wall`, `EMOTES`, `emote_pose`, `_lying`, the `sleep` baked row, `clip_stride` |
| Changed: `scripts/people/crowd_mm.gd` | re-bake from the clips |
| `assets/anim/clips.res` | 128 KB, goes in Git |
| `tools/anim/retarget.gd` | BoneMap/profile mapping and the retarget math |
| `tools/anim/bake.gd` | the clip list and the bake |
| `tools/anim/analyse.gd` | per-clip root motion, loop and foot report |
| `tools/anim/test_anim.gd` | headless checks and numbers |
| `tools/anim/tour.gd`, `tools/anim/strip.gd` | screenshots |
| `assets/anim_src/*.fbx` | local only: gitignored, with a `.gdignore` |

## How to test

```
gtimeout 600 godot --headless --path . --script res://tools/anim/test_anim.gd          # 42 checks + numbers
gtimeout 600 godot --headless --path . --script res://tools/anim/bake.gd               # re-bake clips.res (needs assets/anim_src)
godot --path . --resolution 1280x720 --script res://tools/anim/tour.gd                  # shots/anim/tour_*.png
godot --path . --resolution 1280x720 --script res://tools/anim/strip.gd -- walk|run    # shots/anim/strip_*.png
# 200 people bench (desktop; in Chrome use the same as ?query): A/B against the old procedural animation
godot --path . -- --bench --bench-seconds=8 --nohud --avatar-crowd=200 --avatar-players=30 [--anim-procedural]
godot --path . -- --bench --bench-seconds=8 --nohud --avatar-players=200
```

`--anim-procedural` (web: `?anim-procedural`, read through the user args) turns the clips off, for A/B tests.
The bench switch already exists in avatar.gd: `avatar-crowd=N` gives N crowd walkers and `avatar-players=N`
gives N person.gd walkers, as remote players are. No main.gd hook was needed.

## Numbers (this Mac, 4 Dec 2026; other agents were running Godot at the same time, so frame times are noisy)

**Tests**
- `test_anim`: 0 fails.
- `tools/people/test_people.gd`: 0 fails before and after.
- `tools/player/test_player.gd`: 44 checks, 0 failed, before and after (the two baseline failures the brief
  mentioned were already gone here).

**Size and load**
- clips.res: 128,373 bytes. Synchronous load 13.8 ms. Crowd texture re-bake 11.8 ms, once.

**Clip speeds at rate 1**

| Clip | Speed | Per gait cycle |
| --- | --- | --- |
| walk | 1.82 m/s | 1.88 m |
| run | 2.66 m/s | 2.13 m |
| jog | 1.93 m/s | – |
| texting walk | 0.85 m/s | – |

**Foot slide per step** (world position of the sole point under the ankle, while planted)

| Case | Clips + speed match only (crowd) | With foot locking (people with a skeleton) |
| --- | --- | --- |
| 1.2 m/s straight | max 3.3 cm, mean 2.1 cm | **0.0 cm** |
| 1.4 m/s straight | max 3.2 cm, mean 2.1 cm | **0.0 cm** |
| 2.3 m/s (player walk) | max 3.2 cm, mean 2.2 cm | **0.0 cm** |
| 6.5 m/s (player sprint) | max 2.5 cm, mean 1.5 cm | **0.0 cm** |
| 1.4 m/s turning 90°/s | max 11.6 cm | **max 0.2 cm** |
| stopping from 2.3 m/s | max 0.6 cm | **max 1.2 cm** |

The requirement (< 3 cm) is met wherever a skeleton is drawn. Far crowd people (baked, no IK) slide about 2 cm
on average and at most 3.3 cm.

**CPU**
- About 30 µs of CPU per near person per frame (clips, layers and IK; 30 people, headless). With 8 skeletons
  that is about 0.25 ms per frame.

**Frame time, 200 people, native** (Mac, gl_compatibility, 1280×720, vsync off)

| Scene | With clips | Procedural (old) |
| --- | --- | --- |
| 200 crowd + 30 person.gd players | 130 fps, avg 8.4 ms, p95 10.2 ms | 124 fps, avg 8.3 ms |
| 200 person.gd players | 104 fps, avg 9.2 ms, p95 10.8 ms | 94 fps, avg 10.5 ms |

Both scenes are well over 60 fps natively. **Chrome is not measured yet**: run the same switches as a query.

**Other checks that pass**
- Stairs: the up factor reaches 0.93 with the torso leaning 0.16 rad forward; the down factor reaches -0.93.
- Landing dip: 0.128 m.
- Sitting pelvis: -0.40 m. Standing up returns it to -0.01 m.
- Getting up from the floor follows the clip from -0.81 m to -0.01 m.
- Sleep: head 0.11 m above the mattress.
- All four emotes play; the waving hand reaches 1.68 m.
- Idle variety appears within 90 s.

**Screenshots** (`shots/anim/`)
- `strip_walk.png`, `strip_run.png`: 8 phases of each cycle.
- `tour_walk.png`, `tour_run.png`, `tour_stairs.png`.
- `tour_sit_sleep_emotes.png`: sit, typing, sit-talk, sleep, wave, three dances.
- `anims.png`: the campus line-up.
- `bench_clips.png`, `bench_procedural.png`, `bench_players_clips.png`.

## Overnight decisions

- **Baked our own 11-bone tracks offline** (BoneMap + SkeletonProfileHumanoid in a tool script) instead of a
  humanoid Skeleton3D per person. Why:
  - Our people are procedural meshes skinned to 11 bones, and the crowd is drawn from a baked bone texture.
  - A 50+-bone humanoid skeleton per person would mean new meshes and a new crowd shader, and it would cost more
    CPU per skeleton, which is already the measured bottleneck (about 0.5 ms each).
  - Baking keeps player, NPCs, roommates, remote players and crowds all on the same clips.
- **A cheap layered controller in person.gd instead of AnimationTree.** Why:
  - We need clip legs with procedural arms, gestures and props, foot IK and crowd baking from the same data.
    An AnimationTree per person would still need all of that as custom code, and it costs more per instance.
  - Only 8 people have skeletons; the rest are baked.
- **Loaded with `ResourceLoader.load_threaded_request` on first use, but shipped inside the pck, not fetched
  separately after the title.** Why: 128 KB (0.5% of the 25 MB budget) doesn't justify an HTTP side-load, and
  loading is threaded with a procedural fallback, so it never blocks the title or first play.
- **Foot slide is fixed with foot locking (IK) on top of speed matching.** Why: speed-matched clips alone give
  about 2–3 cm, which is borderline. With locking the slide is 0–1.2 cm, and turning and stopping are covered too.
- **Jog is baked but not in the blend chain.** Why: Mixamo Jogging (1.93 m/s) is almost the same speed as Walking
  (1.82 m/s), so it adds nothing between walk and run.
- **The player's sprint (6.5 m/s) plays Unarmed Run Forward at 2.3× speed.** Why: it is the only run clip on
  this Mac (2.13 m per cycle). The feet stay planted, but the cadence is fast. A faster run clip would fix it; it
  is on the download list.
- **Standing Arguing is used as the standing `talk`, damped to 55%.** Why: it is gesturing, not aggressive.
  Damping makes it a calmer conversation.
- **Smoking, fighting, kicking, boxing, zombie, pistol, cover, drunk, hit and fall clips are not used.**
  Why: the brief and the lead said not to use them.
- **Seated clips are shifted to the old pelvis height (-0.40 m).** Why: the seats in the existing interiors were
  placed for that height.
- **Emotes, sleep, yawn, jump, fall and land are procedural**, marked "needs a Mixamo download". Why: those
  files are not on this Mac.
- **Clips are not shown on far crowd people for emotes**: far people dance-less. Why: the crowd bakes only the
  base animation rows. Emotes are seen on the near characters; the relay only sends emotes within 60 m anyway.

## Not done / limits

- No Chrome frame-time measurement (lead). No web build was exported.
- Stairs are a procedural lean and knee lift. Feet are not placed on step edges (no ground raycasts), so the
  back foot can hover over the lower step. Mixamo stair clips would fix this.
- Sit down and stand up are 0.5 s pose blends, not clips. Only standing up from the floor uses a clip.
- Apartment 301's roommates are untouched. home.gd lays them in bed by rotating their whole body while they play
  `idle`; idle variety is off while lying down. `sleep` is available if the owner ever wants it there.
- When the clips land there is a one-off re-bake of about 12 ms (desktop; perhaps 30 ms on the web).

## Needs a Mixamo download

Download as FBX, **Without Skin**, 30 fps. For walks and runs leave "In Place" unchecked: the bake measures the
speed from root motion (in-place also works). Copy the file into `assets/anim_src/`, add a line to
`tools/anim/bake.gd` `CLIPS`, run the bake, and map it in person.gd (`CLIP_GESTURE` or the emote table).

| Mixamo name | Use |
| --- | --- |
| Waving (or Waving Gesture) | wave emote, wave idle |
| Hip Hop Dancing | dance1 |
| Macarena Dance | dance2 |
| Bboy Hip Hop Move (or Robot Hip Hop Dance) | dance3 |
| Sleeping Idle (or Laying Sleeping) | sleep in beds |
| Yawn | idle variety |
| Jump; Falling Idle; Falling To Landing (or Landing) | jump, fall, land |
| Ascending Stairs; Descending Stairs | stairs |
| Stand To Sit; Sit To Stand | sitting down and standing up from chairs, sofas, benches |
| Typing | seated typing |
| Writing (Sitting Writing) | seated writing |
| Eating (Sitting Eating) | dining |
| Carrying (Walking With Tray / Carrying Box) | tray |
| Texting (Sitting) | seated phone |
| Button Pushing | elevator buttons |
| Opening A Door (Open Door) | doors |
| Running / Fast Run | the player's 6.5 m/s sprint, without the 2.3× cadence |
| Left Turn 90; Right Turn 90 | turning on the spot |
| Sad Idle; Warming Up; Catwalk Walk Forward | from the brief's original list (idle variety, walk styles) |

## Integration requests

1. **`scripts/features/player_extras.gd`**: emote keys. The keys 1–4 are taken by the lift panel in home.gd,
   so these use X and F. Add:
   ```gdscript
   var _dance := 0

   func _unhandled_key_input(e: InputEvent) -> void:
   	var k := e as InputEventKey
   	if k == null or not k.pressed or k.echo or player.frozen or person == null:
   		return
   	if k.physical_keycode == KEY_X:
   		person.emote_local("wave")
   	elif k.physical_keycode == KEY_F:
   		_dance = _dance % 3 + 1
   		person.emote_local("dance%d" % _dance)
   	else:
   		return
   	get_viewport().set_input_as_handled()
   ```
   `emote_local` plays the emote and calls `main.features.net.send_emote(name)` when net is loaded (the net
   agent's request).
2. **`scripts/player/touch.gd`** (not mine): an "Emote" button that calls `person.emote_local(...)` the same way.
3. **`.gitattributes`** (lead): the brief says LFS. If wanted, add
   `assets/anim/*.res filter=lfs diff=lfs merge=lfs -text`. The file is only 128 KB, so plain Git is also fine.
4. **`DESIGN.md` "Overnight decisions"** (lead): copy the decision lines above.
5. **Optional, `scripts/features/ui.gd` on Play**: `preload("res://scripts/people/clips.gd").request()`. This
   starts the load exactly at Play. Without it, the load starts at the first animated person's first frame,
   which is fine.
6. **Optional, `scripts/features/avatar.gd`**: a `bench-people=N` alias for
   `avatar-crowd=N&avatar-players=30`. The existing switches already work, including in Chrome as a query.

## 4 Dec 2026 (later): emote, sleep and idle-variety clips

The owner's Mixamo downloads were copied from `~/Downloads` into `assets/anim_src/` (local only, gitignored and
`.gdignore`d; never commit them). The 14 original FBX files are not on this Mac, so the bake now **merges**.

- **`tools/anim/bake.gd`: merge by default.** It loads the existing `clips.res` and re-bakes only the clips whose
  FBX is in `assets/anim_src/`. `-- --only=a,b` limits the bake to the named clips, and `-- --fresh` starts from an
  empty library. After saving, every kept clip is compared key by key with the file as it was before. The bake exits
  1 if any clip changed or went missing. Result here: 14/14 original clips identical (also checked against a copy of
  the old file). New options: `ground` puts the lowest sole on the floor, `lie` sets the lying origin, and
  `legs_in` turns the thighs in.
- **`tools/anim/retarget.gd`: copes with "With Skin" files.** Those have bones named `mixamorig6_*` and an empty
  `Take 001` beside `mixamo_com`. The bone prefix is now detected from the Hips bone, and the take with the most
  tracks is used.
- **New clips in `clips.res`** (compressed track data per clip):

  | Clip | Mixamo source | Length | Size |
  | --- | --- | --- | --- |
  | `wave` | Waving Gesture | 1.47 s, 30 fps | 3.0 KB |
  | `dance1` | Hip Hop Dancing | 7.07 s, 30 fps | 15.5 KB |
  | `dance2` | Macarena Dance | 8.23 s, 30 fps | 16.9 KB |
  | `dance3` | Bboy Hip Hop Move | 2.20 s, 30 fps | 4.9 KB |
  | `yawn` | Yawn | 8.33 s, 15 fps | 8.3 KB |
  | `sleep` | Laying Sleeping | 1.73 s, 15 fps | 1.4 KB |
  | `sad` | Sad Idle | 2.80 s, 15 fps | 3.1 KB |
  | `warm_up` | Warming Up | 6.30 s, 20 fps | 9.4 KB |

  - Sleep is shifted so that the pelvis lies 0.11 m above the origin (the mattress top), centred, with the head
    toward +Z and the face up, the same as the procedural `_lying()`. The thighs are turned in 0.16 rad so the feet
    stay on a single bed.
  - **clips.res is now 195,711 bytes** (it was 128,373).
- **`scripts/people/person.gd`:**
  - **Emotes:** `dance1`, `dance2`, `dance3` and `yawn` play their clips once clips.res is loaded.
    - Standing, the clip drives the whole body; over a seat, only the upper body.
    - `emote_length()` comes from the clips: dance1 7.07 s, dance2 8.23 s, dance3 4 × 2.2 = 8.8 s, yawn 8.33 s.
    - The procedural versions are used until the library loads.
    - The emote blend is now an eased 0.45 s ramp instead of an exponential, which started with a jerk.
    - Foot locking lets go smoothly as a whole-body emote comes in. Before, it cut out at 50%, and the feet
      jumped up to 27 cm in one frame.
  - **Sleep:** `sleep` (legs `lie`) plays Laying Sleeping.
  - **Idle variety:** NPCs (not the player) can also do Sad Idle (6–12 s) or one round of Warming Up. Foot locking
    is eased off while these play, because they step.
- **Wave stays procedural, on purpose.** Mixamo's Waving Gesture is a low, two-handed gesture at the waist, with
  the knees bent. In the source the hands never rise above the shoulders. On our people it does not read as a wave
  (checked with `tour_emotes.gd -- --group=wave`), while the procedural raised-hand wave does. The clip is baked but unused.
  To try it, add `"wave"` to person.gd `EMOTE_CLIP`.
- **Crowd (`clips.gd` `baked_pose`):** the `sleep` row uses the sleep clip, slowed to two breaths per 8-second loop
  (crowd idle rows step at 4 frames a second). The `wave` row keeps the procedural arm, as before.
- **Real vs procedural now:**
  - **Real (clips):** idle, walk, run, walk_text, sitting (3), phone_call, text, talk, look, lean, get_up, dance1,
    dance2, dance3, yawn, sleep, and Sad Idle and Warming Up as NPC idle variety.
  - **Procedural:** the wave (emote and gesture), jump, fall and land (no FBX on this Mac), stairs, sit down and
    stand up, and the prop arm gestures.
- **Tests:** `test_anim` has 61 checks, 0 failed (it had 42). The new checks cover clip presence, soles on the
  ground, the sleep pose (face up, head toward +Z, pelvis at 0.11 m, nothing under the mattress), emote lengths
  from the clips, and that dance2 really plays the clip. `tools/test/all.sh`: all pass.
- **New tool: `tools/anim/tour_emotes.gd`.** It writes `shots/anim/emote_*.png`: each emote and variety clip at
  six moments, side views of the dances, and sleepers on beds. Options: `-- --group=dance1,yawn --times=0.5,1.0`
  and `--only=0|1|2|side|sleep`. The tour.gd row is spaced wider (1.45 m), so the waving hand is no longer hidden
  behind the dancer next to it.
