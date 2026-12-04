# Step 3b: Berkman Hall floors 1 to 4 (3 Dec 2026)

What was built and where each fact comes from. Layout rule: `tools/berkman_layout.py` → `data/berkman_layout.json`
(plan drawing: `shots/step3b/berkman_plan.svg`, `shots/step3b/plan_view.png`). Bake: `tools/build_interiors.gd`
(`_bh_floors`). Runtime: `scripts/world/interiors.gd`, `scripts/world/elevator.gd`.

## Sources

| Id | Source | Viewed | Used for |
| --- | --- | --- | --- |
| T1 | The old game's `data/courses.json` (its note: "CSU CampusNet public Class Search, collected 2026-12-02"), read only from `~/projects/csu-sim` | read 3 Dec 2026; the CSU timetable itself was **not** re-fetched this session | every Berkman room number with a Fall 2026 section, so its floor (hundreds digit); the largest section cap in each room |
| T2 | The old game's `data/innerlink.json` (rooms list), read only | read 3 Dec 2026 | cross-check: its 61 Berkman rooms are the same rooms with the same seats as built here, except BH 134 (below); it gives the auditorium 500 |
| B1 | CSU Berkman auditorium seating chart (step 3 research, R/B list in `step3-innerlink-berkman-2026-12-03.md`) | 3 Dec 2026 | auditorium, 502 seats as drawn (unchanged from step 3) |
| B2 | CSU "Room Dimensions and Capacities", 2020-02-25, https://www.csuohio.edu/sites/default/files/2020_Room_02252020.pdf | 3 Dec 2026 (step 3) | BH 201/202 228 fixed seats; BH 134 73 fixed seats |
| B6 | CSU Conference Services sheet "Main Classroom 134", https://www.csuohio.edu/sites/default/files/mc134_0.pdf | 3 Dec 2026 (step 3) | BH 134 73 fixed seats, raked |

No floor plan of Berkman's floors 1, 3 or 4 was found, and no photo of its stairs, elevators or classroom corridors.
The 2014 master plan shows the Innerlink floor only, unscaled (step 3, R5).

## Rooms

60 rooms (none missing from T1): floor 1: 103, 104, 134, 136; floor 2: 201, 202, 213, 224; floor 3: 24 rooms
(301–353); floor 4: 28 rooms (401–445). Each is on the floor its number gives, with its number on a plate beside its
door, and exactly its seat count in chairs.

| What | Label | Why |
| --- | --- | --- |
| Room numbers and floors | verified | T1 (Fall 2026 timetable) |
| Seats, BH 201 and 202: 228 each | verified | B2 (the timetable's largest cap is 200) |
| Seats, BH 134: 73 | verified, **sources disagree** | B2 and B6 say 73 fixed seats; T1 has a 125-cap section there and T2 (the old game) used 125. Built with 73; the room's HUD text says so |
| Seats, the other 57 rooms | approximate | the largest section cap in T1: the most students CSU enrols there, not a count of chairs. Same numbers as T2 |
| Room size | approximate | from its seats by a rule (9 chairs a row, 0.95 m a row, 8 m deep) |
| Where each room is on its floor, its door, its furniture (tablet-arm chairs, whiteboard, table) | no reference | the rule in `tools/berkman_layout.py`; built plain |
| BH 122, 123, 146 (in B2, 2020) | not built | no Fall 2026 section and not in T2; whether they still exist is unknown |

## Corridors, stairs, elevators

| What | Label | Why |
| --- | --- | --- |
| Floor 2 is the Innerlink floor (4.6 m) | approximate | step 3 (P1 photo, no section) |
| Floors 3 and 4 at 8.8 m and 13.0 m (4.2 m a floor) | approximate | the old game's floor height; no section drawing |
| Corridors (a main corridor on the Innerlink corridor's line, a north link on floor 3, a west corridor on floor 4) | no reference | rule |
| Two cores (north and south), each a switchback stair, floors 1–4, and an elevator, floors 1–4 | no reference | rule; Berkman surely has stairs and elevators, but where and what they look like is unknown |
| Stair: 13 risers a flight, about 17 cm, 28 cm treads, walked on (a ramp under drawn steps) | no reference | ordinary code dimensions |
| Street door (walked through, no teleport) and its vestibule | no reference (where); verified (hours) | Berkman's posted hours (CSU access page, step 3) |
| Auditorium exits onto the floor 1, 2 and 3 corridors | approximate | B1 shows exits at the front, the cross-aisle and the rear; where they lead is not shown |

Every one of these is in the HUD text of the space it describes.
