# Proposed wardrobe profile extension

A v1 client sends the existing `hello`, `look` and account `profile` messages. Each keeps the existing `look` object. Its original fields describe the closest silhouette the previous release can draw. An optional `wardrobe` member holds the exact selections. For example, a sport hijab and box braids travel as follows.

```json
{
  "hat": "hijab",
  "hair": "braids",
  "wardrobe": {"v": 1, "hat": "sporthijab", "hair": "boxbraids", "textile": "plaid"}
}
```

A legacy reader draws the sport hijab as its existing hijab. The niqab has a separate rule. Its wire silhouette is `facecover` and the v1 extension records `niqab`. A client with an incomplete, corrupt or missing garment kit draws a built-in opaque head with no underlying facial mesh at either detail level.

## Face-cover negotiation

Before account access or joining, a renderer can send `{"t":"cover","v":2}` for the complete veil and built-in mask, or version 1 for the opaque mask alone. The relay acknowledges the version. It sends a mask-only observer just `hat: facecover` and the display name. The previous release cannot draw a full-face covering from any valid combination of its hats. A connection that has not advertised support receives no join or position for the covered avatar. If it already knows the wearer, it receives a leave when the covering changes. The same projection applies to cross-shard appearances. Only a version 2 client can resume or recover a protected account.

A new client waits for relay acknowledgement before publishing a protected look or profile. Changing into a niqab on an old relay disconnects an already visible avatar. Local covered saves use `csu.look.covered` and clear the identifying look from the old shared save slot. Previously distributed clients need a renderer update to show the placeholder. Their offline behaviour and information they received before a covering was selected are outside the relay's control.

## Validation and storage

The client accepts the original flat `csu.look` browser or desktop save. Existing choices retain their IDs and swatches. Missing fields get catalog defaults. Local saves keep the expanded, editable selection. On the wire the client omits extension defaults, accepts v1 alone and validates recovered choices and swatches against the catalog. Re-encoding a validated wire look is idempotent.

The relay proposal allowlists choice IDs, integer RGB values, eye colour indices and face detail indices. Unknown keys and extension versions are discarded. Validated JSON uses the existing account look column. Joins, remote profile updates, zone handoffs and recovery use the existing message paths. There are no new tables, permissions, personal attributes or identity claims. [Client encoder](../../scripts/wardrobe/wire.gd) · [Proposed relay validator](../../data/wardrobe/relay.mjs)

## Mixed versions and rollout

Enable the server reader before releasing writers that depend on the extension. A relay running the previous validator saves and forwards the legacy silhouette only. A legacy client that subsequently overwrites the account profile can discard newer choices. An account recovered from such a write cannot reconstruct the extension. Before a separately authorised rollout, decide whether to retain extensions across legacy profile writes or explicitly communicate that downgrade to players.

The local integration runner starts disposable SQLite stores in both relay modes. One client creates an account, another observes its join and live appearance change, and a newly connected client recovers the persisted look. The runner also exercises the existing single-shard and zone protocol suites. [Integration runner](../../tools/wardrobe/relay_test.cjs)
