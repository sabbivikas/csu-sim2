# Downtown street life: transit, traffic, pedestrians, events (viewed 5 Dec 2026)

Research for running trains, buses, cars and people downtown as they really are in December 2026 and through
April 2027. Data for the game is in `data/downtown/streetlife.json` (source keys S1, S2 ... there are the rows
below). Reference photos are in `private/downtown/photos/streetlife/` (git-ignored) with `SOURCES.md`.

Every source was opened on **5 Dec 2026** unless the row says "search summary" (then only a web-search summary
of the page was read, and the finding is labelled approximate). No Google Street View or Google Maps imagery
was opened. Nothing was sent to an outside service except plain page and API requests with a generic client name.

Labels: **verified** = a named, dated source was opened; **approximate** = judgement from the sources;
**no reference** = nothing found.

World metres as in the other downtown files: x = (lon + 81.6752) * 83370.53, z = -(lat - 41.5025) * 110574.

## Sources

| # | Source | Source date | What it gave |
| --- | --- | --- | --- |
| S1 | https://www.riderta.com/routes (and /routes/rail, /routes/bus, /routes/brt, /routes/trolley) | no date, footer 2026 | Current RTA route list; rail = Red, Blue, Green, Waterfront; no trolley routes listed |
| S2 | https://www.riderta.com/sites/default/files/gtfs/latest/google_transit.zip (RTA timetable data, version 2611a) | files dated 20 Nov 2026; valid 29 Nov 2026 to 13 Mar 2027 | Every trip, stop and route shape: headways, stop positions, terminals, buses per street, the 20 Dec change |
| S3 | https://www.riderta.com/routes/redline/schedules/current | effective 13 Oct 2026 | Red Line every 15 min all day |
| S4 | https://www.riderta.com/routes/blueline/schedules/current | effective 13 Oct 2026 | Blue Line every 30 min |
| S5 | https://www.riderta.com/routes/greenline/schedules/current | effective 16 Aug 2026 | Green Line every 30 min |
| S6 | https://www.riderta.com/routes/healthline/schedules/current | effective 31 Mar 2024 | HealthLine about every 15 min 05:00-23:00, 30 min overnight |
| S7 | https://www.riderta.com/facilities/towercity | no date | Tower City: 50 Public Square, about 30,000 people a day, 1,000 ft walkway to the arena |
| S8 | https://en.wikipedia.org/wiki/Tower_City_station | edited 23 Oct 2026 | Platform layout, track numbers, position under Prospect Avenue |
| S9 | https://en.wikipedia.org/wiki/Red_Line_(RTA_Rapid_Transit) | edited 30 Nov 2026 | Tokyu cars 1984-85, 40 in the fleet, trains of 2 (up to 3) |
| S10 | https://en.wikipedia.org/wiki/RTA_Rapid_Transit and the Blue Line article (wikitext) | live pages, edit date not recorded | Breda LRV 77.13 ft long, 9.3 ft wide, articulated, 1980-81 |
| S11 | https://www.riderta.com/riders-alerts/waterfront-line-service | alert in force 27 Aug 2026 to 3 Jan 2027 | Waterfront Line dates and hours |
| S12 | https://www.riderta.com/riders-alerts/public-square-closure-winterland-events | covers 29 Nov 2025 to 6 Jan 2026 (last season) | Hours Superior is closed through the Square, routes that detour |
| S13 | https://www.riderta.com/riders-alerts/proposed-service-reductions | 13 Apr 2026 | The cuts that took effect 16 Aug 2026 (B-Line ended, Waterfront event-only) |
| S14 | https://en.wikipedia.org/wiki/Waterfront_Line | edited 31 Aug 2026 | Line history (suspended Oct 2020, back 10 Sep 2023), stations |
| S15 | https://www.riderta.com/news/gcrta-welcomes-first-new-railcar-major-fleet-modernization | 31 Aug 2026 | First Siemens car (no. 401) delivered; 52 seats; service dates |
| S16 | https://clevelandmagazine.com/articles/greater-cleveland-rta-s-first-new-light-rail-train-has-been-delivered/ | 1 Sep 2026 | 22-week commissioning, tests Brookpark-Puritas from October, Red Line service August 2027 |
| S17 | https://www.masstransitmag.com/rail/vehicles/news/55402097/greater-cleveland-regional-transit-authority-rta-first-next-generation-s200-lrv-arrives-in-cleveland | 1 Sep 2026 | Siemens S200, "black and white exterior", order size |
| S18 | https://en.wikipedia.org/wiki/HealthLine (page and wikitext station table) | edited 21 Sep 2026 | Station list with platform type and door side; bus lanes beside the median; XN60 buses from Jan 2022 |
| S19 | https://www.riderta.com/healthline/about | no date | Says 10 min at peak, 63 ft vehicles (older text; conflicts with S6) |
| S20 | https://www.riderta.com/sites/default/files/pdf/maps/System_Map_Downtown.pdf | file dated 20 Nov 2026 | Official downtown route map: confirms which routes use which streets |
| S21 | https://www.riderta.com/routes/4 | no date (service from 20 Dec 2026) | New 4 Tri-C Temporary Route |
| S22 | https://www.clevescene.com/?p=327564 (Cleveland Scene) | 1 Apr 2026 | C-Line and E-Line trolleys were cut in 2020; B-Line was the last |
| S23 | https://www.cleveland19.com/2026/08/19/riders-adjust-rta-cuts-service-nine-routes-ends-b-line-trolley/ | 18 Aug 2026 | B-Line ended; further cuts proposed for December |
| S24 | Akron METRO North Coast Express page (yourmetrobus.org), search summary | no date | X60 "suspended until further notice"; X61 weekday only, latest timetable found fall 2025 |
| S25 | Greyhound station move (Wikipedia; News 5; Axios 23 Jan 2026), search summary | Jan-Feb 2026 | Chester Avenue station closed 4 Feb 2026; buses now at the Brookpark Red Line station |
| S26 | https://www.riderta.com/riders-alerts/waterfront-line-service-browns-games-only | 7 Dec 2025 | Earlier alert tying Browns-only service to the Tower City East Portals work |
| S27 | `private/downtown/osm.json` (OpenStreetMap extract already in the project) | 5 Dec 2026 | Rail tunnels and portals, one-way tags, bus-lane tags |
| S28 | Wikimedia Commons photos (16 files, see `private/downtown/photos/streetlife/SOURCES.md`) | 2017 to May 2026 | Vehicle and platform looks |
| S40 | Axios Cleveland 23 Jan 2026 (TomTom index) and TomTom city page, search summary | Jan 2026 | Evening peak 3-6 pm is the worst, Thursdays worst, about 24 hours lost in 2025 |
| S41 | https://www.cleveland19.com/2026/11/02/closed-bridges-will-affect-rush-hour-near-csu-starting-monday/ | 1 Nov 2026 | E 22nd St bridge over I-90 closed (reopens "next year"), Cedar Ave bridge closed for good; project to summer 2032 |
| S42 | https://www.cleveland19.com/2026/11/13/i-90-construction-closures-start-this-weekend-detours/ | 13 Nov 2026 | Weekend full closures of I-90, Central to Carnegie: first of 18 |
| S43 | ODOT notice on the I-77 northbound exit to E 22nd / E 14th, search summary | Jul 2026 | Closed 13 Jul "through December" |
| S44 | https://www.cleveland19.com/2026/11/19/road-construction-east-9th-street-downtown-cleveland-causing-traffic-chaos/ | 18 Nov 2026 | East 9th & Euclid work, to "wrap up within the next few weeks" |
| S45 | https://www.news5cleveland.com/news/local-news/cleveland-metro/clevelands-downtown-construction-headache-why-drivers-pedestrians-are-being-forced-to-deal-with-detours | about 19 Nov 2026 | Same work: steel plates, a bus lane partly blocked |
| S46 | https://www.clevelandohio.gov/news/city-cleveland-announces-downtown-lane-restrictions-memorial-bridges-loop-construction | 18 Jun 2026 | Huron and Ontario lane restrictions 22 Jun to mid-November 2026 |
| S47 | https://www.clevelandohio.gov/transportation-mobility/superior-midway (no dates) and a city council page (search summary) | no date | Superior Midway: planned summer 2025 to October 2026 |
| S48 | https://www.axios.com/local/cleveland/2026/11/03/lakefront-overhaul-timeline-north-coast-harbor (returned 403) and search summary | 3 Nov 2026 | North Coast Connector: contractors being sought, construction from 2027 |
| S50 | https://www.downtowncleveland.com/state-of-downtown | 2026 report on 2025 | 39.5 M visitors, daytime population 116,500, 21,000 residents, office occupancy 80.2 % |
| S51 | https://www.downtowncleveland.com/broker-report-q1-26 | Q1 2026 | 151,400 average daily visits; St Patrick's parade 100,000+ |
| S52 | https://www.downtowncleveland.com/champions-report | 2024 report | 38 M visits, 86.2 % recovery; busiest office days Tuesday to Thursday |
| S53 | https://winterlandcle.com/skating and https://www.downtowncleveland.com/winterland-partnership | 2026 season pages | WinterLand kick-off 28 Nov 2026, rink to 15 Feb 2027, rink hours, Holiday Market 10 Dec |
| S60 | https://www.espn.com/nba/team/schedule/_/name/cle and https://www.nba.com/cavaliers/news/releases-schedule-release-260813 | live page; release 13 Aug 2026 | Cavaliers home dates and tip times |
| S61 | https://www.rocketarena.com/events (pages 1-2) | live page | Arena calendar: Cavaliers, Monsters, Trans-Siberian Orchestra 22 Dec |
| S62 | https://clevelandmonsters.com/games (and Cleveland 19, 10 Jul 2026) | live page | Monsters home dates and times |
| S63 | https://www.clevelandbrowns.com/news/browns-announce-the-2026-schedule | 14 May 2026 | Browns home games left: 6 Dec, 13 Dec, 3 Jan, all 1:00 pm |
| S64 | https://www.news5cleveland.com/sports/cleveland-guardians/cleveland-guardians-release-2027-schedule | 2026 (date not recorded) | Guardians home opener 1 Apr 2027 vs Yankees; no times |
| S65 | https://www.playhousesquare.org/events | live page | December shows and Mamma Mia! in January |
| S66 | MAC schedule release (getsomemaction.com, 12 Aug 2026) and sportsbrackets.net (26 Oct 2026), search summary | Aug-Oct 2026 | MAC tournament at Rocket Arena 10-13 Mar 2027 |
| S67 | https://www.cleveland19.com/2026/09/14/new-route-cleveland-st-patricks-day-parade/ | 14 Sep 2026 | 2027 parade route and start |
| S68 | Third-party event listings for the convention centre, search summary; https://www.clevelandconventions.com/events/ did not load | not dated | Today's Bride 30-31 Jan 2027, Fan Expo 12-14 Mar 2027 |
| S69 | Rocket Arena A-Z guide (rocketarena.com/a-z-guide), search summary | no date | Doors 75 min before tip Mon-Thu, 90 min Fri-Sun |
| S70 | https://en.wikipedia.org/wiki/Playhouse_Square (edited 31 Aug 2026); Wikipedia infoboxes for Rocket Arena, Huntington Bank Field, Progressive Field | 2026 | "More than 10,000 seats"; arena 19,432 / 18,926, stadium 67,431, ballpark 33,530 |

