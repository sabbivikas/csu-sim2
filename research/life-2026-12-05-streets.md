# Downtown event streets, checked 5 December 2026

The event clock runs in Cleveland local time and compares UTC start instants. A timed, on-site home fixture supplies one event to downtown's existing walker pool. That event can affect several streets. Overlapping approaches to the same game use the strongest local draw. The sports rows from the earlier downtown bake are replaced. Its theatre, holiday, market, concert and college-event calendar still drives those activities.

## Evidence and simulation choices

| Place or service | Evidence checked | Implementation |
|---|---|---|
| Huntington Bank Field | The Browns list Cincinnati at home on Sun 6 Dec, 1 p.m. EST, and a road game at the New York Giants on Sun 20 Dec. The team identifies the public pregame area along Alfred Lerner Way on the south side. [Team schedule](https://www.clevelandbrowns.com/schedule/) · [Team game-day guide](https://www.clevelandbrowns.com/game-day/entertainment-promotions) | A 3-hour arrival window, a smaller street crowd during play, and a 75-minute dispersal after the modeled end. The southeast approach comes from the shared venues catalog. |
| Municipal Lot | The city lists the lakefront parking facility at 1500 South Marginal Road. A dated city game-day notice documents tailgating there. The mapped lot polygon supplies the X/Z placement. [City lot directory](https://www.clevelandohio.gov/city-hall/departments/public-works/divisions/parking-facilities/city-parking-and-downtown-lots) · [City game-day notice, 6 September 2024](https://www.clevelandohio.gov/news/parking-traffic-information-and-municipal-lot-rules-and-reminders-cleveland-browns-home-games) · [Mapped lot](https://www.openstreetmap.org/way/132045695) | The canopies, camp chairs, tables, coolers, small groups and their placement are illustrative. The pregame window models fan arrivals. No official lot-opening hour is assumed. |
| Progressive Field and Rocket Arena | RTA identifies the Tower City walkway from the food court to the arena lobby, across the street from the ballpark. [RTA sports travel](https://www.riderta.com/sports) · [Tower City Station](https://www.riderta.com/facilities/towercity) | Fans build for 2½ hours before games and disperse for an hour after the modeled end. East 9th, Ontario, Carnegie, East 4th and the Gateway plazas use the existing footway and traffic systems. The short featured group paths at the gates were sampled from the baked footways. |
| Trains and buses | RTA's 27 Aug 2026–3 Jan 2027 notice lists the Waterfront service dates individually. On 6 and 13 Dec and 3 Jan it operates 9:30 a.m.–6:15 p.m.; the Oct 1 evening window continues through 12:45 a.m. Oct 2. Tower City and W. 3/Stadium are listed stops. [RTA dated service notice](https://www.riderta.com/riders-alerts/waterfront-line-service) · [Waterfront route](https://www.riderta.com/routes/waterfrontline) | Passengers gather at the public station approach while the modeled line is running. At W. 3 the group thins when a train stands at the station. Additional dated service uses the existing train model and headway. Bus passenger arrivals and vehicle volume increase locally within the existing fleet and platform caps. |
| Playhouse Square | Playhouse Square lists Annie at the Allen Theatre at 2 p.m. and 7:30 p.m. on Sat 5 Dec. [Operator performance listing](https://www.playhousesquare.org/events/detail/annie-2) | The original baked theatre calendar supplies the events. Its other default curtains, show lengths and attendance remain estimates. The camera can see multiple concurrent arrivals. The status names the strongest local event. |

All person counts, traffic increments, walking speeds, group positions and event durations are simulation rules. Estimated game attendance comes from a team-specific range seeded by fixture ID. The simulated number inside rises from the shared gate-opening time, reaches the estimate at the scheduled start and decreases during dispersal. There are no real attendance reports, results, branded garments or recordings in this component. The HealthLine and rail counters describe the local simulation. They do not report RTA passenger counts.

## Reproducible exterior views

Use regular player movement on the sidewalk or lot. Coordinates are world metres (X, Z), and times are Cleveland local. The public street component has no interaction key or transaction. The arena kiosk and its ticket gate are separate.

| Clock fixture | Public approach | Expected activity |
|---|---|---|
| 2026-12-06 11:45 | Muni Lot (-845, -954), face (-855, -966) | Three canopies and waiting fans |
| 2026-12-06 11:45 | Southeast stadium plaza (-1922, -317), face (-1928, -327) | People walking toward the gate |
| 2026-12-06 13:05 | Same plaza | Game underway, street pressure thinning |
| 2026-12-06 16:20 | Same plaza | Departure after the modeled 16:10 end |
| 2026-12-06 11:45 | W. 3/Stadium approach (-2002, -181) | Railroad passengers while the Waterfront service window is active |
| 2026-12-06 17:00 | Huron Road (-1208, 635), face Rocket entrance (-1181, 614) | Arena arrivals before the Orlando game |
| 2026-10-03 12:00 | Carnegie and Ontario (-848, 855), face (-846, 850) | On-site Guardians postseason fixture |
| 2026-12-05 19:00 | Playhouse Square (-515, 160), face east along Euclid | Before-curtain groups |
| 2026-12-20 11:45 | Same Muni Lot viewpoint | Road game in New York, no tailgate |

## Integration and assertions

Read `main.features.downtown.part.get_node("Life/event_streets").stats()`. The snapshot includes the local venue, room, phase, event ID, plain-text display, estimated total and current attendance, local crowd pressure and activity counts. Counts include canopies, featured fans, gate walkers, rail waiters, street walkers, standing people, cars, buses, visible rail cars and waiting bus riders. Different viewport positions and device budgets can show different subsets. The event and attendance phase use the shared clock.

Three shared changes are marked `downtown-life`. In `scripts/downtown/street_life.gd` one event can cover multiple approaches. In `scripts/downtown/street_sim.gd` the local event adds car pressure before the existing adaptive cap. In `scripts/downtown/street_traffic.gd` the normal boarding system uses a downtown subclass with an event-sensitive rider arrival rate.

The focused regression runs with `godot --headless --path . -s tools/life/test_streets.gd`. The outdoor world tour runs with `godot --headless --fixed-fps 60 --path . -- --notitle --server=off --econ-offline --tour=streets --tour-script=res://tools/life/test_streets_visit.gd`. The latter uses exterior observation points and the full catalog. Existing street network, crowd and timetable regression coverage lives in `tools/downtown/street_test.gd`.

In the 5 December catalog snapshot, 176 of 581 source rows produced a local event (10 Browns, 87 Guardians, 43 Cavaliers and 36 Monsters). The eligibility check uses the same `Calendar.playable_fixture` as ticketing and rejects away, off-site, untimed and canceled fixtures. The importer supplies `season_type` on all 581 rows. Typical model attendance inputs are 62,000 for football, 26,000 for baseball, 18,300 for NBA basketball and 9,500 for AHL hockey. The ID-derived multiplier ranges from 0.88 to 1.00. These are illustrative totals and do not imply that many bodies are rendered.

In the native exterior tour, the 11:45 Browns Muni Lot view showed three canopies and eight featured fans. The gate view showed five inbound walkers. The 16:20 fixture showed seven outbound walkers. No canopies or featured fans appeared in the same lot before the 20 December road game. The tour checks eight outside viewpoints and their ground collisions. Frame-rate evidence belongs to the paired browser and simulator captures.
