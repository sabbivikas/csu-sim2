# Downtown Cleveland: street-level shops, restaurants and bars as of 5 December 2026

Researched and viewed on 2026-12-05. Data file: `data/downtown/shops.json` (79 records, each with a door
position, a status, the evidence for it, hours, and what the front and the window show). Reference photos:
`private/downtown/photos/shops/` (git-ignored, 63 files, listed at the end).

Scope: (a) Euclid Avenue from Public Square to East 12th Street, both sides; (b) East 4th Street between
Euclid and Prospect; (c) Prospect Avenue from Ontario Street to East 9th Street; (d) the buildings that face
Public Square.

## How to read the labels

- **Status**: `open`, `closed` (business gone, signs may remain), `vacant` (empty unit), `not_open_yet`
  (a building site: one record, The Dugout) or `unknown` (no dated source of 2025-2026).
- **verified**: a named, dated source or a dated photo that I opened. **approximate**: my judgement (source
  older than 2025, read only as a search summary, or inferred). **no reference**: nothing found; any
  description is a suggestion for the builder.
- Names are plain text. No logos were copied. Chef-named places keep the business name only. No Google
  Street View or Google Maps imagery was opened; three news images credited to Google were skipped.

## Counts

| Street | open | closed | vacant | not open yet | unknown | total |
|---|---|---|---|---|---|---|
| Euclid Avenue | 30 | 2 | 4 | 0 | 2 | 38 |
| East 4th Street | 12 | 1 | 0 | 1 | 0 | 14 |
| Prospect Avenue | 12 | 0 | 1 | 0 | 1 | 14 |
| Public Square | 11 | 0 | 1 | 0 | 1 | 13 |
| **All** | 65 | 3 | 6 | 1 | 4 | 79 |

Status labels: 48 verified, 30 approximate, 1 no reference. Fronts with a photo that was opened: 27 of 79. Windows
(interiors) with a photo that was opened: 10.

The brief asked for 50 to 70 businesses. The file has 79 records because closed, vacant and unknown fronts
are records too (15 of them); 65 are open businesses. Twelve more empty fronts with weaker evidence are listed
only under `empty_fronts`, and 24 OpenStreetMap points that should be renamed or hidden are under
`pois_corrections`.

## Positions

World metres: x = (lon + 81.6752) * 83370.53224677072, z = -(lat - 41.5025) * 110574.

- The brief gave "Euclid at East 9th about (-1200, 300)". The map data does not agree: in
  `private/downtown/osm.json` Euclid meets East 4th at about (-1260, 318), East 6th at about (-1171, 287),
  East 9th at about (-960, 250) and East 12th at about (-775, 215). Prospect meets East 4th at about
  (-1229, 464), Huron at about (-910, 395) and East 9th at about (-870, 386). `data/downtown/pois.json` has no points east of x = -1093
  in this band, so the blocks from East 6th to East 12th were placed from the raw OSM file.
- Each door starts from an OSM node or building (named in `pos_source`) or from the address along the block,
  and is then pushed out from the street centre line to the first OSM building wall (`pos_method`). East 4th
  doors use the game frame of the street instead: centre (-1259.75, 318.2), direction (0.2026, 0.9793),
  building lines 6.4 m either side.
- Street numbers: on Euclid and Prospect odd numbers are on the north side and even on the south; on East 4th
  even is west and odd is east.
- All positions are good to a few metres at best. The order of the three units at 668 Euclid, the door of
  Hotel Cleveland and the spot of The Dugout are guesses and say so.

## Euclid Avenue, Public Square to East 12th Street

South side first (west to east), then north side (west to east). The Corner Alley and CLE Clothing Co. are
on the corners of East 4th and belong to the East 4th district directory.