## 1. RTA rail at Tower City

| Finding | Label | Source |
| --- | --- | --- |
| Lines running now: **Red** (Airport - Tower City - Windermere), **Blue** (Van Aken - Tower City), **Green** (Green Road - Tower City). Blue and Green end at Tower City; riders change there. | verified | S1, S2 |
| **Red Line: every 15 min all day, every day.** At Tower City eastbound :05 :20 :35 :50 from 04:20 to 01:50, westbound :12 :27 :42 :57 from 03:12 to 00:42; 87 trips each way. | verified | S3, S2 |
| **Blue and Green: every 30 min each, 15 min combined** at Tower City (leaving :00 :15 :30 :45 from 04:15 to 00:15, arriving :08 :23 :38 :53). Same on Saturday and Sunday. | verified | S4, S5, S2 |
| **Waterfront Line: no regular service since 16 Aug 2026.** It runs only on Browns home-game days and a few big events. Left in the game window: Sun 6 Dec, Sun 13 Dec 2026 and Sun 3 Jan 2027, 09:30-18:15, about every 15 min (32 trips each way). Nothing is published after 3 Jan 2027. | verified | S11, S13, S2 |
| Waterfront stops: Tower City, Settlers Landing (-2107, 672), Flats East Bank (-2373, 327), West 3rd (-2001, -181), Amtrak (on request), North Coast / E 9th (-1565, -446), South Harbor (-1090, -746). These agree with `streets.json` within about 10 m. | verified | S2, S11 |
| Station: two low island platforms (Blue/Green/Waterfront) and two high island platforms (Red), under Prospect Avenue in the middle of the Tower City mall; fare lobby on the lowest mall level; reached only through the mall. **Track 8** (north): Red to Airport, Waterfront to South Harbor. **Track 13** (south): Red to Windermere, Blue and Green east. | verified | S8 |
| Stop points in the timetable data: Track 8 Red (-1589, 525), Track 13 Red (-1594, 586), Track 8 Blue/Green (-1534, 530), Track 13 Blue/Green (-1536, 591). Tracks run roughly east-west; the Red platforms are the western pair. | verified points; platform shape approximate | S2 |
| Portals (OpenStreetMap tunnels): west end about (-1890, 640), onto the Cuyahoga viaduct, with the Waterfront Line curving north to Settlers Landing; east end about (-1230, 695) under Ontario / Huron by the RTA Walkway, then south-east past the ballpark. | approximate | S27 |
| Trains in service are **only the old cars**. Red Line: Tokyu stainless-steel cars of 1984-85, trains of 2 (up to 3). Blue/Green/Waterfront: Breda articulated cars of 1980-81, 23.5 m long, 2.83 m wide. | verified | S9, S10 |
| **New Siemens S200 cars are not carrying passengers yet.** The first (no. 401) arrived 31 Aug 2026 and is in testing (Brookpark yard, Brookpark-Puritas, outside the map). Red Line service from August 2027; Blue/Green from July 2028. | verified | S15, S16, S17 |
| Looks. Red Line car: bare ribbed stainless steel, flat end with a centre door, small red marks, red-and-white reflective strip low on the end, pantograph. Breda car: silver-grey, a blue band over a white line over a red band below the windows, black bumper with red-and-white chevrons. New Siemens car: white with black (caption only). | verified from photos (old cars); approximate (new car) | S28, S17 |
| Red Line car length 22.9 m (75 ft class): not stated in a source opened. | approximate | - |
| Cars per train on Blue/Green: 1 normally, 2 on game-day Waterfront trips. | approximate (photos only) | S28 |

