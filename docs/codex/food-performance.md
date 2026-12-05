# Food-place Chrome measurements

This records the original 25-counter build. The signature-dish build has a new per-venue table with normal and 4× CPU measurements in the [food report](food-report.md).

The 27 lunch views cover every one of the 25 food-service counters and two dining-room scenes. The table uses the 25 unchanged views from the full run on `0c210eb` and the two front-view retests on `d274236`. Subway and Rascal House Pizza are the only anchor changes between the two exports.

All 27 views exceeded 60 FPS. Chrome averaged 101.91–120.02 FPS across the individual views, and their mean Godot readings ranged from 102.0 to 120.0 FPS. The longest observed frame interval was 18.6 ms in the Marketplace dining room.

## Lunch measurements

Chrome FPS counts browser animation-frame intervals. Engine FPS is the mean of ten one-second Godot FPS readings from the same interval. The last two columns show the 95th percentile and longest Chrome frame interval. One 10-second sample per view was taken on an Apple M4 Pro, in windowed Chrome 158.0.8127.108 at 1280×720.

| Venue or view | Local image | Pack | Chrome FPS | Engine FPS | p95 ms | Worst ms |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| Viking Marketplace (dining room) | `viking_marketplace.jpg` | A | 104.71 | 104.6 | 16.7 | 18.6 |
| Yours Truly (occupied booth) | `yourstruly.jpg` | A | 120.02 | 120.0 | 10.0 | 10.4 |
| Viking Public House | `viking_public_house.jpg` | A | 120.00 | 120.0 | 9.8 | 10.4 |
| Bombay Chaat | `bombay_chaat.jpg` | A | 120.00 | 120.0 | 9.8 | 10.4 |
| Café Ah-Roma | `cafe_ah_roma.jpg` | A | 120.00 | 120.0 | 10.0 | 10.4 |
| Subway | `subway.jpg` | B | 120.00 | 120.0 | 10.1 | 10.4 |
| Rascal House Pizza | `rascal_house_pizza.jpg` | B | 120.00 | 120.0 | 10.0 | 10.4 |
| Dunkin' | `dunkin.jpg` | A | 120.00 | 120.0 | 9.9 | 10.4 |
| Pizza Hut | `pizza_hut.jpg` | A | 120.00 | 120.0 | 10.1 | 10.4 |
| YumVillage | `yumvillage.jpg` | A | 119.89 | 119.9 | 10.1 | 16.6 |
| Hofbräuhaus Cleveland | `hofbrauhaus_cleveland.jpg` | A | 120.01 | 120.0 | 9.9 | 10.4 |
| Moe's Tavern & Brewing | `moe_s_tavern_brewing.jpg` | A | 119.99 | 120.0 | 9.5 | 10.4 |
| Corbo's Bakery | `corbo_s_bakery.jpg` | A | 120.00 | 120.0 | 10.0 | 10.4 |
| Bin 216 | `bin_216.jpg` | A | 120.00 | 120.0 | 10.0 | 10.4 |
| Sushi En | `sushi_en.jpg` | A | 120.00 | 120.0 | 9.9 | 10.4 |
| Republic Food and Drink | `republic_food_and_drink.jpg` | A | 120.00 | 120.0 | 9.7 | 10.4 |
| Gochujang | `gochujang.jpg` | A | 120.00 | 120.0 | 9.9 | 10.4 |
| Brel's | `brel_s.jpg` | A | 120.00 | 120.0 | 9.6 | 10.4 |
| Yours Truly | `yours_truly.jpg` | A | 119.99 | 120.0 | 9.4 | 10.4 |
| Sittoo's Lebanese Grill | `sittoo_s_lebanese_grill.jpg` | A | 120.00 | 120.0 | 9.7 | 10.5 |
| Viking Marketplace station 1 | `market_0.jpg` | A | 103.09 | 102.9 | 16.7 | 18.2 |
| Viking Marketplace station 2 | `market_1.jpg` | A | 101.91 | 102.0 | 16.7 | 18.3 |
| Viking Marketplace station 3 | `market_2.jpg` | A | 102.91 | 103.1 | 16.7 | 18.1 |
| Viking Marketplace station 4 | `market_3.jpg` | A | 101.91 | 102.4 | 16.7 | 18.3 |
| Starbucks | `starbucks.jpg` | A | 109.61 | 109.7 | 16.7 | 18.3 |
| Chick-fil-A | `chick_fil_a.jpg` | A | 102.72 | 102.7 | 16.7 | 18.1 |
| Viking Express | `viking_express.jpg` | A | 120.00 | 120.0 | 9.5 | 10.4 |

