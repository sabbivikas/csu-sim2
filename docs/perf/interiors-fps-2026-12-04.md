# Interior frame rate, 4 Dec 2026

The owner saw 18 fps in Bombay Chaat and 42 fps with 85 ms spikes in The Lumen's lobby. Those numbers came from the
native windowed screenshot runs (`tools/test/interiors_check_shots.gd`). Those runs shared the machine with bakes and
other agents' Godot runs, and the HUD's fps there is the native renderer's. **The fps in headless or editor shots is
not the Chrome number. The Chrome number is the one that counts**, and it is what this table records.

## Method

- **Build.** The real web export (`tools/export_web.sh` steps without the bakes), served locally (`python3 tools/serve_web.py 8060`).
- **Views.** `godot --headless --path . --script res://tools/perf/interior_views.gd` writes `tools/perf/interior_views.json`:
  - one view per kit-built interior (39): the biggest room, a free spot near its middle, facing its far side;
  - two named views: The Lumen's leasing office and Bombay Chaat (the owner's).
- **Run.** `node tools/perf/interiors_fps.mjs http://127.0.0.1:8060/ out.json shots/`. For each view it:
  - opens one real, windowed Chrome on this Mac (M1, 1280x720 window, device pixel ratio 2), with background throttling off;
  - loads `?notitle&server=off&time=2026-12-03T14:00&inside-at=x,y,z,yaw`;
  - waits until the game is playable, then settles 6 s;
  - samples 8 s of `requestAnimationFrame`.
- **Stats.** Draw calls, objects and primitives come from the game's own `window.csuStats` (RenderingServer monitors, now with `objects`). Each figure is the most seen in the window.
- **Pass mark.** Exit 1 if any view averages under 58 fps.
- **Columns.** Each cell is *before / after*:
  - before: the build as the owner saw it;
  - after: with the stair ramps, the Bombay columns and the other agents' work of the evening.