## 2. HealthLine

| Finding | Label | Source |
| --- | --- | --- |
| **About every 15 min from 05:00 to 23:00 every day, every 30 min overnight, 24 hours.** 168 trips a day both ways. | verified | S6, S2 |
| The RTA "about" page still says 10 min at peak; the timetable does not show it. The timetable is used. | verified conflict | S19, S6 |
| Route downtown: westbound along Euclid; at the Square it turns north up East Roadway, west along Rockwell (north side), south down West Roadway, east along South Roadway to its terminal in front of Tower City (lay-over about 9 min); eastbound it leaves along Euclid. So it goes round the whole Square counter-clockwise. | verified | S2 |
| Stations, west to east (x, z of westbound / eastbound stop points): West Roadway & Superior (-1614, 330), westbound only, kerb; **Public Square / Tower City** terminal (-1529, 400), kerb; **E 2nd** (-1400, 330) / (-1404, 327); **E 6th** (-1143, 286) / (-1163, 285); **E 9th** (-937, 248) / (-921, 240); **E 14th** (-632, 192) / (-605, 183); **E 19th** (-190, 125) / (-62, 107); **E 24th** (220, 65) / (292, 54); E 30th (613, 6) / (686, -4); E 36th (1014, -54) / (1086, -65). | verified | S2 |
| E 2nd, E 6th, E 9th and E 14th are single shared islands in the median, boarded through the bus's left doors. E 19th, E 24th and east are split pairs of median platforms, one per direction, boarded through the right doors. | verified | S18, S28 |
| `streets.json` has only one HealthLine stop downtown ("East 6th Street"); the rest should be added from the list above. | verified | S2 |
| **The median bus lanes are in use**: bus-only lanes beside the median from Public Square to E 105th; the E 9th crossing work partly blocks one. | verified | S18, S27, S45 |
| Buses: New Flyer XN60 articulated (in service since January 2022). Look (bus 6009, photographed 31 Jan 2026): dark navy front and upper body on the front section, bright cobalt-blue upper body on the rear section, silver-grey lower body, black bellows. Length 18.3 m (60 ft class). | verified look; length approximate | S28, S18 |
| Whether any of the older silver DE60LFA buses still run was not checked. | no reference | - |

