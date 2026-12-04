# Part: hours (step 3a), 3 Dec 2026

## What was built

- **Research** (`research/hours-2026-12-03.md`): opening hours from CSU and operator pages viewed on 3 Dec 2026. It
  covers 37 buildings (the CSU access-control table), the Innerlink, the library, Law Library, Rec Center, 11 current
  dining locations (and 6 that are listed on an older CSU page but no longer exist), the bookstore, 5 garages, SGA
  senate meetings and the Fall 2026 calendar. Each entry has its URL, the date it was viewed and a quote. Nine
  conflicts between pages are listed rather than resolved, and everything not found is listed too.
- **Data** (`data/hours.json`, 27 KB): 55 places. Each has a weekly schedule, dated periods (winter break,
  intersession, "not posted yet"), single-day exceptions (holidays, finals), a status label, source ids and a quote.
  The format is described in the file's `about` line. Places that no longer exist have `"exists": false`.
- **Module** (`scripts/features/hours.gd`):
  - API: `is_open(key, at_unix := -1, card := false)`, `state()` (open / card / closed / unknown),
    `hours_text(key)`, `next_change(key)`, `closing(key)` (0 when open, 1 when closed, eased over 15 minutes
    centred on the change) and `light(key)`. It runs on `Clock`, so `--time` / `?time` change it too.
  - **Closing rule for interiors:** every 0.25 s, each loaded `in_*` chunk gets a light level from its hours key. The
    key comes from meta `hours_key`, then from its first entrance's `hours`, then from a built-in map of chunk id to
    building. The level goes to the chunk's meta `hours_light` and to every mesh under it as the instance uniform
    `hours_light`.
  - **Overlay fallback:** until the interior shaders read that uniform, a multiply overlay under the HUD dims the
    picture while the player stands in a dimmed zone (`shots/hours/bh3_2330.png`).
  - Other lighting rules:
    - Innerlink corridors stay lit 6 am–midnight.
    - Buildings that are card-access only all week follow the Innerlink's hours (placed by rule).
    - Garages stay lit (placed by rule).
  - Args: `--hours=off`, `--hours-debug`.
- **Test** (`tests/test_hours.gd`): 59 checks against values read off the sources by hand. All pass (second pass, 3 Dec 2026: 12 checks added for `film_media_arts` and `magnet_building`).

## Checklist rows

| Row | New status | Why |
| --- | --- | --- |
| `data/hours.json` with source URL and date for every place | **done** | built, 57 places, each with source ids (URL and viewed date in `sources`) and a quote; tested by `tests/test_hours.gd`; conflicts and gaps recorded in the research note |
| Weekend and break hours | **done** for data and API (weekend, Thanksgiving, finals, winter break 2026–27 where posted); building hours on holidays are "unknown" by the source's own statement, kept at weekly hours and said so | tested (library finals and intersession, Rec winter break and closures, dining winter break) |
| Innerlink open 6 am–midnight… | **in progress** (no change): the hours are in the data and the API. The access-point doors come with steps 4 and 6. New finding: S1 now says the Innerlink is **locked** overnight (Police and Facilities only), not "CSU ID holders admitted". The door patch below follows S1 |
| Doors lock, lights dim, people leave at closing | **in progress**: lights dim (overlay now, shader once the hook lands), tested and in screenshots. Doors lock once interiors.gd takes the patch below. People leaving belongs to the crowds module, which can read `is_open` / `closing` |
| Viking Marketplace and retail food spots open at real hours | **in progress**: hours, meal periods and locations are in the data. The service itself is the dining owner's job |
| SGA meeting (School) | data only: real meetings are Mondays at 7 pm, every two weeks, in changing rooms (`sga_senate.meetings`). The old game used Tuesday 6:30 pm. The school owner decides whether to switch |

## Files

- `/Users/vikas/projects/csu-sim-godot/data/hours.json`
- `/Users/vikas/projects/csu-sim-godot/research/hours-2026-12-03.md`
- `/Users/vikas/projects/csu-sim-godot/scripts/features/hours.gd`
- `/Users/vikas/projects/csu-sim-godot/tests/test_hours.gd`
- `/Users/vikas/projects/csu-sim-godot/shots/hours/` (bh3_1400.png, bh3_2200.png, bh3_2330.png, bench.png, bench_off.png)

