# Jobs (Phase 3), overnight build, 4 Dec 2026, jobs agent

## What was built

- **Data**: `data/jobs.json` lists 19 jobs. 10 are on campus: Viking Marketplace, Chick-fil-A in the Student Center, the Student Center info desk, the library service desk / shelving, the Rec Center front desk, Parking Services (BH 115), the Viking Card office (BH 112), admissions tour guide (Euclid Commons 100), TASC tutor (BH 233) and Resident Assistant. 9 are off campus: Rascal House, Bombay Chaat, Subway, Dunkin', Pizza Hut, YumVillage, Sittoo's, Café Ah-Roma and Yours Truly (a tipped server). Each job has:
  - place, role, wage in cents, tipped or not, on/off campus, F-1 allowed
  - world position, weekly shift slots (college time) inside the place's real opening hours
  - task kind, sources, status label
  - It also holds the shared rules numbers, task targets and living costs.
- **Rules** (one behaviour, two runners): `scripts/econ/jobs_rules.gd` and `relay/src/rules/jobs.js`. Actions:
  - `jobs.apply`
  - `jobs.shift_start` and `jobs.shift_end`
  - `jobs.quit`, `jobs.set_food`, `jobs.buy_food`
  - `jobs.tick`, which closes a shift left open, counts missed shifts (warning, warning, fired), and charges phone (monthly), food (weekly, by plan) and books (each semester) from the lease on. It also pays the RA housing credit.
  - Money only moves through the rules. A bill the player cannot pay goes into `jobs.owed` and is taken from the next wages, so money never goes negative.
- **Gameplay**: `scripts/features/jobs.gd`.
  - Walk to a place and the prompt reads "Apply: role at place [F]". The apply card lets you pick weekly shifts.
  - In a shift's clock-in window the prompt reads "Start shift [F]". That opens the shift task; when it ends, the shift is paid.
  - Reminder banners appear about one college hour before a shift (~8.6 real minutes) and when its window opens.
  - Jobs panel: button "Jobs", key O.
  - Without a lease every prompt and panel says "Find housing first".
- **Tasks**: `scripts/jobs/task.gd` and `scripts/jobs/content.gd` hold 14 kinds:
  - serve line, take orders, build sandwiches, make pizzas, make coffee, wait tables (tips)
  - info desk (real CSU locations), shelve by LC call number, swipe Viking Cards, check parking permits, match ID photos, tutor equations
  - walking tour stops (Fenn Tower, Student Center plaza, Rhodes Tower, Berkman) and RA rounds at Euclid Commons
- **Budget**: `scripts/features/budget.gd`, button "Budget", key L by default. It shows:
  - money and bills owed
  - rent share and when it is due (read through the housing rules helpers)
  - food plan and cost, phone, textbooks, RA credit
  - wages this college week and in total, next shift
  - food-plan switch, "buy one meal", and the last 10 ledger lines