## 3. Other downtown buses

**Routes in `routes.json` that are stale** (verified against S1 and S2 unless noted): 38 Hough, 39F, 51B, 51C,
55A, 76, 81, 79A, 79-79A, 246, 263; trolleys C and E (ended 2020, S22) and B (ended 16 Aug 2026, S13, S23);
9/12 NineTwelve (not in the list or the data; end date not found); 67AX and 67AX Blue as regular service (the
Waterfront section is event-only); X60 (suspended, S24, approximate); Greyhound 1117 and 4400 (station left
downtown 4 Feb 2026, S25, approximate).

**Current but renamed or changed:** 8 (Cedar-Buckeye), 11 (Quincy-Cedar), 14 (14-14A), 19 (19-19A-19B Broadway),
26 (26-26A), 45 (Ridge-Fulton), 51-A-B-C / 51A (51-51A), 53F (53-53A), 55-A-B-C / 55B / 55C (Clifton), 77F (77),
90F (90); Green and Blue now end at Tower City. **Current as they are:** 1, 3, 15, 22, 39, 251, Red, HealthLine.
**Not checked:** X61, SARTA 4, PARTA 100.
**Running downtown but missing from `routes.json`:** 9 Mayfield-Hough, 25 Madison-Clark, 71 Pearl-Tiedeman, and
from 20 Dec 2026 the new 4 Tri-C Temporary Route.

