# Part: UI, settings, minimap, Viking Run, ambient sound ("ui"), 3 Dec 2026

## What I built

All five are feature modules (`setup(main)`), ported from the three.js game (`run.js`, `hud.js`, `settings.js`,
`ambient.js`, and the title / Play / Customize / quality code in `main.js` and `index.html`). Sources and decisions:
`research/ui-2026-12-03.md`.

- **`scripts/features/ui.gd`: title screen, banner, HUD buttons.**
  - Title screen with the old text ("Walk the real campus / Cleveland State University Simulator", the
    unofficial-project line with "Created by Vikas Sabbi"), a loading bar (the chunks play waits for), **Play**
    (enabled once playable) and **Customize character** (calls `main.features["avatar"].open_editor()`; back to the
    title when the editor closes). The credits line is on the title too. Behind it a flyover circles the five old
    TOUR landmarks (14 s a leg, glide at the end), with a caption per landmark (heights and years checked on
    Wikipedia, 3 Dec 2026). While the title shows, main's HUD layer is hidden and the player is held still. Play
    hands over to the player camera, starts ambient sound and captures the mouse (desktop).
    It is skipped in test and bench runs (`--bench --cam --tour --inside-at --inside --nohud --census --shot`,
    or `--notitle`); `--title` forces it; `--autoplay` presses Play once playable.
  - Banner: a big fading title when you arrive somewhere new (reads `main.hud_place.text`, trimmed as hud.js did),
    and the Viking Run result (held 6.5 s so place names do not replace it).
  - Time-of-day button (shows `weather.hud_text()`, click cycles `weather.time_preset(preset + 1)`) and a Settings
    button, in a right-hand column under the minimap. A key list at the bottom right (desktop), fading after 25 s.
  - API: `show_title()`, `play()`, `on_title()`, `show_banner(text, secs, hold)`, `mode`.
