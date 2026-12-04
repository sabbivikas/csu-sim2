# Class buildings: sources (3 Dec 2026)

For `tools/interiors/class_buildings.gd` (chunks `in_CB_<KEY>`), parity rows "Five class buildings off the
Innerlink", "228 real rooms", "Elevators". Everything below was read or viewed on 3 Dec 2026 unless marked.

## Which buildings

The task text guessed Business, Law, Music & Communication, Urban and Science & Research. The old game says
otherwise: `~/projects/csu-sim/src/innerlink.js` (header, read 3 Dec 2026): "Five class buildings off the Innerlink
(College of Health, Theater Arts, Film & Media Arts, Ceramics and Manufacturing, Julka Hall) are built the same way,
with no bridges." Its DESIGN.md ("Indoors, third pass") lists the same five and gives their CSU addresses. So:

- **The five off the Innerlink** (the checklist row): College of Health (Center for Innovation in Medical
  Professions, OSM 363490995), Theater Arts (Middough Building, 133048099), Film & Media Arts (Idea Center,
  367473901), Ceramics and Manufacturing (Magnet Building, 104247593), Julka Hall (353119791). OSM ids from the old
  `tools/build_innerlink.py` (read only).
- **The Innerlink class buildings** (the "228 rooms" row asks for every other real room, and the Innerlink row for
  each building's stairs and elevator up to 4.6 m): Urban, Business, Law, Music and Communication, Science and
  Research, Fenn Hall (ids from `data/innerlink_route.json`).
- **Washkewicz Hall** (353119884): has 16 rooms in the timetable; off the Innerlink in this rebuild's route (the old
  game joined it to Fenn Hall; the step 3 research did not find that link), so built standalone.