**Headways now** (minutes; early 4-6 / morning peak 6-9 / midday 9-15 / evening peak 15-18 / evening 18-22 /
late 22-02; all verified, computed from S2):

| Route | Weekday | Saturday and Sunday |
| --- | --- | --- |
| 1 St Clair | 30 / 16 / 15 / 15 / 30 / 40 | 30 by day |
| 3 Superior | 30 / 15 / 15 / 15 / 30 / 34 | 30 by day |
| 14-14A Kinsman | 24 / 15 / 15 / 15 / 23 / 37 | 30 |
| 15 Union-Harvard | 34 / 16 / 15 / 15 / 28 / 44 | 30 |
| 19 Broadway | 20 / 15 / 15 / 14 / 25 / 37 | 30 |
| 22 Lorain | 30 / 17 / 15 / 14 / 25 / 40 | 15 midday |
| 26-26A Detroit | 30 / 17 / 15 / 16 / 25 / 40 | 30 |
| 51-51A MetroHealth Line | 30 / 16 / 15 / 14 / 20 / 37 | 30 |
| 9 Mayfield-Hough | 40 / 33 / 30 / 22 / 28 / 60 | 30 |
| 11, 25, 45 | about 30 all day | 30 |
| 55 Clifton, 71, 90 | 30 by day (55: 19 at the peaks) | 60 |
| 53-53A, 77 | 40-60 | 60 |
| 8 Cedar-Buckeye | 60, ends about 20:35 | 60 |
| 39 Lakeshore, 251 Strongsville | weekday peaks only (13 and 6 trips each way) | none |

The cuts floated in August for December (1 and 15 to every 30 min, and others, S23) are **not** in the timetable
data for 20 Dec 2026: 1 and 15 stay at 15 min. From 20 Dec: new route 4 (weekdays 07:50-16:47, every 30-45 min),
and routes 8, 11, 14, 15, 77, 90 use Carnegie Ave and E 30th St instead of E 22nd south of Carnegie, because of
the closed bridges (verified, S2, S21, S41).

**Busiest streets, scheduled buses per hour, both directions added** (verified, counted from S2):