## How to test

```
godot --headless --path . --script res://tests/test_hours.gd          # 59 checks, prints ALL PASS
godot --headless --path . --quit-after 300 -- --hours-debug           # no errors; prints HOURS <chunk> key/state/light
godot --path . --resolution 1280x720 -- --bench --bench-seconds=3 --time=2026-12-03T23:30 \
      --inside-at=70,8.4,-40,0 --hours-debug --shot=shots/hours/bh3_2330.png   # Berkman floor 3 after closing: dimmed
```

From another module: `main.features["hours"].hours_text("student_center")` returns
"Student Center: Mon–Fri 6 am–10 pm, Sat–Sun 7:30 am–10 pm"; `next_change("innerlink")` at 11 pm returns
"closes at midnight".

## Screenshots

- `shots/hours/bh3_1400.png`: Berkman floor 3 corridor, Thu 2 pm, open, full light.
- `shots/hours/bh3_2200.png`: 10 pm, at closing, halfway (light 0.64).
- `shots/hours/bh3_2330.png`: 11:30 pm, closed, dimmed to 0.28 through the overlay fallback. The HUD is not dimmed.

## Measured cost

Desktop bench at the spawn, 2 pm, back to back:

| Run | Draw calls | Primitives | Avg frame | p95 frame |
| --- | --- | --- | --- | --- |
| With hours | 711 | 953,102 | 18.07 ms | 20.5 ms |
| `--nofeature=hours` | 711 | 953,042 | 18.12 ms | 21.4 ms |

- No added draw calls. The 60-primitive difference is noise from other agents' chunks. The overlay is drawn only while
  dimmed indoors (one full-screen quad).
- First download: +27 KB of JSON (about 5 KB compressed), once the export filter includes it (request 1).
- CPU: one pass over the loaded interior chunks every 0.25 s. Each chunk is walked once when it first loads, and
  nothing is allocated per frame after that.

## Sources

See `research/hours-2026-12-03.md` (sources S1–S19 and R1; all viewed 3 Dec 2026 except S14, a search snippet of a
page that returns 403).

## Open problems

- The operator's site shows only this week's hours for dining (30 Nov–6 Dec 2026). They are used for the whole fall
  term, labelled approximate. Thanksgiving 2026 and finals-week dining hours are not posted.
- Where several places sit isn't confirmed:
  - floors of Starbucks, Chick-fil-A and the bookstore in the Student Center;
  - which part of the Innerlink holds The Link;
  - which buildings hold Fit Bites and Vike Bites;
  - Hissho Sushi: S3 gives the Student Center's address but says pick-up is in Berkman.
- Gaps in the posted hours:
  - Central Garage has no operating hours, and East Garage's permit hours aren't given.
  - The West Garage page returns 403; only a search snippet was seen.
  - Law Library building hours outside the exam period aren't posted.
  - No 2026–27 university winter closure notice was found.
- Lights dim **per chunk**. Berkman's chunk also contains its Innerlink corridor zone, so that corridor's meshes dim
  at 10 pm with the building, while the overlay keeps the Innerlink zone lit until midnight. A proper fix needs either
  the Innerlink corridor as its own mesh with `hours_key` meta, or a per-zone uniform. See request 4.
- "unknown" (not posted) counts as closed for doors and as lit for lights. For example, the library from 9 Jan 2027
  and Starbucks after 20 Dec 2026.

## Integration requests

1. **export_presets.cfg** (integrator): `data/*` is excluded, so the web and desktop builds would not contain
   `data/hours.json`. In both presets:
   ```
   -include_filter="world/manifest.json, world/manifest_parts/*.json"
   +include_filter="world/manifest.json, world/manifest_parts/*.json, data/hours.json"
   ```
   Without it the module logs "hours: cannot read res://data/hours.json" and treats every place as open.
