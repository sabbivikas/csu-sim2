# Step 3c: Berkman Hall and Innerlink realism, sources and labels (2026-12-03)

What the dressed Berkman Hall (BH) floors, its stairs and lifts, and the Innerlink corridors and bridges are built
from. Every built element is labelled in the zone meta text (the label shown when you stand in a zone) as one of:

- **verified**: matches a photo or document viewed on 3 Dec 2026, for that place;
- **approximate**: matches a photo of a different BH space, or a document, but not checked for this exact spot;
- **no reference**: nothing was found; plain house style, never presented as the real thing;
- **placed by rule**: position or count comes from a rule written in the code, not from a source.

No CSU logos, seals or wordmarks are modelled. No people's names or likenesses are used. The credits line is kept.

## Sources viewed by me on 3 Dec 2026

| Id | URL | What it shows | Viewed |
| --- | --- | --- | --- |
| P7 | https://www.csuohio.edu/sites/default/files/CSU_MainClassroom_ALC%20%282%29.jpg | A renovated Berkman (Main Classroom) active-learning room, with no people. It has a 2x2 lay-in ceiling with square LED panels, white walls, an olive accent wall, white tables, grey chairs with maroon seats, charcoal carpet tile and a round wall clock. | 2026-12-03, image downloaded and viewed |
| P8 | https://www.csuohio.edu/sites/default/files/MC%20fromMelanie.jpg | A Berkman general classroom before renovation. It has a painted block outer wall with punched windows in dark frames and mini-blinds, a plaster side wall, brown carpet, beige tablet-arm chairs on chrome legs, a 2x4 troffer ceiling and a door at the left. | 2026-12-03, image downloaded and viewed |
| W1 | https://csuohio.edu/mc-interior-renovations | The project page for the MC (Berkman) interior renovations: 14 classrooms and 2 lecture halls, about 20,000 sq ft, $4M. Its only photo is P8. | 2026-12-03, page read |

## Sources used from earlier notes (viewed by those agents on 3 Dec 2026, not re-opened by me)

- From `research/step3-innerlink-berkman-2026-12-03.md`:
  - P1: an Innerlink glass bridge with a white truss (section "P1");
  - P2: the Berkman lobby by the auditorium (section "P2");
  - P3: the auditorium, 5 photos;
  - P6: the BH Atrium and rooms 101-104;
  - R9: CSU Sign Standards Manual, May 2025, pp. 12-13. It gives University Green #00674b for signs and the rule that Innerlink signs are green.
- From `research/step3b-berkman-floors-2026-12-03.md`: the floor plan rules, the cores, the room list and seat caps from the CSU Fall 2026 timetable.
- From `research/interior-style-2026-12-03.md`: the house style for the kit, such as plates, fountains, notice boards and the 1.5 m sign height.

## Found by search but NOT viewed (not used as fact)

These are search-result snippets only. The pages returned 403 or 404, and the Wayback attempt returned 429. They are
recorded so the next agent can try again. Nothing built depends on them.

- Regency Construction "bluebook" listing: CSU Main Classroom Phase II, about 20 classrooms on floors 3-4, completed January 2021. This fits the P7 look being used on floors 3-4, but it is not confirmed.
- The CSU Inclusive Restroom Map PDF (404): its snippet mentions BH floors 1 and 4, BH 130 near the north elevator lobby, and the CLASS Lounge.
- CSU news node/23608 and node/23605 (403): their snippets mention a central gender-inclusive restroom with 14 stalls on Berkman floor 4.

Because none of these were viewed, the restroom doors are **no reference** and placed by rule.

## Not found

No photo was found of any of these in Berkman Hall:

- a corridor;
- a classroom door or a room number plate;
- a water fountain, notice board or bin;
- a stair or elevator lobby;
- an Innerlink sign in a corridor.

## Labels, as built

| Element | Built as | Label | Source |
| --- | --- | --- | --- |
| Rooms 3xx/4xx finish | White walls, olive back wall, charcoal carpet tile, LED lay-in ceiling, grey chairs with maroon seats | approximate | P7 (one renovated room), applied to all of floors 3-4 |
| Rooms 1xx/2xx finish | Cream walls, brown carpet, 2x4 troffer ceiling, beige tablet-arm chairs | approximate | P8 (pre-renovation room) |
| Outer-wall windows in classrooms | Painted block wall; 1.5 m wide windows every 2.1 m; sill 0.9 m; dark frames; mini-blinds | approximate | P8 for the look; OSM footprint for which wall is outside; size and spacing placed by rule |
| Rooms deepened to the outer wall (25 rooms) | Room rectangle stretched to the footprint so it gets windows | placed by rule | tools/berkman_layout.py OUTER_REACH 2.3 m |
| Room doors | 0.9 m wood leaf, frame, narrow vision panel, held open 78 degrees (walk in, no teleport) | no reference | kit house style |
| Room number plate "BH nnn" | Dark plate on the latch side, at 1.5 m | no reference (number verified) | house style; numbers from the timetable |
| Whiteboard, instructor desk, bin, wall clock in rooms | Placed in every classroom | approximate (clock: P7) / no reference | P7 shows a clock; the rest is house style |
| Corridor floor | Terrazzo | no reference | house style |
| Corridor walls | Paint with a chair rail at 0.9 m, a wainscot and a rubber base | no reference | house style |
| Corridor ceiling | 2x2 lay-in ceiling with LED panels | approximate | P7 ceiling type, applied to corridors |
| Notice boards (one per 12 m or more), live clocks (up to 2 on walls over 60 m) | On corridor walls | placed by rule | house style |
| Water fountains | One by each core: N (72, -102.8), S (72, 23.3) | no reference, placed by rule | house style |
| Restroom doors | Two by each core, signed "Restroom", with no gender signs | no reference | search snippets only (above) |
| Exit signs | Over the stair doors | no reference | US code practice, house style |
| Wayfinding signs ("Stairs Elevator", "Restrooms") | Green, with white text and an arrow | approximate (colour) / no reference (text, position) | R9 colour |
| Innerlink signs | Back-to-back hanging green signs at floor 2 junctions and 0.35 of the way along each bridge | approximate (colour, form) / no reference (positions, text) | R9 colour and Innerlink rule; P1 shows small green hanging signs |
| South lounge (each floor) | Corridor widening [66.9, 38.0]-[73.5, 45.0] with sofa, 2 lounge chairs, table, bench, bins, clock, carpet | no reference | placed by rule |
| Lobby (floor 1) | P2 carpet, LED lay-in ceiling, notice boards, bin | approximate | P2 (finish); ceiling type from P7 |
| Lecture halls BH 201/202 | Open wood double doors | no reference | house style |
| Stairs | Rubber landings, dark nosings, painted block walls, wall handrails, grey stair doors held open | no reference | house style |
| Elevators | Steel frame, reveal and call-button plate at each landing; brushed-steel car with a rubber floor and handrails | no reference | house style |
| Auditorium | Unchanged from step 3b; now listed in the "rooms" meta | verified (look, P3) | P3 |