| Name | Kind | Address (side) | Door x, z | Status | Evidence in brief | Hours | Front / window reference |
|---|---|---|---|---|---|---|---|
| Tri-C Hospitality Management Center | school | 180 Euclid Avenue (May Company building) (south) | -1411, 354 | open (approximate) | Photo of the 184 Euclid entrance shows the college lettering on the windows to the right of the door (2025-08) | not found | front: verified `shops/nafnaf_site_2025-08_scene.jpg`; window: no reference |
| Naf Naf Middle Eastern Grill | restaurant | 184 Euclid Avenue (May Company building; the owner also gives 200 Euclid) (south) | -1401, 349 | open (verified) | Opened "this week" in the former Taco Bell Cantina unit of the May Company building (2026-07-27); Announced for the May Company building (2025-08-29) | not found | front: approximate `shops/nafnaf_site_2025-08_scene.jpg`; window: no reference |
| Museum of Illusions | venue | 186 Euclid Avenue, Suite 130 (May Company building) (south) | -1390, 344 | open (verified) | Own site: address, newest visitor review dated 27 Nov 2026, footer 2022-2026, Christmas gift card offer (2026-11-27) | not found | front: no reference; window: no reference |
| Chipotle Mexican Grill | restaurant | 224 Euclid Avenue (south) | -1374, 338 | open (verified) | Chain locator page for this address with opening hours (undated page, live on 2026-12-05) | Daily 10:45-22:00 | front: no reference; window: approximate |
| Beyond Juicery + Eatery | cafe | 226 Euclid Avenue (south) | -1364, 337 | **unknown** (approximate) | Listings conflict: one says permanently closed, another shows it open; no dated notice found (undated listings) | Mon-Fri 08:00-18:00, Sat-Sun 10:00-17:00 (OSM; not confirmed) | front: no reference; window: no reference |
| Vacant restaurant unit (former D.P. Dough) | vacant_unit | 230 Euclid Avenue (south) | -1356, 336 | **vacant** (approximate) | 1,400 sq ft first-floor "former restaurant" available immediately; the former tenant is not named (2026-10-22) | not found | front: no reference; window: approximate |
| Otani Noodle | restaurant | 234 Euclid Avenue (south) | -1350, 334 | **unknown** (approximate) | Undated directory and delivery listings show it trading; no 2025-2026 dated source (undated listings) | Mon-Fri 11:00-21:00, Sat-Sun 12:00-21:00 (OSM and listings) | front: no reference; window: no reference |
| House of Blues Cleveland (music hall entrance) | venue | 308 Euclid Avenue (south) | -1297, 325 | open (verified) | Listed in the East 4th district directory (15 tenants) (undated page, live on 2026-12-05); District home page lists December 2026 events here (holiday bar in the Foundation Room, Thu-Sat from 18:00) (2026-12) | not found | front: verified `shops/c_euclid_2021-06-06_51240085428.jpg`; window: no reference |
| Cleveland Visitors Center | shop | 334 Euclid Avenue (south) | -1283, 322 | open (verified) | Official page: address and hours (undated page, live on 2026-12-05) | Tue-Sat 10:00-17:00; closed Sun-Mon | front: no reference; window: no reference |
| CLE Clothing Co. | shop | 342 Euclid Avenue, west corner of East 4th Street (south) | -1270, 320 | open (verified) | Listed in the East 4th district directory (15 tenants) (undated page, live on 2026-12-05) | not found | front: verified `shops/c_euclid_e4th_2024-04-18.jpg`; window: no reference |
| The Corner Alley | venue | 402 Euclid Avenue, east corner of East 4th Street (south) | -1244, 316 | open (verified) | Listed in the East 4th district directory (15 tenants) (undated page, live on 2026-12-05); District home page lists an event here on 13 Dec 2026 and names it in the 4 Dec 2026 crawl (2026-12) | Sun-Thu 11:30-24:00, Fri-Sat 11:30-01:00 | front: verified `east_4th/c10.jpg`; window: approximate |
| 5th Street Arcades (Euclid entrance) | venue | 530 Euclid Avenue (south) | -1171, 302 | open (verified) | Own directory lists 25 tenants; mall hours published (undated page, live on 2026-12-05) | Mon-Fri 06:30-19:30, Sat 07:00-19:30, Sun 07:00-17:30 | front: no reference; window: approximate |
| Best Steak and Gyros | restaurant | 512 Euclid Avenue (5th Street Arcades, Suite 38) (south) | -1186, 305 | open (verified) | Arcade store page with hours (undated page, live on 2026-12-05); Opened in the former Yum Yum's space at 512 Euclid (2024-03-26) | Mon-Sat 08:00-22:00; closed Sun | front: no reference; window: approximate |
| Rocket Fizz | shop | 530 Euclid Avenue (5th Street Arcades, Suite 22B) (south) | -1176, 303 | open (verified) | Arcade store page with hours (undated page, live on 2026-12-05) | Mon-Thu 09:00-22:00, Sun 11:00-18:00 (Fri-Sat not captured) | front: no reference; window: no reference |
| Lionheart Coffee | cafe | 530 Euclid Avenue (5th Street Arcades, Suite 21) (south) | -1166, 301 | open (verified) | Arcade store page; keeps the mall hours (undated page, live on 2026-12-05) | Mon-Fri 06:30-19:30, Sat 07:00-19:30, Sun 07:00-17:30 (mall hours) | front: no reference; window: no reference |
| Downtown Cleveland, Inc. office | office | 668 Euclid Avenue, Suite 101 (The Residences at 668) (south) | -1110, 291 | open (verified) | The district organisation moved to the street level of 668 Euclid (undated blog post); Site footer gives 668 Euclid, Suite 101; directory posts dated to Nov 2026 (2026-11) | not found | front: verified `shops/dci_668_euclid_front.webp`; window: approximate |
| Vacant bar and restaurant unit (former House of Creole) | vacant_unit | 668 Euclid Avenue (south) | -1088, 287 | **vacant** (verified) | 3,995 sq ft former bar and restaurant at ground level with a large patio, available immediately (2026-11-27); House of Creole to leave Euclid on 28 Feb 2026 for the former Buffalo Wild Wings on Prospect (2026-02-10) | not found | front: no reference; window: no reference |
| CVS Pharmacy | pharmacy | 840 Euclid Avenue (south) | -987, 269 | open (approximate) | Chain store page for store 4305 (read through a search summary) (undated page) | Daily 07:00-22:00 (OSM and search summary) | front: no reference; window: approximate |
| Citizens (bank branch) | bank | 2000 East 9th Street (Schofield Building), Euclid side (south) | -972, 266 | open (approximate) | Bank locator page for the "East 9th Street" branch (undated page) | Mon-Fri 09:00-16:00 | front: no reference; window: no reference |
| Betts | restaurant | 2000 East 9th Street (Kimpton Schofield Hotel), south-west corner of Euclid and East 9th (south) | -967, 270 | open (approximate) | Hotel page lists the restaurant with hours (undated page); Booking-site review dated September 2026 (2026-09) | Mon-Thu 07:00-22:00, Fri 07:00-23:00, Sat 08:00-23:00, Sun 08:00-21:00 | front: verified `shops/betts_exterior_2020-08.jpg`; window: approximate |
| Kimpton Schofield Hotel | hotel | 2000 East 9th Street (south) | -957, 284 | open (approximate) | Hotel listings with offers bookable to March 2027 (2026) | 24 hours | front: no reference; window: no reference |
| Rotunda of the old bank (former Heinen's grocery) | vacant_unit | 900 Euclid Avenue, south-east corner of East 9th Street (south) | -914, 255 | **vacant** (verified) | The grocery closed for good on Friday 31 July 2026 (2026-07-31); Closure announced (2026-06-26) | not found | front: verified `shops/c_cleveland_trust_2023-04-30.jpg`; window: approximate |
| Metropolitan at The 9 (hotel; The Centro, Ledger Bar, Vault) | hotel | 2017 East 9th Street (south) | -904, 306 | open (approximate) | Hotel pages for the bars (read through search summaries) (undated pages); Hotel dining page: steakhouse The Centro, Ledger Bar, Vault; rooftop lounge is seasonal (2026) | Hotel 24 hours. The Centro Mon-Thu 06:30-22:00, Fri 06:30-23:00, Sat 07:00-23:00, Sun 07:00-22:00. Ledger Bar Sun-Thu 17:00-24:00, Fri-Sat 17:00-02:00. Vault Fri-Sat 17:00-02:00. | front: no reference; window: no reference |
| Men's Designer Outlet | shop | 1104 Euclid Avenue (south) | -839, 242 | open (approximate) | Listing "updated November 2026"; also on the district's Euclid Avenue retail page (2026-11) | Mon-Fri 13:00-18:00 (listing) | front: no reference; window: no reference |
| Ebreeq Coffee House | cafe | 200 Public Square, Euclid Avenue side (north) | -1392, 311 | open (approximate) | Yemeni coffee house opened in May 2025 on the Euclid side of 200 Public Square (2025-07-31) | not found | front: verified `shops/ebreeq_2025.jpg`; window: verified `shops/ebreeq_2025.jpg` |
| Huntington Bank (branch) | bank | 200 Public Square, Euclid Avenue side (north) | -1371, 307 | open (approximate) | Third-party branch listings give 200 Public Square, weekdays from 09:00; the bank's own page was not opened (undated listings) | Mon-Fri from 09:00 (listing) | front: no reference; window: no reference |
| Flight Social | restaurant | 347 Euclid Avenue (south end of The Arcade) (north) | -1285, 292 | open (verified) | Own site lists events for 9, 10 and 11 December 2026 and hours (2026-12); Opened in the former Chocolate Bar space; seats 100 (2024-10-09) | Tue-Thu 11:00-22:00, Fri-Sat 11:00-24:00, Sun 10:00-17:00, Mon closed (the page also says Sun 12:00-19:00) | front: approximate `shops/c_euclid_e4th_2024-04-18.jpg`; window: verified `shops/flight_social_2024-10_1.jpg` |
| The Arcade (Euclid entrance; hotel and shops inside) | venue | 401 Euclid Avenue (north) | -1271, 290 | open (verified) | Own retail list: a spa, an insurance agent, the county soldiers and sailors office, a post office, The Library Shop, a chiropractor, a lash and brow school; the hotel restaurant is "1890 Restaurant & Lounge" (undated page, live on 2026-12-05); An ice cream shop (Pammy's) opened at 401 Euclid (2025-03-07) | not found | front: no reference; window: approximate |
| Dollar Bank Financial Solutions Center | bank | 515 Euclid Avenue (The Beacon), westernmost unit, next to The Arcade (north) | -1224, 280 | open (approximate) | New branch to open to customers on 5 Jan 2026 in the westernmost ground-floor unit of The Beacon; teller counters, offices, coffee bar, lounge, outdoor cash machine (2025-10-03); Plans filed for the branch (2025-07-31) | not found | front: no reference; window: approximate |
| Balance Pan-Asian Grille | restaurant | 515 Euclid Avenue (The Beacon) (north) | -1206, 277 | open (approximate) | Named as the existing neighbour of the new bank unit (2025-10-03) | Mon-Fri 11:00-20:00 (OSM) | front: no reference; window: no reference |
| Potbelly | restaurant | 515 Euclid Avenue (The Beacon), near East 6th Street (north) | -1190, 274 | open (approximate) | Named as a ground-floor tenant of The Beacon (2025-10-03); Delivery listing "6th and Euclid" live in 2026 (2026) | not found | front: no reference; window: approximate |
| Shake Shack | restaurant | 1965 East 6th Street (The Garfield, corner of Euclid) (north) | -1164, 270 | open (approximate) | Chain location page (read through a search summary; page blocked) (undated page); Listing "updated September 2026" (2026-09) | Daily 10:00-23:00 (OSM says 10:30-22:30) | front: no reference; window: approximate |
| Marble Room Steaks & Raw Bar | restaurant | 623 Euclid Avenue (north) | -1144, 267 | open (verified) | Own site: footer 2026, New Year's Eve 2026 page, hours (2026) | Mon-Thu 16:30-22:30, Fri-Sat 16:00-23:30, Sun closed | front: approximate `shops/dci_668_euclid_front.webp`; window: verified `shops/marble_room_hero_2026-02.jpg` |
| Former Holiday Inn Express (being rebuilt as an AC Hotel) | hotel | 629 Euclid Avenue (old National City Bank building) (north) | -1127, 264 | **closed** (verified) | The hotel will close in January 2026 for conversion (2025-11-17); Closed; interior demolition under way; work expected to take 18 months (2026-04-10) | not found | front: approximate; window: approximate |
| Robeks (closed juice bar) | cafe | 629 Euclid Avenue (north) | -1118, 263 | **closed** (approximate) | Listings marked closed, "updated January 2026"; no closure date found (2026-01) | not found | front: no reference; window: no reference |
| 925 Euclid, "The Centennial" (empty bank and office building) | vacant_unit | 925 Euclid Avenue, north-east corner of East 9th Street (north) | -902, 223 | **vacant** (verified) | Building is vacant, without dependable heat, one working lift (2026-09-02); NEOtrans 7 Nov 2026: foreclosure auction on hold until at least 17 Dec 2026 (2026-11-07) | not found | front: approximate; window: approximate |
| Five Iron Golf | venue | 1101 Euclid Avenue (Euclid Grand) (north) | -845, 212 | open (approximate) | Opened 26 July 2023; fills four of the five storefronts; 15 simulator bays, bar and kitchen (2023-07); A student event was held there on 27 Feb 2026 (2026-02-27) | Mon-Thu 06:00-23:00, Fri 06:00-01:00, Sat 08:00-01:00, Sun 08:00-23:00 | front: verified `shops/five_iron_2023-07_scene.jpg`; window: approximate |
| The Brass Moon | cafe | 1127 Euclid Avenue (The Statler), at East 12th Street (north) | -802, 206 | open (verified) | The espresso bar formerly called Copper Moon is now The Brass Moon (2025-12-01) | Mon-Fri 07:30-16:00, Sat-Sun 09:00-15:00 (OSM) | front: verified `shops/brass_moon_front_2025-11.jpg`; window: verified `shops/brass_moon_front_2025-11.jpg` |

Not given a record on Euclid (see `empty_fronts` and `pois_corrections` in the data file):

- 668 to 776 Euclid, south side: nothing confirmed between the two; Skyline 776 has a restaurant shell for lease
  (undated listing). A dog day-care opened at 784 Euclid (district blog, 7 Mar 2025); its front was not placed.
- 850 Euclid (City Club Building): ground floor not confirmed. A nightclub point in OSM here was not confirmed.
- 1010 and 1020 Euclid: no street-level business confirmed; shop space at 1020-1030 is listed for lease.
- 1118 Euclid (The Athlon) and 1127 Euclid (The Statler): empty shop units for lease beside The Brass Moon.
- North side between 629 Euclid and East 9th: only the bank plaza at 1900 East 9th; its branch is unconfirmed.
- Just east of East 12th (outside the brief): the Union Club at 1211 (private), a diner at 1228 that is still
  listed as open by its own site and by the theatre district guide, and a hotel at 1260 with a lobby restaurant.

## East 4th Street, Euclid to Prospect

Re-check of the tenant table in `research/downtown-2026-12-04-east_4th.md`. The district directory
(east4thstreet.com/directory, live today) still lists the same 15 names: Blue Agave, Butcher and the Brewer,
CLE Clothing Co., Cordelia, Flannery's Pub, Good Pizza, Hilarities, House of Blues Restaurant and Bar,
Jolene's Honky Tonk, Mabel's BBQ, Pickwick & Frolic, Saigon, Society Lounge, The Corner Alley, Wonder Bar.
Nothing on the block changed since yesterday's note. New today: official hours for nine of them, the state
of The Dugout site, and six more photos of Jolene's. West side first (north to south), then east side.

| Name | Kind | Address (side) | Door x, z | Status | Evidence in brief | Hours | Front / window reference |
|---|---|---|---|---|---|---|---|
| House of Blues Restaurant & Bar | restaurant | 308 Euclid Avenue, East 4th Street front (west) | -1256, 368 | open (verified) | Listed in the East 4th district directory (15 tenants) (undated page, live on 2026-12-05); December 2026 events listed (2026-12) | not found | front: verified `east_4th/c01.jpg`; window: no reference |
| Jolene's Honky Tonk | bar | 2038 East 4th Street (west) | -1254, 377 | open (verified) | Listed in the East 4th district directory (15 tenants) (undated page, live on 2026-12-05); Own site: hours; rooms named Last Rodeo Room, Main Bar, Gateway Rooftop; a rooftop Christmas bar this season (2026-12) | Mon-Thu 16:00-24:00, Fri 16:00-02:00, Sat 12:00-02:00, Sun 12:00-24:00 | front: verified `shops/jolenes_2025-05_0455.jpg`; window: verified `shops/jolenes_2025-05_0450.jpg` |
| Wonder Bar | bar | 2044 East 4th Street (west) | -1252, 385 | open (verified) | Listed in the East 4th district directory (15 tenants) (undated page, live on 2026-12-05); Own site: doors open 17:30 Tuesday to Saturday (undated page, live on 2026-12-05) | Tue-Sat from 17:30 | front: verified `east_4th/c01.jpg`; window: no reference |
| Mabel's BBQ | restaurant | 2050 East 4th Street (west) | -1251, 394 | open (verified) | Listed in the East 4th district directory (15 tenants) (undated page, live on 2026-12-05) | Tue-Thu 11:30-21:00, Fri-Sat 11:30-22:00, Mon closed (OSM and listings; Sunday not confirmed) | front: no reference; window: no reference |
| Cordelia | restaurant | 2058 East 4th Street (west) | -1248, 409 | open (verified) | Listed in the East 4th district directory (15 tenants) (undated page, live on 2026-12-05); Own site with hours (undated page, live on 2026-12-05) | Tue-Sat 16:00-22:00, Sun 11:00-15:00, Mon closed | front: verified `east_4th/news_cordelia_front_2022.jpg`; window: verified `east_4th/interior_cordelia_4.jpg` |
| The Dugout (outdoor bar, ice cream stand and pocket park) | bar | East 4th Street, west side, on the old valet area just north of Prospect (west) | -1244, 427 | **not_open_yet** (approximate) | NEOtrans 10 Aug 2026: under construction (2026-08-10); Fox 8, 13 Oct 2026: about six weeks of work left; the outdoor drinking area realistically spring 2027 (2026-10-13) | not found | front: verified `shops/dugout_site_2026-08_neotrans.jpg`; window: no reference |
| Flannery's Pub | bar | 323 Prospect Avenue East, west corner of East 4th Street (west) | -1240, 444 | open (verified) | Listed in the East 4th district directory (15 tenants) (undated page, live on 2026-12-05); Named on the district home page (the Prospect barricade is "by Goma and Flannery's") (2026-12) | not found | front: verified `east_4th/c06.jpg`; window: no reference |
| Pickwick & Frolic (with Hilarities 4th Street Theatre) | venue | 2035 East 4th Street (east) | -1245, 356 | open (verified) | Listed in the East 4th district directory (15 tenants) (undated page, live on 2026-12-05); Own site, footer 2026, New Year's Eve 2026 packages; 185-seat dining room, 60-seat main bar, a martini bar on the lower level (Fri-Sat from 18:00), a 360-seat comedy theatre (2026) | not found | front: verified `east_4th/c08.jpg`; window: approximate |
| Butcher and the Brewer | restaurant | 2043 East 4th Street (east) | -1243, 369 | open (verified) | Listed in the East 4th district directory (15 tenants) (undated page, live on 2026-12-05) | Tue-Thu 16:00-22:00, Fri-Sat 16:00-24:00 (OSM; own site shows a broken template) | front: verified `east_4th/c01.jpg`; window: approximate |
| Good Pizza | restaurant | 2057 East 4th Street (east) | -1239, 386 | open (verified) | Listed in the East 4th district directory (15 tenants) (undated page, live on 2026-12-05); Listed among new downtown businesses (2025-03-07) | not found | front: no reference; window: verified `east_4th/news_goodpizza.jpg` |
| Saigon Restaurant & Bar | restaurant | 2061 East 4th Street (east) | -1236, 399 | open (verified) | Listed in the East 4th district directory (15 tenants) (undated page, live on 2026-12-05); Own site with hours (undated page, live on 2026-12-05) | Mon-Fri 11:00-21:00, Sat 17:00-22:00 | front: no reference; window: approximate |
| Society Lounge | bar | 2063 East 4th Street (down the stairs) (east) | -1234, 409 | open (verified) | Listed in the East 4th district directory (15 tenants) (undated page, live on 2026-12-05); Own site: hours; a Christmas pop-up runs 12 Nov to 30 Dec (2026-11) | Tue-Thu 17:00-24:00, Fri-Sat 17:00-01:00 | front: approximate; window: approximate |
| Blue Agave | restaurant | 2071 East 4th Street (east) | -1232, 420 | open (verified) | Listed in the East 4th district directory (15 tenants) (undated page, live on 2026-12-05); Own site, footer 2026; no hours shown (2026) | not found | front: no reference; window: no reference |
| Former Goma (Casa Nostra to open here) | restaurant | 2079 East 4th Street, east corner of Prospect (east) | -1229, 436 | **closed** (verified) | Cleveland Magazine, 19 Aug 2026: the Japanese restaurant has closed (URL in the research file) (2026-08-19); The replacement Italian restaurant "expects to open ... mid-January" (2026-12) | not found | front: no reference; window: no reference |

The Prospect end of the street has been barricaded since 6 April 2026; the district page says there is "no
pedestrian access through DORA Park construction area".

## Prospect Avenue, East 9th Street to Ontario Street

East to west. Prospect has been one-way westbound since June 2025. A temporary valet shelter stands on the
north side at East 3rd, and the roadway at Huron and Prospect carries a painted mural (blue, yellow and orange;
photo `shops/prospect_huron_2026-08_neotrans.jpg`).

| Name | Kind | Address (side) | Door x, z | Status | Evidence in brief | Hours | Front / window reference |
|---|---|---|---|---|---|---|---|
| Southern Tier Brewing Co. (taproom) | bar | 811 Prospect Avenue East, at East 9th Street (north) | -983, 396 | open (verified) | Own site links a "Fall 2026" guide; hours (2026); Cleveland Magazine, 18 Nov 2026: its Christmas bar on the lower level is running (2026-11-18) | Mon-Thu 11:00-22:00, Fri-Sat 11:00-24:00, Sun 11:00-21:00 | front: verified `shops/southern_tier_exterior.webp`; window: verified `shops/southern_tier_xmas_bar_2026-11.jpg` |
| Vacant restaurant (former Winking Lizard) | vacant_unit | 811 Huron Road East / 800-820 Prospect Avenue East, the wedge at East 9th Street (south) | -936, 413 | **vacant** (verified) | Fox 8, 22 Jul 2026 and Crain's, 21 Jul 2026: the planned pint house was cancelled; empty since 2021 (2026-07-22) | not found | front: no reference; window: no reference |
| City Tap Cleveland | bar | 748 Prospect Avenue East (south) | -999, 426 | open (verified) | Beer check-in site shows visits on 1, 2 and 4 Dec 2026 (2026-12-04) | Mon-Fri 16:00-02:30, Sat-Sun 11:00-02:30 (listing) | front: no reference; window: approximate |
| House of Creole | restaurant | 724 Prospect Avenue East (former Buffalo Wild Wings) (south) | -1025, 432 | open (verified) | Moves to the former Buffalo Wild Wings; Euclid site closes 28 Feb, reopening here 5 Mar (2026-02-10); Crain's, 5 Mar 2026: moved to the Prospect location; a booking-site review dated 14 May 2026 (2026-05-14) | Mon-Thu 15:00-22:00, Fri 15:00-23:00, Sat 11:00-23:00, Sun 11:00-22:00 (third-party) | front: no reference; window: approximate |
| Zanzibar Soul Fusion | restaurant | 627 Prospect Avenue East (north) | -1092, 421 | **unknown** (approximate) | Only a listing "updated July 2026" with hours; no closure news; own site blocked (2026-07) | Daily 11:00-22:00 (listing) | front: no reference; window: no reference |
| Mr. Albert's Men's World | shop | 618 Prospect Avenue East (south) | -1108, 450 | open (approximate) | Live entry in the district's Gateway directory; listing "updated December 2026" (2026-12) | not found | front: no reference; window: no reference |
| Slice Shop (Geraci's Slice Shop) | restaurant | 603 Prospect Avenue East, at East 6th Street (5th Street Arcades) (north) | -1132, 428 | open (verified) | Cleveland Magazine, 18 Nov 2026: the "retro pizza shop" is running a tiki-themed Christmas bar (2026-11-18); Last stop of the 4 Dec 2026 crawl ("The Slice Shop") (2026-12-04) | not found | front: verified `shops/slice_shop_2023-05_1.jpg`; window: verified `shops/slice_shop_2023-05_3.jpg` |
| Residence Inn Cleveland Downtown (with Bar 527) | hotel | 527 Prospect Avenue East (north) | -1146, 432 | open (approximate) | Hotel chain pages read through a search summary (undated pages) | Hotel 24 hours; bar daily 17:00-23:00 | front: no reference; window: no reference |
| Barrio Gateway | restaurant | 503 Prospect Avenue East (5th Street Arcades, Suite 46) (north) | -1177, 438 | open (verified) | In the arcade directory with hours (undated page, live on 2026-12-05) | Mon-Tue 15:00-24:00, Wed-Thu 11:00-24:00, Fri-Sat 11:00-01:00, Sun 11:00-24:00 | front: no reference; window: no reference |
| RED, the Steakhouse | restaurant | 417 Prospect Avenue East (north) | -1192, 443 | open (verified) | News of February 2026: the suburban branch closed on 28 Feb 2026; the downtown one "will remain open" (2026-02) | Mon-Thu 16:00-21:00, Fri-Sat 16:00-22:00 (booking site) | front: no reference; window: no reference |
| Harry Buffalo | restaurant | 2120 East 4th Street, south of Prospect (west) | -1223, 518 | open (approximate) | Own page live with no closing notice (undated page, live on 2026-12-05); Fox 8, 13 Jan 2026: the downtown branch stays after the suburban one closed (2026-01-13) | Sun-Thu 11:00-24:00, Fri-Sat 11:00-02:00 | front: approximate `shops/harry_buffalo_site.png`; window: no reference |
| Klutch Cannabis | shop | 300 Prospect Avenue East (south) | -1268, 485 | open (approximate) | Dispensary opens 1 Aug 2025 in the 1908 former record shop building (2025-07-31) | Sun-Wed 10:00-22:00, Thu-Sat 10:00-22:45 | front: verified `shops/klutch_300_prospect_2025-07_a.jpg`; window: approximate |
| The Whiskey Bar | bar | 2123 East 2nd Street, just south of Prospect (east) | -1288, 540 | open (approximate) | Cleveland Scene, 19 Nov 2024: opening early December 2024 in the former African restaurant (2024-11-19); Listed among new downtown businesses, 2123 East 2nd Street (2025-03-07) | not found | front: verified `shops/whiskey_bar_2024-11_scene.jpg`; window: approximate |
| Wahlburgers | restaurant | 2105 Ontario Street, at Prospect (south) | -1374, 508 | open (verified) | Listed on the casino's dining page with hours (undated page, live on 2026-12-05) | Mon-Thu 11:00-21:00, Fri-Sat 11:00-22:00, Sun 11:00-20:00 | front: no reference; window: approximate |

Stretches with no shopfronts: the south side from East 4th to East 6th is a fenced surface car park (one open
street-level photo from Mapillary, dated 10 May 2025, shows a black fence with banners and planters); the north
side of the 700 block and 645 Prospect are parking garages; the south side from Ontario to East 2nd is the casino
garage; the north side from Ontario to East 2nd is the back of the May Company building.

## Buildings facing Public Square

Clockwise from the Terminal Tower. The May Company building's tenants are in the Euclid table (Tri-C, Naf Naf,
Museum of Illusions); so are the Euclid-side tenants of 200 Public Square (the coffee house and the bank).

| Name | Kind | Address (side) | Door x, z | Status | Evidence in brief | Hours | Front / window reference |
|---|---|---|---|---|---|---|---|
| Tower City Center (Public Square entrance under the Terminal Tower) | venue | 50 Public Square (mall address 230 West Huron Road) (south-west) | -1555, 440 | open (verified) | Mall hours (undated page, live on 2026-12-05); Current tenant list (undated page, live on 2026-12-05) | Mon-Sat 11:00-19:00, Sun 12:00-17:00 | front: verified `shops/c_towercity_2022-02-18_51913308757.jpg`; window: approximate |
| JACK Cleveland Casino | venue | 100 Public Square (former Higbee department store) (south) | -1512, 416 | open (verified) | Own site, footer 2026 (2026); Dining page: a holiday pop-up bar Thu-Sat, a buffet Thu-Sun from 11:00, a coffee shop, a burger bar, a sandwich counter (undated page, live on 2026-12-05) | Casino hours not on the page (it has traded round the clock). Coffee shop Sun-Thu 07:00-21:00, Fri-Sat 07:00-23:00; burger bar Sun-Thu 11:00-03:00, Fri-Sat 11:00-04:00. | front: verified `shops/c_towercity_facade_2022-08-26.png`; window: no reference |
| Hotel Cleveland, Autograph Collection | hotel | 24 Public Square (west) | -1600, 395 | open (verified) | Hotel dining page live with hours (undated page, live on 2026-12-05); Leasing listing: Suite 102, a 1,195 sq ft former coffee shop, on the market since 11 Mar 2026 (2026-03-11) | 24 hours | front: approximate `shops/c_towercity_facade_2022-08-26.png`; window: no reference |
| Maker (hotel restaurant and lounge) | restaurant | 24 Public Square (Hotel Cleveland) (west) | -1589, 412 | open (verified) | Listed with hours (undated page, live on 2026-12-05) | Daily 06:30-24:00 | front: no reference; window: no reference |
| Sherwin-Williams headquarters (entrance pavilion) | office | West 3rd Street and West Superior Avenue, west side of Public Square (west) | -1674, 327 | open (verified) | Staff are "settling into" the new tower; the pavilion fronts Public Square; a credit union will take part of the garage shop unit on West 3rd (2026-03-27) | not found | front: verified `shops/sherwin_hq_from_public_square_2026-03.jpg`; window: no reference |
| Fahrenheit | restaurant | 55 Public Square, Suite 150 (north-west) | -1703, 282 | open (verified) | Own site (read through a search summary): gift-card offer 27 Nov to 25 Dec 2026; hours (2026-11-27) | Dinner Sun 16:00-21:00, Mon-Thu 16:00-22:00, Fri-Sat 16:00-02:00; lunch Mon-Fri 11:30-14:30 | front: approximate `shops/c_55ps_2024-06-22.jpg`; window: no reference |
| Society for Savings Building (no street-level business confirmed) | office | 127 Public Square (part of Key Center) (north) | -1566, 209 | **unknown** (no reference) | Nothing found on a street-level tenant in 2025-2026 (none) | not found | front: approximate; window: approximate |
| KeyBank (branch in Key Tower) | bank | 127 Public Square (north) | -1544, 192 | open (approximate) | Bank's branch page read through a search summary (undated page) | Mon-Fri 09:00-16:30 | front: no reference; window: no reference |
| Cleveland Marriott Downtown at Key Tower (Il Venetian restaurant) | hotel | 1360 West Mall Drive (north) | -1590, 122 | open (verified) | Hotel dining page live: Italian restaurant, lobby lounge, pantry shop, sushi counter at lunch (undated page, live on 2026-12-05) | Hotel 24 hours. Il Venetian Mon-Thu 11:30-14:30 and 17:00-22:00, Fri to 23:00, Sat 17:00-23:00, Sun closed. Pantry daily 07:00-23:00. | front: no reference; window: no reference |
| Vacant restaurant (former steakhouse in 200 Public Square) | vacant_unit | 200 Public Square, corner of the square and Superior Avenue (east) | -1435, 267 | **vacant** (approximate) | Leasing brochure: 12,272 sq ft restaurant on several levels, with floor plan and photos (2025-05); Listing still turns up in 2026 searches (page blocked) (2026) | not found | front: approximate `shops/ps200_restaurant_for_lease_2025-05_goodman.pdf`; window: verified `shops/ps200_restaurant_for_lease_2025-05_goodman.pdf` |
| REBoL (café in the square) | cafe | 101 West Superior Avenue (the pavilion in the south-west quarter of Public Square) (in the square) | -1542, 374 | open (approximate) | whatnow.com, 27 Jun 2026: the company still runs its Public Square café; a tour on 28 Jun 2026 met "at Rebol" (2026-06-27); One undated listing says closed; own site showed only its title (undated) | not found | front: approximate; window: no reference |
| Shah's Halal Food | restaurant | 2013 Ontario Street, unit J (Park Building block) (east) | -1461, 404 | open (approximate) | Opened a few weeks before the article at 2013 Ontario Street (2025-07-28) | not found | front: verified `shops/shahs_halal_2025-07_scene.jpg`; window: no reference |
| Downtown Convenience | shop | 2013 Ontario Street (east) | -1457, 411 | open (approximate) | Its sign is visible next door in the photo of July 2025 (2025-07-28) | 24 hours (OSM; not confirmed) | front: verified `shops/shahs_halal_2025-07_scene.jpg`; window: no reference |

Also on the square, without a record: Old Stone Church (91 Public Square, not a business); 75 Public Square
(space for lease, not researched); the Park Building at 140 Public Square (shop space for lease, April 2026
listing); OSM points for a sandwich chain and a second shop on Ontario Street, two bank branches and a phone
shop near Hotel Cleveland, none confirmed.

## Inside the big buildings (not street fronts)

- **Tower City Center** (directory live today; mall hours Mon-Sat 11:00-19:00, Sun 12:00-17:00): Sushi by Bou
  (in the hotel), Magic Clothier, Echelon Barbershop, MILK + HONEY, a post office, YIHI Japan, Tower Pizza, Turn
  Bar + Kitchen, Susy's Soup & Deli, Morton's The Steakhouse, Mixed Greens, Kelly's Cajun Grill, Gateway
  Newstands, Exclusive Jewelry, Dunkin', Designer Perfumes, Rainbow, Playball, DTLR, A Dollar, 360 Clothing
  Studios, Charleys Philly Steaks, bank cash machines. The indoor park and fountain were removed in early 2026
  for an event space. A bakery left in September 2025.
- **5th Street Arcades** (25 tenants in the directory today): Addys Diner (Suite 10; Mon-Fri 06:30-14:00, Sat
  07:00-14:00, Sun 07:00-12:00), Barrio Gateway, Best Steak and Gyros, Bobby C's Barber Shop, Brass Tack Shoe
  Repair, Coco's Selfie Space, Colonial Coin Stamp & Jewelry, Colossal Cupcakes (Suite 22A; Mon-Thu 09:00-22:00,
  Fri-Sat 09:00-23:00, Sun 09:00-21:00), a headshot studio, DeWitt's Diamond & Gold Exchange, Gems Boutique,
  Geraci's Slice Shop, GoatHill Nation, Indulgence Lash Salon, Intro Boutique, Johnnyville Woods, Kabob House,
  Kernels by Chrissie, Lionheart Coffee, Mike the Hatter, Revy Fair Trade, Rocket Fizz, Sakura, SO TOI, Style
  House Beauty Bar. Which suites have a door on Euclid or on Prospect is only known for those with records.
- **The Arcade** (own retail page): a spa, an insurance agent, the county soldiers and sailors office, a post
  office, The Library Shop, a chiropractor, a lash and brow school, the hotel's "1890 Restaurant & Lounge", and
  an ice cream shop (district blog, 7 Mar 2025).
- **JACK Cleveland Casino** (dining page live today): a holiday pop-up bar (Thu-Sat), Seven Chefs Buffet
  (Thu-Sun from 11:00), a coffee shop, American Burger Bar, STACK'D, and Wahlburgers across Prospect.
- **Key Tower and the Marriott**: Il Venetian, a lobby lounge, a pantry shop, a coffee counter in the tower
  lobby (Mon-Fri 07:00-16:00), a sushi counter at lunch.

## What changed in 2025 and 2026

Closed or emptied:

- **The grocery in the bank rotunda, 900 Euclid**: closed 31 July 2026; the hall is for lease (Oct 2026).
- **Holiday Inn Express, 629 Euclid**: closed January 2026 for conversion to an AC Hotel; no opening date. The
  juice bar in the same building is closed too.
- **925 Euclid ("The Centennial")**: still empty; foreclosure auction on hold to at least 17 Dec 2026.
- **Goma, 2079 East 4th**: closed August 2026. Casa Nostra is to open there in mid-January 2027.
- **House of Creole left 668 Euclid** on 28 Feb 2026; that unit is for lease (listing of 27 Nov 2026).
- **Buffalo Wild Wings, 724 Prospect**: gone early 2026 (now House of Creole).
- **230 Euclid**: a restaurant unit for lease (22 Oct 2026); probably the former D.P. Dough.
- **Former steakhouse in 200 Public Square**: for lease since at least May 2025.
- **Former Winking Lizard wedge at East 9th**: a planned pint house was cancelled in July 2026; still empty.
- **Hotel Cleveland, Suite 102**: a former coffee shop unit, on the market since March 2026.
- Tower City: indoor park removed (early 2026); a bakery left (Sept 2025).

Opened or renamed:

- **Naf Naf Middle Eastern Grill**, 184 Euclid: opened late July 2026 in the former Taco Bell Cantina.
- **House of Creole**, 724 Prospect: March 2026.
- **Dollar Bank Financial Solutions Center**, 515 Euclid: due 5 Jan 2026 (opening not confirmed afterwards).
- **The Brass Moon**, 1127 Euclid: new name of Copper Moon since late 2025.
- **Klutch Cannabis**, 300 Prospect: 1 Aug 2025. **Shah's Halal Food**, 2013 Ontario: July 2025.
- **Ebreeq Coffee House**, 200 Public Square (Euclid side): May 2025.
- **Jolene's Honky Tonk**, 2038 East 4th: June 2025. **Good Pizza**, 2057 East 4th: 22 Jan 2025.
- **Sherwin-Williams headquarters**: staff moving in by March 2026; a glass pavilion on the square, no shop.
- **The Whiskey Bar**, 2123 East 2nd: December 2024. **Flight Social**, 347 Euclid: October 2024.
- Earlier but still worth knowing: Best Steak and Gyros replaced Yum Yum's at 512 Euclid (March 2024); Lionheart
  Coffee replaced Stone Fruit Coffee in the 5th Street Arcades; Five Iron Golf opened at 1101 Euclid (July 2023).

Pending:

- **The Dugout**, a seasonal outdoor bar with an ice cream stand and a pocket park on East 4th: a building site
  in August 2026; in October about six weeks of work were left; the outdoor drinking area is expected in spring
  2027. It was named as a stop on the 4 Dec 2026 crawl, which I could not reconcile with the barricade notice.
- A sports bar in the Electric Building (700 Prospect) and an immersive venue at East 4th and Huron (2027).
- A credit union in the garage shop unit of the Sherwin-Williams site on West 3rd Street.

## Best interior references (candidates for a walk-in interior)

1. **Flight Social, 347 Euclid** (open): six photos of October 2024 (`shops/flight_social_2024-10_1..6.jpg`):
   navy walls and columns, wood floor, a wood-slat bar, a banquette platform, gold globe lamps, a painting of a
   yellow aeroplane. One room, about 100 seats, with a door into the Arcade.
2. **Slice Shop, 603 Prospect** (open): four photos of May 2023 (`shops/slice_shop_2023-05_1..4.jpg`): front
   with striped awnings and sign; wood-panelled room, orange booths, letter-board menu, checker floor. Small and
   simple to build. In December 2026 it is dressed as a tiki bar.
3. **Jolene's Honky Tonk, 2038 East 4th** (open): six photos of May 2025 (`shops/jolenes_2025-05_*.jpg`) plus
   one in the East 4th set: a front lounge behind the windows, then one tall room with a mezzanine, string
   lights and a long bar. A wall painting of a real person and a neon line naming her must not be copied.
4. **Cordelia, 2058 East 4th** (open): four photos already in `photos/east_4th/`; already chosen.

Also usable: the Marble Room hall at 623 Euclid (one wide photo, February 2026); the Southern Tier taproom at
811 Prospect (front photo and one photo of the basement bar, November 2026); the empty restaurant in 200 Public
Square (a leasing brochure with a floor plan and photos, May 2025).

## Could not confirm

- **REBoL in the square**: a June 2026 item says it still runs the café; one undated listing says closed; its own
  site showed only a title. Hours unknown. Marked open, approximate.
- **Dollar Bank at 515 Euclid**: announced for 5 Jan 2026; no source after that date.
- **Beyond Juicery + Eatery (226 Euclid)** and **Otani Noodle (234 Euclid)**: listings only, and they conflict for
  the first. Both `unknown`.
- **Zanzibar (627 Prospect)**, **Mr. Albert's (618 Prospect)**, **Men's Designer Outlet (1104 Euclid)**: listings
  only.
- **Ebreeq, Klutch, Shah's, Downtown Convenience, The Whiskey Bar**: newest source is 2025 (2024-25 for the last).
- **Harry Buffalo**: open on its own page; a 2023 plan to replace it was never confirmed either way.
- **House of Creole at 724 Prospect**: open, but its sign and colours were not seen.
- **Naf Naf**: open, but its own sign was not seen (the storefront photo predates it).
- **Casino hours**; official hours for House of Blues, Mabel's BBQ, Good Pizza, Flannery's, Blue Agave, CLE
  Clothing Co., Museum of Illusions.
- **Which arcade tenants have street doors**, and which of the hotel venues at The 9 has its own door.
- **Society for Savings Building**: no street-level business found.
- **The Arcade's food tenants** named in OSM (two points): not on its own list.
- Pages that refused or failed: Crain's (403), a property listing site (403), the House of Blues site (429), the
  Flannery's site (certificate), the Good Pizza ordering page (403), the House of Creole site (no DNS), the
  towercitycleveland.com address (no DNS; towercitycenter.com works), several chain pages.
- **Mapillary**: used once (the Prospect car park). Its coverage map shows almost nothing on Euclid between Public
  Square and East 9th; Public Square, East 9th and Huron are covered but were not opened.

## Corrections to `data/downtown/pois.json` names

| OSM | Name in the map data | Do | Now | Why |
|---|---|---|---|---|
| n3705181045 | Yum Yum's | rename | Best Steak and Gyros | replaced in 2024 (Cleveland Magazine, 26 Mar 2024; arcade directory today) |
| n9683665917 | Stone Fruit Coffee | rename | Lionheart Coffee | arcade directory today lists Lionheart Coffee in Suite 21 |
| n10162652581 | The Copper Moon | remove | The Brass Moon (n13312513867) | renamed late 2025 (Cleveland Scene, 1 Dec 2025) |
| n3707174633 | Holiday Inn Express | closed | - | closed January 2026 for conversion to another hotel; not open yet |
| n6044676063 | Robek's | closed | - | listings marked closed, January 2026 |
| n3707174634 | City News & Gift | hide | - | nothing found; the building is closed for works |
| n3115230659 | D.P. Dough | vacant | - | unit listed for lease, 22 Oct 2026 |
| n4451146474 | Buffalo Wild Wings | rename | House of Creole (at 724 Prospect) | replaced March 2026 |
| n3743038571 | Read's Jewelry and Loan | hide | - | no longer on Prospect (listings give another address) |
| - | Primo African Cuisine | rename | The Whiskey Bar | replaced December 2024 |
| n3103772359 | The Spread | rename | Seven Chefs Buffet (inside the casino) | casino dining page today |
| n12291205184 | Mamilla | hide | - | not on the Arcade's own retail list |
| n4932738438 | Pizza 216 | hide | - | not confirmed for 2025-2026 |
| n3703230689 | U.S. Bank | hide | - | branch at 200 Public Square not confirmed |
| n5243086323 | Cleveland Clinic Express Care | hide | - | not checked; no dated source |
| n1888369163 | Jake's | hide | - | only OSM; no dated source |
| n3703604504 | Mr. Hero | hide | - | only OSM and undated listings; the chain locator did not confirm it |
| n3023039239 | Dollar Bank (Ontario Street) | hide | - | not confirmed; the bank's new downtown branch is at 515 Euclid |
| n3023039240 | PNC Bank (by Hotel Cleveland) | hide | - | not confirmed |
| n6103814777 | Boost Mobile | hide | - | not confirmed |
| n5286538657 | PNC Bank (1900 East 9th) | hide | - | undated directories only |
| n7195714169 | Captiv8 | hide | - | status and door not confirmed |
| n4112155357 | Hype | hide | - | one directory only; shop space at 1020 Euclid is listed for lease |
| - | A Shop For Men | hide | - | nothing found |

## Sources

All viewed 2026-12-05. Text and photos on news and business sites are their owners' copyright: used for facts,
and photos kept only as private reference. "Search summary" means the page itself refused the fetch or was not
opened and the fact was read from a search result.

| URL | Date of source | Viewed | Licence (photos) | Used for |
|---|---|---|---|---|
| https://i0.wp.com/www.clevescene.com/wp-content/uploads/2025/08/m1a4920.webp-scaled.webp | 2025-08 | 2026-12-05 | copyright of the site; photo kept as private reference | Tri-C Hospitality Management Center |
| https://www.clevescene.com/food-drink/naf-naf-middle-eastern-grill-now-open-in-downtown-cleveland/ | 2026-07-27 | 2026-12-05 | n/a (text) | Naf Naf Middle Eastern Grill |
| https://clevelandmagazine.com/articles/naf-naf-middle-eastern-grill-to-open-in-public-square | 2025-08-29 | 2026-12-05 | n/a (text) | Naf Naf Middle Eastern Grill |
| https://bedrockdetroit.com/property/the-may | undated page | 2026-12-05 | n/a (text) | Naf Naf Middle Eastern Grill |
| https://moicleveland.com/ | 2026-11-27 | 2026-12-05 | n/a (text) | Museum of Illusions |
| https://locations.chipotle.com/oh/cleveland/224-euclid-ave | undated page, live on 2026-12-05 | 2026-12-05 | n/a (text) | Chipotle Mexican Grill |
| https://www.commercialcafe.com/commercial-property/us/oh/cleveland/230-euclid-avenue/ | 2026-10-22 | 2026-12-05 | n/a (text) | Vacant restaurant unit |
| https://www.east4thstreet.com/directory | undated page, live on 2026-12-05 | 2026-12-05 | n/a (text) | House of Blues Cleveland; CLE Clothing Co.; The Corner Alley; House of Blues Restaurant & Bar; Jolene's Honky Tonk; Wonder Bar and others |
| https://www.east4thstreet.com/ | 2026-12 | 2026-12-05 | n/a (text) | House of Blues Cleveland; The Corner Alley; House of Blues Restaurant & Bar; The Dugout; Flannery's Pub; Former Goma and others |
| https://www.thisiscleveland.com/locations/cleveland-visitors-center | undated page, live on 2026-12-05 | 2026-12-05 | n/a (text) | Cleveland Visitors Center |
| https://www.thecorneralley.com/ | undated page, live on 2026-12-05 | 2026-12-05 | n/a (text) | The Corner Alley |
| https://www.5thstreetarcades.com/directory/ | undated page, live on 2026-12-05 | 2026-12-05 | n/a (text) | 5th Street Arcades; Barrio Gateway |
| https://www.5thstreetarcades.com/stores/1019746-best-steak-and-gyros/ | undated page, live on 2026-12-05 | 2026-12-05 | n/a (text) | Best Steak and Gyros |
| https://clevelandmagazine.com/articles/best-steak-and-gyro-opens-in-downtown-cleveland/ | 2024-03-26 | 2026-12-05 | n/a (text) | Best Steak and Gyros |
| https://www.5thstreetarcades.com/stores/1019741-rocket-fizz-soda-and-candy-shop/ | undated page, live on 2026-12-05 | 2026-12-05 | n/a (text) | Rocket Fizz |
| https://www.5thstreetarcades.com/stores/1019743-lionheart-coffee/ | undated page, live on 2026-12-05 | 2026-12-05 | n/a (text) | Lionheart Coffee |
| https://www.downtowncleveland.com/blog/we-have-moved-downtown-cleveland-incs-new-downtown-digs | undated blog post | 2026-12-05 | n/a (text) | Downtown Cleveland, Inc. office |
| https://www.downtowncleveland.com/eat | 2026-11 | 2026-12-05 | n/a (text) | Downtown Cleveland, Inc. office |
| https://www.commercialcafe.com/commercial-property/us/oh/cleveland/668-euclid-avenue/ | 2026-11-27 | 2026-12-05 | n/a (text) | Vacant bar and restaurant unit |
| https://www.clevescene.com/tag/house-of-creole | 2026-02-10 | 2026-12-05 | n/a (text) | Vacant bar and restaurant unit; House of Creole |
| https://www.cvs.com/store-locator/cleveland-oh-pharmacies/840-euclid-ave-cleveland-oh-44114/storeid=4305 | undated page | 2026-12-05 | n/a (text) | CVS Pharmacy |
| https://locations.citizensbank.com/oh/cleveland/2000-east-9th-street.html | undated page | 2026-12-05 | n/a (text) | Citizens |
| https://www.theschofieldhotel.com/cleveland-restaurants/ | undated page | 2026-12-05 | n/a (text) | Betts |
| https://www.cleveland19.com/2026/07/31/heinens-closing-downtown-cleveland-location-friday/ | 2026-07-31 | 2026-12-05 | n/a (text) | Rotunda of the old bank |
| https://clevelandmagazine.com/articles/downtown-heinens-grocery-store-is-closing-july-31/ | 2026-06-26 | 2026-12-05 | n/a (text) | Rotunda of the old bank |
| https://www.crainscleveland.com/retail/ccl-former-heinens-location-for-lease-20261028/ | 2026-10-28 | 2026-12-05 | n/a (text) | Rotunda of the old bank |
| https://www.metropolitancleveland.com/eat-drink/ledger-bar | undated pages | 2026-12-05 | n/a (text) | Metropolitan at The 9 |
| https://neo-trans.blog/?p=54008 | 2025-07-31 | 2026-12-05 | n/a (text) | Ebreeq Coffee House; Dollar Bank Financial Solutions Center; Klutch Cannabis |
| https://www.flightsocialcle.com/ | 2026-12 | 2026-12-05 | n/a (text) | Flight Social |
| https://www.clevescene.com/food-drink/first-look-flight-social-opening-today-downtown/ | 2024-10-09 | 2026-12-05 | n/a (text) | Flight Social |
| https://www.theclevelandarcade.com/retail.htm | undated page, live on 2026-12-05 | 2026-12-05 | n/a (text) | The Arcade |
| https://www.downtowncleveland.com/blog/a-dozen-new-cant-miss-businesses-in-downtown-cleveland | 2025-03-07 | 2026-12-05 | n/a (text) | The Arcade; Good Pizza; The Whiskey Bar |
| https://neo-trans.blog/?p=56477 | 2025-10-03 | 2026-12-05 | n/a (text) | Dollar Bank Financial Solutions Center; Balance Pan-Asian Grille; Potbelly |
| https://shakeshack.com/location/downtown-cleveland | undated page | 2026-12-05 | n/a (text) | Shake Shack |
| https://www.marbleroomcle.com/ | 2026 | 2026-12-05 | n/a (text) | Marble Room Steaks & Raw Bar |
| https://clevelandmagazine.com/articles/holiday-inn-express-to-become-downtown-cleveland-s-first-ac-hotel/ | 2025-11-17 | 2026-12-05 | n/a (text) | Former Holiday Inn Express |
| https://neo-trans.blog/2026/04/10/ac-marriott-downtown-hotel-new-csa-group-hq-get-funding-okd/ | 2026-04-10 | 2026-12-05 | n/a (text) | Former Holiday Inn Express |
| https://www.clevescene.com/news/millennia-loses-bid-to-keep-centennial-building-from-auction-sale/ | 2026-09-02 | 2026-12-05 | n/a (text) | 925 Euclid, "The Centennial" |
| https://www.clevescene.com/news/five-iron-golf-new-sports-simulation-bar-opens-downtown-next-week-42376957/ | 2023-07 | 2026-12-05 | n/a (text) | Five Iron Golf |
| https://www.clevescene.com/news/copper-moon-settles-trademark-suit-is-now-the-brass-moon/ | 2025-12-01 | 2026-12-05 | n/a (text) | The Brass Moon |
| https://www.jolenescleveland.com/ | 2026-12 | 2026-12-05 | n/a (text) | Jolene's Honky Tonk |
| https://www.clevescene.com/food-drink/first-look-jolenes-honky-tonk-opening-on-east-4th/ | 2025-05-23 | 2026-12-05 | n/a (text) | Jolene's Honky Tonk |
| https://www.wonderbarcleveland.com/ | undated page, live on 2026-12-05 | 2026-12-05 | n/a (text) | Wonder Bar |
| https://cordeliacle.com/ | undated page, live on 2026-12-05 | 2026-12-05 | n/a (text) | Cordelia |
| https://pickwickandfrolic.com/ | 2026 | 2026-12-05 | n/a (text) | Pickwick & Frolic |
| https://www.saigonrestaurantcle.com/ | undated page, live on 2026-12-05 | 2026-12-05 | n/a (text) | Saigon Restaurant & Bar |
| https://www.societycleveland.com/ | 2026-11 | 2026-12-05 | n/a (text) | Society Lounge |
| https://www.blueagavecleveland.com/ | 2026 | 2026-12-05 | n/a (text) | Blue Agave |
| https://www.clevescene.com/tag/downtown-cleveland-restaurants/ | 2026-10-01 | 2026-12-05 | n/a (text) | Former Goma |
| https://cleveland.stbcbeer.com/ | 2026 | 2026-12-05 | n/a (text) | Southern Tier Brewing Co. |
| https://clevelandmagazine.com/articles/first-look-geraci-s-slice-shop-to-open-friday-in-cleveland | 2023-05-18 | 2026-12-05 | n/a (text) | Slice Shop |
| https://www.harrybuffalo.com/downtown | undated page, live on 2026-12-05 | 2026-12-05 | n/a (text) | Harry Buffalo |
| https://i0.wp.com/www.clevescene.com/wp-content/uploads/2024/11/whiskey_bar_downtown_courtesy.webp | 2024-11-19 | 2026-12-05 | copyright of the site; photo kept as private reference | The Whiskey Bar |
| https://www.jackentertainment.com/cleveland/dining/ | undated page, live on 2026-12-05 | 2026-12-05 | n/a (text) | Wahlburgers; JACK Cleveland Casino |
| https://www.towercitycenter.com/hours-location | undated page, live on 2026-12-05 | 2026-12-05 | n/a (text) | Tower City Center |
| https://www.towercitycenter.com/directory | undated page, live on 2026-12-05 | 2026-12-05 | n/a (text) | Tower City Center |
| https://www.jackentertainment.com/cleveland/ | 2026 | 2026-12-05 | n/a (text) | JACK Cleveland Casino |
| https://www.marriott.com/en-us/hotels/cledk-hotel-cleveland-autograph-collection/dining/ | undated page, live on 2026-12-05 | 2026-12-05 | n/a (text) | Hotel Cleveland, Autograph Collection; Maker |
| https://neo-trans.blog/?p=64079 | 2026-03-27 | 2026-12-05 | n/a (text) | Sherwin-Williams headquarters |
| https://www.fahrenheitrestaurants.com/ | 2026-11-27 | 2026-12-05 | n/a (text) | Fahrenheit |
| https://www.marriott.com/en-us/hotels/clesc-cleveland-marriott-downtown-at-key-tower/dining/ | undated page, live on 2026-12-05 | 2026-12-05 | n/a (text) | Cleveland Marriott Downtown at Key Tower |
| https://goodmanrealestate.com/wp-content/uploads/2025/05/Cleveland-OH-Public-Square-Restaurant-1.pdf | 2025-05 | 2026-12-05 | copyright of the site; photo kept as private reference | Vacant restaurant |
| https://www.crexi.com/lease/properties/963886/ohio-iconic-public-square-restaurant-opportunity | 2026 | 2026-12-05 | n/a (text) | Vacant restaurant |
| https://neo-trans.blog/?p=65451 | 2026-04-15 | 2026-12-05 | n/a (text) | Vacant restaurant |
| https://www.clevescene.com/?p=305243 | 2025-07-28 | 2026-12-05 | n/a (text) | Shah's Halal Food; Downtown Convenience |
| https://clevelandmagazine.com/articles/dante-boccuzzi-s-goma-downtown-has-closed/ | 2026-08-19 | 2026-12-05 | n/a (text) | Goma closed (opened for the 4 Dec note; re-read as a search summary) |
| https://www.5thstreetarcades.com/stores/1019752-colossal-cupcakes/ | undated, live | 2026-12-05 | n/a (text) | hours of one arcade tenant |
| https://www.downtowncleveland.com/stores-for-map/category/Euclid%20Ave. | undated, live | 2026-12-05 | n/a (text) | district shop list for Euclid Avenue |
| https://www.clevescene.com/tag/downtown/ | dated headline list to Nov 2026 | 2026-12-05 | n/a (text) | openings and closures; The Corner Alley operator (2 Jan 2026) |
| https://clevelandmagazine.com/articles/downtown-cleveland-gains-late-night-indian-spot-with-paradise-opening/ | 2026-04-14 | 2026-12-05 | n/a (text) | a new restaurant at 1116 Chester (off these streets; not recorded) |
| https://www.marriott.com/en-us/hotels/clesc-cleveland-marriott-downtown-at-key-tower/dining/ | undated, live | 2026-12-05 | n/a (text) | Key Tower and Marriott venues and hours |
| https://www.theclevelandarcade.com/ | undated, live | 2026-12-05 | n/a (text) | The Arcade |
| https://www.butcherandthebrewer.com/ | undated | 2026-12-05 | n/a (text) | site shows a broken template; hours not used |
| https://commons.wikimedia.org/w/api.php (Category:Euclid Avenue (Cleveland), Tower City Center, Public Square and related) | 2021 to 2025, per file | 2026-12-05 | CC BY 2.0, CC BY-SA 2.0 or CC BY-SA 4.0, per file (table below) | street fronts: House of Blues sign, Arcade base, Tower City portico, rotunda, 55 Public Square, Sherwin-Williams tower |
| https://www.mapillary.com/app/ (one image on Prospect between East 4th and East 6th) | 2025-05-10 | 2026-12-05 | CC BY-SA 4.0 (Mapillary imagery); not saved | the south side of Prospect there is a fenced car park |
| OpenStreetMap: data/downtown/pois.json and private/downtown/osm.json | extract already in the repo | 2026-12-05 | ODbL | door positions, some hours, building outlines |
| Search summaries: Fox 8 (13 Jan, 22 Jul, 13 Oct 2026), Crain's (5 Mar, 21 Jul, 28 Oct 2026), NEOtrans (10 Aug, 7 Nov 2026), Axios (2 Feb 2026), whatnow.com (27 Jun 2026), Cleveland Magazine (29 Jan, 26 Jun, 18 Nov 2026), a beer check-in site (1-4 Dec 2026), chain locators and listings | as given | 2026-12-05 | n/a (text) | status of City Tap, the wedge at East 9th, The Dugout, Tower City, REBoL, Slice Shop, Southern Tier, 925 Euclid and others |

## Photo files in `private/downtown/photos/shops/`

Private reference only (the folder is git-ignored). News and business photos are their owners' copyright.
Commons licences were read from the Commons API today; the author is named on each file page.

| File | Source | Date | Licence | Shows |
|---|---|---|---|---|
| nafnaf_site_2025-08_scene.jpg | Cleveland Scene (i0.wp.com/www.clevescene.com/wp-content/uploads/2025/08/m1a4920.webp-scaled.webp) | 2025-08 | copyright | May Company entrance at 184 Euclid before Naf Naf; college lettering at right |
| nafnaf_2026-07_scene.jpg | Cleveland Scene, opening article | 2026-07-27 | copyright | food only, no storefront |
| nafnaf_clevemag_2025-08.jpg | Cleveland Magazine article image | 2025-08-29 | copyright | not viewed |
| ebreeq_2025.jpg | NEOtrans (neo-trans.blog/wp-content/uploads/2025/07/Ebreeq-Coffee-House-Yelp-s.jpg) | 2025 | copyright | Ebreeq front and a glimpse inside |
| ps200_2026-04_a.jpg, ps200_2026-04_b.jpg | NEOtrans, 15 Apr 2026 article | 2026-04 | copyright | 200 Public Square tower |
| ps200_restaurant_for_lease_2025-05_goodman.pdf | goodmanrealestate.com leasing brochure | 2025-05 | copyright | the empty restaurant in 200 Public Square: photos and floor plan |
| flight_social_2024-10_1.jpg to _6.jpg | Cleveland Scene first look (wp-content/uploads/2024/10/flight_social_N.webp) | 2024-10-09 | copyright | Flight Social interior |
| dci_668_euclid_front.webp | Downtown Cleveland, Inc. blog image | undated, about 2023-24 | copyright | 668 Euclid covered walkway and hanging signs; the Marble Room blade beyond |
| marble_room_hero_2026-02.jpg | marbleroomcle.com/wp-content/uploads/2026/02/marble-room-hero.jpg | 2026-02 | copyright | the Marble Room hall |
| betts_exterior_2020-08.jpg | Cleveland Magazine | 2020-08 | copyright | Betts window lettering |
| five_iron_2023-07_scene.jpg | Cleveland Scene | 2023-07 | copyright | Five Iron Golf front |
| brass_moon_front_2025-11.jpg | Cleveland Scene (wp-content/uploads/2025/11/JM1A1197-scaled.jpg) | 2025-11 | copyright | The Brass Moon window |
| jolenes_2025-05_0420, _0439, _0442, _0449, _0450, _0455.jpg | Cleveland Scene first look (wp-content/uploads/2025/05/img_NNNN.webp) | 2025-05-23 | copyright | _0455 front; _0450 front lounge; _0439 main room (a painting of a real person: do not copy); _0449 mezzanine wall (neon line naming her: do not copy); _0442 bar top; _0420 roof |
| dugout_site_2026-08_neotrans.jpg | NEOtrans (wp-content/uploads/2026/08/IMG_20260806_185856905.jpg) | 2026-08-06 | copyright | The Dugout building site |
| prospect_huron_2026-08_neotrans.jpg | NEOtrans (wp-content/uploads/2026/08/IMG_20260806_185215314.jpg) | 2026-08-06 | copyright | painted roadway at Huron and Prospect, valet signs |
| southern_tier_exterior.webp | official site image | undated | copyright | Southern Tier front |
| southern_tier_xmas_bar_2026-11.jpg | Cleveland Magazine | 2026-11-18 | copyright | Southern Tier basement bar dressed for Christmas |
| slice_shop_2023-05_1.jpg to _4.jpg | Cleveland Magazine first look | 2023-05-18 | copyright | _1 front; _3 booths and lamps; _4 neon signs and menu board; _2 counter with a real person (reference only) |
| klutch_300_prospect_2025-07_a.jpg, _b.jpg | NEOtrans (wp-content/uploads/2025/07/Klutch-Cannabis-300-Prospect-073025-KJP-1s.jpg, -2s.jpg) | 2025-07-30 | copyright | Klutch front and sign |
| whiskey_bar_2024-11_scene.jpg | Cleveland Scene (courtesy photo) | 2024-11-19 | copyright | The Whiskey Bar front |
| harry_buffalo_site.png | harrybuffalo.com gallery | undated | copyright | too small to use; not viewed |
| electric_bldg_700_prospect_2024-10.jpg | NEOtrans, 24 Oct 2024 article | 2024-10 | copyright | not viewed |
| shahs_halal_2025-07_scene.jpg | Cleveland Scene (wp-content/uploads/2025/07/shah_s_halal_oprea.webp-scaled.webp) | 2025-07-28 | copyright | Shah's front, the shop next door |
| sherwin_hq_from_public_square_2026-03.jpg | NEOtrans (wp-content/uploads/2026/03/Sherwin-Williams-HQ-from-Public-Square-032526s.jpg) | 2026-03-25 | copyright | the pavilion and tower from the square |
| c_euclid_e4th_2024-04-18.jpg | Commons: "20240418 06 Euclid Ave. @ East 4th St., Cleveland, Ohio (53782220497).jpg" | 2024-04-18 | CC BY 2.0 | Euclid at East 4th: the Arcade base, corner buildings |
| c_euclid_2021-06-06_51240085428.jpg | Commons: "Euclid Avenue (51240085428).jpg" | 2021-06-06 | CC BY 2.0 | Euclid looking east; House of Blues blade |
| c_euclid_2021-06-06_51240084763.jpg, ..._51240937650.jpg | Commons: "Euclid Avenue (51240084763).jpg", "(51240937650).jpg" | 2021-06-06 | CC BY 2.0 | a person painting in the street; little use |
| c_euclid_2021-04-24_51142535990.jpg | Commons: "Euclid Avenue (51142535990).jpg" | 2021-04-24 | CC BY 2.0 | Euclid street view |
| c_euclid_2022-02-13_51914131638.jpg; c_euclid_2022-02-16_51913216367, _51914173331, _51914175271, _51914276383, _51914497969, _51914793540.jpg; c_euclid_2022-02-18_51914575314.jpg | Commons: "Euclid Avenue (NNN).jpg" | 2022-02 | CC BY 2.0 | Euclid street views, day and night |
| c_towercity_2022-02-18_51913308757, _51914361148, _51914585894.jpg | Commons: "Tower City Center Cleveland (NNN).jpg" | 2022-02-18 | CC BY 2.0 | Tower City portico and gold lettering |
| c_towercity_facade_2022-08-26.png | Commons: "Tower City Center facade.png" | 2022-08-26 | CC BY-SA 4.0 | the row from Hotel Cleveland to the casino |
| c_may_200ps_2022-08-26.png | Commons: "May Company and 200 Public Square.png" | 2022-08-26 | CC BY-SA 4.0 | May Company building and 200 Public Square |
| c_tower_city_w2nd_2022-03-06.png | Commons: "Tower City West 2nd.png" | 2022-03-06 | CC BY-SA 4.0 | Tower City from West 2nd |
| c_55ps_2024-06-22.jpg | Commons: "55 Public Square (June 2024).jpg" | 2024-06-22 | CC BY-SA 4.0 | 55 Public Square tower and podium |
| c_sherwin_hq_2025-08-17.jpg | Commons: "Sherwin-Williams HQ August 2025.jpg" | 2025-08-17 | CC BY-SA 4.0 | the new tower |
| c_pride_towercity_2025-06-07.jpg | Commons: "2025 Pride in the CLE, Cleveland, Ohio-08.jpg" | 2025-06-07 | CC BY 2.0 | crowd by Tower City (people: reference only) |
| c_cleveland_trust_2023-04-30.jpg | Commons: "Cleveland Trust Company Building, Euclid Avenue and East 9th Street, Cleveland, OH.jpg" | 2023-04-30 | CC BY-SA 2.0 | the rotunda with the grocery lettering still up |
| c_ohio_bell_prospect_2024-06-21.jpg | Commons: "Ohio Bell (June 2024).jpg" | 2024-06-21 | CC BY-SA 4.0 | tower seen across the Prospect and Huron blocks |
