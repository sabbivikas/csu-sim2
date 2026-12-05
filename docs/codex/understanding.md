# Food in the campus simulator

The Godot map uses metres, with east along +x and south along +z. The classic game's places layout selects the wall facing the named street. The Godot outdoor bake preserves that rule, so a listing's map pin can be some distance from its actual sign.

The Student Center bake defines the serving counters, shutters and entrance gates. Dining reads their metadata and Cleveland opening hours. The indoor crowd already queues, walks with trays and seats diners. A visible meal should follow those existing people and the streamed floor's lifetime. The people rig already supplies seated eating and drinking poses.

Housing unlocks classes and jobs. The budget includes groceries, books and a phone bill. The economy client routes actions to the live relay or to the offline saved world. The existing purchase action charges the configured Marketplace swipe. Retail purchases require catalog pricing and a receipt in the same transaction as the debit.

Baseline at 7b9131e on December 4: Godot 4.7.2 standard started the campus offline. The full headless suite passed, including 4,800 matching JS and GDScript economy steps. The sibling three.js checkout serves as read-only reference.
