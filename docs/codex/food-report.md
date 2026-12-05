# Food and eating in CSU Simulator

The branch adds 124 menu selections at 25 counters. Four Viking Marketplace counters represent eleven station concepts, three outlets serve the Student Center food court, and eighteen named venues serve the surrounding streets. Nine restaurants have existing streamed interiors. The other nine serve from a modeled pickup counter by the storefront. A player within reach can press **Y** or use **Menu**, select a dish, carry it away, and use **Eat** or **Drink**.

## Menus and prices

The menus are dated selections from operator and ordering pages. The operator published prices for 68 of the 93 items outside the Student Center. The other 25 use marked estimates. Of the 31 campus items, 17 use published Marketplace door rates and 14 use estimated retail or takeout prices. The full menu shows an approximation symbol where the counter price could not be verified. Each venue's sources, portions and proxy prices are recorded in the [December 4 research](../../research/food-2026-12-04.md) and [campus source notes](campus-sources.md).

Marketplace checks Cleveland breakfast, lunch, dinner and weekend brunch hours. Offline door rates are $9 for breakfast, $13 for lunch or dinner and $12 for weekend brunch. The published weekly menu provides the selection. The game models one serving per admission. [Viking Marketplace](https://vikingfoodco.mydininghub.com/en/location/viking-marketplace)

## Food in the world

Four hot bars have serving pans, four cafés or bakeries have pastry displays, and two chilled cases hold drinks. The isolated fixtures use two draw calls for a hot bar or open counter and three for a glass case including its price board. The food and fixture geometry uses the game's flat colors. The stocked counters and boards stream with their locations. Fixture layouts and small food shapes approximate the foods on the menu.

Marketplace diners carry a plate through the serving line. Student Center retail diners carry trays with food from their counter. The meal follows them to their seat. Diners raise a fork or cup, finish the food, and leave a bare plate that clears. Crowd props batch by mesh and the gestures use the existing rig. The eight restaurant interiors with seating also have a guest at a table during service. Pizza Hut's baked lobby is carryout-only. The player uses the same wrist and seated or standing poses to hold an item, bite or sip. Packed meals show a portion when the player eats.

## Checkout and saves

Offline item purchases use the existing economy dispatcher. The rules look up the price in cents and apply the debit, receipt and held meal together. A full hand or insufficient funds leaves the account alone. Eating clears the saved meal once. Online, Marketplace uses the existing game-configured $11 swipe for eligible meals. A confirmed swipe grants a serving for the session. Online retail menus are browse-only pending an authoritative item-order action and persisted inventory. [Relay proposal](food-server-proposal.md)

## Verification

The Godot 4.7.2 game started offline at base commit 7b9131e. The full existing suite passed before and after the food changes, including 4,800 JavaScript/GDScript economy steps with zero differences. All 1,268 food checks passed. Food tests cover all 124 selections, foreign prices in requests, insufficient funds, full hands, receipt totals, save round trips and repeated consumption. The rendered UI test clicked the Marketplace menu, confirmed breakfast was unavailable at lunch, bought a $13 hamburger meal from a $2,000 starting balance, ate it, and verified one receipt and $1,987 in the saved account. A second checkout in headless Chrome clicked the same menu in the local Web export. Browser localStorage showed $2,000 and no meal before purchase, $1,987 with one receipt and a burger after purchase, and $1,987 with the same receipt and empty hands after eating. The browser used zero external requests or relay connections. The visual lunch tour observed 78 seated Marketplace diners and 27 in the adjacent retail area, plus seven people carrying food.

The screenshots are local under `shots/codex/`. The rendered counter test saves `counter_menu.png` and `counter_meal.png`. The lunch close-up in `marketplace-bite.png` shows a diner raising a fork to their mouth in the running Marketplace. The isolated gesture check saves `diner-gesture.png`. The fixture close-ups are in `counter-displays/`.

To reproduce the rules checks, run `godot --headless --path . --script tools/food/test_food.gd`. The independent [diner test](../../tools/food/test_diners.gd) checks the rendered bite, cup, tray, served dish, empty plate and cleared table. It passed headless with the same command using `tools/food/test_diners.gd`. For the rendered check, use the disposable-profile command in [the counter flow test](../../tools/food/test_counter_flow.gd). The original suite runs with `tools/test/all.sh`.

## Chrome performance

All 27 stationary lunch views exceeded 60 FPS on an Apple M4 Pro in windowed Chrome 158 at 1280 × 720. Each row covers ten seconds after loading and a twelve-second warmup. The lowest Chrome average was 101.91 FPS. Some individual frames took up to 18.6 ms. The second column measures browser frames and the third samples Godot once a second.

| Counter or dining room | Chrome FPS | Godot FPS |
| --- | ---: | ---: |
| Viking Marketplace (dining room) | 104.71 | 104.6 |
| Yours Truly (occupied booth) | 120.02 | 120.0 |
| Viking Public House | 120.00 | 120.0 |
| Bombay Chaat | 120.00 | 120.0 |
| Café Ah-Roma | 120.00 | 120.0 |
| Subway | 120.00 | 120.0 |
| Rascal House Pizza | 120.00 | 120.0 |
| Dunkin' | 120.00 | 120.0 |
| Pizza Hut | 120.00 | 120.0 |
| YumVillage | 119.89 | 119.9 |
| Hofbräuhaus Cleveland | 120.01 | 120.0 |
| Moe's Tavern & Brewing | 119.99 | 120.0 |
| Corbo's Bakery | 120.00 | 120.0 |
| Bin 216 | 120.00 | 120.0 |
| Sushi En | 120.00 | 120.0 |
| Republic Food and Drink | 120.00 | 120.0 |
| Gochujang | 120.00 | 120.0 |
| Brel's | 120.00 | 120.0 |
| Yours Truly | 119.99 | 120.0 |
| Sittoo's Lebanese Grill | 120.00 | 120.0 |
| Viking Marketplace station 1 | 103.09 | 102.9 |
| Viking Marketplace station 2 | 101.91 | 102.0 |
| Viking Marketplace station 3 | 102.91 | 103.1 |
| Viking Marketplace station 4 | 101.91 | 102.4 |
| Starbucks | 109.61 | 109.7 |
| Chick-fil-A | 102.72 | 102.7 |
| Viking Express | 120.00 | 120.0 |

The main captures are in `shots/codex/food-reviewed/`. Two front views exposed an opaque baked fixture in front of the food. Subway now displays sandwiches on the guard’s upper shelf and Rascal House displays pizza beside the dessert case. The corrected screenshots and measurements for both are in `shots/codex/food-reviewed-retest/`. The other 25 camera views used the earlier export. The 265 streamed world packs matched between the two runs. See [benchmark details](food-performance.md) for frame intervals, pack hashes and reproduction steps.

## Limits of this build

Menus are curated selections and prices are before tax or tips. The nine storefront pickup counters are a game approximation. The game uses existing campus and job hours where available. Pickup counters without either schedule remain available. The restaurant table guests eat in place, while the Student Center crowd walks from its service lines to its seats. The branch covers local purchases and the existing online Marketplace swipe. Account-persistent online retail orders are proposed separately.

## Shared integration files

| Path | Reason |
| --- | --- |
| `scripts/features/food.gd` and its UID | The existing feature loader discovers scripts in this directory. The new entry point extends the food service. |
| `scripts/econ/econ.gd` | Register the food domain with the existing offline transaction runner. |
| `scripts/features/player_extras.gd` | Apply the held-meal pose where the player's movement animation is selected. |
| `scripts/people/anim.gd` | Register the existing bite gesture for a standing player. |
| `scripts/people/person.gd` | Suppress the default utensil or tray while a player holds the purchased mesh. |
| `scripts/crowds/indoor.gd` | Pass live seating, serving counter, tray and cleanup state to the batched dining renderer. |

All other source, menu, research and test files are in the food-owned paths. The three.js checkout was used as reference. The branch uses the project's existing export rules for scripts and resources.
