# Phone tickets and the stadium wallet

Use **Phone** on the HUD or **P** on a keyboard. Choose the venue, home fixture and priced section. The receipt shows the charge and the wallet holds the event and section under the player's account. On game day, choose **Scan ticket** at the stadium scanner. The attendant greets you while a bag settles onto a tray and a visitor walks through an arch. **Show ticket** finishes the screening and presents your pass. **Close** steps away and cancels this visit. The scanner checks the player's current location, the admitting event and the held section again when the pass is presented.

The in-game phone is available on desktop and touch screens. Progressive Field uses mobile entry and directs individual ticket sales online. The modeled Left Field seller assists with a digital purchase. Rocket Arena sells advance tickets online and sells remaining tickets for the day's event at its staffed Ticket Lab. The Browns accept a mobile wallet pass at entry. [Guardians ballpark guide](https://www.mlb.com/guardians/ballpark/information/guide) · [Rocket Arena ticket information](https://www.rocketarena.com/events/ticket-information) · [Browns mobile ticketing](https://www.clevelandbrowns.com/tickets/mobile-ticketing)

## Integration

The `Life/purchases` node exposes these entry points.

| Interaction | API |
| --- | --- |
| Open the phone | `open_phone()` |
| Open a sports ticket conversation | `open_seller(venue, context)` with `seller`, `location`, `greeting`, `office_id`, `channel` and allowed `event_ids` |
| Open the museum desk or concession counter | `open_kiosk("rockhall", seller_name)` or `open_concessions(venue, seller_name)` |
| Animate an acknowledged seller handoff | `seller_handoff(venue_id, event_id, item_id, order_id)` |
| Present a pass | `open_gate_wallet(venue_id, event_id, seller_name)` and `gate_presented(venue_id, event_id)`. The arena handles admission. |

## Local verification

From the project root, run the following commands with Godot, Node.js and the locally cached Wrangler 4.

```sh
tools/life/test_economy.sh
node --test tools/life/test_economy_transactions.mjs
node tools/life/test_economy_server.mjs --phone --shots
```

The last command starts a loopback-only WebSocket worker with disposable D1 storage and runs the full native game twice using the same isolated player profile. The fixture controls the Cleveland date and places the player at the relevant scanners. Purchase, wallet presentation and admission use the ordinary game controls. Omit `--shots` for a headless run.

| Check | Observed result |
| --- | --- |
| Native advance purchase on Dec 5 | 268 m from the Rocket Arena ticket office, the account bought Loudville corners for the Dec 6 Cavaliers–Magic game. One $26.00 debit took the balance from $5,000.00 to $4,974.00. The early gate refused entry. |
| Native restart on Dec 6 | The wallet restored the same event and section from D1. Presenting the pass at a different scanner failed. The Rocket Arena scanner admitted the player to Loudville. |
| Invalid orders | A mismatched venue, unknown section, invalid sales channel and client-supplied amount were refused. The account balance, ledger and tickets stayed intact. With a valid game ticket, the native client also failed to buy a hot dog remotely through either the phone or counter channel. |
| Dated Guardians presale | The raw WebSocket client bought the April 1 home date for $22.02. A reconnect recovered the same receipt, a duplicate produced no second debit, and the untimed fixture kept concessions closed. |

The images show a 402 × 800 native desktop window in phone mode connected to the local worker. [Advance purchase](screens/phone/01-advance.jpg) · [Receipt](screens/phone/02-receipt.jpg) · [Restored wallet](screens/phone/03-wallet.jpg) · [Attendant greeting and bag check](screens/phone/04-bag-check.jpg) · [Gate presentation](screens/phone/04-scanner.jpg)

## Short landscape displays

At 874 × 292 CSS pixels, the seller and game selector appear on the left, the section prices on the right, and **Close** below both. All four Browns prices fit at this size. At 1180 × 688, the conversation and offers share one vertical list. The first $70 Upper endzone offer is visible immediately at both sizes.

For the `browns_inside` Simulator tour, read the current control centers after **Talk to Drew Ellis** opens. The existing price selector and click sequence work without a scroll. For longer menus, swipe within the section list and read the centers again after the scroll settles.

To replay just the checkout regression, serve a fresh Web export on a separate loopback port. Pass its URL to `node tools/life/test_short_checkout.cjs` with Playwright Core available to Node. The test starts each player at the Browns ticket office, joins the queue, opens Drew’s conversation, purchases Upper endzone, verifies a single $70 debit, and closes the receipt. It uses the Simulator harness’s mouse-event sequence at both sizes and a browser touchscreen tap at 874 × 292. [874 × 292 prices](screens/phone/browns-874x292-prices.jpg) · [1180 × 688 prices](screens/phone/browns-1180x688-prices.jpg)
