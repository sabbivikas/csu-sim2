# Places: Keith Building height, Viking Public House address, storefront awnings

Every page and photo below was viewed on 2026-12-03. Photos were downloaded with curl into the session
scratchpad (`photos_places/`) and opened as images. Colours are averages of a plain patch of fabric or metal
in that photo (not text, not logo), so they carry the photo's light. A brand logo was never used for
anything.

## A. Keith Building (B. F. Keith Building), 1621 Euclid Ave, OSM way 367476616

Current model data (`data/world.json`, id 367476616): `h` = 15.9 m, `hs` = "levels". That is far below every
source below. The earlier note in place-buildings-2026-12-02.md already doubted it.

| Source | Height | Storeys | Notes |
| --- | --- | --- | --- |
| CTBUH Skyscraper Center, https://www.skyscrapercenter.com/building/keith-building/47884 | 82.9 m / 272 ft, architectural (lowest major entrance to architectural top) | 22 floors above ground | completion 1922 |
| Wikipedia, https://en.wikipedia.org/wiki/Keith_Building | roof 83 m (272 ft) | infobox 22; the lead says "272 feet tall and 21 stories" | infobox cites Emporis 121732 (archived 2016), SkyscraperPage, Structurae; the lead cites Emporis (archived 2015). The article contradicts itself on storeys |
| K&D Real Estate (owner/manager), https://kanddrealestateservices.com/our-properties/the-keith-building | none given | "21-story", "Floors: 21" | 213,000 sq ft office building |
| Structurae and SKYDB (search-result text only; Structurae returned 403 to the fetch) | — | 21 | not opened, so not counted |

Result: height 82.9 m (272 ft), sourced (CTBUH and Wikipedia agree). Storeys: 21 or 22. The owner says 21;
CTBUH says 22. They may count differently (for example a mezzanine or a top attic floor); that is not
established. Use 82.9 m for the height; if a storey count is needed, record both.

Note: the OSM footprint may cover the Palace Theatre auditorium as well as the tower (see
place-buildings-2026-12-02.md). The 82.9 m applies to the office tower only.

## B. Viking Public House

Address: **2300 Euclid Ave, Cleveland OH 44115**. Building: **ground floor of CSU's Administration Center
(AC), also called the Parker Hannifin Administration Center**. In `data/world.json` that is OSM way
510784003 "Parker Hannifin Administration Center" (12.3 m from levels). It is **not** Parker Hannifin Hall,
the Howe mansion, which CSU lists at 2258 Euclid (OSM 510784005).

Sources:
- CSU President's State of the University 2023, https://www.csuohio.edu/presidents-office/state-university-2023 :
  "we opened the Viking Public House on the ground floor of the Administration Center", "With easy access from
  Euclid Avenue".
- CSU building address list, https://csuohio.edu/phone/building-addresses : AC, Administration Center,
  2300 Euclid Avenue 44115; PH, Parker Hannifin Hall, 2258 Euclid Avenue; SI, Science Building, 2399 Euclid
  Avenue; SR, Science and Research Center, 2351 Euclid Avenue.
- CSU dining site, https://vikingfoodco.mydininghub.com/LocationsAndMenus/Viking-Public-House : "2300 Euclid
  Avenue", Cleveland OH 44115. The page showed "CLOSED"; this looks like the open-now hours flag, not a
  permanent closure, but that is not confirmed.
- Cleveland Stater, https://clevelandstater.com/news/community/daze-rocks-viking-public-house (event of
  Nov. 17, 2023): "located across from the Cleveland State Science Building". This matches AC at 2300 being
  across Euclid from SI (2399) and SR (2351).
- Cleveland Stater, https://clevelandstater.com/news/news/new-dining-options-are-coming-csu-fall-2022
  (May 12, 2022): the pub was planned "on Euclid Avenue where Burgers 2 Beers was located". Third-party
  listings give Burgers 2 Beer at 1938 Euclid Ave Ste 100. That conflicts with 2300, so the 2022 plan
  location is **not** used. The 2023 and later CSU sources above win.
- Still open: CSU news, https://www.csuohio.edu/news/audio-have-you-tried-downtown-clevelands-unique-viking-themed-restaurant
  (published 2025-10-15), "hidden restaurant gem on Euclid Avenue"; CSU Spring Break 2026 dining hours list it.
  Opened late September 2023 (Stater video page dated 2023-09-29).

Fix to make: the place is fine at "2300 Euclid Ave"; it should be matched to OSM 510784003.

## C. Storefront awnings

Downloaded photos come mainly from Restaurantji photo pages (`https://www.restaurantji.com/oh/cleveland/<slug>/photos/`),
which re-host Google, Facebook, Foursquare and Tripadvisor user photos. Photo dates come from the image's own
EXIF where present; otherwise unknown.

