# Online retail checkout

The relay advertises its food catalog version in the signed-in state. A matching client can buy an available item from the guest side of its counter. The relay selects the price, serving period and shape from the generated catalog and uses its own Cleveland clock. The four Marketplace stations charge the configured $11 online swipe for entries and the catalog price for takeout. Legacy relays continue to offer their existing Marketplace swipe. Offline play uses the saved local economy.

A client journals an order before sending it. A buy refreshes the ordinary position sample on the same WebSocket within its five-per-second limit. The relay checks the authenticated socket’s sample in world metres and accepts it for ten seconds. The D1 batch inserts a receipt keyed by account and order ID and updates the versioned player row. A reconnect restores the saved serving. Replaying a committed order returns its original receipt along with current state. The client identifies the held serving when eating so a delayed request cannot consume its replacement. [Wire fields and replay behavior](../../relay/PROTOCOL.md)

## Local verification

From the worktree root, run the catalog check and the client boundary tests. Regenerate the two checked-in catalog files by omitting `-- --check` after changing merchandise, prices, positions or hours.

```sh
godot --headless -s tools/food/generate_relay_catalog.gd -- --check
godot --headless -s tools/food/test_online_checkout.gd
(cd relay && npm test)
```

For the full game menu and reconnect case, run the relay suite with its Godot option. It starts a loopback Worker and local D1, opens the normal game with a fresh save, waits for the position sample to age past ten seconds, presses Buy, reloads the account and eats the saved serving. The test worker starts its food clock at Friday lunch and position samples age in real time.

```sh
(cd relay && npm test -- --food-client)
```
