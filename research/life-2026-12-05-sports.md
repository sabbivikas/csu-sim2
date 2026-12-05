# Cleveland sports schedules and game-day prices

Checked December 5, 2026. The snapshot contains 581 records for four Cleveland teams. Each row identifies the Cleveland side, its designated home/away status, its opponent, the season, and whether it played at the mapped venue. Start times are UTC epoch seconds. Dates are the published local game dates, with one explicitly marked NFL date window. The data carries no scores, rosters, or player likenesses.

| Team and season | Preseason | Regular | Postseason | Source |
|---|---:|---:|---:|---|
| Browns 2026 | 3 | 17 | 0 announced | [Current team schedule](https://www.clevelandbrowns.com/schedule/) |
| Guardians 2026 | 31 | 162 played + 4 postponements | 11 played + 1 postponement | [MLB schedule feed](https://statsapi.mlb.com/api/v1/schedule?sportId=1&teamId=114&season=2026) |
| Guardians 2027 | 31 | 162 | 0 announced | [MLB schedule feed](https://statsapi.mlb.com/api/v1/schedule?sportId=1&teamId=114&season=2027) |
| Cavaliers 2026–27 | 3 | 82 | 0 announced | [NBA season schedule](https://www.nba.com/team/1610612739/schedule) |
| Monsters 2026–27 | 2 | 72 | 0 announced | [Team schedule](https://clevelandmonsters.com/schedule) · [AHL preseason schedule](https://theahl.com/news/2026-preseason-begins-sept-25) |

## Calendar details

- **Football.** The team page supplies the local kickoff and UTC structured event. The import checks the two timestamps against each other, including the Nov 29 home game flexed to 8:20 p.m. EST. Week 11 was a bye. Week 18 at Cincinnati has no confirmed day or kickoff. Its `date` and `date_end` bound Jan 9–10, `date_tbd` is true and `start` is null. [Browns announcement](https://www.clevelandbrowns.com/news/browns-announce-the-2026-schedule) · [NFL Week 18 dates](https://media.nfl.com/football-information/2026/news/2026-nfl-schedule-announced)
- **Baseball.** MLB sometimes reuses a game ID for a postponement and its makeup and attaches the makeup's official date to both. The original uses its calendar date and a separate postponed ID. The played makeup keeps the league ID. The Oct 3 ALDS home fixture against Chicago is available for historical replay. Spring training never opens Progressive Field. [MLB 2026 schedule](https://statsapi.mlb.com/api/v1/schedule?sportId=1&teamId=114&season=2026)
- **Baseball start times.** MLB marks 94 regular-season and 19 spring starts TBD in 2027, including all 81 Progressive Field dates. The home opener against New York is published for April 1 and has limited tickets on sale. Its start time remains null. One completed 2026 doubleheader game also retained a TBD scheduling flag. Its live game record gives the actual first pitch as 4:35 p.m. EDT on April 5. That row records the time basis explicitly. [MLB 2027 schedule](https://statsapi.mlb.com/api/v1/schedule?sportId=1&teamId=114&season=2027) · [Team single-game sales](https://www.mlb.com/guardians/tickets/single-game-tickets) · [April 5 game record](https://statsapi.mlb.com/api/v1.1/game/824460/feed/live)
- **Basketball.** The league table links each row to its stable game ID and includes the December Cup schedule adjustments. The Cavaliers’ results table preserves the scheduled times for completed games. Its time-column heading says PDT, but individual game pages give Cleveland time for those values. For example, Chicago on Dec 3 was 8 p.m. EST, 7 p.m. at the United Center. The importer applies Eastern daylight and standard offsets by date. Summer League and undetermined playoff pairings are outside this NBA team season. [NBA table](https://www.nba.com/team/1610612739/schedule) · [Team results](https://www.nba.com/cavaliers/schedule?lang=en) · [Chicago game details](https://www.nba.com/cavaliers/game/0022600338-cavaliers-vs-bulls-chicago-il-12-03-2026)
- **Hockey.** The team schedule provides each regular-season fixture’s ID, home side, arena, and ISO start with its local UTC offset. Both exhibitions against Grand Rapids took place at the Huntington Center in Toledo. Cleveland was the designated home side on Sept 27. Both have `on_site: false`. The 2027 AHL All-Star events at Rocket Arena feature other teams and do not activate the Monsters schedule. [Club schedule](https://clevelandmonsters.com/schedule) · [AHL exhibition slate](https://theahl.com/news/2026-preseason-begins-sept-25) · [Opponent's Sept 27 report](https://griffinshockey.com/news/sept-27-2026-griffins-5-at-monsters-2)

### Reproducible home fixtures

| Team | Fixture ID | Cleveland start | UTC epoch |
|---|---|---|---:|
| Guardians | `guardians-849829` | Oct 3 vs Chicago White Sox, 1 p.m. EDT | 1791046800 |
| Browns | `browns-bengals-at-browns-2026-reg-13` | Dec 6 vs Cincinnati, 1 p.m. EST | 1796580000 |
| Cavaliers | `cavaliers-0022601207` | Dec 6 vs Orlando, 6 p.m. EST | 1796598000 |
| Monsters | `monsters-76453` | Dec 11 vs Laval, 7 p.m. EST | 1797033600 |

## Tickets

All ticket prices are approximate simulation prices in US cents. The kiosk uses the lower end of the documented range. Equal minimum and maximum indicate a single reference price. Opponent premiums, resale variation, group size, and bundled extras can all change the price a fan actually pays.

| Team | Basis for the section estimates |
|---|---|
| Browns | The 2026 membership map prices each seat for a season with eight regular and two preseason home dates. Dividing by ten gives upper endzone $70–97.50 and upper sideline $90–122.50, depending on row. Lower endzone is $147.50 and club corner through prime is $237.50–397.50. [Official pricing map](https://static.clubs.nfl.com/image/upload/browns/crmz0kfyxn4c4szygdse) · [Membership page](https://www.clevelandbrowns.com/tickets/season-tickets) |
| Guardians | The club’s full-season plan lists lower bleachers at $1,784, upper box at $1,912, lower reserved at $2,660–3,876, lower box at $3,697–5,096, and club midfield/infield at $9,074–10,729. Each estimate divides by 81. Historical postseason replay also uses this regular-season benchmark. Current ticket inventory and postseason-specific counter prices can differ. [Full-season pricing table](https://www.mlb.com/guardians/tickets/season-tickets/full-season-plans) · [Postseason sales](https://www.mlb.com/guardians/tickets/postseason) |
| Cavaliers | The official arena links SeatGeek for the current season. The public event page confirmed the game but its inventory required a device check. The most recent section-by-section **team order form verified here is historical**, from the Jan 12, 2026 group night. It lists Loudville corners $26, upper center $37, lower level $75, and club-adjacent $89. The simulator uses those documented group amounts as estimates. Current single-game prices by section remain unverified. [Arena event](https://www.rocketarena.com/events/detail/cavaliers-vs-magic-cleveland-oh-tickets-12-06-2026) · [Team order form hosted by the event organizer](https://creativemovementcenter.com/wp-content/uploads/2025/10/Cavs-ticket-order-forms-2026.pdf) |
| Monsters | The family pack sells four seats for $85, $135, or $205. That yields $21.25 in Loudville, $21.25–33.75 at mezzanine ends depending on rows, or $51.25 in lower ends/corners. These prices include $10 or $15 loaded value per ticket. The catalog uses the gross per-seat amounts as benchmarks. [Team family packs, seating and terms](https://clevelandmonsters.com/tickets/monsters-family-value-pack) |

## Stadium food

Every team has ordinary food available at every playable home game. All ordinary prices below are **game estimates**. The public concourse directories verify the food items. The venue's hospitality menus supply a comparable portion price. Catering, taxes, extras, and concession portions may differ. Each priced row carries the item source, and every estimated price has its own price source and calculation.

| Venue | Ordinary items and price evidence |
|---|---|
| Huntington Bank Field | All-beef hot dog **$7.92** from $95 for approximately 12 guests. The 2024 Browns hospitality menu also gives $110 per 12 for a pretzel board or for crispy tenders, yielding **$9.17** each as a reference for a soft pretzel or tenders with fries. A six-pack of 12 oz soda costs $23, giving **$3.83** as a fountain-drink estimate. The official current concourse directory confirms these items. [Current stands](https://huntingtonbankfield.com/food-beverage/) · [Browns hospitality menu](https://www.suitepro.com/resources/Huntington_Bank_Field/Huntington_Bank_Field_Primary_catering_menu_2024-10-17.pdf) |
| Progressive Field | Sugardale hot dog **$7.67** from six for $46. The comparable suite sausage plate serves about six for $46, giving **$7.67** for a Jackhammer, which has different toppings. Tallow popcorn uses **$5.50**, a rough estimate from a $33 refillable buttered popcorn bucket at the six-guest default. Seasoning, size and refill terms differ. The team also documents Spicy Thai Fries. Their stadium price and a comparable loaded-fries portion remain unverified, so that row has a null price. [Team dining](https://www.mlb.com/guardians/ballpark/dining) · [2026 new foods](https://www.mlb.com/press-release/cleveland-guardians-announce-what-s-new-at-progressive-field-for-2026) · [Operator’s game-day menu](https://www.dnmenus2ss.com/progressive-text-menu) |
| Rocket Arena, basketball and hockey | FanFuel lists jumbo hot dogs and souvenir popcorn. The arena’s suite menu prices hot dogs at $72 for six servings and freshly popped popcorn at $36 for six. The ordinary game prices are **$12.00** and **$6.00** respectively. The popcorn reference covers one person’s share and gives no separate value for the souvenir container. [FanFuel stand](https://www.rocketarena.com/concessions/detail/fanfuel-street-level) · [Arena suite menu](https://files.rocketarena.com/menus/rmfh/suite-menu.pdf) · [2026–27 order form](https://files.rocketarena.com/menus/rmfh/yearly-suite-order.pdf) |

**Promotions.** MLB lists Dollar Dog Night on eight home fixtures in 2026. The $1 row is restricted to May 29, June 12 and 26, July 3 and 31, Aug 14 and 28, and Sept 19. The Monsters list $2 hot dogs and $1 soft drinks on ten specific 1-2-3 Fridays. Both offers carry their exact fixture IDs. The Dec 11 Laval game qualifies and the Dec 12 rematch does not. The catalog makes no assumption about future offers. [MLB per-game promotions](https://statsapi.mlb.com/api/v1/schedule?sportId=1&teamId=114&season=2026&hydrate=game(promotions)) · [Monsters promotion schedule](https://clevelandmonsters.com/schedule)

## Rebuilding and checking the snapshot

Save the two MLB schedule responses above as `mlb26` and `mlb27`, the Browns schedule HTML as `browns`, and the Monsters schedule HTML as `monsters` in a scratch directory. The NBA CSV preserves only the dated schedule facts extracted from the league and team tables. Its game IDs link directly to `https://www.nba.com/game/<game_id>`. Run from the project root:

```sh
python3 tools/life/schedule_import.py build/life-sports
godot --headless --path . --script res://tools/life/test_schedules.gd
```

The generator is for this dated snapshot. A later refresh requires reviewing season coverage, the NFL date window, baseball postponements, and time updates. The Godot check loads the shipped JSON through the shared calendar and tests source totals, representative home starts, neutral sites, postponements, unpublished times and concession availability.
