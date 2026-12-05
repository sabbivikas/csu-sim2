# Rock & Roll Hall of Fame visitor research and simulator QA

Checked 5 December 2026. Hours and prices below apply to a general museum visit in Cleveland local time.

## Admission and opening times

The museum lists adult admission at **$45**. Northeast Ohio locals and college students pay **$40** with qualifying ID, as do eligible military personnel and first responders. Ages 6–12 pay **$30**. Children five and younger and members enter free. Cleveland city residents can obtain free admission through CLE VIP with proof of residency. The player carries a CSU Viking Card and qualifies automatically for the $40 active college student rate. The in-person seller and handoff are gameplay choices. The museum directs real visitors to book online. The desk follows the published visitor hours below. The official FAQ also asks guests to choose an estimated arrival time. [Visit and rates](https://rockhall.com/visit/) · [Ticket FAQ](https://rockhall.com/faq/) · [Discount eligibility](https://rockhall.com/residency-service-and-college-student-discounts/)

| Season | Days | Open, Cleveland time |
|---|---|---|
| September–June | Thursday | 10 am–9 pm |
| September–June | Other days | 10 am–5 pm |
| July–August | Sunday–Wednesday | 10 am–5 pm |
| July–August | Thursday–Saturday | 10 am–8 pm |

The museum closes on US Thanksgiving and Christmas Day. Posted exceptions take precedence over the weekly schedule. The site gives month/day and weekday for these special dates. The matching years are 2026 for November–December and 2027 for January–July. [Official visitor calendar](https://rockhall.com/visit/)

| Local date | Special hours |
|---|---|
| 27–28 Nov 2026 | 10 am–7 pm |
| 3 Dec 2026 | 10 am–5 pm |
| 17 Dec 2026 | 10 am–4 pm |
| 24 Dec 2026 | 10 am–3 pm |
| 31 Dec 2026 | 10 am–5 pm |
| 18 Jan 2027 | 9 am–6 pm, free admission |
| 25 Feb and 22 Jul 2027 | 10 am–5 pm |

The wallet and door share the same Cleveland day, price and hours. A visit uses the event ID `rockhall-YYYY-MM-DD`. The closing minute is exclusive. A free-admission day still issues a dated ticket at checkout. Weekly hours continue past the last published special date. Future one-off changes need a catalog update.

## What the map supports

The museum’s accessibility page links a plan of its largest exhibit hall on level 0. It places Roots and Pioneers toward the left, Legends near the middle, Cities & Sounds toward the top, and the Cleveland/Midwest area toward the right. The simulation uses those relative groupings. Its level 0 has a west wall on regional radio, an instrument case and a central Legends island. The map is a visitor diagram without a scale. [Official level 0 floor plan](https://rockhall25.wpenginepowered.com/wp-content/uploads/2025/10/MEH-Floor-Plan-scaled-1.png) · [Accessibility and lift locations](https://rockhall.com/accessibility/)

| Level | Museum guide | Simulator interpretation |
|---|---|---|
| 0 | Main exhibit hall, early music and regional collections | Generic string instruments, genre timeline and regional radio |
| 1 | Stage, store and café | Daylit pyramid atrium with a stage, wayfinding, store shelves and a radio case |
| 2 | The Garage | Instrument workshop, drum kit and amplifiers |
| 3 | Hall of Fame and induction experiences | Stagewear case and curved decade panels |
| 4 | Theater and beat-making | Mixing console and a small screening room |
| 5 | Legends of Rock | Guitar display and abstract graphic panels |
| 6 | Changing exhibition | Touring ensemble percussion and graphic panels |

The floor sequence follows the museum’s guide. Exhibit objects, interior dimensions, visitor routes and captions are original approximations. No exhibit plays audio. The expansion plan describes the Haslam Atrium as a free public entrance. The simulator opens its pyramid atrium to unpaid visitors and checks tickets at the gallery threshold. The new public wing does not have a separate walk-through. Real elevators serve L0 and L1–6 on different sides of the stage. Continuous switchback ramps provide circulation here. [Floor-by-floor exhibit guide](https://rockhall.com/exhibit-guide/) · [Museum expansion](https://rockhall.com/expansion/) · [Main exhibit hall](https://rockhall.com/main-exhibit-hall/)

## Normal visit

From the east plaza at world X/Z (−1660, −656), use **Enter Rock Hall lobby**. The public atrium opens during museum hours. The admissions desk is ahead on the left. Approach its customer point at (−1664.5, 124.8, −659.6) and press **Talk to Mara · Admissions**. Mara Ellis is fictional and wears a navy shirt and staff lanyard. Confirm the single CSU student price. On acknowledgment, Mara offers the ticket across the desk. Close the conversation and walk to the gallery scanner near (−1661, 124.8, −667.8). **Scan gallery ticket** checks the wallet and opens the barrier. Leaving the museum resets the barrier for the next visit.

The gallery entrance is ahead and left of the entry sightline. Ramps run along the east wall. The alternating flights are 3.5 m wide and rise 4.8 m over 14 m, with shared level landings at both ends. Return to the south door near `(-1661, 124.8, -653.3)` for **Exit to plaza**. Closing also returns visitors to the plaza. The production component has no QA command to grant a ticket. Read-only inspection is available through `main.features.downtown.part.get_node("Life/museum").stats()`. It reports room, level, current admission and ticket state, visible prompt, case and listening-station counts, and the walking and reading visitors.

Visitor positions follow the shared clock. The schedule provides 14 weekday and 21 weekend visitors over the seven levels. They cross between neighboring exhibits at 0.73 m/s, then stop to read for 10 seconds. These are modeled visitor counts. The room unloads on exit. Static geometry batches into an opaque and a glass mesh per level. Case strips and track-light fittings use vertex colors and add no real-time light or shadow passes.

## Reproduce the checks

From the repository root with Godot 4.7.2:

```sh
godot --headless --path . --script tools/life/test_museum_hours.gd

godot --headless --fixed-fps 60 --path . --script tools/life/test_museum_launch.gd -- \
  --at=-1654,-656 --time=2026-12-05T12:15 --notitle \
  --econ-offline --server=off --weather=clear

godot --resolution 1152x720 --single-window --fixed-fps 60 --path . \
  --script tools/life/test_museum_launch.gd -- \
  --at=-1654,-656 --time=2026-12-05T12:15 --notitle \
  --econ-offline --server=off --weather=clear --museum-shots
```

The launcher selects a fresh, process-specific Godot save before loading the actual main scene. The visit test walks the normal player from the sidewalk, activates the real checkout controls, verifies the unpaid lobby and blocked gallery, confirms the $40 debit and ticket handoff, scans, walks the full ramp sequence, exits, re-enters and encounters closing time. The calendar test covers 16 dated hours/price cases plus a UTC/Cleveland date boundary. Fixed-FPS simulation makes the walk reproducible. These checks do not measure browser performance.

### Staffed admissions proof

On December 5, the native tour walked an unpaid student from the plaza into the lobby. The gallery barrier stopped the player during forward movement. The single student offer debited 4,000 cents. Closing the receipt exposed the clerk sliding the physical ticket across the counter. A separate scan opened the barrier. The tour walked the seven levels, exited, re-entered on the same ticket and encountered the 5 pm closure. [Native admissions desk](../docs/life/screens/rockhall/admissions-desk.jpg) · [Native handoff](../docs/life/screens/rockhall/admissions-handoff.jpg)

The Chrome export used pointer and keyboard input at 1280 × 720, with the game clock set to December 5 at 11:30 am Cleveland time. The account held no ticket in the public atrium. At the desk the seller issued the dated student ticket and showed a $40 receipt. The scanner still showed a closed gate until activated. The player then walked into the gallery. Chrome 158.0.8127.108 reported zero page or game-script errors. The tested PCK SHA-256 was `773077c7e2665d2830c537dcd163d71504f5efcc7f764b2fb463522b1b354e23`. [Lobby](../docs/life/screens/rockhall/rockhall-atrium.jpg) · [Conversation](../docs/life/screens/rockhall/rockhall-conversation.jpg) · [Receipt](../docs/life/screens/rockhall/rockhall-receipt.jpg) · [Scanner](../docs/life/screens/rockhall/rockhall-scanner.jpg) · [Gallery](../docs/life/screens/rockhall/rockhall-gallery.jpg)

The connected native game entered the interior shard, bought a student ticket at the desk for 4,000 cents through the loopback WebSocket and opened the scanner. The local D1 test verified the persisted ticket and ledger on reconnect, rejected a second order for the same day, and replayed the original receipt without a second charge. A separate local D1 check rejected sales before the 9 am January 18 opening and issued the student ticket at 9 am with a zero debit. Reproduce those checks with `node tools/life/test_economy_server.mjs --museum-only --game`. [Proposed relay contract](../docs/life/server-proposal.md)
