# Downtown tickets and concessions

The local proposal adds two actions to the existing account WebSocket. The game submits the same intents to its offline economy runner when playing offline. A relay must advertise the matching `life_catalog` in account and economy state before the client enables online checkout.

## Player flow

Open **Phone** on the HUD or press **P**, choose the stadium and home game, then select a priced section. A staffed sports window offers the fixtures available during its shift. At the gate choose **Scan ticket** and **Show ticket**. At Rock Hall, enter the public lobby and speak to Mara Ellis at Admissions. The panel shows the account balance, the exact simulated charge, and researched price ranges where available. A section marked ≈ has a modeled price. A row without a purchase price is disabled.

For a published 2027 Guardians home date with a start time still to be announced, the phone shows the date and **Time TBD**. A simulated advance ticket reserves the selected section under the league fixture ID. If the time is still unknown at Cleveland midnight starting that date, advance sales stop. A subsequent schedule update with a published start uses the same fixture ID and the player's existing section. The gate, crowd and concessions use the timed fixture calendar throughout.

The fictional admissions clerk greets the player and applies the CSU Viking Card automatically. Confirm the single student offer, $40 on ordinary dates or $0 on the published free day. The seller hands over a dated ticket after the economy acknowledges the purchase. Walk to the marked scanner and scan once per visit to open the gallery barrier. A same-day ticket works on return.

The normal gate reads the issued ticket from the account and checks the active event or museum day. The room uses the stored section ID for access to the seat. Concessions require this event’s ticket and an empty hand. A purchase puts one serving in the existing food inventory. The ordinary Eat or Drink control consumes it.

`main.features.downtown.part.get_node("Life/purchases")` provides `open_kiosk(venue)`, `open_concessions(venue)`, `has_ticket(venue,event_id)`, `ticket_section(venue,event_id)` and read-only `stats()`. Stats include the displayed venue, room, event ID, section, balance in cents, outstanding order, message, and number of confirmed orders in this session. Sports controls use the three modeled concourse counters on the 8 m floor. Staffed offices use the service points in [venues.json](../../data/life/venues.json). The [phone and seller guide](phone-wallet.md) covers the modal API and local verification.

## Wire and storage contract

| Field | Meaning |
| --- | --- |
| `t, rid, a` | Existing `act` envelope, connection request ID, and `life.ticket` or `life.concession`. |
| `p.venue, p.event_id` | One of `browns`, `guardians`, `rocket`, `rockhall` and a published event ID or `rockhall-YYYY-MM-DD`. |
| `p.item` | A team-scoped ticket section or concession ID, or museum admission ID `student`. |
| `p.channel, p.office_id` | Phone sports sales use `phone`. Staffed sports sales specify the office and its `counter` or `assisted_mobile` channel. Museum and concession counters use `counter`. |
| `p.catalog, p.order_id` | Digest of the generated venue catalog and a durable, random order ID. The client reuses both on retry. |
| `res` | Existing `rid, ok, err, st` and the committed `receipt` on success. |
| `st.life_tickets[event_id]` | An issued ticket with its venue, section ID and label. A resumed account gets these tickets and its current held meal. |

The client persists one unresolved intent per relay URL and account through the existing native save or web localStorage adapter. On-site orders send a position sample on the same socket before submission. Phone sports orders can be submitted anywhere. Both runners reject unexpected order fields, including a client-supplied price. It retains the order through transport timeouts and retries with backoff. The client applies the economy’s returned state. A lost acknowledgement never triggers a local online debit.

The test worker copies the actual relay and installs the proposed changes in isolation. Its integration adds both actions to the signed-in, rate-limited action dispatcher, reads the socket's last accepted position, and includes the catalog digest in `stateOf`. The coordinates are world metres. On-site purchases require a sample no older than ten seconds and a height within 2 m of the service point. The horizontal radius is 3 m at sports offices and concessions and 2.2 m at the museum desk. Position evidence is a recent movement report from the authenticated connection. The game’s movement protocol does not independently simulate the player’s path.

Godot generates the server catalog using the same `Calendar.playable_fixture`, gate times, modeled event durations, venue anchors, team prices and eligible game IDs as offline checkout. The relay checks its clock, venue, item, valid service window, ticket ownership, available funds and held inventory. An existing ticket prevents a second purchase of the same event under a different order ID. Concessions use the current event, including its pregame gate window. A missing/unknown price cannot grant a purchase. For Rock Hall, the catalog exports the interior desk customer point at (−1664.5, 124.8, −659.6). The offline and relay runners require the counter channel, a horizontal distance within 2.2 m and a height within 2 m. The relay uses its Cleveland clock and museum catalog to compute the student price, including closures, dated exceptions and the free day. The plaza has no purchasing service.

