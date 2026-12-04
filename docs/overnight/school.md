# School agent (Phase 4: classes to graduation), overnight 4 Dec 2026

## What was built

- **College time.** Classes meet on college time (`scripts/world/college.gd`: 1 real day = 1 college week). The real
  Fall 2026 days and times are now college days and hours, and a semester is 15 college weeks (15 real days).
  - `Model.college_ctx(unix)` gives the model its clock: college hour, college day (0 = Sun, as the timetable),
    a key per week ("S1W3") and the semester.
  - A college hour is 8.6 real minutes, so a 50-minute class lasts about 7 real minutes. The panel shows college
    times and the real minutes until a class.
  - Skip to class and Next school day are gone: the server keeps real time.
  - Old `csu.school.v2` saves still load. Their timetable is enrolled for the current semester. Their attendance and
    homework counts are carried over once, clamped to 45, and only into an empty record.
- **Server-authoritative records.** `scripts/econ/school_rules.gd` and `relay/src/rules/school.js` hold the same
  rules, called as `apply(world, pid, action, params, now, data)`. The actions:
  - `school.enroll`. The server checks the lease, the level, the real section (looked up by code and section, plus
    start time where a section meets twice), clashes, and courses already passed. A course dropped after work began
    gets a W.
  - `school.attend` (a meeting now, or `missed` once one is over today). The server checks the day, and the time:
    from 5 minutes before the start, late after 10 minutes. It counts each meeting once.
  - `school.homework`.
  - `school.exam`. First open the exam, then hand in the answers. The server makes the paper itself, holds the key
    and scores the answers. The time limit is 10 minutes for a quiz, 20 for the midterm and 30 for the final, in
    real time; a late hand-in scores 0.
  - `school.tick` (at the end of the semester): final grades, credits, GPA, standing, and the degree.
  - `school.graduate`: walk at commencement.

  The client sends only actions through `main.features.economy`; the model's `outbox` queues them. Without an
  economy module, the same rules run locally on `csu.school.v3`.
- **Exams** (`scripts/school/exams.gd`, the same as `makeExam` in `school.js`). Each course has four quizzes (weeks
  3, 6, 10 and 13), a midterm (week 8) and a final (week 15). They have 5, 10 and 15 multiple-choice questions.
  - Questions are built from templates, with no AI. The sources are the course's real title, its subject, its
    level (from its number), 180 subject-family facts and 8 general facts (`data/exams/bank.json`, 14 KB).
  - Generation is deterministic: FNV-1a hashing of course, exam and semester, then xorshift32. The GDScript and JS
    versions give identical papers, checked against a fixture.
  - The paper is taken on `scripts/school/exam_ui.gd` (tap, click, or keys 1–4), in the course's room. Where the room
    is not built, the building counts, the same rule as attendance.
- **Grades.** The weights are 15 % attendance, 10 % homework, 15 % quizzes, 25 % midterm and 35 % final.
  - Before any exam is taken, the grade is the old game's 60/40 split of attendance and homework.
  - At the end of the semester, missing work counts as 0.
  - Letters and quality points follow CSU's undergraduate scale (no C-, D+ or D-) and its graduate scale (no C+
    or D).
- **Credits and GPA.**
  - Credits come from `data/exams/courses.json` (see Numbers).
  - Passing: undergraduates need a D or better, graduate students a C or better.
  - The cumulative GPA is kept in integer quality points ×10, so it is the same in both runners.
  - Credits needed: undergraduate 120; master's 30, or 32 in CIS (Master of Computer Science); PhD 90. A PhD's
    research block earns 9 credits a semester (marked S) if 60 % of its reported meetings were attended.