| Street | Morning peak | Midday | Evening peak | 20-22 h | Sat / Sun midday |
| --- | --- | --- | --- | --- | --- |
| Superior, W 3rd to W 6th | 62 | 58 | 60 | 31 | 39 |
| Superior through Public Square | 58 | 54 | 57 | 28 | 35 |
| Superior, E 6th to E 9th | 41 | 36 | 43 | 24 | 20 |
| Chester, E 13th to E 17th | 35 | 30 | 35 | 20 | 16 |
| Ontario, Rockwell to St Clair | 30 | 27 | 32 | 16 | 15 |
| Ontario, Euclid to Prospect | 24 | 19 | 24 | 14 | 14 |
| E 12th (south) and E 13th (north) pair | 19 and 16 | 15 | 16 and 19 | 9-11 | 8 |
| E 21st (south) and E 22nd (north) pair | 19 and 16 | 15 | 15 and 20 | 9-11 | 8 |
| St Clair, E 6th to E 9th | 17 | 14 | 18 | 9 | 8 |
| St Clair west of Ontario; W 6th | 15 | 15 | 16 | 9 | 8 |

Others: W Prospect / W 3rd 15, Rockwell 14, Ontario by the arena 14, Euclid 8 (HealthLine only), Lakeside 5,
E 9th 2 at the peaks only, Prospect E 4th-E 9th 1, Huron 0.

| Finding | Label | Source |
| --- | --- | --- |
| **Public Square is open to buses.** Superior through the middle is bus-only and carries about 970 scheduled bus trips on a weekday. Cars go round on the one-way roadways. | verified | S2, S20 |
| During WinterLand the city closes Superior through the Square and 14 routes go round it. Last season: Mon-Thu 18:00-23:00, Fri 17:00 to Sun 23:00, and all day from 19 Dec to 4 Jan. **This season's notice was not found.** | approximate | S12 |
| Lay-over points: Rockwell & E 3rd (-1444, 136): 22, 26, 45, 51, about 10 min; E 3rd & Rockwell (-1419, 170): 25, 53, 71; Prospect & W 3rd (-1700, 523) and (-1654, 518): 9, 11, 39, 77, 90; W 6th & W Prospect (-1787, 557): 14, 15; W 3rd & Frankfort (-1769, 282): 3 and 4; Superior & W 6th (-1808, 480): 1; Lakeside by the convention centre (-1683, -102) to E 6th (-1510, -230): 19, 8; transit centre by CSU (58, 278): 55, 251, about 20 min. | verified (from trip blocks) | S2 |
| Trolleys: **none run.** C and E ended in 2020, B on 16 Aug 2026. | verified | S1, S13, S22, S23 |
| Standard bus look: white lower body, light cornflower-blue front and roof, dark-navy and red swooshes, black window band; Gillig 40 ft, natural-gas roof fairing. | approximate for 2026 (photo of 2022; fleet mix not checked) | S28 |

## 4. General traffic

| Finding | Label | Source |
| --- | --- | --- |
| One-way: Public Square roadways (East Roadway north, Rockwell west, West Roadway south, South Roadway east), Rockwell westbound, Frankfort westbound, W 4th, Prospect Ave E westbound paired with Huron Rd E eastbound, E 21st southbound paired with E 22nd northbound by CSU, Old River Rd, part of W 10th, Main Ave. `world.json`'s one-way flag agrees on every named road checked. | verified | S27 |
| Divided (a one-way carriageway each side): Euclid, Chester, Ontario, W Superior, E 12th, the Shoreway. Two-way: E 9th, St Clair, Lakeside, Payne, Carnegie, E 13th, E 17th. | verified | S27 |
| `world.json` has no names for E 13th, E 14th, E 17th, E 18th, E 21st, E 22nd, Chester, Payne, Carnegie, Bolivar, so those could not be checked by name. | verified gap | - |
| Rush hours: evening 15:00-18:00 is the worst; morning about 07:00-09:00 and more spread out; Thursday the worst day. The hourly car curve in the json is judgement. | approximate | S40 |
| **I-90 Central Interchange** (to summer 2032): E 22nd St bridge over I-90 closed since 2 Nov 2026, reopening "next year"; Cedar Ave bridge closed for good; I-90 fully closed between Central and Carnegie on some weekends (18 planned, two done in November). | verified | S41, S42 |
| I-77 northbound exit to E 22nd / E 14th closed 13 Jul "through December"; reopening not confirmed. | approximate | S43 |
| **E 9th & Euclid**: crossing and sidewalk rebuild, night work, steel plates, a bus lane partly blocked; due to finish in early December. Not confirmed finished. | verified (18 Nov); end approximate | S44, S45 |
| Huron and Ontario lane restrictions for the Memorial Bridges Loop path were to end mid-November 2026. Current state unknown. | no reference for now | S46 |
| Superior Midway (bikeway in the middle of Superior east of the Square): planned to finish October 2026. Current state unknown. | no reference for now | S47 |
| Shoreway and lakefront: no closure found for December 2026. The land bridge and boulevard work starts in 2027. | approximate | S48 |
| Euclid, Ontario north of Huron, E 9th away from Euclid: no other long-running closure found. | no reference | - |

