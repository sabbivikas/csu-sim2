# Cleveland sports ticket windows

Verified December 5, 2026. Times below are Cleveland local time. The simulator covers the Browns, Guardians, Cavaliers and Monsters home fixtures in its sports calendar.

| Service point | Published operation | Simulation |
| --- | --- | --- |
| Huntington Bank Field, south side beside the Browns Pro Shop | The Ticketmaster office opens on event days. Hours vary by event. Walk-up sales depend on availability and tickets arrive by text for mobile entry. The will-call windows also operate on event days. | The south-plaza agent offers eligible current and future games and delivers the selected section to the wallet. Where individual counter hours are unpublished, the agent works from the football gate opening through the modeled event end. [Stadium ticket information](https://huntingtonbankfield.com/ticket-information/) |
| Progressive Field, outside Left Field District Gate | The current park guide directs buyers to digital sales. The Guardians’ mobile FAQ directs fans to the Left Field window for assistance with ticket access. The accessibility guide identifies window 1 at that gate and describes kiosks at other gates. It also retains older in-person sales language. | The Left Field attendant guides the player through a digital purchase during the modeled admission window. The phone supports independent advance purchases, including dates with first pitch pending. Separate desk hours could not be verified. [Park policies](https://www.mlb.com/guardians/ballpark/information/guide) · [Mobile ticket FAQ](https://www.mlb.com/guardians/tickets/mobile/faq) · [Accessible windows](https://www.mlb.com/guardians/ballpark/disability-access-guide) · [Gate times](https://www.mlb.com/guardians/ballpark/information/gate-times) |
| Rocket Arena, SeatGeek Ticket Lab at the Cavs Center Court entrance on East 6th, beside the Cleveland-Cliffs entrance at Huron | The Lab sells tickets for that day’s event, subject to availability. On weekday event days it operates 11 a.m.–5 p.m. and reopens with the atrium. Weekend service begins with the atrium. Holiday exceptions are possible. The venue FAQ says the Lab stays open through intermission. | The same window serves both teams. The Monsters atrium opens 90 minutes before puck drop. The Cavaliers atrium opens 90 minutes before weekday tipoffs Monday–Thursday and two hours before Friday–Sunday games. When the Monsters play first on a doubleheader date, basketball atrium and inner doors open 90 and 60 minutes before tipoff. Closing at 85 minutes after tipoff or 110 minutes after puck drop approximates the end of intermission. [Ticket Lab and doors](https://www.rocketarena.com/events/ticket-information) · [Arena FAQ](https://www.rocketarena.com/guest-experience/faqs) |

Counter footprints are fitted to the simulator’s existing stadium exteriors. The agent names, queue lengths, fixtures, uniform colors and handoff animation are fictional. Event inventory and section prices come from the simulator’s published schedule and price catalog. The in-game wallet represents the real venues’ different mobile-ticket systems. [Schedule and price references](life-2026-12-05-sports.md)

## Player route

At the window, use **Join ticket line**. Two fans step forward, then leave the line. Walk up when the agent calls the next guest. Use **Talk to** and select the event and section. After the economy confirms payment, the seller shows the issued section and the wallet holds the ticket. **Scan ticket** opens the gate conversation. **Show ticket** presents it. The scanner checks position, venue, active game and wallet again. Inside, follow the section signs, show the usher the ticket and take the assigned seat. U and the contextual HUD button invoke the same interactions.

## Local proof from December 5

| Team | Fixture and Cleveland start date | Verified seat |
| --- | --- | --- |
| Browns | Cincinnati, December 6, 2026 | Upper endzone |
| Guardians | Tampa Bay, October 18, 2026 | Lower bleachers |
| Cavaliers | Orlando, December 6, 2026 | Loudville corners |
| Monsters | Rochester, December 2, 2026 | Loudville |

The installed Godot 4.7.2 native game ran with an isolated offline profile. Each tour tried the unpaid scanner, walked to the queue and counter, selected a real priced section, checked wallet debit and seller handoff, walked back to the scanner, presented the ticket, visited concessions, showed the section usher the ticket, sat down, and returned to the street. The ordinary keyboard U action was used for street, concourse and seat interactions. Popup selections used their normal buttons. Only the exterior starting positions and the historical fixture times were set by the tour.

[Six captured checkpoints](../docs/life/screens/box-offices/2026-12-05-ticket-visit.jpg) · [Native visit runner](../tools/life/test_arenas_visit.gd) · [Browser and simulator steps](../tools/life/home-game.json)

| Check | Result |
| --- | --- |
| Native phone preset | Four headless visits using the phone preset passed through purchase, scan, seating and street return. |
| Native arena interaction and physics suite | Four sports passed. Includes rejecting a mismatched event, a scan from the seller, and a ticket presented at another section. |
| Counter-hours boundaries | 17 checks passed, including weekend opening, weekday 5 p.m. break, the December 12 doubleheader, and Progressive Field’s assisted digital channel. |
| Calendar and sports catalog regressions | 20 calendar checks and 3,074 schedule/catalog checks passed. |
| Exported office authorization | Checked the first and last second of every exported shift for its own event. All 446 timestamps accepted its permitted channel and rejected another channel. |
| Local purchase transaction suite | All five cases passed, including channel, origin and receipt replay. |

[Hours tests](../tools/life/test_box_office_hours.gd) · [Native arena tests](../tools/life/test_arenas.gd) · [Relay office validator](../tools/life/server/box_office.mjs)

Run the native capture tour from the checkout with a disposable profile. The 36 original PNGs are written to `shots/life/box-offices-2026-12-05/`.

```sh
profile=$(mktemp -d "$PWD/.godot/box-office-proof.XXXXXX")
env HOME="$profile" CFFIXED_USER_HOME="$profile" XDG_DATA_HOME="$profile/data" \
  CSU_LIFE_TEST_PROFILE="$profile" godot --single-window --resolution 1152x720 \
  --fixed-fps 60 -s tools/life/test_arenas_visit.gd -- --server=off --econ-offline \
  --weather=off --notitle --arena-all --arena-shots --box-office-proof \
  --at=-1963.46,-296.57 --time=2026-12-06T13:02
```