- **Download.** The first download is 9.09 MB brotli (8.81 MB before; the rest is the other agents' assets), and the chunks are 16.08 MB. Both are well inside the 25 MB budget.

## Merged main (Chrome, 5 Dec 2026): PRs #2, #3 and #4 together, published as /play 20261205040144

Measured on main 17be985 plus the crowd shader warm-up below, with no other Godot running.

- **Interiors.** All 44 views: none under 58 fps; the lowest was in_CB_SR at 59.1 fps.
- **Crowd first-sight stall (fixed).** The merged build showed one 167 ms frame in the crowd case (Euclid, 12:25)
  in every quiet run, against 18.8 ms before the merges.
  - Cause: PR #3's fabric include made `shaders/people_crowd.gdshader` larger. Its near and shadow variants
    compiled on the first walker to come within `lod_distance`, about 8 s into play at 12:25. At 12:20 and 14:00
    someone was already near at load, so the compile happened behind the loading screen.
  - How it was found: `--nofeature=crowds` removed the stall; npc, food and traffic did not. A native `--framelog`
    run put the long frame right after the outdoor crowd's first near draw.
  - Fix: `scripts/features/crowds.gd` `_warm_up()` stands one body per crowd 3 m in front of the camera for four
    frames while the loading screen is up.
- **Open item: lunch.** One 84 to 167 ms frame per run, against 18.7 ms before the merges. Average fps holds.
  Not yet traced.

| Case | Before merges (4 Dec) | Merged, before fix | Merged + warm-up (two runs) |
|---|---|---|---|
| outdoors | 60.1 | 60.1 | 60.0 / 59.8, worst 33 ms |
| crowd | 60.1, worst 18.8 ms | 59.2, worst 167 ms | 60.0 / 60.1, worst 34 / 19 ms |
| lunch | 60.1, worst 18.7 ms | 59.7, worst 83 ms | 59.2 / 59.7, worst 167 / 84 ms |
| people200 | 60.0 | 59.9 / 60.0 | 59.9 / 59.9, worst 35 / 33 ms |

## Final result (Chrome, 4 Dec 2026, 21:40): all 44 views at 60 fps

**Every view averages 60.0 fps; the worst single frame in any view is 18.8 ms; no view is under the 58 fps mark.**
One full run of `tools/perf/interiors_fps.mjs` on the final web build (open-zone fix in, first download 9.10 MB),
with no Godot or bake running (a desktop note-taking app was using about one core; load average 4.8).
44 views: the 39 kit interiors' biggest rooms, The Lumen leasing office, Bombay Chaat, the Student Center floor-3
atrium gallery, and (new) both garages' open roof decks, where the most city is in view.

### The fix for the open zones

The Student Center and the garages are "open" zones (the city is seen through the atrium glass and the open decks),
so the whole outdoor world used to stay drawn there, with sun shadows: 600-1,050 draw calls. Now, inside an open
zone (`scripts/world/interiors.gd` `_set_outdoor`, `scripts/world/streamer.gd` `set_outdoor`):
- only the outdoor tiles and landmarks within 160 m of the player are drawn;
- the far city (one cheap buildings-only chunk) takes over from 100 m out (`look_far_switch` lowered to match), so the
  view out stays whole: from the West Garage roof the skyline is complete;
- the sun casts no shadows (none fall indoors there that matter; they come back the moment you step outside).
Draw calls in those views fell from 622-1,048 to 195-324, and they held 60 fps even while another agent's windowed
Godot capture was running (first check, 21:20).

### Other evening runs on the same build (`tools/perf/web_bench.mjs`)

| Case | fps | worst frame ms | playable |
|---|---|---|---|
| people200 (200 animated people, 30 avatar players) | 60.0 | 33.3 (one frame) | 6.6 s |
| outdoors (spawn, 2 pm) | 60.1 | 18.7 | 5.7 s |
| crowd (Euclid, 12:25 class change) | 60.1 | 18.8 | 5.5 s |
| lunch (Viking Marketplace, 12:15) | 60.1 | 18.7 | 5.9 s |
| cold load at 20 Mbit/s | – | – | 9.2 s (12.95 MB fetched) |

### Table

| View | avg fps | p95 frame ms | worst frame ms | draw calls (was) | objects | primitives |
|---|---|---|---|---|---|---|
| in_CB_BU | 60.0 | 18.6 | 18.7 | 87 (87) | 575 | 320,539 |
| in_CB_CH | 60.0 | 18.6 | 18.8 | 68 (68) | 556 | 260,585 |
| in_CB_CM | 60.0 | 18.2 | 18.6 | 35 (35) | 523 | 15,083 |
| in_CB_FH | 60.0 | 18.3 | 18.7 | 85 (86) | 573 | 51,549 |
| in_CB_FM | 60.0 | 16.8 | 18.5 | 59 (59) | 547 | 70,686 |
| in_CB_HS | 60.0 | 17.4 | 18.6 | 49 (49) | 537 | 29,326 |
| in_CB_JH | 60.0 | 18.6 | 18.7 | 97 (98) | 585 | 102,661 |
| in_CB_LAW | 60.0 | 18.2 | 18.8 | 69 (69) | 557 | 28,881 |
| in_CB_MU | 60.0 | 17.7 | 18.6 | 66 (66) | 554 | 30,944 |
| in_CB_PE | 60.0 | 17.9 | 18.6 | 80 (80) | 568 | 110,259 |
| in_CB_RT | 60.0 | 18.3 | 18.6 | 48 (48) | 536 | 29,851 |
| in_CB_SR | 60.0 | 18.0 | 18.7 | 79 (78) | 567 | 227,538 |
| in_CB_TA | 60.0 | 17.4 | 18.4 | 79 (79) | 567 | 57,770 |
| in_CB_UR | 60.0 | 18.2 | 18.7 | 73 (73) | 561 | 62,315 |
| in_CB_WH | 60.0 | 18.2 | 18.5 | 111 (113) | 599 | 151,786 |
| in_G_EG | 60.0 | 18.0 | 18.6 | 195 (627) | 707 | 445,668 |
| in_G_EG_roof | 60.0 | 17.7 | 18.7 | 197 (–) | 709 | 476,988 |
| in_G_WG | 60.0 | 18.6 | 18.7 | 279 (946) | 807 | 623,035 |
| in_G_WG_roof | 60.0 | 18.6 | 18.8 | 284 (–) | 814 | 620,812 |
| in_HOUSING_EC | 60.0 | 18.6 | 18.7 | 32 (32) | 520 | 16,907 |
| in_HOUSING_EDGE | 60.0 | 18.6 | 18.7 | 37 (37) | 525 | 17,406 |
| in_HOUSING_FENN | 60.0 | 18.0 | 18.6 | 32 (32) | 520 | 14,110 |
| in_HOUSING_GRAND | 60.0 | 17.7 | 18.7 | 30 (30) | 518 | 7,609 |
| in_HOUSING_LANGSTON | 60.0 | 17.9 | 18.7 | 35 (35) | 523 | 17,526 |
| in_HOUSING_LOFTS | 60.0 | 17.5 | 18.7 | 39 (39) | 527 | 20,898 |
| in_HOUSING_LUMEN | 60.0 | 17.7 | 18.7 | 33 (33) | 521 | 16,937 |
| in_HOUSING_TOWERPRESS | 60.0 | 17.8 | 18.7 | 37 (37) | 525 | 16,720 |
| in_HOUSING_USTUDIOS | 60.0 | 17.4 | 18.6 | 34 (34) | 522 | 15,161 |
| in_LB_MSL | 60.0 | 18.2 | 18.8 | 85 (85) | 617 | 255,890 |
| in_LOFTS_1900 | 60.0 | 18.7 | 18.8 | 39 (39) | 560 | 13,485 |
| in_R_ahroma | 60.0 | 18.6 | 18.7 | 39 (39) | 560 | 9,558 |
| in_R_bombay | 60.0 | 18.6 | 18.7 | 40 (40) | 561 | 8,703 |
| in_R_dunkin | 60.0 | 18.6 | 18.8 | 32 (32) | 549 | 8,213 |
| in_R_pizzahut | 60.0 | 18.6 | 18.7 | 44 (44) | 562 | 17,485 |
| in_R_rascal | 60.0 | 17.5 | 18.6 | 42 (42) | 568 | 11,448 |
| in_R_sittoos | 60.0 | 17.2 | 18.6 | 35 (35) | 566 | 9,028 |
| in_R_subway | 60.0 | 18.6 | 18.8 | 40 (40) | 556 | 8,053 |
| in_R_yourstruly | 60.0 | 17.5 | 18.7 | 34 (34) | 554 | 8,745 |
| in_R_yum | 60.0 | 17.8 | 18.6 | 44 (44) | 564 | 17,792 |
| in_SC_hall | 60.0 | 17.9 | 18.6 | 317 (1055) | 823 | 771,375 |
| in_WC_arena | 60.0 | 17.8 | 18.4 | 40 (40) | 671 | 77,484 |
| lumen_leasing | 60.0 | 18.6 | 18.8 | 39 (39) | 553 | 10,649 |
| bombay_chaat | 60.0 | 17.4 | 18.6 | 40 (40) | 561 | 6,792 |
| sc_atrium_floor3 | 60.0 | 18.2 | 18.7 | 324 (1048) | 827 | 572,296 |

"was" is the draw-call count in the earlier "after" run below. Raw rows: `fps_all.json` in the session scratchpad;
the commands above regenerate them.

### Also fixed tonight: test shots inside the web build

Walk-tour shots given an absolute `--tour-out` were written under the project (`private/tmp/...`), imported as
textures and shipped in the web package: the first download had grown to 17.29 MB. The three tours now keep an
absolute path as it is, the shots were moved out, and the export excludes `private/*` and `assets/anim_src/*`.
First download back to 9.10 MB.

## Earlier investigation (before the open-zone fix)

### Why it is fast, and what is heavy

- **Interior batching.** Each kit interior is already batched:
  - one opaque mesh with one shared shader material (`shaders/interior_kit.gdshader`);
  - one glass mesh;
  - one MultiMesh per prop kind;
  - Label3D signs.
  Bombay Chaat is 2 meshes, 1 MultiMesh and 7 labels. The largest chunk, the library, is 33 meshes, 50 MultiMeshes and 415 labels.
- **No lights.** There are no dynamic lights indoors: the kit shader is emission-lit.
- **The rest of the frame.** The ~520 objects and ~30 draw calls seen in every small room are the rest of the game: the HUD, the player, people and the streamed outdoor chunks.
- **Heavy views.** These are the garages and the Student Center, whose zones are "open": they see the city through open decks, the atrium and the glass. The outdoor world stays drawn there, sun shadows included. That means 600-1,050 draw calls and 1.3-1.8 M primitives, against about 113 draw calls and 45 k triangles for the Student Center's own chunks (in_SC_hall: 33 meshes, 19 MultiMeshes, 61 labels). Nearly all of the cost is the outdoor world, not the interior.
  - **On an idle machine they hold 60 fps.** in_SC_hall 60.0, West Garage 59.3/60, East Garage 60, each run twice.
  - **They are the only views that drop when the GPU is shared.** Runs with another agent's windowed Godot capture going, or with other desktop apps busy (load average 7-10), gave 35-55 fps there and 60 everywhere else.
  - **The reachable atrium view is the heaviest.** `sc_atrium_floor3` is the floor-3 gallery at the atrium rail, facing across it: 1,048 draw calls, 1.45 M primitives. It measured **34.6 fps** in the one run possible, made with other desktop apps loading the machine. It was not measured idle.
  - **The fix is not in the interiors.** It is drawing less of the city from inside an open zone: done, see the final result above.
- **Fixed view.** The biggest-room spot for in_SC_hall (the floor-3 plate) fell inside a shut office cell. Its doors are solid, so no player can stand there. The atrium view is the reachable heavy case. `tools/perf/interior_views.gd` now adds it (42 views).
- **Spikes.** The worst single frames (33-50 ms, once or twice in 8 s) come from streaming in a neighbouring chunk. They are not a steady cost.

### Table (Chrome, before / after the stair and column work; before the open-zone fix)

| View | avg fps | p95 frame ms | worst frame ms | draw calls | objects | primitives (after) |
|---|---|---|---|---|---|---|
| in_CB_BU | 59.8 / 60 | 17.9 / 17.6 | 49.7 / 17.7 | 87 / 87 | 575 / 575 | 320,539 |
| in_CB_CH | 59.9 / 60 | 17.7 / 17 | 32.4 / 17.8 | 69 / 68 | 557 / 556 | 260,585 |
| in_CB_CM | 60 / 60 | 17.7 / 16.9 | 17.7 / 17.7 | 35 / 35 | 523 / 523 | 15,083 |
| in_CB_FH | 59.9 / 59.8 | 17.7 / 17.7 | 33.5 / 49.5 | 86 / 86 | 574 / 574 | 59,637 |
| in_CB_FM | 60 / 60 | 17.7 / 17.6 | 17.8 / 17.8 | 59 / 59 | 547 / 547 | 70,686 |
| in_CB_HS | 60 / 60 | 17.6 / 17.1 | 17.7 / 17.7 | 49 / 49 | 537 / 537 | 29,326 |
| in_CB_JH | 59.4 / 60 | 17.6 / 17.7 | 49.2 / 17.7 | 99 / 98 | 587 / 586 | 102,673 |
| in_CB_LAW | 60 / 59.8 | 17.6 / 17.7 | 17.7 / 33.3 | 69 / 69 | 557 / 557 | 28,881 |
| in_CB_MU | 60 / 60 | 17.6 / 17.7 | 17.8 / 17.8 | 66 / 66 | 554 / 554 | 30,944 |
| in_CB_PE | 60 / 60 | 17.6 / 17.6 | 17.7 / 17.7 | 80 / 80 | 568 / 568 | 110,259 |
| in_CB_RT | 60 / 60 | 17.7 / 17.2 | 17.7 / 17.7 | 48 / 48 | 536 / 536 | 29,851 |
| in_CB_SR | 60 / 59.5 | 17.1 / 17.3 | 17.7 / 49.2 | 78 / 78 | 566 / 566 | 227,358 |
| in_CB_TA | 60 / 60 | 17.2 / 17.7 | 17.7 / 17.8 | 79 / 79 | 567 / 567 | 57,770 |
| in_CB_UR | 60 / 60 | 17.7 / 18.6 | 17.8 / 18.7 | 73 / 73 | 561 / 561 | 62,315 |
| in_CB_WH | 60 / 60 | 17.1 / 18.6 | 17.7 / 18.7 | 111 / 113 | 599 / 601 | 159,250 |
| in_G_EG | 60 / 60 | 17.4 / 18.6 | 17.6 / 18.7 | 622 / 627 | 1231 / 1231 | 1,255,887 |
| in_G_WG | 60 / 60 | 17.3 / 18.3 | 17.7 / 18.7 | 946 / 946 | 1531 / 1531 | 1,675,356 |
| in_HOUSING_EC | 60 / 60 | 17.6 / 17.7 | 17.7 / 18.7 | 32 / 32 | 520 / 520 | 16,907 |
| in_HOUSING_EDGE | 60 / 59 | 17.6 / 17.5 | 17.7 / 100 | 37 / 37 | 525 / 525 | 17,406 |
| in_HOUSING_FENN | 60 / 60 | 17.3 / 16.8 | 17.7 / 17.7 | 32 / 32 | 520 / 520 | 14,110 |
| in_HOUSING_GRAND | 60 / 60 | 17.2 / 16.9 | 17.7 / 17.7 | 30 / 30 | 518 / 518 | 7,609 |
| in_HOUSING_LANGSTON | 60 / 60 | 17.4 / 17.6 | 17.8 / 17.7 | 35 / 35 | 523 / 523 | 17,526 |
| in_HOUSING_LOFTS | 60 / 60 | 17.2 / 17.6 | 17.7 / 17.8 | 39 / 39 | 527 / 527 | 20,898 |
| in_HOUSING_LUMEN | 60 / 60 | 17.3 / 17.6 | 17.7 / 17.7 | 33 / 33 | 521 / 521 | 16,937 |
| in_HOUSING_TOWERPRESS | 60 / 60 | 17.2 / 17.2 | 17.7 / 17.7 | 37 / 37 | 525 / 525 | 16,720 |
| in_HOUSING_USTUDIOS | 60 / 60 | 17.4 / 16.8 | 17.7 / 17.7 | 34 / 34 | 522 / 522 | 15,161 |
| in_LB_MSL | 60 / 60 | 17.7 / 17.7 | 17.7 / 17.8 | 85 / 85 | 617 / 617 | 255,890 |
| in_LOFTS_1900 | 60 / 60 | 17.6 / 17.7 | 17.7 / 17.8 | 39 / 39 | 560 / 560 | 13,485 |
| in_R_ahroma | 60 / 60 | 18.6 / 16.8 | 18.7 / 17.6 | 39 / 39 | 560 / 560 | 9,558 |
| in_R_bombay | 60 / 60 | 18.3 / 16.8 | 18.7 / 17.7 | 40 / 40 | 561 / 561 | 8,703 |
| in_R_dunkin | 60 / 60 | 18.2 / 16.8 | 18.7 / 17.7 | 32 / 32 | 549 / 549 | 8,213 |
| in_R_pizzahut | 60 / 60 | 18.3 / 16.8 | 18.6 / 17.7 | 44 / 44 | 562 / 562 | 17,485 |
| in_R_rascal | 60 / 60 | 18.2 / 16.8 | 18.6 / 17.7 | 42 / 42 | 568 / 568 | 11,448 |
| in_R_sittoos | 60 / 60 | 18.3 / 17.6 | 18.6 / 17.7 | 35 / 35 | 566 / 566 | 9,028 |
| in_R_subway | 60 / 60 | 18.3 / 17.7 | 18.7 / 17.8 | 40 / 40 | 556 / 556 | 8,053 |
| in_R_yourstruly | 60 / 60 | 18.3 / 17.4 | 18.7 / 17.7 | 34 / 34 | 554 / 554 | 8,745 |
| in_R_yum | 60 / 60 | 18.3 / 16.8 | 18.7 / 17.6 | 44 / 44 | 564 / 564 | 17,792 |
| in_SC_hall ¹ | 59.4 / 60 | 18.6 / 17.5 | 33.3 / 17.7 | 1054 / 1055 | 1654 / 1655 | 1,767,063 |
| in_WC_arena | 60 / 60 | 18.5 / 16.8 | 18.7 / 17.8 | 40 / 40 | 671 / 671 | 77,484 |
| lumen_leasing | 60 / 60 | 18.6 / 17.7 | 18.8 / 17.8 | 39 / 39 | 553 / 553 | 10,649 |
| bombay_chaat | 60 / 60 | 18.3 / 16.8 | 18.7 / 17.7 | 40 / 40 | 561 / 561 | 6,792 |
| sc_atrium_floor3 ² | – / 34.6 | – / 50 | – / 65.7 | – / 1048 | – / 1602 | 1,453,859 |


¹ in_SC_hall *after* is the idle rerun (`ONLY=…`, 20:16). The full run gave 45.7 there while another agent's windowed Godot was running; an earlier full run gave 37.7 under the same load.
² The new reachable atrium view: one run only, with other desktop apps loading the machine (load average about 7), so it is a floor, not the idle figure.

in_HOUSING_EDGE's 59.0 is one 100 ms frame (a chunk streaming in) in 8 s. Its p95 is 17.5 ms.

Raw rows: before `fps_before.json` (18:59), after `fps_after2.json` (20:30), reruns `fps_idle.json` and `fps_sc.json`. They were kept in the session scratchpad, and the scripts above regenerate them.