## 5. Pedestrians

| Finding | Label | Source |
| --- | --- | --- |
| Downtown had 39.5 million visitors in 2025, a daytime population of 116,500, 21,000 residents, office occupancy 80.2 %. | verified | S50 |
| 151,400 average daily visits in Q1 2026. | verified | S51 |
| Busiest office days are Tuesday to Thursday (hybrid working). | verified (2024 report) | S52 |
| About 30,000 people a day pass through Tower City station. | verified (undated page) | S7 |
| **No published hourly or per-street pedestrian counts were found.** The hourly multipliers in the json (Public Square, Euclid E 9th to the Square, East 4th, Gateway, lakefront, plus Playhouse Square) are judgement. | approximate | - |
| The shapes used: office tides on weekdays (07-09, lunch, 16-18) on the Square and Euclid; East 4th peaks at lunch and more at 18-21, most on Friday and Saturday; Gateway is quiet without an event; the lakefront in winter has museum-hour visitors only and is busier at weekends; Monday x0.85 and Friday x0.8 in office hours. | approximate | S50-S52 |
| **December on Public Square**: WinterLand opened Sat 28 Nov 2026; 50 ft tree and a light show every 30 min until 23:00 to early January; rink until 15 Feb 2027. Rink hours 1-20 Dec: Sun 12-20, Mon closed, Tue-Fri 17-22, Sat 12-22; 21-31 Dec daily 12-22 (24 Dec 12-16, 25 Dec 15-21, 31 Dec 12-16); January-February Wed-Fri 17-22, Sat 12-22, Sun 12-20. Holiday Market Thu 10 Dec 16-22. Curling lanes on Superior. | verified | S53 |
| Holiday fortnight (21 Dec-1 Jan): office foot traffic x0.6; Square evenings x1.5 while the rink is open. | approximate | - |

## 6. Game and event days, December 2026 to April 2027

The json list has **71 rows**: 29 Cavaliers, 24 Monsters, 3 Browns, 1 Guardians, 1 concert, 6 theatre runs and
1 single show, the WinterLand season, the Holiday Market, the MAC tournament, the St Patrick's Day parade and 2
convention-centre shows.

**December 2026**

| Date | Start | Event | Venue | Crowd | Label |
| --- | --- | --- | --- | --- | --- |
| Sun 6 Dec | 13:00 | Browns vs Bengals | Huntington Bank Field | about 65,000 | verified time (S63); crowd approximate |
| Sun 6 Dec | 18:00 | Cavaliers vs Orlando | Rocket Arena | about 19,400 | verified (S60) |
| Thu 10 Dec | 16:00-22:00 | WinterLand Holiday Market | Public Square | about 4,000 | verified hours (S53); crowd approximate |
| Fri 11 Dec | 19:00 | Monsters vs Laval | Rocket Arena | about 11,000 | verified (S62); crowd approximate |
| Sat 12 Dec | 13:00 | Monsters vs Laval | Rocket Arena | about 11,000 | verified |
| Sat 12 Dec | 20:00 | Cavaliers vs Golden State | Rocket Arena | about 19,400 | verified |
| Sun 13 Dec | 13:00 | Browns vs Falcons | Huntington Bank Field | about 65,000 | verified |
| Tue 15 Dec | 20:00 | Cavaliers vs San Antonio | Rocket Arena | about 19,400 | verified |
| Fri 18, Sat 19 Dec | 19:00 | Monsters vs Syracuse | Rocket Arena | about 11,000 | verified |
| Sun 20 Dec | 18:00 | Cavaliers vs Utah | Rocket Arena | about 19,400 | verified |
| Mon 21 Dec | 19:00 | Cavaliers vs New York | Rocket Arena | about 19,400 | verified |
| Tue 22 Dec | 15:00 | Trans-Siberian Orchestra | Rocket Arena | about 15,000 | verified time (S61); crowd approximate |
| Sun 27 Dec | 18:00 | Cavaliers vs Washington | Rocket Arena | about 19,400 | verified |
| Mon 28, Tue 29 Dec | 18:30 | Monsters vs Charlotte | Rocket Arena | about 7,500 | verified |
| Thu 31 Dec | 15:00 | Cavaliers vs LA Clippers | Rocket Arena | about 19,400 | verified |
| 5-27 Dec | not captured | Playhouse Square: Wicked (9 Dec-3 Jan), The Nutcracker (11-20 Dec), A Christmas Carol (5-20 Dec), Annie (5-27 Dec), A Motown Christmas (5-13 Dec) | Playhouse Square | 500-3,000 a show | verified run dates (S65); times and crowds approximate |