- **Interiors**: `tools/interiors/restaurants.gd` builds 9 restaurant interiors, `world/chunks/in_R_<id>.scn`, about 13 KB each and 144 KB together. The list is in `world/manifest_parts/restaurants.json`, along with `spots` (counter positions) and `views` (tour cameras). Each interior has:
  - a glass storefront with a door
  - tables and chairs
  - a counter with a register (and a food bar at Subway, Bombay Chaat, Sittoo's and YumVillage)
  - a plain-text menu board with generic items, the place's name in plain text, and no logo
  - a kitchen pass (a pass-through with a shelf and heat lamp) and a kitchen behind it (steel counters, plus an oven at the pizza places)
  - Yours Truly is laid out as a sit-down diner with two rows of tables.
  - All of them are labelled **no reference**, because I viewed no interior photo or plan.
- **Research**: `research/jobs-2026-12-04.md` (sources S1 to S32, all viewed 4 Dec 2026).

## Files (all mine)

- `data/jobs.json`
- `scripts/econ/jobs_rules.gd`, `relay/src/rules/jobs.js`, `tests/econ/jobs_cases.json` (88 cases)
- `scripts/features/jobs.gd`, `scripts/features/budget.gd`
- `scripts/jobs/task.gd`, `content.gd`, `tour.gd`, `test_flow.gd`, `test_rules.gd`, `run_cases.mjs`
- `tools/interiors/restaurants.gd`, `world/manifest_parts/restaurants.json`, `world/chunks/in_R_*.scn` (9)
- `research/jobs-2026-12-04.md`

## How to test

```
node scripts/jobs/run_cases.mjs                                                   # JS rules: 88/88, and every slot inside its opening hours
gtimeout 600 godot --headless --path . --script res://scripts/jobs/test_rules.gd  # GDScript rules (direct + through econ.gd): 88/88
gtimeout 600 godot --headless --path . --script res://scripts/jobs/test_flow.gd   # flow: 33 checks + compile checks
cd relay && node test/rules.test.mjs                                              # shared runner: 232 passed (88 jobs)
gtimeout 600 godot --headless --path . --script res://tests/test_econ_rules.gd    # shared runner: 239 passed (88 jobs)
godot --path . --resolution 1280x720 -- --tour=jobs --tour-script=res://scripts/jobs/tour.gd --tour-out=shots/jobs --econ-offline --econ-reset
```

**The tour's `--econ-reset` wipes the desktop offline save** (`~/Library/Application Support/Godot/app_userdata/CSU Simulator/csu.econ.v1.json`). I backed it up and restored it around each run. That file did not exist before, so it was removed afterwards.

**Results (4 Dec 2026, about 02:30 Cleveland time):**

- JS cases: 88/88.
- GDScript cases: 88/88, both directly and through `econ.gd`.
- Shared runners: relay 232/232 and Godot 239/239, with 0 jobs failures.
- Flow test: 33/33. It covers:
  - no lease means the application is refused
  - hired at Subway; first bills of $604.00
  - clocked in early, sandwich task 8 done and 1 mistake, paid $44.00
  - every task kind played through
  - Thursday missed (warning 1), the next Tuesday missed (warning 2), the next Thursday missed (fired, and no rehire this semester)
  - F-1 refused at Dunkin' and refused at 24 scheduled hours, accepted at exactly 20
  - 16 h paid at $15, and the 20th hour allowed
- Tour: 0 failures, at the real time (Fri 4 Dec 2:36 am, overcast, 43°F, live weather).

**Screenshots** (`shots/jobs/`, 8 jpg, 1.0 MB):

| File | What it shows |
|---|---|
| `01_subway_storefront_apply` | the Apply prompt at the Subway storefront |
| `02_apply_card` | the apply card |
| `03_shift_task_inside_subway` | a shift task inside the Subway interior |
| `04_budget_after_shift` | the budget panel after a shift |
| `05_jobs_panel` | the jobs panel |
| `06_yourstruly_inside`, `06_subway_inside` | the two interiors from a fixed camera |
| `07_library_desk_apply` | the Apply prompt at the library desk |

## Numbers used

| What | Value | Source / label |
|---|---|---|
| Ohio minimum wage 2026 | $11.00/h | S1 CSU student employment, S5 Ohio Commerce: verified |
| Tipped wage | $5.50/h + tips; the employer makes up to $11.00 | S1, S3/S4 poster: verified |
| Server tips in game | up to $10/h at a full task score; total $11-$15.50/h | game rule, in line with S32 (Cleveland servers $12-16/h, approximate) |
| F-1 | on campus only, 20 h a week in session | S6 Study in the States, S7 CSU CISP: verified |
| CSU student employees | 20 h a week in the semester for everyone | S2 handbook: verified (applied to on-campus jobs) |
| Chick-fil-A (SC) | $15/h | S21 (job-board snippet): approximate |
| Other on-campus jobs | $11.00/h | the minimum, because no pay was posted: approximate |
| Dunkin' | $11.00/h | the posting says $10.45 (S31), which is below the Ohio minimum, so the Ohio minimum is used |
| Phone | $25 per college month | S24: approximate |
| Groceries | $79 a week | USDA thrifty plan, one person, via S23: approximate |
| Meal plan Weekly 14 | $2,007 a semester = $133.80 a week | S8: verified |
| One meal at the door | $11.00 | S11: approximate |
| Textbooks | $500 a semester | S12 cost of attendance $1,000/yr: verified |
| RA | needs 1 completed semester (owner's brief) and GPA ≥ 2.5 (S18, 2019 form); free meals (S19) and a $348 per college month housing credit | the credit is half a Fenn double month; approximate, per the brief |
| Tutor | GPA ≥ 3.0 | S15 |

**Game rules:**

- Clock in from 0.5 college hours before the start to 1 college hour after it.
- Clock out at least 60 real seconds after clocking in, and no later than the end plus 1 college hour.
- Fired after 3 missed shifts. A player fired from a job cannot be rehired there in the same semester.
- At most 3 jobs and 40 h a week.

## Casa

The owner's "Casa" is most likely **CASSA Kitchen & Catering, formerly at 1900 Euclid Ave** (Mediterranean/Moroccan counter service; S25-S29). The downtown site is closed. It is already in `data/places.json` as the "For Lease" storefront ("was": "Cassa"), and the business now operates at 21619 Center Ridge Rd, Rocky River. **Not added** as a job. No other "Casa" was found within about 3 km of campus.

## Overnight decisions (decision: why)

- **The playable task stands for the whole shift.** A paid 4 h shift is 34 real minutes of college time, so the task takes at least 62 real seconds and at most 150 s (300 s for walking tasks), and pays the scheduled hours. Asking players to stand at a counter for 34 real minutes is not playable.
- **Shifts are weekly college-time slots the player picks when applying, and each one recurs every real day.** A player who picks times they are online can keep the job, even though missed shifts get them fired.
- **Opening hours bind the slot times, but not the real clock.** Every slot lies inside the place's real opening hours on that weekday (checked by `run_cases.mjs`). The shift itself runs in college time, so it can fall at a real hour when the building is shut. Clocking in only needs the player within 22 m of the place, so it works from the door. Staff entrances were out of scope.
- **The CSU 20 h/week cap applies to all students' on-campus jobs** (S2), not only to F-1 students. Semesters follow each other with no break in college time, so the cap always applies. "Full-time in breaks" never comes up and is not built.
- **Tips depend on the task score.** The score is a whole percentage, `(done - errors / 2) / target`. Tips are paid on the tipped job only, capped at 2 × target done. The Ohio make-up to the minimum wage is always paid. Counter jobs get no tips, because Ohio's tipped-employee rule concerns servers (S3/S4).
- **A shift left open (window closed, browser gone) is paid the wage only and is not counted as missed.** The player was clocked in.
- **Living costs live in `jobs.tick`, starting from the lease.** Books are charged once per semester, the phone monthly, and food weekly by plan. Unpaid bills become `owed` instead of negative money, so the housing rules never see a negative balance.
- **RA reward.** The owner's brief asks for reduced or free rent. The research (S19, around 2023) says CSU now pays RAs $13.60/h with a free meal plan and bills the room. I implemented a monthly housing credit (labelled approximate) plus free meals (S19). The credit is paid by the jobs rules, so the housing rules stay untouched.
- **School data is read as written by the school agent's rules.** The GPA is `school.qp10 / (10 × att_cr)` and completed semesters are the distinct `school.hist` semesters with a grade other than W. `school.gpa` and `school.semesters_done` are also accepted.
- **Origin "" cannot apply** ("choose domestic or international first"). Origin is set by housing onboarding.
- **Restaurant interiors are generic and labelled no reference.** The room goes behind the storefront wall nearest the place's sign point, at most 9 × 10 m. Pizza Hut and YumVillage are limited to 7.2 m wide because their signs are 8 m apart. The menu boards list generic dishes, not the real menus.
- **Keys:** F (job prompt), O (jobs panel; J was taken by school), L (budget), B (call bike).
- **On-campus counters use the existing interiors.** The Student Center hall, the library help desk and the Berkman Hall door are used as they are. Berkman rooms 112, 115 and 233 are not built, so those jobs start at Berkman's street door. The Rec Center desk uses the building's centre with a 22 m radius (approximate).
- **The tour adds a slot for the demo.** If no Subway slot is open at the real current time, the tour adds one weekly slot starting this college hour to the in-memory data. This is marked in its header and log.

## Not done

- **Restaurant interiors can only be walked into after the lead's full bake.** `bake_collision.gd` must cut the building shells for the new chunks. The tour placed the player inside directly. I did not run `bake_collision.gd` myself because it rewrites shared chunks while other agents bake.
- **No workers behind the counters, and no customers queuing that the task drives.** The task is a UI panel. Crowd NPCs that happen to wander in are the crowds module's.
- **On-campus job props are not added** (book carts, Rec desk card reader). The Rec Center and Berkman rooms are not built.
- **The web build is not tested** (no export, by the rules). The tour ran on the desktop.
- **Balance is not tuned.** With real prices a new player has $2,000. After a Fenn double (deposit and first month $1,244.75) and the first bills ($604), they have about $151 left. Rent of $1,044.75 per college month (4 real days) against at most 20 h × $11 = $220 per college week is very tight. This needs the owner's call: start money, rent ratio, or cost scaling.
- **Online, the server does not check that the player is at the place** (it cannot know positions in the rules). Clocking in is checked by the client.

## Integration requests

1. **`tools/export_web.sh`** (lead): add `restaurants` to the interior bake loop, after `lofts` and before `bake_collision.gd`:
   `for t in student_center library garages lofts restaurants; do godot --headless --path . --script res://tools/interiors/$t.gd; done`
   This adds 9 chunks, 144 KB raw, all streamed (nothing in the first download). `tools/pack_chunks.gd` reads the manifest parts, so it needs no change.
2. **Housing agent**: Pizza Hut (2211 Chester) and YumVillage (2215 Chester) rooms sit inside the Langston's OSM outline (building 5406168), each 7.2 × 10 m, running 10 m into the building from the storefronts at world (57.9, -171.2) and (65.8, -173.4) (exact rooms: the chunks in_R_pizzahut and in_R_yum). Please keep the Langston lobby or units clear of that strip, or tell the lead to drop those two interiors.
3. **School agent** (optional): if `player.school` gets a `gpa` or `semesters_done` field, the jobs rules already read them first.
4. **`MORNING_REPORT.md` / `DESIGN.md`** (lead): copy the overnight decisions above. Add a content row: "Restaurant interiors (9): no reference, generic, `tools/interiors/restaurants.gd`".

## 4 Dec 2026: restaurant interiors matched to photos

Source: `research/interiors-photos-2026-12-04.md` section 10 (Google Maps place photos, dates as listed there).
Built in `tools/interiors/restaurants.gd` (a per-place `STYLE` table, kit boxes and flat colours only). Names on
menu boards are plain text; no logos. Item 4 above is now out of date: 8 of the 9 rooms follow photos.

- **Subway (Nov 2026):** long sandwich line along the side, lime accent wall, tiled back wall.
- **Bombay Chaat (Nov 2026):** black ceiling, bare-bulb pendants, gold columns, tan walls, a communal high table.
- **YumVillage (Jun 2025):** navy walls, open kitchen, subway-tile back wall, exposed duct, TVs over the counter.
- **Pizza Hut (Apr 2025):** carry-out lobby only (no tables), red walls, grey tile, black-top counter, ovens behind.
- **Sittoo's (Mar 2024):** faux-marble walls, full glass front, navy two-tops, oak cross-back chairs.
- **Café Ah-Roma (Nov 2025, vestibule Mar 2022):** vaulted ceiling, vestibule with white glass double doors and the
  name in black letters, grey-green counter, cream tile backsplash, espresso machines.
- **Rascal House (Mar 2026):** mustard back wall, light wood-look counter, dessert case, black ceiling, track lights.
- **Yours Truly (Jan 2017, old):** exposed brick, terrazzo floor, oxblood booths, chrome stools at high tops.
- **Dunkin':** no interior photo; kept plain and marked approximate.

Rascal House: the research photos show it **open in Mar 2026**. `data/jobs.json` and these docs never said it was
closed. The "closed" note is only in `research/jobs-2026-12-04.md` (S30, MapQuest); that file was outside this
change and is left as is.

Still approximate: Dunkin' (all of it), Sittoo's counter, the seating at Ah-Roma and Rascal House, Yours Truly
(2017 photos).