- **Not built here:** Berkman (done in step 3b), RT rooms (Rhodes Tower: the library's building), PE rooms (the old
  game put them in the Rec Center as a stand-in; Physical Education has no OSM outline), HS rooms (Health Sciences,
  2501 Euclid, its own building per CSU's building list; no OSM outline). See open problems in
  `docs/parts/classbuildings.md`.

## Sources

| Id | Source | What it gives | Viewed |
| --- | --- | --- | --- |
| T1 | Old game `data/courses.json` ("CSU CampusNet public Class Search, collected 2026-12-02"), copied in `data/courses.json` | every room with a Fall 2026 section: number (so floor), largest section cap | read 3 Dec 2026; CampusNet itself not re-opened |
| T2 | Old game `data/innerlink.json` rooms (read only, copy in `data/innerlink.json`) | room kinds (class / lecture / lab); two rooms with no Fall 2026 section: UR 254 Bonda Room, LB 202 Moot Court | read 3 Dec 2026 |
| T3 | CSU "Room Dimensions and Capacities", 2020-02-25, https://www.csuohio.edu/sites/default/files/2020_Room_02252020.pdf | LB 101/102/202 Moot Court 157/94/94 fixed; UR 241 Sweet Room: lecture 50, classroom 40; UR 254 Bonda Room: 80 at round tables | downloaded and read (text extracted) 3 Dec 2026 |
| T4 | CSU "Fall 2019 Building Inventory (FY20)", https://www.csuohio.edu/sites/default/files/Building%20Inventory%20FY20.pdf | building codes and years: SI Science Building 1969 and SR Science and Research Center 1978 are separate buildings (OSM has one outline for both); JH Julka Hall 2010; HS Health Sciences 1998 (separate); IM Center for Innovation in Medical Professions 2015; MB Middough 2011; FM Film & Media Arts 2018; WH Washkewicz Hall 2018; CM Magnet Building; LB Law Building 1977 | downloaded and read 3 Dec 2026 (the 2024 inventory URL now returns a "page not found") |
| T5 | Web search, CSU building list (csuohio.edu/phone/building-addresses, via search result text only) | JH 2485 Euclid; HS 2501 Euclid, separate | search result 3 Dec 2026, page not opened |
| H1 | `data/hours.json` (hours agent, sources there) | street-door hours per building | read 3 Dec 2026 |
| C1 | Pelli Clarke Pelli, Center for Innovation in Medical Professions, https://pcparch.com/work/center-for-innovation-in-medical-professions-cleveland-state-university, image `cleveland-state-university-medical-lab-720x-q80.jpg` | simulation lab: white walls, 2x2 lay-in ceiling with flat light panels, light speckled floor, white tables, ceiling curtain tracks | viewed 3 Dec 2026 |
| C2 | same page, `cleveland-state-university-atrium-space-720x-q80.jpg` | ground floor by the curtain wall: dark mullions with a patterned frit, **bright blue wall**, speckled terrazzo floor, grey chairs, round white table | viewed 3 Dec 2026 |
| C3 | same page, `cleveland-state-university-atrium-student-720x-q80.jpg` | four-storey atrium: open steel stairs, wood slat ceiling, dark speckled terrazzo floor, yellow lounge seating, glass balcony rails | viewed 3 Dec 2026 |
| W1 | ArchDaily, Washkewicz College of Engineering / HED, https://www.archdaily.com/941107/washkewicz-college-of-engineering-hed, image `2014_10051_000_CSU_N6.jpg` | lounge: polished concrete floor, exposed ceiling, **teal accent wall**, green chairs, rug | viewed 3 Dec 2026 |
| W2 | same page, `2014_10051_000_N12.jpg` | a floor plan of one floor (labelled research labs, classroom, conference, flexible classroom; no room numbers, no scale read) | viewed 3 Dec 2026; which building/floor it is is not stated in the image, so not used for positions |
| E1-E3, P7, P8 | `research/interior-style-2026-12-03.md` (kit agent) | the house style (Berkman classrooms, engineering corridor) | that agent, 3 Dec 2026 |

Searched and **not found** (3 Dec 2026): any interior photo or floor plan of Monte Ahuja Hall, Glickman-Miller Hall
(Urban), the Law Building (Moot Court included), Music and Communication, Science / Science and Research, Fenn Hall
classrooms, Julka Hall, the Middough Building, the Idea Center or the Magnet Building; any floor-height or section
drawing for any of them. Queries: "Monte Ahuja Hall classroom interior photo", "Glickman-Miller Hall ... atrium
interior photo", "Cleveland-Marshall College of Law building interior moot court classroom photo", "Julka Hall
interior classroom renovation photos", "Science and Research Center building interior lab corridor photo",
"Center for Innovation in Medical Professions interior classroom photos architect". The CSU lab-renovation pages found
(Science Building chemistry labs) describe fire-rated glass between labs and corridors but show no photo I could
open.

## Labels, as built

| What | Label | Why |
| --- | --- | --- |
| Room numbers and floors (158 rooms) | verified | T1 (floor = the hundreds digit; under 100 = lower level, as the old game did); UR 254 and LB 202 from T2 + T3 |
| Seats, LB 202 (94), UR 241 (40), UR 254 (80) | verified | T3 (UR 241: classroom layout; the table gives 50 as a lecture) |
| Seats, the other 155 rooms | approximate | T1's largest section cap (a cap, not a chair count), as the old game used |
| Lecture / lab / classroom | approximate | T2's kind; 90 seats or more counts as lecture |
| Room sizes | approximate | from the seats, by a rule |
| Where rooms, corridors, stairs, elevators, street doors are | no reference | the rule in `tools/interiors/class_buildings.gd` (no plan found) |
| Floor 2 of Innerlink buildings at 4.6 m (the Innerlink floor) | approximate | as step 3 / 3b |
| Other floors 4.2 m apart (Innerlink buildings) or 4.0 m (others) | approximate | old game's 4.2 m; 4.0 m keeps Film & Media's floor 6 under the OSM height (23.1 m) |
| Street door hours | verified (as `data/hours.json`) | H1; card-only buildings marked so |
| Finishes: CH blue accent and dark terrazzo; WH polished concrete and teal accent | approximate | C2, C3, W1, applied to rooms no photo shows |
| Finishes elsewhere | house style | `research/interior-style-2026-12-03.md` |
| Science and Research + Science Building as one chunk | as OSM has it | one OSM outline (353119810) covers both (T4 lists them separately) |