- **`scripts/features/settings.gd`: settings.** Tabs Controls, Display, Sound, Online, Extras; footer Character,
  Main menu, Resume; every label and note as in settings.js. Esc (or the Settings button) opens it; game keys are
  held back and the player stands still while it is open.
  - Saved under **`csu.settings`** in localStorage (desktop `user://csu.settings.json`) with the old value names
    and old key codes ("KeyW", "ShiftLeft"), so an old save loads once the build is served from the same site,
    and the old game can read ours. New value: `minimap` (show the minimap).
  - Key rebinding: click a key, press the new one; a key already in use swaps; Reset keys. Each action is an
    InputMap action `csu_<id>` (`csu_forward`, `csu_run`, `csu_map`...) except time, which is `time_of_day` (the
    weather module already listens for it). Arrow keys stay on the four move actions.
  - Quality: Auto / Low / Medium / High. Presets set the 3D resolution scale (0.7 / 0.85 / 1.0), sun shadows (off /
    2 splits to 220 m / the normal 4 splits to 400 m; never turned on where main.gd turned them off, e.g. Safari),
    grass (off on Low), far trees (off on Low) and mesh LOD threshold (4 / 2 / 1). Auto starts at High (Medium on
    phones) and lowers or raises the 3D scale (0.55 to the preset's) from measured frame times with the old rule
    (21 ms slow for 2 s, 13 ms fast for 5 s). Auto scaling is off in test and bench runs. `--quality=` for A/B.
  - Show FPS (own readout, top centre), Minimap on/off, Minimap north-up, Trees (follow the season / always in leaf:
    sets `look_leaf` and the leafy tree mesh), Thunder volume (`weather.set_volume`), Ambient volume, Name tags,
    Campus chat (values for the multiplayer module), the six Extras toggles (values for player_extras.gd).
  - API: `get("quality")` (any value by its old name: `_get` answers Object.get), `value(key)`, `set_value(key, v)`,
    `values` (with `values.keys`), `changed(key)` signal (one argument; player_extras.gd connects with one),
    `action(id)`, `key_label(id)`, `open()`, `close()`, `is_open()`, `quality_state()`.
- **`scripts/features/minimap.gd`: minimap and full map.** After play starts, the map is painted once (a SubViewport
  drawn one time, read back into an ImageTexture with mipmaps, then freed): OSM areas, streets and footpaths
  (round joins), building footprints, campus buildings light, in the old colours, 2048 px (1024 on phones) for
  2.4 km. The minimap is one shader quad (round mask, rotation, 170 m radius), forward up or north-up, with the
  arrow and the Viking Run beacons (on the rim when off the map); click it for the full map. The full map frames the
  campus as hud.js did, labels campus buildings, shows you as a yellow dot; M or a click closes it.
- **`scripts/features/vikingrun.gd`: Viking Run.** Five stops (Rhodes Tower plaza, Student Center, Fenn Tower,
  Wolstein Center, Mather Mansion) with run.js's placement rule (beacons placed by rule), a pulsing pillar of light
  and ring at each, a 4.5 m reach, the chip under the minimap (start / checklist / timer / best times), G to start
  and hold G to give up, tap the chip twice to give up. Best times per style (`on foot`, `anything goes` when any
  feature's `run_assist()` returns true) saved under the old key **`csu.run`**. API: `begin()`, `give_up()`,
  `markers()`, `state()`, `best`, `active`, `time`. `--run` starts it once playable.
- **`scripts/features/ambient.gd`: ambient sound**, all generated at run time (no files): traffic hum by distance to
  the main streets and the traffic module's `volume`, a HealthLine engine when a bus is near, door chimes and horns
  from `traffic.sim.events`, wind by `sky.wind.z` (pitch rises with it), birds by day (fewer by roads, in rain or
  snow, with bare trees), footsteps per stride (softer on snow), a murmur by interior entrances, muffled street
  layers and a quiet murmur indoors. The loops are built 2.5 ms a frame after Play, then played as looping
  AudioStreamWAVs (works in the single-threaded web export's sample playback, unlike a generator stream).
- **Shared:** `scripts/ui/common.gd` (panel style and theme, localStorage / user:// JSON, holding the player still,
  the right-hand column, test-run check, run clock), `scripts/ui/keys.gd` (web key codes <-> Godot keys and labels),
  `scripts/ui/map_data.gd` (decodes the baked map; building lookup; traffic loudness).
- **Bake:** `tools/ui/build_map.gd` writes `assets/ui/map_shapes.res` (99 KB, compressed; points as int16
  decimetres) from `data/world.json`. Run: `godot --headless --path . --script res://tools/ui/build_map.gd`.
- **Test:** `tools/test/ui_tour.gd` (14 checks, 11 shots).

## Checklist rows

| Row | New status | Why |
| --- | --- | --- |
| Viking Run: five landmarks, timer, best times (`csu.run`) (run.js) | **done** | Built; tour starts it (5 beacons placed), walks, touches each stop, finishes ("Viking Run · 0:06.7 on foot · new best"), best saved and shown on the chip; shots 09-11. "Anything goes" needs a bike or Extras module that reports `run_assist()` |
| Title screen with flyover, Play, Customize | **done** (desktop, phone layout); main.gd patch recommended | Shots 01-02 desktop and phone; Play frees the player and starts sound; Customize opens the avatar editor. Works without any main.gd change (it re-holds the player each frame), but integration request 1 makes it cleaner |
| HUD: place banner, minimap, full map (hud.js) | **done**; main.gd's small place label duplicates the banner until integration request 2 | Shots 03, 08, 09; minimap turns with the player, north-up option, run markers on the rim |
| Settings: key rebinding, quality, FPS, minimap, trees, sound, online, Extras (`csu.settings`) | **done** for the panel, saving and the values; movement keys follow rebinding through player_extras.gd (which reads `values.keys`); Online and Extras toggles take effect when those modules read them | Tour: rebind forward to I (InputMap and saved JSON follow), get(), hold/free; shots 04-06 |
| Quality presets and automatic scaling | **done** | Low/Medium/High applied (tour check: Low = 0.7 scale, no shadows, LOD 4; shot 07); Auto scaling by frame time on desktop and web (not in benches) |
| Ambient sound: traffic, wind, birds, footsteps, murmur (ambient.js) | **done**, not checked by ear | Tour: running, 6 footsteps in 3 s, traffic 0.27 by Euclid, wind 0.11, a bird chirp. Nobody listened to it in this session. Web export not run (not allowed to this part) |
| Four fixed times of day to switch to | (weather's row) | The HUD button now switches them |
| Touch controls and portrait layout | (player's row) | This part's controls lay out in portrait (shots/ui/phone/) |

## Files

New: `scripts/features/{ui,settings,minimap,vikingrun,ambient}.gd`, `scripts/ui/{common,keys,map_data}.gd`,
`tools/ui/build_map.gd`, `assets/ui/map_shapes.res`, `tools/test/ui_tour.gd`, `research/ui-2026-12-03.md`,
`docs/parts/ui.md`, `shots/ui/*`. `assets/sound/` is empty: all sound is generated.

## How to test

```
godot --headless --path . --quit-after 400                                   # smoke: no errors from these files
godot --path . --resolution 1280x720 -- --title --tour=ui --tour-script=res://tools/test/ui_tour.gd \
      --tour-out=shots/ui --time=2026-12-03T14:00 --weather=fair             # 14 checks, "TOUR DONE 0 failures"
godot --path . --resolution 405x720 -- --title --phone --tour=ui --tour-script=res://tools/test/ui_tour.gd \
      --tour-out=shots/ui/phone --time=2026-12-03T14:00 --weather=fair       # phone layout
godot --path .                                                               # by hand: title, Play, Esc, M, G, T
```
The tour resets the keys it rebinds and deletes the run time it saves.

## Screenshots

`shots/ui/`: 01_title_flyover, 02_title_ready_fenn, 03_hud_minimap, 04_settings_controls, 05_settings_display,
06_settings_extras, 07_quality_low, 08_full_map, 09_run_running, 10_run_beacon, 11_run_finished_banner, bench.
`shots/ui/phone/`: the same eleven in portrait (405x720).

## Measured cost

Desktop bench at the spawn, 1280x720, 5 s, `--time=2026-12-03T14:00`, run back to back (shared machine):

| Run | draw calls | primitives | avg ms |
| --- | --- | --- | --- |
| with the five modules | 733 | 925,789 | 14.7 |
| `--nofeature=ui,settings,minimap,vikingrun,ambient` | 719 | 923,359 | 14.8 |
| with (again) | 733 | 924,829 | 13.6 |

So about +14 draw calls (HUD panels, text, the minimap quad) and +1.5–2.4 k primitives (glyph quads); frame time
inside the noise. Beacons add 10 draw calls only while a run is on. First download: +99 KB (`map_shapes.res`);
no audio files. One-time work after play starts: map decode and paint (one 2048² SubViewport render and read
back), sound building at 2.5 ms a frame for about a second.

## Sources

`research/ui-2026-12-03.md` (Wikipedia pages for the three flyover captions, viewed 3 Dec 2026; the old game's
files; the sound being own work).

## Open problems

- Ambient sound not listened to by a person; web audio and the title on the web are untested
  (desktop paths are tested). `localStorage` saves are tested in headless Chromium by `tools/test/web_saves/run.sh`.
- Bird chirps are not panned left/right (the old game panned them; AudioStreamPlayer has no pan).
- During the title flyover the streamer still loads round the player at the spawn, so on phones (400 m radius)
  the far legs (Wolstein, Mather) show less detail; following the flyover would unload the spawn chunks.
- Customize from the title shows main's HUD layer (the editor lives there), so the school panel shows meanwhile.
- Touches on my buttons also reach player.gd's touch look (it reads raw touches in `_unhandled_input`).
- Full-map labels overlap in the dense middle of campus (as in the old game).
- In tests that teleport (this tour), library.gd and school.gd print "previously freed instance" errors: theirs.

## Integration requests

1. **main.gd: title before play** (optional; works without). In `_process`, where play becomes possible, keep the
   player still while the title shows:
   ```gdscript
   		streamer.starting = false
   -		player.frozen = false
   +		var ui = features.get("ui")
   +		player.frozen = ui != null and ui.has_method("on_title") and ui.on_title()
   ```
2. **main.gd: one place name and one clock.** The banner and the time button replace `hud_place` and `hud_time`
   when the ui module is loaded. At the end of `_load_features()`:
   ```gdscript
   	if features.has("ui"):
   		hud_place.visible = false
   		hud_time.visible = false
   ```
   (Keep `hud_place.text` being set: the banner reads it.)
3. **main.gd: the stats line follows Settings > Show FPS** (default off for players; F1 still toggles it). At the
   end of `_load_features()`:
   ```gdscript
   	var st = features.get("settings")
   	if st and not _args.has("bench") and not _args.has("tour"):
   		_stats_visible = false
   		hud_stats.visible = false
   ```
4. **avatar.gd** (owner of that file): open the editor with the rebindable key:
   `if k and k.pressed and not k.echo and (k.is_action("csu_character") if InputMap.has_action("csu_character") else k.physical_keycode == KEY_C) ...`
   and ignore it while `main.features["ui"].on_title()` or Settings is open.
5. **Bike / Extras modules:** add `func run_assist() -> bool` (true while riding or using a toy) so the Viking Run
   records "anything goes".
6. **Traffic module:** nothing needed; ambient drains `sim.events` (chime, horn). If another module also wants
   them, move the draining into traffic.gd and give ambient a signal.
7. **export_presets.cfg:** nothing needed (`assets/ui/map_shapes.res` is a resource and exports with
   "all_resources"; it is not under an excluded folder).
