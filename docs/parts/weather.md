# Part: weather and time of day, 3 Dec 2026

## What was built

Everything below is ported from the three.js game: `weather.js`, `precip.js`, `tracks.js`, `storm.js`, `look.js`
(wind, puddles, flash, sheen), `flora.js` (grass parting) and `main.js` (TIMES, setTime, ease). Sources and choices
are in `research/weather-2026-12-03.md`.

- **Module** `scripts/features/weather.gd` (feature module, `setup(main)`):
  - **Live weather.** Calls Open-Meteo with the old game's URL (campus coordinates only, no key) at start and every
    15 minutes, through `HTTPRequest`. The reading is shaped as `weather.js` did: WMO code to label and effects,
    cloud cover, overcast, fog, rain, snowfall, snow cover (4 cm reads as fully white), storm, and wind from/mph.
    The sky eases to it over about 10 s (`sky.ease_to`). If the feed fails (offline, HTTP error, bad JSON), it
    prints one line and keeps FAIR, a calm partly cloudy day. As in the old game, the live sky shows only at "Now".
    The fixed times, and any `--time`/`?time` test time or `--bench`, get FAIR, so screenshots and benches do not
    depend on today's weather. `set_live(w, every_time)` matches the old `setLive`.
  - **Test override** `--weather=` / `?weather=`: `live` (the default), `off`, `fair`, `clear`, `mostly-clear`,
    `partly`, `cloudy`, `overcast`, `fog`, `drizzle`, `rain`, `heavy-rain`, `snow`, `heavy-snow`, `snow-cover`
    (snow lying, none falling), `snow-day`, `storm`, `code:NN[,cloud%[,depth_m]]`. Also `--wind=FROM,MPH`, and
    `--strike` (one strike 3 s after start). Each one goes through the same `shape()` as live data.
  - **Four fixed times of day.** `time_preset(i)`: 0 Now (the real Cleveland clock), 1 Morning, 2 Afternoon,
    3 Golden hour, 4 Night. These are the old game's fixed June moments: 15 Jun 2025 at 8:30 am, 3:00 pm and 8:05 pm,
    and 11:30 pm EDT. The clock is held still at that moment, as in the old game. `time_presets()` returns the
    names. The **T** key cycles them; if the settings module defines an input action `time_of_day`, that action is
    used instead. `--tod=morning|afternoon|golden|night|now` picks one at start (see integration request 2 for
    `?time=<name>`). `hud_text()` gives the clock label's text: the preset name, or
    "Thu 3 Dec, 11:45 am · Partly cloudy · 57°F" at Now with a live reading.
  - **Rain and snow** (`shaders/weather_precip.gdshader`): no particle system. Each is one static mesh of quads,
    moved entirely in the vertex shader inside a 60 × 30 × 60 m box that wraps round the camera, riding the wind.
    That is 9,000 rain and 11,000 snow quads, or 3,000 and 3,500 on phones (precip.js counts). A light fall draws
    fewer particles, not fainter ones. Flakes are drawn at real size (2–7 cm) and never smaller than 1.3 px; near
    flakes go soft. Rain streaks are 1 px wide, slanted by the wind, brighter when near. It costs 1 draw call each
    and no CPU per frame. Nothing falls when `interiors.inside` is true or `outdoor_on` is false.
  - **Snow cover, footprints and tyre lines** (`shaders/weather_tracks.gdshader`): 420 decals in one MultiMesh,
    multiplied onto the snow (tracks.js shapes, strides and fill-in time, which is quicker in a heavy fall).
    Footprints come from the player's own walking, alternating feet. Tyre lines: `stamp(pos, dir, tyre=true)` is
    ready for the bike and traffic modules (shown in the shot by stamping a line by hand). Snow lying on surfaces
    was already in `look_weather` (step 2).
  - **Puddles** (`look_puddles` in `shaders/look.gdshaderinc`, used by `shaders/ground.gdshader` on roads and walks,
    as the old game did): they fill over about a minute of rain and drain over a few minutes after, and freeze
    under snow (`sky.gd`, look.js rates). Each is a sky mirror, stronger at grazing angles, with rain rings.
  - **Wet sheen** on upward faces in rain or melt, added to `look_surface` (look.js lookSheen).
  - **Thunderstorms:** with storm > 0.5, a strike comes every 5–21 s (storm.js). Each strike is a forked bolt, 3
    one-pixel line copies from 950 m down to the ground, 260–1,560 m away (`shaders/weather_bolt.gdshader`, an
    ImmediateMesh rebuilt once per strike). There are 2–4 flash pulses through the global `look_flash`, which
    brightens every look surface, the sky (cloud lit from inside), puddles and precipitation. Indoors the flash is
    35% (through windows) and interior shaders ignore it. Thunder plays distance / 343 m/s later.
  - **Sound** (all generated at run time, own work, nothing bundled):
    - Thunder: two `AudioStreamWAV`s of brown noise at 11,025 Hz, a near crack and a far rumble, with storm.js's
      envelope and falling low-pass baked in. They are built 1,500 samples a frame when a storm first begins, so
      there is no hitch. `play_thunder(distance)` is the hook; it is 40% as loud indoors.
    - Rain: a 1.5 s loop at 22,050 Hz (high-passed noise plus drop ticks). It gets louder in heavier rain and is
      quiet indoors. Set `rain_sound = false` if an ambient-sound module plays its own.
    - `set_volume(v)` is for the settings module.
  - **Grass parting round the feet:** sets the new global `look_feet` (feet position, 1 while standing outdoors on
    the ground). The grass shader needs a 3-line patch (integration request 1).
