# Physics and door access: sources re-checked (3 Dec 2026)

The owner's physics and access bug list (3 Dec 2026) asked for the Student Center's hours and the Innerlink's
overnight rules to be re-verified from CSU's pages, with the date. Pages viewed on 3 Dec 2026. Neither page carries a
date of its own. Source keys are those of `data/hours.json` → `sources`.

| Key | Page | Viewed |
| --- | --- | --- |
| S1 | CSU Access Control, Current Open Building Hours: https://www.csuohio.edu/access-security/current-open-building-hours | 2026-12-03 |
| S2 | Michael Schwartz Library, Library Hours: https://library.csuohio.edu/information/hours.html | 2026-12-03 |
| S4 | CSU Student Center: https://www.csuohio.edu/student-center | 2026-12-03 |

## What the pages say

- **Student Center** (S1 and S4 agree): Mon–Fri 6:00 am–10:00 pm, Sat–Sun 7:30 am–10:00 pm. Unchanged from the
  game's data.
- **Innerlink** (S1): open 6 am to midnight. It has three access points, and S1 says all students, faculty and staff
  may enter through them with their CSU Viking Cards:
  - West Garage level 2 into the Business Building;
  - the Euclid Ave. entrance to the Student Center;
  - East Garage level 3 into the Recreation Center.
- **Innerlink overnight** (S1): locked overnight, open only to Police and Facilities. No student access.
- **Library** (S2): "Remember to bring your Viking Card for access to the library after 5 p.m. and on weekends." This
  applies within the library's posted hours only.
- **No other door**: no CSU page found gives students card access after hours. S1 lists Business, Music and
  Communication, Urban Affairs, College of Health, Theater Arts, Ceramics, Film and Media Arts, Union, Wolstein, Cole
  Center and Mather Mansion as card access only, and names no student group. These buildings are now locked to the
  player outside any walk-in hours.

## How the game uses this

- `data/hours.json` → `student_card` lists the only places where the player's Viking Card works (`innerlink`,
  `library`), each with its source, the date viewed and a quote. Every other place opens only at its posted walk-in
  hours.
- **Thursday 10:06 pm at the Student Center:**
  - The Euclid Ave. door is one of S1's three Innerlink access points, so the player's card opens it until midnight.
    The automated hours test checks this (`walk in_SC_hall door 2026-12-03 22:06: got in`).
  - The Student Center's own spaces, which use its own key, are closed after 10 pm, as are its counters and lights.
  - At 1:00 am the door is locked (S1: overnight, Police and Facilities only).
  - If the owner prefers the door to lock at 10 pm with the building, change the entrance's `hours` key from
    `innerlink` to `student_center` in the Student Center bake. That is a one-line change.
- **Innerlink doors into a closed building** are gated from the Innerlink side as well. These are the doorway gates
  `Gate_D*` and the Student Center joins `Gate_J*` from `tools/bake_collision.gd`.
- **Closing time with the player inside:** the gates block entry only from the open side, so the player can still
  walk out of a closed building. Tested: "left Berkman after it closed at 10 pm".