**January to April 2027** (all in the json): Browns vs Colts Sun 3 Jan 13:00 (last home game; the NFL can move
late-season times); Cavaliers 22 more home games from 5 Jan to 11 Apr; Monsters 18 more from 6 Jan to 10 Apr;
Mamma Mia! 5-24 Jan; Today's Bride 30-31 Jan and Fan Expo 12-14 Mar at the convention centre (approximate,
third-party listings); MAC tournament 10-13 Mar (women's dates official, men's approximate); **St Patrick's Day
parade Wed 17 Mar, 13:04**, new route from E 17th & Euclid via E 14th, Prospect, Ontario, round Public Square,
Superior, E 6th to Rockwell (verified, S67); **Guardians home opener Thu 1 Apr vs Yankees, time not published**
(S64). The 11 Apr Cavaliers game is marked neutral-site by ESPN but home by the team's release: venue to re-check.

**How streets fill and clear**

| Finding | Label | Source |
| --- | --- | --- |
| Arena doors open 75 min before the start Mon-Thu and 90 min Fri-Sun. | approximate (search summary, undated guide) | S69 |
| On Browns days the Waterfront Line starts 3.5 hours before a 13:00 kick-off and runs to 18:15. | verified | S11 |
| Arena nights: streets build from about 2 hours before, peak 45 to 10 min before, empty within about an hour after the end; East 4th is busy from 3 hours before and again after. Main approaches: Huron, Ontario, E 6th, East 4th / Prospect, the indoor walkway from Tower City. | approximate | - |
| Browns days: build from about 4 hours before (tail-gating in the Municipal Lot), peak 60 to 15 min before, about an hour of heavy outflow after the final whistle along W 3rd, E 9th and the Mall. | approximate | - |
| Theatre nights: build one hour before curtain, out in 20 min after the end, on Euclid E 13th-E 17th. | approximate | - |
| Stadium gate and Municipal Lot opening times. | no reference | - |

## What could not be confirmed

- This season's (2026-27) notice of the hours Superior is closed through Public Square for WinterLand.
- Waterfront Line dates after 3 Jan 2027; whether regular service returns.
- Length and exact livery of the new Siemens cars; the Red Line car length; cars per train on Blue/Green.
- Whether the older HealthLine buses still run; the 2026 mix of standard bus types and liveries.
- End date of the NineTwelve route; state of X61, SARTA 4, PARTA 100; Greyhound and X60 only from search summaries.
- Whether the E 9th & Euclid work, the Huron/Ontario lane restrictions and the Superior Midway are finished;
  when the I-77 exit and the E 22nd St bridge reopen; any Shoreway works before 2027.
- Any hourly or per-street pedestrian count: all hourly multipliers are judgement.
- Guardians 2027 game times; Browns gate and lot opening times; Playhouse Square performance times, per-theatre
  seat counts and the listing after January; Monsters attendance figures.
- The convention centre's own calendar (did not load); a "Cleveland Boat Show 17-18 Dec 2026" seen on one
  aggregator looked wrong and is left out; Cleveland International Film Festival 2027 dates.
- NBA and AHL play-off dates (not set until April).