2. **shaders/interior.gdshader and shaders/interior_kit.gdshader** (kit/realism owner): the light hook. Instance
   uniforms work in the Compatibility renderer; this was checked on 3 Dec 2026 with Godot 4.7.2 and OpenGL 4.1, and a
   test value of 0.25 rendered as 0.247. Add after the `#include` line:
   ```glsl
   instance uniform float hours_light = 1.0;   // scripts/features/hours.gd: 1 open, 0.28 closed (eased over 15 min)
   ```
   Then change the last emission line:
   - interior.gdshader: `EMISSION = clamp(c, 0.0, 1.0);` becomes `EMISSION = clamp(c, 0.0, 1.0) * hours_light;`
   - interior_kit.gdshader, line 133: `EMISSION = clamp(c, 0.0, 1.0);` becomes
     `EMISSION = clamp(c, 0.0, 1.0) * hours_light;`

   hours.gd detects the uniform by name and turns its overlay off on its own.
3. **scripts/world/interiors.gd** (realism owner): doors use the hours data. Replace `_open()` and `_hours_note()`:
   ```gdscript
   func _hours() -> Node:
   	var m := get_parent()
   	return m.features.get("hours") if m != null and "features" in m else null


   ## Street doors follow data/hours.json (scripts/features/hours.gd). The Innerlink's access points open 6 am-midnight
   ## with a Viking Card and are locked overnight (CSU access page, viewed 3 Dec 2026).
   func _open(d: Dictionary) -> bool:
   	var h := _hours()
   	if h:
   		var k := String(d.get("hours", ""))
   		return k == "" or h.is_open(k, -1.0, k == "innerlink")
   	return true


   func _hours_note(d: Dictionary) -> String:
   	var h := _hours()
   	if h == null:
   		return ""
   	var k := String(d.get("hours", ""))
   	var nc: String = h.next_change(k)
   	return "  (%s%s)" % [h.hours_text(k), ("; " + nc) if nc != "" else ""]
   ```
   Also update the file's header comment, which says "its access points admit CSU ID holders at other times". The
   current CSU page says they are locked overnight.

   The prompt then reads, for example: "Berkman Hall: closed now  (Berkman Hall: Mon–Fri 7 am–10 pm, Sat 8:30 am–5:30 pm,
   Sun 10 am–4 pm; opens Sun 10 am)".

   For a "card access only" building, pass `card = true` only if the game decides the player's Viking Card opens it.
   S1 does not say, so the default above keeps it shut.
4. **Interior builders** (tools/build_interiors.gd and the step 4–6 bake tools):
   - Set `root.set_meta("hours_key", "<key from data/hours.json>")` on each chunk. Until then hours.gd uses its
     built-in id map (in_BH berkman, in_SC student_center, in_RC rec_center, …).
   - Use data keys in `entrances[].hours`, for example "student_center" or "library".
   - Give Innerlink corridor zones inside buildings `"hours": "innerlink"`.
   - Put Innerlink corridor meshes in their own MeshInstance3D with meta `hours_key = "innerlink"`. hours.gd can then
     light them separately; the meta-on-mesh lookup is a small follow-up there.
5. **DESIGN.md** (integrator), Hours table:
   - `data/hours.json …` → **done (3 Dec 2026, step 3a; research/hours-2026-12-03.md)**
   - "Weekend and break hours" → **done** (data and API; building holiday hours unknown per CSU, kept weekly)
   - "Doors lock, lights dim, people leave" → in progress: lights dim (hours.gd), doors after request 3
   - In the Plan step 3 row, add: "S1 (viewed 3 Dec 2026) now says the Innerlink is locked overnight, Police and
     Facilities only".

## Second pass (3 Dec 2026): Film & Media Arts and the Magnet Building

The class-building interiors use hours keys `film_media_arts` (Idea Center, FM) and `magnet_building` (CM). They had
no entry, so `hours.gd` logged "no entry for ... (treated as open)". Both now have sourced entries and the warning is
gone:

- `film_media_arts`: Mon–Fri 8 am–6 pm open, card at all other times. Source S20, the school's FAQ
  (artsandsciences.csuohio.edu/film/fma-faq, viewed 3 Dec 2026): the Euclid doors open at 8 am on weekdays and lock at
  6 pm; a student ID is needed for the school. S1 lists it as "CARD ACCESS ONLY"; kept in `conflicts`.
- `magnet_building`: card access only, daily. Source S1 ("Ceramics - CM (MAGNET Building) | CARD ACCESS ONLY", viewed
  3 Dec 2026). S21 (the studio page) gives no hours.

Details and what was checked: `research/hours-2026-12-03.md`, "Second pass".