- **`scripts/world/sky.gd`:** `goal` + `ease_to()` (weather eases, about 10 s); live wind (`wind_from`,
  `wind_mph`, as look.js stepWind; otherwise the old wandering wind); puddle level; new globals `look_rain` and
  `look_puddle`. `set_weather()` still jumps straight there, as before (main.gd's `--snow` still works).
- **Shaders:** `look_common.gdshaderinc` declares `look_puddle`, `look_rain`, `look_flash` and `look_feet`, and
  adds `look_feet_press()`. `look.gdshaderinc` adds the flash and sheen to `look_surface` and the new
  `look_puddles()`. `sky.gdshader` adds the lightning glow. `ground.gdshader` adds puddles. `project.godot`
  `[shader_globals]` registers the 4 new globals.
- **Clouds and their ground shadows** were already drawn (step 2: `look_cloud_shadow` in every look surface, the
  sky's cloud layer at 1.4 km). This part checked them (aerial shot) and made them follow the live cloud cover and
  wind.

Finding: in this renderer, the `VIEWPORT_SIZE` built-in read as about 0 in a spatial **vertex** shader, so flake
sizes collapsed to 1 px. The pixel scale is now a uniform set from the camera (`px_per_m`).

## Checklist rows

| Row | New status | Why |
| --- | --- | --- |
| Clouds and their ground shadows (look.js) | **done** | Built in step 2, checked here (`02_cloud_shadows_aerial`, `03_partly_cloudy`). It now follows live cloud cover and wind |
| Four fixed times of day to switch to | **done** | `time_preset(i)` API, T key, `--tod=`; all four shot and checked by the tour (hud text and clock held still; preset 0 returns to the real clock) |
| Live weather from Open-Meteo: cloud, wind, fog, rain, snow (weather.js, precip.js) | **done (desktop)**; web build not run | Live call answered on desktop (`weather: live Partly cloudy, 57°F, cloud 54%, wind 10.9 mph from 200`). Offline falls back to FAIR. `?weather=` override works. CORS checked with curl (`access-control-allow-origin: *`), but no web export was run (not allowed to this part). The clock label shows the conditions only after integration request 2 |
| Snow cover, footprints and tyre lines, puddles (tracks.js) | **done** for snow cover, footprints and puddles; tyre lines **in progress** | Footprints are stamped by walking (tour: 12 prints). Tyre-line drawing works through `stamp()`, but no bike or car calls it yet (bike and traffic not built) |
| Thunderstorms with lightning and thunder (storm.js) | **done**; sound not checked by ear | Strikes, bolt, flash and timing are tested (`09_thunderstorm_flash`; strike at 520 m, thunder 1.5 s later). The thunder waveform is generated and played, but no person has listened to it in this session |
| Trees, grass, wind: "wind on grass and parting round the feet: not checked" | wind on grass **done (checked)**; parting **in progress** | Grass bends with `look_wind`, which now follows the live wind (`grass_feet_parting_stock.png`). Parting is written and tested on a patched copy of the grass shader (`grass_feet_parting_patched.png`: blades clear round the feet; stock: blades through the shoes). It goes live once integration request 1 is applied |

## Files

New:
- `scripts/features/weather.gd`
- `shaders/weather_precip.gdshader`
- `shaders/weather_tracks.gdshader`
- `shaders/weather_bolt.gdshader`
- `tools/test/weather_tour.gd`
- `research/weather-2026-12-03.md`
- `docs/parts/weather.md`
- Temporary, delete after integration request 1: `shaders/weather_grass_check.gdshader`,
  `tools/test/weather_grass.gd`

Edited (owned):
- `scripts/world/sky.gd`
- `shaders/sky.gdshader`
- `shaders/ground.gdshader`
- `shaders/look.gdshaderinc`
- `shaders/look_common.gdshaderinc`
- the `[shader_globals]` section of `project.godot` (4 globals added at its end)

## How to test

```
godot --headless --path . --quit-after 400                       # smoke: no errors; prints "weather: live ..."
godot --path . --resolution 1280x720 -- --tour=weather --tour-script=res://tools/test/weather_tour.gd \
      --tour-out=shots/weather --weather=fair --time=2026-12-03T12:00      # 9 checks + 14 shots
godot --path . --resolution 1280x720 -- --tour=grass --tour-script=res://tools/test/weather_grass.gd \
      --tour-out=shots/weather --weather=fair --time=2026-06-15T15:00      # grass parting, patched vs stock
godot --path . -- --weather=storm --strike                       # play: lightning and thunder
godot --path . -- --weather=heavy-snow    then walk: footprints; press T to cycle the times of day
```
Note: while another module fails to parse (hours.gd did for a time today), main.gd stops loading features and this
module is missing. Add `--nofeature=<broken>` to test. The tour reports "weather module not loaded" in that case.

## Screenshots (`shots/weather/`)

| Shot | What it shows |
| --- | --- |
| `01_clear_noon` | clear noon |
| `02_cloud_shadows_aerial` | aerial: cloud shadows |
| `03_partly_cloudy` | partly cloudy |
| `04_overcast` | overcast |
| `05_fog` | fog |
| `06_rain_puddles` | rain with puddles |
| `07_snowfall` | heavy snow falling |
| `08_snow_cover_footprints` | snow cover, footprints and a tyre line |
| `09_thunderstorm_flash` | thunderstorm, bolt and flash |
| `10_thunderstorm_dark` | thunderstorm between flashes |
| `11_time_1_morning` | Morning |
| `11_time_2_afternoon` | Afternoon |
| `11_time_3_golden` | Golden hour |
| `11_time_4_night` | Night |
| `bench_heavy-rain`, `bench_heavy-snow`, `bench_storm` | bench screenshots |
| `grass_feet_parting_patched`, `grass_feet_parting_stock` | grass parting: patched shader vs stock |

## Measured cost

Desktop bench at the spawn, 1280×720, 5 s, `--time=2026-12-03T14:00`, M1, shared machine. The other feature
modules were off (`--nofeature=hours,school,traffic,avatar`) so only this one varies.

| Run | draw calls | primitives | avg ms |
| --- | --- | --- | --- |
| without weather (`--nofeature=...,weather`) | 657 | 814,382 | 13.4 |
| with weather, fair | 657 | 814,382 | 11.3 |
| heavy rain | 658 | 832,382 | 10.9 |
| heavy snow (falling, lying, tracks) | 659 | 837,222 | 10.8 |
| storm | 658 | 832,382 | 11.1 |

- Fair weather adds no draw calls. Rain adds 1 call and 18k triangles; snow adds 2 calls. The ms differences are
  noise on a shared machine.
- Download: no assets. Two scripts and three small shaders, a few KB. Sound is generated, not shipped.
- CPU per frame: a handful of global sets and no allocations. The bolt mesh is rebuilt only once per
  strike.
- One-off work:
  - Thunder generation: about 110k samples, spread 1,500 a frame over about 70 frames when a storm begins.
  - Rain loop: about 33k samples, once, when rain first falls. On a phone that is a one-frame cost of maybe
    50–100 ms. It is **not measured**, and on the web it could be spread over frames as the thunder is.

## Open problems

- The web build was not exported or run here (this part may not run `tools/export_web.sh`). Not yet checked there:
  HTTPRequest to Open-Meteo, the shader rain and snow on WebGL 2, and audio unlocking after the first click.
- No phone measurement.
- Thunder and rain sound were not heard by a person. Their levels are guesses next to the ambient module.
- Precipitation is hidden whenever the player is inside, so rain cannot be seen through Innerlink windows.
- Footprints are placed at the player's feet height and never check the surface under them: no prints on a roof
  edge, and prints can float over a kerb drop.
- Puddles are small patches (the same noise scales as look.js), so they read more as wet patches than pools.
- The precipitation box ignores roofs and overhangs; this is the same in the old game.
- `look_feet` is registered in `project.godot`. If someone rewrites `[shader_globals]` without it, the module
  errors every frame. The same goes for `look_flash`, `look_rain` and `look_puddle`.
- One headless run showed "Attempting to initialize the wrong RID" from `global_shader_parameter_set("look_feet")`,
  probably while `project.godot` was being rewritten. It did not happen again in 3 later runs.

## Integration requests

1. **Grass parting** (`shaders/flora_grass.gdshader`, not owned by this part). In `vertex()`, replace the two lines
   ```
   		t.xz += wl.xz * bend + vec2(-wl.z, wl.x) * flutter * hgt * 0.5;
   		t.y = max(t.y - bend * bend * 1.2, 0.0);                                        // bending lays a blade over; it does not stretch
   ```
   with
   ```
   		vec2 away;
   		float press = look_feet_press(ip, away);                                        // the player's feet push blades aside (flora.js)
   		vec3 away_l = normalize(to_local * vec3(away.x, 0.0, away.y));
   		t.xz += wl.xz * bend + vec2(-wl.z, wl.x) * flutter * hgt * 0.5 + away_l.xz * press * hgt * 1.2;
   		t.y = max(t.y - bend * bend * 1.2 - press * hgt * 0.55, 0.0);                   // bending lays a blade over; it does not stretch
   ```
   (tested as `shaders/weather_grass_check.gdshader`). Then delete `shaders/weather_grass_check.gdshader` and
   `tools/test/weather_grass.gd`.
2. **`scripts/main.gd`:**
   - Clock label. In `_update_hud()`, replace `hud_time.text = Clock.local_string()` with
     `hud_time.text = features.weather.hud_text() if features.has("weather") else Clock.local_string()`.
     This shows the preset name or "time · conditions · °F".
   - `?time=<preset name>`. In `_ready()`, change `if _args.has("time"):` to
     `if _args.has("time") and String(_args.time).contains(":"):`. The weather module already reads
     `?time=morning|afternoon|golden|night|now`.
3. **`scripts/world/clock.gd`:** in `init_from_args`, call `set_local(t)` only when `t.contains(":")`. Otherwise
   `?time=morning` prints "Invalid ISO 8601 time string" twice before the preset takes over.
4. **`DESIGN.md` parity checklist** (World outdoors):
   - "Clouds and their ground shadows": done.
   - "Four fixed times of day": done (`time_preset`, T, `?tod`).
   - "Live weather": done on desktop; web not yet run.
   - "Snow cover, footprints and tyre lines, puddles": done, except tyre lines in progress (waiting for the bike
     and traffic modules to call `stamp`).
   - "Thunderstorms": done (sound not yet checked by ear).
   - "Trees, grass, wind": wind on grass checked; parting in progress until request 1.
   - Content table: Sky, fog, light levels: approximate; weather effects are look choices ported from look.js;
     sources in `research/weather-2026-12-03.md`.
5. **Credits (optional, CC BY):** on the web build, make "Weather: Open-Meteo" a link to https://open-meteo.com/.
   The licence asks for a link next to where the data is shown.
6. **Settings module:**
   - Volume: call `features.weather.set_volume(v)`.
   - Time-of-day key: define the InputMap action `time_of_day` to rebind T.
   - "Live weather at every time" option: call `set_live(features.weather.live, true)`.