| Place | Address | Awning | Colour (photo patch) | Photo viewed (source, date) |
| --- | --- | --- | --- | --- |
| Chick-fil-A | 2121 Euclid (Student Center) | unknown | — | no photo found. places.json says it is inside the Student Center food court, so likely no street front; not checked |
| Bombay Chaat | 2044 Euclid | **no** | flat black sign panels over the windows, not an awning | https://s10.localdatacdn.com/oh/cleveland/3578391/original/XwRHPCycKH.jpeg (Google user photo via Restaurantji; EXIF 2023-12-24; "Now open" sign) |
| Café Ah-Roma | 2230 Euclid | **no** | flat sign board and a hanging banner on buff brick | https://cdn.localdatacdn.com/oh/cleveland/3543115/original/cwJCsSQAMi.jpg (Foursquare) and .../vv73VY6WzR.jpg (Tripadvisor); dates unknown, probably older than 2022 |
| Subway | 2242 Euclid | unknown | — | Restaurantji page (subway-9) had stock menu photos only |
| Rascal House Pizza | 1836 Euclid | **no** | dark grey overhang band over the glass front, no fabric | https://cdn10.localdatacdn.com/oh/cleveland/3542853/original/Vlr4dLCJvJ.jpg (Google; EXIF 2022-09-05) |
| Dunkin' | 1750 Euclid | unknown | — | no photo found |
| Pizza Hut | 2211 Chester (The Langston) | **metal canopy, not fabric** | silver-grey louvred metal, #7e8181 slats to #a1a09e edge (overcast) | https://s7.localdatacdn.com/oh/cleveland/184211/original/U0XgaP8XBV.jpg (Google; date unknown, winter) |
| YumVillage | 2215 Chester (Restaurantji says 2207) | **metal canopy, not fabric** | the same Langston silver-grey louvred canopy, about #a1a09e | https://cdn10.localdatacdn.com/oh/cleveland/6505826/original/OcM0OuWpjT.jpeg (Google; date unknown, recent listing) |
| Hofbräuhaus | 1550 Chester | **no** | red metal roofs, beer-garden umbrellas (blue) and a white tent; no awning | https://growthcapitalcorp.com/wp-content/uploads/2018/10/Hofbrauhaus-exterior.jpg (2018 upload). One MapQuest listing says "permanently closed"; not confirmed |
| Moe's Tavern & Brewing | 1740 E 17th St | **yes** | dark red, #6b3e46 (dusk, overcast; the fabric likely reads brighter in daylight) | https://s9.localdatacdn.com/oh/cleveland/3745778/original/CGef9n2HpN.jpg (Google; date unknown) |
| Corbo's Bakery | 1603 Euclid | **no** | lit sign box over the door, decals on the glass | https://cdn10.localdatacdn.com/oh/cleveland/3855411/original/hvfAUG8tT3.jpg (Facebook; date unknown, about 2018) |
| Bin 216 | 1515 Euclid | unknown | — | Restaurantji photos are interiors only |
| Sushi En | 1507 Euclid | unknown | — | Sushi En and the earlier Sung's House pages: interiors only |
| Republic Food and Drink | 1425 Euclid | **yes** | black/charcoal, #413e3c on the shaded front edge (the sunlit top reads #786d64) | https://s1.localdatacdn.com/oh/cleveland/5227515/original/KJweSn1SpI.jpg (Tripadvisor; date unknown). Three awnings lettered FOOD / REPUBLIC / DRINK |
| Gochujang | 1350 Euclid | unknown | — | no photo found |
| Brel's | 1260 Euclid (Crowne Plaza) | unknown | — | Restaurantji (listed under its old name, Ghost Light): interiors only |
| Yours Truly | 1228 Euclid (Halle Bldg) | unknown | — | Restaurantji: interiors and window decals only. Commons File:Halle_Bldg.jpg shows dark green awnings on the Halle base, but the photo is older and does not show which storefront is Yours Truly |
| Sittoo's | 1625 Euclid (Keith Bldg; "1621" on the pier) | **yes** | red/burgundy, #ab3e4c (daylight) | https://s7.localdatacdn.com/oh/cleveland/5153299/original/gakRZmjP2m.jpg (Google; date unknown, "Sittoo's Pita & Salads" awning). Also https://cdn8.localdatacdn.com/oh/cleveland/5153299/original/bX8HVQn2Mn.jpg (Restaurantji listing photo, wet evening): maroon awning lettered "Sittoo's Lebanese Grill", #8d4044. That lettering suggests a newer replacement awning, but no date. Commons File:Playhouse_Square_(51142417070).jpg (2021-04-25, night) shows the "Pita & Salads" version |
| Comfort Inn | 1800 Euclid | **no fabric awning** | a flat dark-grey metal canopy over the corner storefront (a Subway inside the hotel), #2c2c32 | https://pics.tui.com/pics/pics1600x1200/tui/6/682e7e63addf3dc315b95d593007c8f7_ocpprod.jpg (TUI listing; date unknown) |

Other photos opened, not used for awnings: Commons File:Playhouse_Square.jpg (2010: Euclid with a red "China
Sea" awning at the Bulkley base, an older tenant); File:KeithB.jpg (tower only); File:Euclid_Avenue,_Cleveland,_OH_(28812274927).jpg
(2018, near the E 24th St station); and the 2021 Commons "Playhouse Square" night series (51190841582,
51191766193, others), whose long exposures do not show storefronts clearly.