- **Academic standing** (CSU's rule, sourced).
  - "Academic notice" (stored as `probation`) below a cumulative 2.0, or 3.0 for graduate students.
  - On notice, with another term below 2.0 and a cumulative GPA below 2.0: suspended for 2 semesters, with no
    enrolment. After that the student is back on notice.
- **Graduation** (`scripts/features/graduation.gd`). Commencement is on Saturday of week 15, 12:30 to 4 pm college
  time, at the Wolstein Center.
  - You can walk if your earned credits plus this semester's reach the total and your GPA meets the minimum. The
    degree is conferred at the end of the semester, when the final grades post, as at CSU.
  - Near the building, a button takes you into the arena; another one takes you out.
  - The ceremony:
    - NPC family and friends fill about 62 % of 2,352 tier seats, and graduates fill about 70 % of 644 floor chairs:
      1,897 simple figures in 3 MultiMeshes.
    - A fictional announcer reads fictional names in captions, then yours.
    - Glowing markers lead you up the steps, to the podium (this calls `school.graduate`) and down.
    - The announcer says to move your tassel, and 700 caps are thrown (particles).
  - Online players who are there are drawn by the net module as usual.
  - Test ceremony: `--graduation-test`, plus `--graduation-enter` to walk in at the start.
- **The Wolstein arena** (`tools/interiors/wolstein.gd` → `world/chunks/in_WC_arena.scn`, 63 KB, 63.6k triangles,
  and `world/manifest_parts/wolstein.json`).
  - An octagonal bowl fitted inside the OSM footprint.
  - A green-covered event floor with 644 chairs and a stage with steps and a podium.
  - 12 rows of tiers on three sides, with green seats.
  - Plain-text banners: "Fall 2026 Commencement", "Congratulations, Graduates", "Class of 2026", "Cleveland State
    University · Wolstein Center".
  - A centre-hung board and light rigs.
  - One zone with `open: false`, so the outdoors is hidden inside. Meta `graduation` holds the stage path and the
    seats.
- **Unlock.** Classes show "find housing first" until `main.features.housing.has_lease()`. The server also refuses
  `school.enroll` without a lease.

## Files

Mine, new or changed:
- **Rules and exams:**
  - `scripts/econ/school_rules.gd`, `relay/src/rules/school.js`
  - `scripts/school/exams.gd`, `scripts/school/exam_ui.gd`
  - `scripts/school/model.gd` (college clock, outbox, rules' grades, timetables that skip passed courses)
- **Features:** `scripts/features/school.gd` (economy, gate, exams, college time), `scripts/features/graduation.gd`.
- **Data:** `data/exams/bank.json`, `data/exams/courses.json` (generated, 104 KB).
- **Arena:** `tools/interiors/wolstein.gd`, `world/manifest_parts/wolstein.json`, `world/chunks/in_WC_arena.scn`.
- **Test cases:** `tests/econ/school_cases.json` (73 cases), `tools/test/school_cases_gen.py` (writes them).
- **Tests and tools:**
  - `tools/test/school_test.gd` (updated)
  - `tools/test/school_exam_test.gd`, `tools/test/school_exam_fixture.json`
  - `tools/test/school_flow_test.gd`
  - `tools/test/school_rules_test.mjs`
  - `tools/test/school_gen_exams.gd`
  - `tools/test/school_tour.gd` (rewritten)
- **Research:** `research/school-2026-12-04.md`.

## How to test (results tonight)

```
gtimeout 600 godot --headless --path . --script res://tools/test/school_test.gd        # SCHOOL TEST 51 checks, 0 failed
gtimeout 600 godot --headless --path . --script res://tools/test/school_exam_test.gd   # 26 checks, 0 failed (5,370 exams, 0.06 ms each)
gtimeout 600 godot --headless --path . --script res://tools/test/school_flow_test.gd   # 25 checks, 0 failed
node tools/test/school_rules_test.mjs                                                   # 73/73 cases, fixture 168/168
gtimeout 600 godot --headless --path . --script res://tests/test_econ_rules.gd          # shared runner: 239 passed, 0 failed (73 school)
cd relay && node tools/gen.mjs && node test/rules.test.mjs                              # shared JS runner: 232 passed, 0 failed
godot --path . --resolution 1280x720 -- --tour=school --tour-script=res://tools/test/school_tour.gd \
  --tour-out=shots/school --school-save=off --econ-offline --econ-reset --graduation-test   # 17 TOUR checks, 0 failed
```

- **Regenerating the data.**
  - `tools/test/school_gen_exams.gd` rebuilds `data/exams/courses.json`.
  - `python3 tools/test/school_cases_gen.py` rebuilds the cases.
  - `school_exam_test.gd -- --write` rebuilds the fixture, but only after a deliberate change to the bank or the
    generator.
- **The flow test** goes through the whole loop:
  1. No lease, then a lease.
  2. Enrolment in 4 real sections (13 credits).
  3. A full semester of attendance (late and missed meetings included) and homework.
  4. All 6 exams answered from the generated papers.
  5. The end of the semester: 13 credits, GPA 3.70.
  6. Bad terms: notice at GPA 1.92, then suspension until semester 7.
  7. A passed course refused.
  8. Walking at commencement with 111 earned + 9 in progress.
  9. The degree conferred at the end of the semester.
  10. A master's in CIS (32 credits) enrolled.
- **Shots** (`shots/school/`, real current time and weather: 2:3x am Friday 4 Dec, overcast, 43°F):
  - `01_start` and `02_subject_picker`: the housing gate, then the picker.
  - `03_exam_paper` and `04_exam_result`: the CHM 151 midterm.
  - `05_arena`, `06_ceremony_called`, `07_podium` and `08_caps_thrown`.
- The tour's last check moves the clock to a CHM 151 meeting (Wed 12:25 college time) and attends it in BH 405. It
  takes no shot.

## Numbers

- **Credits per course:** 3 verified (ENG 101 3, MTH 181 4, PSY 101 3), 640 estimated from weekly lecture minutes
  (Ohio's 750 minutes per credit), 252 typical 3. Overall: 715 courses ×3, 96 ×4, 62 ×2, 22 ×1.
- **Exams:**
  - 6 per course; 5,370 for the whole timetable in each semester, made on demand, none stored.
  - The data is 14 KB (`bank.json`) + 104 KB (`courses.json`).
  - The relay bundle's data is now 143 KB.
- **Grade weights:** 15/10/15/25/35. Letter cut-offs: 93/90/87/83/80/77/70/60.
- **Credits to graduate:**
  - 120 (bachelor's): 8 semesters at about 15 credits, which is 120 real days.
  - 30 or 32 (master's): about 4 semesters at 9 credits.
  - 90 (PhD): 6 semesters at 6 course credits + 9 research.
- **Commencement:** Saturday, week 15, 12:30 to 4 pm college time. That is 34 real minutes of window.

## Sources

See `research/school-2026-12-04.md` (C1–C13), viewed 4 Dec 2026. The catalog site returned 403, and the gaps are
listed there: whether D earns credit, the GPA needed to graduate, the CSU-wide master's minimum and the credit-hour
definition were all inferred.

## Overnight decisions

- **College time.**
  - The timetable's days and times are college days and hours. Why: the brief says classes run on college time;
    keeping CSU's real pattern (MWF 9:10) inside each college week keeps the data true.
  - "Missed" still counts only while you were playing. Why: a college day is 3.4 real hours, so counting every
    unplayed meeting would fail anyone who sleeps. The client reports misses; this is honour-based.
  - The SGA senate is a weekly game meeting on college Mondays at 7 pm. Why: CSU's real Fall 2026 dates no longer
    map onto college weeks.
  - Skip to class was removed. Why: the server keeps real time.
- **Exams.**
  - Quizzes in weeks 3, 6, 10 and 13, the midterm in week 8, the final in week 15. Any day of that week, once,
    with a real-time limit. Why: one college week is one real day, so a player who comes once a day can take them.
  - Exams are generated on demand from templates rather than stored. Why: download size. Storing them would have
    been 5,370 papers per semester; deterministic generation plus a 168-row cross-language fixture gives the same
    guarantee.
  - The server makes the paper and scores it; the client sends only answers. The key is derivable from the public
    bank (like a public question bank). Why: offline play needs the same files. Adding a server-only salt to the
    choice order would hide it online (see Not done).
- **Grades and standing.**
  - The grade weights 15/10/15/25/35. Why: they keep the old game's attendance:homework 60:40 and its old grade
    numbers while no exam is taken (the old tests still pass), and the exams carry 75 % as in a typical syllabus.
  - Grades at the end count missing exams and homework as 0. In-progress grades count only what has happened.
  - D earns undergraduate credit, and C is the lowest passing graduate grade. Why: CSU's grade pages (C7, C8); no
    page opened says otherwise.
  - Probation is CSU's "academic notice", and suspension (2 semesters) is checked after every semester. Why: CSU's
    rule (C9); the game has no spring term label.
  - Every attempt counts in the GPA, and passed courses are not retaken. Why: simple, and CSU's repeat policy was
    not checked.
- **Credits.**
  - Credits are estimated from minutes where not verified, and labelled. Why: `data/courses.json` has no credit
    hours. The brief allowed a typical 3; the estimate is closer (MTH 181's estimate matches CSU's 4).
  - Master's needs 30, CIS 32; PhD needs 90. Why: CSU program pages (C3–C6); no CSU-wide master's minimum was
    found.
  - The PhD research block gives 9 credits a semester. Why: CSU PhDs include at least 30 dissertation credits (C5),
    and a 2-course PhD timetable could never reach 90 otherwise.
  - A degree resets the credit record for the next level, and the graduate GPA is separate. Why: as at CSU.
- **Enrolment and saves.**
  - The server enrolls by code and section (and start time). Why: sections in `courses.json` can meet twice
    (MTH 181 lecture and recitation); only the picked meeting is enrolled. The second meeting is not attended.
  - Re-enrolment in the same semester is allowed; a dropped course that had work gets a W. Why: the old "change"
    button still works.
  - Old v2 counts are imported once and clamped. Why: keep old progress without letting a save edit grant credits.
- **Commencement.**
  - Walking needs earned + in-progress credits, and the degree comes at the end of the semester. Why: CSU holds
    commencement before final grades post.
  - Commencement is on Saturday of week 15 from 12:30 pm. Why: the date and times of CSU's Fall 2026 ceremony (C11).
  - Doctoral graduates walk in the same arena. Why: one venue to build; CSU uses Waetjen Auditorium (noted).
  - The Wolstein Center is entered by a button. Why: the exterior shell's collision is not mine to cut (see
    Integration requests).
  - NPC people at the ceremony are simple capsule figures in MultiMeshes. Why: 1,900 figures at 2 draw calls;
    the anim agent's animated people would be heavier.
  - The announcer and every name read are fictional. Why: owner rule.

## Not done

- No tuition is charged; the budget is the jobs agent's, and nothing was asked of school.
- Some courses need a C or better, and some course-specific prerequisites apply: neither is modelled.
- Academic separation after a second suspension is not modelled, and neither is graduate dismissal.
- Online, the exam key can be found from the public bank. Possible fix: a relay-only salt in the choice shuffle,
  with offline play using a fixed one.
- Inside the arena:
  - The podium's small front label shows edge-on from some angles.
  - Graduates sit as figures, not the player's animated people.
  - The player does not sit automatically.
- The panel's Week & grades view does not list the past semesters' transcript (it is in `player.school.hist`).
- No windowed web or iOS check of the exam paper's layout at phone width. The panel is capped to the viewport
  width minus 24 px.

## Integration requests

1. **`scripts/features/economy.gd`** (net agent), `_now()`: use `Clock.unix()` instead of
   `Time.get_unix_time_from_system()`, so that `--time` tours drive the offline rules. Today the offline rules use
   the system clock while the UI uses `Clock`.
2. **Web export / `pack_chunks`** (lead):
   - Include `data/exams/bank.json` and `data/exams/courses.json`. Desktop reads them from `res://`; on the web
     `school.gd` fetches `data/exams/<name>.json` next to the page, like `data/courses.json`.
   - Include `world/chunks/in_WC_arena.scn` with the other interior chunks.
3. **`tools/bake_collision.gd` / landmark** (lead), to allow walking in:
   - cut a doorway in the Wolstein Center shell (`lm_wolstein_center`), and mark its collision piece with meta
     `interiors: ["in_WC_arena"]`;
   - then add a street-door entry to the arena's `entrances` meta.
   Until then, `graduation.gd`'s button does it.
4. **`DESIGN.md`** (lead): copy the "Overnight decisions" above into the overnight section, and update the School
   checklist rows:
   - grades: "15/10/15/25/35 with exams; 60/40 before any";
   - timetable "on college time";
   - add rows for exams, credits, standing and commencement.
5. **`docs/parts/school.md`** (lead): these points are stale; point readers to this file.
   - The "Skip to class / Next school day" text.
   - The real-calendar SGA dates.
6. **`MORNING_REPORT.md`** (lead): the test numbers above. Shots are in `shots/school/`; that folder has a
   `.gdignore`, so the windowed tour does not import its jpgs.

## 4 Dec 2026: Wolstein Center matched to photos

Source: `research/interiors-photos-2026-12-04.md` section 11 (WC-1 May 2023 commencement photo, WC-2 Stadium
Journey photos, WC-3, WC-4). Built in `tools/interiors/wolstein.gd`.

- Seats dark slate green (~#1f4a3e) in two separated tiers, with a walkway and a white fascia between them.
- A green curtain closes the west end (WC-2); the west upper tier has no seats behind it.
- Maple court with green lanes and white lines on a green apron.
- The centre-hung scoreboard is gone; boards sit high in the NE and SE corners and in front of the curtain.
- Black roof trusses with two catwalks; the light rigs hang below them.
- The stage, the graduates' seats and the graduation meta are unchanged (the stage stays at the east end).

Still approximate: the stage end by compass (WC-1 shows a green backdrop, not confirmed to be the east end), the
floor covering on commencement day, and the 2026 set-up (no 2026 photo found). Board text is plain words only.