## Export and capture evidence

| Pack | Source revision | Project pack SHA-256 | Local evidence directory |
| --- | --- | --- | --- |
| A | `0c210eb6f9bb4c7fabc1eb630ce896ce88b8f066` | `0a1b2a5101233c4f529856d7cef333c0e2487fff416071b25736a31d709d2184` | `shots/codex/food-reviewed/` |
| B | `d27423666472cbbd32eb9f402ac69f8c6e6d87a8` | `874b01e5ae61d7c177b497db3342af3740616b88064e1f9ef576e12731d75589` | `shots/codex/food-reviewed-retest/` |

The benchmark ran from the shared food worktree with the relay disabled. Each local evidence directory contains the original JPEGs, their SHA-256 checksums in `images.sha256`, and `results.json` with the poses, raw frame counts, elapsed time, engine samples, draw counts and interior chunk hashes. The 265 chunk packs matched byte for byte across the exports. SHA-256 of the sorted `filename SHA-256` lines, newline terminated, was `e5484b2873049eb820793e951da838c2e1d01d7ddc09368f73025f6c902bf1b9`.

All views began at 12:15 p.m. Cleveland time on Wednesday, December 2, with the default fixed fair weather and normal HUD. The runner used a fresh Chrome context for each location, waited for the playable signal, nonzero draw calls, and the named interior pack when applicable, then allowed 12 seconds for the scene to settle. It sampled at least 10 seconds of animation-frame intervals and took the screenshot immediately afterward. Samples were sequential. These measurements cover stationary views after loading.

## Visual checks and comparison

All 25 counter images received visual review. The corrected Subway display sits above the sneeze guard. The Rascal House display sits beside its dessert case. Both retest images show three distinct servings and all three item and price lines. Their pack A images preserve the original obstructions. All nine streetfronts show the food and menu at the pickup counter. The wide Marketplace image shows the occupied tables and serving stations, and the Yours Truly booth image shows a seated guest with a meal.

At Marketplace station 4 a horizontal rail crosses two rows on the menu board in the measured front view. A supplemental lower camera on pack A shows all three labels and prices. Its local image is `shots/codex/food-reviewed-detail/market_3_menu.jpg`. The table retains the original front-view timing. Append `market_3_menu` to the runner command to reproduce the detail shot.

The pre-food Marketplace lunch scene averaged 102.30 Chrome FPS in the same camera (`shots/codex/food-baseline/`), versus 104.71 FPS after integration. In the first integrated comparison it measured 97.64 FPS. That comparison stopped after 13 completed views so its browser could close before the next run. The early Yours Truly camera faced the bar; the reviewed camera frames the occupied booth. The earlier runs remain available locally in `food-baseline/`, `food-integrated/` and `food-final/` under `shots/codex/`.

## Repeat a run

Use the same worktree for the food anchors and the local Web export. The export directory needs the engine files, project pack, streamed chunk packs and courses data. Serve that directory on loopback, for example with the command below from the worktree root.

```sh
python3 -m http.server 18462 --bind 127.0.0.1 --directory build/web
```

In another shell, run with Node, Godot, Google Chrome and Playwright Core installed. To use an isolated Playwright install and keep the shared worktree clean, run these commands. Use a fresh run directory name each time.

```sh
npm install --prefix /tmp/food-bench-deps playwright-core@1.63.0
NODE_PATH=/tmp/food-bench-deps/node_modules node tools/food/chrome-bench.mjs http://127.0.0.1:18462/ food-repeat
```

Append case IDs to measure a subset, for example `viking_marketplace yourstruly` for the two dining rooms. Each context plays offline with `server=off`. The runner restricts page requests to the local origin and closes WebSockets. The run directory under `shots/codex/` contains the 1280×720 screenshots and a JSON record with the build pack hash, camera coordinates, interval counts, render statistics and errors.
