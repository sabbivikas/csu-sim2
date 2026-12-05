# Rock & Roll Hall of Fame visitor research and simulator QA

Checked 5 December 2026. Hours and prices below apply to a general museum visit in Cleveland local time.

## Admission and opening times

The museum lists adult admission at **$45**. Northeast Ohio locals and college students pay **$40** with qualifying ID, as do eligible military personnel and first responders. Ages 6–12 pay **$30**. Children five and younger and members enter free. Cleveland city residents can obtain free admission through CLE VIP with proof of residency. The simulator offers the unrestricted adult ticket. Its entry-plaza kiosk substitutes for the museum’s advance, dated ticket process. The official FAQ also asks guests to choose an estimated arrival time. [Visit and rates](https://rockhall.com/visit/) · [Ticket FAQ](https://rockhall.com/faq/) · [Discount eligibility](https://rockhall.com/residency-service-and-college-student-discounts/)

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

The floor sequence follows the museum’s guide. Exhibit objects, interior dimensions, visitor routes and captions are original approximations. No exhibit plays audio. The expansion plan describes the Haslam Atrium as a free public entrance. The simulation puts its kiosk on the existing plaza and checks admission before entering its interpretation of the pyramid atrium. The new public wing does not have a separate walk-through. Real elevators serve L0 and L1–6 on different sides of the stage. Continuous switchback ramps provide circulation here. [Floor-by-floor exhibit guide](https://rockhall.com/exhibit-guide/) · [Museum expansion](https://rockhall.com/expansion/) · [Main exhibit hall](https://rockhall.com/main-exhibit-hall/)

## Normal visit

Start on the east side of the plaza, for example at world X/Z `(-1654, -656)`, and walk west toward the kiosk at `(-1660, 0, -656)`. Within 5 m, tap **Museum tickets** or press **F**. Buy general admission and close checkout. Tap **Enter Rock Hall** or press **F** again. The entrance reads the ticket from the existing economy service on activation. The game places the player on L1 at `(-1661, 124.87, -656)`, facing north-northeast. The room is instanced above the same downtown streaming tile so the baked exterior and its collision can remain in place.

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

The launcher selects a fresh, process-specific Godot save before loading the actual main scene. The visit test walks the normal player from the sidewalk, activates the real checkout controls, verifies the $45 debit and dated ticket, enters, walks the full ramp sequence, exits, re-enters and encounters closing time. The calendar test covers 16 dated hours/price cases plus a UTC/Cleveland date boundary. Fixed-FPS simulation makes the walk reproducible. These checks do not measure browser performance.

### Native reference cameras

Eye and target are world metres (X, Y, Z). These views use 62° vertical FOV, clear weather and Saturday 5 December at 12:15. The camera changes only after the player has entered through checkout and walked to the corresponding level.

| Image in local shots/life/museum/ | Eye | Target | Subject |
|---|---|---|---|
| entry-player.png | Normal gameplay camera | Initial entry orientation | HUD, player, atrium and roof |
| atrium.png | −1671.7, 126.65, −654.6 | −1660.9, 130.2, −664.6 | Stage, underside of the four glazed roof planes and apex |
| gallery-player.png | Normal gameplay camera | Facing north from the level 0 viewing aisle | HUD, player, cases and visitors |
| gallery.png | −1668, 121.86, −682.3 | −1664.3, 121.85, −688.3 | Instruments, era panel, track lights and browsing aisle |
| gallery-detail.png | −1666.35, 121.55, −685.2 | −1665, 121.50, −687.58 | Original string instruments and case |

The first exported Chrome visit confirmed purchase, gate and walking. Its screenshots revealed that dark finishes lost detail and the entrance camera cropped the roof. The revised interior supplies sRGB vertex colors to the renderer, uses lighter finishes, visible case strips and practical ceiling fixtures, and turns the entry view toward the glazed roof. Screenshots are local artifacts. Exported Chrome, iPhone and iPad verification and timing belong to the integrated venue report.

The final native run exited successfully. It walked from L1 down to L0, up through L6, and back to L1. It confirmed exit, interior unload, re-entry on the same ticket and egress at 5 pm with zero player safety-net rescues. The full-world run counted seven main cases, seven silent listening stations, and 21 weekend visitors with both walking and reading activity. The entry and gallery player-camera PNGs retain the HUD. The reference stills show the converging roof ribs, framed instruments and suspended lights. The local `walk-strip.jpg` assembles four views from this visit. Two earlier runs completed their assertions and then aborted during native engine shutdown; the two subsequent rendered verification passes, including the final geometry, exited with status zero.
