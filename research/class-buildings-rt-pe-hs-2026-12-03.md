# Class buildings: Rhodes Tower, Physical Education, Health Sciences

All sources viewed 3 Dec 2026. "Approximate" marks anything I could not confirm from a source.

## Sources

| # | What | URL |
|---|------|-----|
| M1 | CSU campus map (PDF): PE is the south half of the Recreation Center/PE block east of Fenn Hall; HS is the small block between PE and Julka Hall; key lists Physical Education (Busbey Natatorium, Woodling Gymnasium), Rhodes Tower (Michael Schwartz Library) and Health Sciences | https://www.csuohio.edu/sites/default/files/2026-08/campusmap.pdf |
| PE1 | Photo captioned "PE 211 Lab Work": white walls, lay-in ceiling with long linear lights, grey speckled vinyl floor, black padded treatment tables, wall TVs, round clock, lectern cart | https://health.csuohio.edu/sites/default/files/2024/10/07/may-one.jpg |
| PE2 | Physical therapy facilities page: the DPT program is on PE floor 2; PE 201 is a classroom with flat-screen TVs and ceiling cameras; PE 211/212 is the main lab, with one mobilization table for each pair of students; key-card access. In HS: small classrooms on the upper level, classroom/lab HS 011, a motion analysis lab down the hall; HS opened in 1998 | https://health.csuohio.edu/physical-therapy/facilities |
| RT1 | Rhodes Tower restroom upgrades: the library uses the first eight floors and the upper floors are offices | https://www.csuohio.edu/rt-restroom-upgrades |
| RT2 | News article on plans to overhaul Rhodes Tower (2024): no interior photos; 19th floor closed | https://signalcleveland.org/cleveland-state-eyes-major-overhaul-of-iconic-rhodes-tower |
| A1 | Search-result listings for building addresses: Woodling Gym 2451 Euclid; HS 2501 Euclid | csuohio.edu (woodlinggym.pdf; campus map listing) |

No photos found for: HS inside, Rhodes Tower floors 9 to 15, PE corridors, or any PE room other than PE 211. CSU's 2020 room table has no RT, PE or HS rows.

## What is verified and what is approximate

- **Verified:** room numbers, their floors (from the room numbers), the meeting times (timetable), door hours (data/hours.json), that PE 201 has TVs, that PE 211 is a treatment-table lab, how PE 211 looks (PE1), that the RT tower above the library holds offices and classrooms.
- **Approximate:** seat counts (the largest section cap in the timetable); the PE/Recreation Center split line; the HS footprint (50 x 25 m rectangle placed from M1; there is no OSM outline); RT floor heights (floors 9+ follow the model's 3.55 m window bands); all corridor and room layouts; the PE 211 look reused for the other PE rooms.
- **No reference:** entering the tower through the library's core (stairs and elevator door cut in the library's tower core on floor 1), and the RT floor 9, 13, 14 and 15 plans.
- Not modelled: people in the photo, logos, signage other than plain room numbers and a plain floor directory.

## Check: is OSM way 353120089 the Health Sciences building? (3 Dec 2026)

Source: https://www.openstreetmap.org/api/0.6/way/353120089 and the OSM map data around it (viewed 3 Dec 2026). The way is tagged only `building=yes`, with no name, levels or height. It was added in 2015. Its four nodes enclose about 8.5 x 7.6 m (about 65 m²), centred at 41.50295, -81.67133 (game ≈ 322, -49). OSM has no other building between the Recreation Center and Julka Hall.

**Not used as the HS footprint.** M1 draws HS as a low block about 45 x 17 m. It stands south of the PE block, north of Julka Hall and west of the north–south drive beside Mather Mansion. A small round structure sits between HS and Julka Hall. Way 353120089 lies inside the area where M1 draws HS, but it is about a tenth of that block's size. It cannot hold the timetabled rooms plus the labs that PE2 describes. It may be a raised part or an entrance of HS. That is unconfirmed, so it stays unnamed.

Also found: the HS rectangle used so far (centre 354, -30.6) reaches x 380, east of that drive, and overlaps Mather Mansion by about 30 m². The position M1 shows is about x 305–352, z -58 to -40 (approximate).

**Moved (coordinator's decision, 3 Dec 2026).** HS now sits where M1 draws it. The footprint is approximate: position and size are read off M1, about 46 x 17 m, on the campus grid. Corners in game metres: (304.52, -54.11), (350.04, -60.71), (352.48, -43.89), (306.96, -37.29). The street door is at the east end (352.8, -52.5) and faces the drive, at the end of the building M1 draws next to that drive. That side is approximate: M1 shows no door symbols.

The block's height above ground is 4.5 m, also approximate. M1 draws HS in the light green it uses for low buildings, and PE2 names only an upper level and a lower level, so the model has one storey above ground (ceiling 3.0 m plus 1.5 m of plenum and roof) and the lower level below grade (floor at -4.0 m). The outline and shell (`h` 4.5, replaces OSM way 353120089) are written to `data/classbuildings_layout.json` for the outdoor build.