A D1 batch inserts the original receipt under primary key `(pid,order_id)` and updates the same versioned player row used by food, housing and jobs. This includes funds, the bounded ledger and `extra.life_tickets` or `extra.meal`. Concurrent updates retry against a fresh snapshot. An identical committed request returns its stored receipt even after a catalog change, a move or eating. Reusing its ID for a different intent fails. The state accompanying a replay is the current state, so an old receipt cannot restore a consumed meal. If the post-commit state read fails, the client gets a retryable reply.

Offline registration uses the domain lookup in `scripts/econ/econ.gd`. The ordinary runner owns the transaction, `csu.econ.v1` save, balance, 50-entry ledger and change signals. Older saves acquire the ticket and receipt fields on the first successful order.

## Service evidence and modeled choices

Checked December 5, 2026. The Rock Hall publishes the $45 unrestricted adult rate, ID qualifications for discounts, holiday closures, dated exceptions and the January 18 free admission day. Every player is an active CSU student with a Viking Card, so the simulation charges the published $40 student rate. The museum directs actual visitors to buy timed tickets online. Its published visitor hours supply the simulated desk schedule. [Ticket FAQ](https://rockhall.com/faq/) · [Student ID requirement](https://rockhall.com/residency-service-and-college-student-discounts/) · [Museum visitor information](https://rockhall.com/visit/)

Huntington Bank Field requires admission and opens its gates two hours before Browns kickoff. Its guide identifies in-stadium food and beverage stands. Rocket Arena identifies concourse concessions and day-of-event box-office sales. The simulator’s phone storefront, single customer point per concourse, and one admission per player per event are gameplay approximations. Sports schedules, section ranges, prices and promotion restrictions come from the sports catalog’s cited sources. [Browns gate guide](https://huntingtonbankfield.com/a-z-guide/) · [Browns concession directory](https://huntingtonbankfield.com/food-beverage/) · [Rocket Arena ticket office](https://www.rocketarena.com/ticket-information) · [Rocket Arena concessions](https://www.rocketarena.com/arena/info/faqs)

The ordinary hot dog prices use published hospitality portions as an approximation for a single walk-up serving. The Browns charge in the simulator is $7.92, Guardians $7.67, and Cavaliers and Monsters $12.00. The catalog records the item, price basis and source. A promotion with `eligible_game_ids` can be sold only for a listed fixture during its gate window. The Guardians Dollar Dog and Monsters Friday items are separate SKUs from ordinary concessions. [Sports catalog and pricing evidence](../../data/life/sports_catalog.json)

## Reproduce locally

From the project root, with Godot 4.7.2, Node with built-in SQLite, and Wrangler 4 available in the local npm cache:

```sh
tools/life/test_economy.sh
node --test tools/life/test_economy_transactions.mjs
node tools/life/test_economy_server.mjs --museum-only --game
node tools/life/test_economy_server.mjs --game
```

The native test launches a disposable profile and exercises the real offline save and UI. The SQLite tests exercise ledger, receipt and version-trigger conflicts. The WebSocket test stages a worker under `.godot/`, applies migrations to local D1, and starts Wrangler on loopback with an isolated database. Its worker clock sets a reproducible event time and its weather fixture avoids external requests. The optional `--game` run starts the normal Godot scene at each street entrance, waits for the idle position sample to expire, buys through the kiosk and enters through the paid gate. At a nonpromotion fixture for each sport it walks the player to the modeled service point, buys the regular concession and verifies the two ledger debits against the catalog.

The handler and migration are part of the relay: [life.mjs](../../relay/src/life.mjs), [box_office.mjs](../../relay/src/box_office.mjs) and [0003_life_receipts.sql](../../relay/migrations/0003_life_receipts.sql). The catalog the relay checks against is committed as `relay/src/gen/life.json`. [stage.mjs](../../tools/life/server/stage.mjs) copies the relay as it is and stops if that catalog's digest differs from a fresh export, so after changing a venue, schedule or price run `godot --headless --script res://tools/life/server/export.gd -- relay/src/gen/life.json` before deploying. `npm test` in `relay/` includes the SQLite transaction tests.
