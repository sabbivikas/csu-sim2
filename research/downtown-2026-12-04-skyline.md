# Downtown skyline: wall material and colour of prominent buildings (2026-12-05)

Feeds `data/downtown/building_refs.json` (read by `tools/downtown/build_downtown.gd`, STYLE_OVERRIDES). Label for everything here: **approximate** (real material and colour; the window grid stays generic).

## Method

Input was the 69 most prominent downtown footprints that are not getting a hand-built model (`prominent.json`, ranked by height, footprint and nearness to Public Square). For each one a real photograph was found on Wikimedia Commons (the lead image of the building's Wikipedia article, a Commons text search, or a Commons search by coordinates), downloaded as a 500 or 960 px thumbnail into `private/downtown/photos/skyline/` (not in git, reference only) and looked at. The wall family was chosen from what the photo shows; the tone is the main wall colour in daylight, picked by eye and checked by sampling the median colour of a wall patch in the thumbnail, then nudged away from shadow, haze or sky glare (so tones are good to roughly one shade, not exact). No Google Street View or Google Maps imagery was used, and no building was entered from memory: a building with no viewed photo is listed under "Not covered". Names and status were checked with one web search each where it was cheap (2026 news and Wikipedia). All photos were viewed on 2026-12-05; photo dates range from about 2006 to August 2025 and are given per row, because several lead images are old.

Families: `curtain` all-glass curtain wall, `limestone` dressed stone (also marble, granite, sandstone, terracotta) with punched windows, `concrete` concrete or precast with strip windows, `precast` light precast panels with punched windows, `panel` metal or composite panels, `redBrick`, `tanBrick` (buff, tan, brown), `garage`.

## Table (43 buildings)

| OSM id | Building, current name | Family | Tone | Photo source | Licence | Viewed | Notes |
|---|---|---|---|---|---|---|---|
| 189749443 | Justice Center | limestone | `#cbbcab` | https://commons.wikimedia.org/wiki/File:Key_Marriott_-_Courts_Tower_-_Convention_Center_-_Hilton_-_Cleveland_Ohio_(28840623545).jpg | CC BY-SA 2.0 | 2026-12-05 | photo 2016-06. Second view: File:Justice Center complex, Cleveland.jpg (c. 2006, CC BY-SA 3.0) shows tower plus white jail blocks. Granite, so 'limestone' family, but the look is strip-windowed: 'concrete' is the alternative if strips matter more than joints. |
| 1191713344 | Sherwin-Williams Tower | curtain | `#5f84a6` | https://commons.wikimedia.org/wiki/File:Sherwin-Williams_HQ_August_2025.jpg | CC BY-SA 4.0 | 2026-12-05 | photo 2025-08. Wikipedia titles the complex 'Sherwin-Williams Headquarters'; OSM name kept. |
| 422843581 | Hilton Cleveland Downtown | curtain | `#2f5d96` | https://commons.wikimedia.org/wiki/File:Cleveland_Hilton_(2).png | CC BY-SA 4.0 | 2026-12-05 | photo 2023-03.  |
| 164342755 | One Cleveland Center | curtain | `#a9aaa6` | https://commons.wikimedia.org/wiki/File:One-cleveland-center.jpg | CC BY-SA 3.0 | 2026-12-05 | photo c. 2006. Old photo (c. 2006); cladding unchanged as far as checked. |
| 255085692 | Carl B. Stokes United States Courthouse | limestone | `#c9cbc1` | https://commons.wikimedia.org/wiki/File:Carl_B_Stokes_Courthouse_2022.png | CC BY-SA 4.0 | 2026-12-05 | photo 2022-11. Name: naming variant, not a rename (Wikipedia article title). |
| 207984529 | Fifth Third Center | limestone | `#b3a39c` | https://commons.wikimedia.org/wiki/File:FifthThird.jpg | CC BY 3.0 | 2026-12-05 | photo uploaded 2015.  |
| 140019113 | Anthony J. Celebrezze Federal Building | curtain | `#4f7ea8` | https://commons.wikimedia.org/wiki/File:Downtown_Cleveland_-_Key_Tower_Reflection_(8686170807).jpg | CC BY 2.0 | 2026-12-05 | photo 2013-04. OSM name is misspelt. Finished glass skin also seen at the right edge of File:AECOM Building (June 2024).jpg (blue-green glass, sampled #558db1 in sun). |
| 150720145 | Landmark Office Towers | limestone | `#dcc6b0` | https://commons.wikimedia.org/wiki/File:Terminal_Tower_Blue_Skies.jpg | CC BY 2.0 | 2026-12-05 | photo 2019-07. STATUS: vacant: Sherwin-Williams left for its new tower (opened 2025); owned by Bedrock since 2023, offered for sale/redevelopment. |
| 371234478 | Erieview Tower | curtain | `#3d5a54` | https://commons.wikimedia.org/wiki/File:Erieview_Tower_2023.jpg | CC BY-SA 4.0 | 2026-12-05 | photo 2023-10. STATUS: under conversion to W Cleveland hotel + W apartments (financing closed Sept 2026, opening about late 2027). Older view: File:Erieviewtower.jpg. |
| 113495328 | The Beacon | panel | `#9a8a7c` | https://commons.wikimedia.org/wiki/File:The_Beacon_building.jpg | CC BY-SA 4.0 | 2026-12-05 | photo 2020-01. OSM way is named for the garage; the 29-storey tower on top (2019) is The Beacon. |
| 190952275 | AmTrust Financial Building (800 Superior) | redBrick | `#74463c` | https://commons.wikimedia.org/wiki/File:Mcdonald.jpg | CC0 | 2026-12-05 | photo uploaded 2015. Photo still shows the old KeyBank sign. 'AmTrust Financial' sign visible on the tower in File:AECOM Building (June 2024).jpg. Sold May 2026; AmTrust may be moving to the AECOM Building, so the name could change again. |
| 227780774 | Oswald Tower | curtain | `#6f8fa3` | https://commons.wikimedia.org/wiki/File:Ernst_%26_Young_Cleveland.jpg | CC BY-SA 4.0 | 2026-12-05 | photo 2016-05.  |
| 122844680 | 55 Public Square | curtain | `#59687d` | https://commons.wikimedia.org/wiki/File:55_Public_Square_from_West_3rd_Street.jpg | CC BY-SA 3.0 | 2026-12-05 | photo 2011-11. Photo predates the building's renovation; curtain wall type unchanged in the 2010 Old Stone Church photo too. |
| 190600104 | AECOM Building | panel | `#55514b` | https://commons.wikimedia.org/wiki/File:AECOM_Building_(June_2024).jpg | CC BY-SA 4.0 | 2026-12-05 | photo 2024-06. Also File:AECOM Cleveland.jpg (2015) and at right in File:Westin Cleveland, 2023.jpg. 'concrete' is the alternative family if strip windows matter more than the metal look. |
| 122151931 | Standard Building | limestone | `#cfcdc0` | https://commons.wikimedia.org/wiki/File:Standard_Building.jpg | CC0 | 2026-12-05 | photo uploaded 2015.  |
| 126820677 | Federal Reserve Bank of Cleveland | limestone | `#b09886` | https://commons.wikimedia.org/wiki/File:Federal_Reserve_Bank_%E2%80%94_Cleveland,_Ohio.jpg | CC BY-SA 4.0 | 2026-12-05 | photo 2020-09.  |
| 190600110 | Lausche State Office Building | curtain | `#3a3d47` | https://commons.wikimedia.org/wiki/File:LauscheSOB.jpg | CC BY 3.0 | 2026-12-05 | photo uploaded 2015.  |
| 333475725 | Hotel Cleveland, Autograph Collection | limestone | `#d5d3ca` | https://commons.wikimedia.org/wiki/File:Terminal_Tower_with_Renaissance_Cleveland_Hotel_-_Cleveland_Ohio_(24912332650)-cropped.jpg | CC BY-SA 2.0 | 2026-12-05 | photo 2015-08. Photo from the Renaissance era (2015); OSM already has the current name. |
| 207984520 | Superior Building | limestone | `#c3c5c0` | https://commons.wikimedia.org/wiki/File:Superior_Bldg.jpg | CC BY-SA 3.0 | 2026-12-05 | photo before 2012.  |
| 333522133 | Hampton Inn Cleveland Downtown | redBrick | `#75574e` | https://commons.wikimedia.org/wiki/File:Superior_Bldg.jpg | CC BY-SA 3.0 | 2026-12-05 | photo before 2012.  |
| 131556737 | Cleveland Public Auditorium | limestone | `#a8a08e` | https://commons.wikimedia.org/wiki/File:Cleveland_Public_Auditorium_(2018).jpg | CC BY-SA 4.0 | 2026-12-05 | photo 2018-07.  |
| 117703365 | Rockefeller Building | redBrick | `#63443c` | https://commons.wikimedia.org/wiki/File:Rockefeller_Bldg.jpg | CC BY-SA 2.0 | 2026-12-05 | photo 2014-04. STATUS: vacant: bought by K&D in May 2026 with plans for about 275 apartments. Also visible, same colour, in File:Sherwin-Williams HQ August 2025.jpg. |
| 122844672 | Huntington Convention Center of Cleveland (former Global Center for Health Innovation) | precast | `#d6d4ca` | https://commons.wikimedia.org/wiki/File:Key_Marriott_-_Courts_Tower_-_Convention_Center_-_Hilton_-_Cleveland_Ohio_(28840623545).jpg | CC BY-SA 2.0 | 2026-12-05 | photo 2016-06. Also File:Global Center for Health Innovation.jpg (2013). The Global Center closed in 2020 and reopened July 2024 as part of the convention center. |
| 122151932 | Howard M. Metzenbaum United States Courthouse | limestone | `#a3a29b` | https://commons.wikimedia.org/wiki/File:Howard_M._Metzenbaum_United_States_Courthouse.jpg | CC BY-SA 4.0 | 2026-12-05 | photo 2018-07.  |
| 122844684 | 75 Public Square | redBrick | `#7d3f33` | https://commons.wikimedia.org/wiki/File:Old_Stone_Church,_Downtown_Cleveland.jpg | CC BY-SA 2.0 | 2026-12-05 | photo 2010-10.  |
| 150720144 | Society for Savings Building | limestone | `#a9654a` | https://commons.wikimedia.org/wiki/File:Society_Bldg.jpg | CC BY-SA 2.0 | 2026-12-05 | photo 2010-10. Family 'limestone' chosen for stone joints; colour is red-brown sandstone. |
| 207984537 | Guardian Bank Building | tanBrick | `#b09c82` | https://commons.wikimedia.org/wiki/File:Guardian_Building.jpg | CC BY-SA 2.0 | 2026-12-05 | photo 2010-10. OSM id matched by position (Euclid frontage east of the Garfield Building); name per Wikipedia article title, National City Bank Building is a former name. |
| 121643233 | Perry-Payne Building | limestone | `#a66a52` | https://commons.wikimedia.org/wiki/File:Perry-Payne_Bldg.jpg | CC BY-SA 3.0 | 2026-12-05 | photo before 2012. Stone front; 'redBrick' is a reasonable alternative. |
| 366731731 | The Garfield | tanBrick | `#95806a` | https://commons.wikimedia.org/wiki/File:East_6th_Street.png | CC BY-SA 4.0 | 2026-12-05 | photo 2022-05. Also File:GarfieldCLE.jpg and the left edge of File:Guardian Building.jpg. |
| 122815148 | Park Building | redBrick | `#5d3d37` | https://commons.wikimedia.org/wiki/File:Park_Building_corner.jpg | CC BY 2.0 | 2026-12-05 | photo 2010-12.  |
| 122815151 | May Company Building | limestone | `#d9d9d2` | https://commons.wikimedia.org/wiki/File:May_Company_Building_Cleveland_April_2023.jpg | CC BY-SA 4.0 | 2026-12-05 | photo 2023-04.  |
| 154146266 | JACK Cleveland Casino | limestone | `#b3ac9c` | https://commons.wikimedia.org/wiki/File:Downtown_Cleveland_-_Terminal_Tower_and_the_Horseshoe_Casino_(8753338875).jpg | CC BY 2.0 | 2026-12-05 | photo 2013-05.  |
| 122844681 | Cleveland Marriott Downtown at Key Tower | limestone | `#c4b6a2` | https://commons.wikimedia.org/wiki/File:Marriott_CLE.jpg | CC BY-SA 4.0 | 2026-12-05 | photo 2016-05.  |
| 190952278 | Westin Cleveland | concrete | `#7f7a6f` | https://commons.wikimedia.org/wiki/File:Westin_Cleveland,_2023.jpg | CC BY-SA 4.0 | 2026-12-05 | photo 2023-10. Name is only a fuller form of the OSM name. |
| 207984521 | Pinnacle | curtain | `#8a9a94` | https://commons.wikimedia.org/wiki/File:Pinnacle_Condominiums,_Cleveland,_OH_(28669581997).jpg | CC0 | 2026-12-05 | photo 2018-07.  |
| 207984515 | Leader Building | limestone | `#dcd6cb` | https://commons.wikimedia.org/wiki/File:Cleveland_turning_into_Metropolis_for_the_Superman_Movie_-_53805359711.jpg | CC BY 2.0 | 2026-12-05 | photo 2024-06.  |
| 365743943 | Crittenden Court | redBrick | `#7d4a42` | https://commons.wikimedia.org/wiki/File:Crittenden.jpg | CC BY 3.0 | 2026-12-05 | photo uploaded 2015.  |
| 207984518 | Bridgeview Apartments | redBrick | `#7a3a32` | https://commons.wikimedia.org/wiki/File:Bridgeview_Apartments,_Cleveland,_OH_(28669481207).jpg | CC0 | 2026-12-05 | photo 2018-07. Also in File:Bingham - Bridgeview - Key Tower - Crittenden.jpg. |
| 180702249 | The Bingham | tanBrick | `#86624c` | https://commons.wikimedia.org/wiki/File:Bingham_-_Bridgeview_-_Key_Tower_-_Crittenden.jpg | CC BY-SA 2.0 | 2026-12-05 | photo 2015-10. Brown brick; 'redBrick' with the same tone would look the same. |
| 122151930 | The Bradley | redBrick | `#a04f48` | https://commons.wikimedia.org/wiki/File:Cleveland_West6th_WHD.jpg | CC BY-SA 3.0 | 2026-12-05 | photo 2007-10.  |
| 190952280 | IMG Center | precast | `#c2bfb5` | https://commons.wikimedia.org/wiki/File:AECOM_Building_(June_2024).jpg | CC BY-SA 4.0 | 2026-12-05 | photo 2024-06. Unnamed in OSM. Identified by position (SW corner of E 9th and St Clair) plus the sign in the photo. |
| 363990272 | Brotherhood of Railroad Trainmen Building | tanBrick | `#b09d83` | https://commons.wikimedia.org/wiki/File:Brotherhood_of_Railroad_Trainmen_Building,_Cleveland,_OH_(28669541887).jpg | CC0 | 2026-12-05 | photo 2018-07.  |
| 365743941 | Western Reserve Building | redBrick | `#6a4638` | https://commons.wikimedia.org/wiki/File:Brotherhood_of_Railroad_Trainmen_Building,_Cleveland,_OH_(28669541887).jpg | CC0 | 2026-12-05 | photo 2018-07. Identified by position only (the block across W 9th St from the Trainmen Building): lowest confidence in this file. |

## Names that differ from OpenStreetMap

| OSM id | OSM name | Current name | Source |
|---|---|---|---|
| 227780774 | Ernst & Young Tower | Oswald Tower (renamed after Oswald Companies moved in, 2023-24) | https://en.wikipedia.org/wiki/Oswald_Tower_(building) ; https://clevelandmagazine.com/articles/oswald-moves-into-new-flats-headquarters/ |
| 190952275 | KeyBank Center | AmTrust Financial Building, 800 Superior Ave (press also says AmTrust Tower). Sold May 2026 and AmTrust has filed plans for space in the AECOM Building, so watch for another change | https://en.wikipedia.org/wiki/AmTrust_Financial_Building ; https://www.costar.com/article/88266679/local-investor-buys-downtown-clevelands-amtrust-tower ; https://clevelandmagazine.com/articles/amtrust-files-plans-for-14m-office-overhaul-in-downtown-cleveland/ ; sign in the June 2024 photo |
| 122844672 | Global Center for Health Innovation | Part of the Huntington Convention Center of Cleveland (Global Center closed 2020; reopened July 2024 as convention center meeting space) | https://www.axios.com/local/cleveland/2024/07/30/huntington-convention-center-expansion-opens-praise ; https://en.wikipedia.org/wiki/Global_Center_for_Health_Innovation |
| 113495328 | 515 Garage | The Beacon (apartment tower built on top of the 515 Euclid garage, 2019); the garage itself is still the 515 garage | https://en.wikipedia.org/wiki/The_Beacon_(Cleveland) |
| 371234478 | Tower at Erieview | Erieview Tower (common name and Wikipedia title); will be W Cleveland when the conversion opens, about late 2027 | https://en.wikipedia.org/wiki/Erieview_Tower |
| 140019113 | Anthony J. Celebreeze Federal Building | Anthony J. Celebrezze Federal Building (OSM spelling error) | https://www.gsa.gov/about-us/newsroom/news-releases/gsa-announces-accelerated-disposition-of-celebrezze-federal-building-05012025 |
| 207984515 | Leader-News Building | Leader Building (name carved over the door in the June 2024 photo) | photo in the table |
| 207984537 | National City Bank Building | Guardian Bank Building (Wikipedia title; National City Bank Building and New England Building are former names). OSM id matched by position | https://en.wikipedia.org/wiki/Guardian_Bank_Building |
| 255085692 | Carl B. Stokes Federal Courthouse | Carl B. Stokes United States Courthouse (naming variant, not a rename) | https://en.wikipedia.org/wiki/Carl_B._Stokes_United_States_Courthouse |
| 190952278 | Westin | Westin Cleveland (fuller name only) | Commons file title and sign in the 2023 photo |
| 190952280 | (no name) | IMG Center, 1360 E 9th St | https://en.wikipedia.org/wiki/IMG_Center ; 'IMG' sign in the June 2024 photo |
| 189749450 | 45 Erieview Plazza | 45 Erieview Plaza (OSM typo); contractor calls the converted building Erieview Plaza Apartments. Not in the JSON (no photo viewed) | https://leopardo.com/projects/45-erieview-plaza-apartments/ |

Checked and unchanged: Hotel Cleveland, Autograph Collection (already the post-Renaissance name in OSM), JACK Cleveland Casino (photos still show Horseshoe signs, OSM is right), Sherwin-Williams Tower.

## Status flags

- **Erieview Tower (371234478): under conversion.** Offices to a 210-room W hotel plus 215 W apartments; $218M financing closed September 2026, opening reported for late 2027 (one outlet says early 2028). https://rebusinessonline.com/erieview-development-closes-218m-financing-for-w-cleveland-mixed-use-tower/ ; https://www.news5cleveland.com/news/local-news/erieview-tower-makeover-gets-moving-again-with-financing-in-place-for-ohios-first-w-hotel
- **Landmark Office Towers (150720145): vacant.** Sherwin-Williams' old headquarters; sold to Bedrock in 2023, emptied when the new tower opened in 2025, listed for sale/redevelopment. https://neo-trans.blog/?p=28030 ; https://www.crainscleveland.com/real-estate/historic-sherwin-williams-hq-sale-part-485-million-deal
- **Rockefeller Building (117703365): vacant.** Earlier 436-unit plan collapsed; K&D bought it in May 2026 and plans about 275 apartments. Not yet under construction as far as found. https://www.costar.com/article/1346175965/terminal-tower-owner-acquires-historic-rockefeller-building-in-downtown-cleveland ; https://www.news5cleveland.com/news/local-news/k-d-buys-clevelands-rockefeller-building-with-plans-for-275-apartments-new-parking-garage
- **45 Erieview Plaza (189749450, not in the JSON): office-to-apartment conversion.** Leopardo broke ground September 2022 (367 units); the contractor page cites a 2024 award, which suggests it is finished, but no 2026 source confirming occupancy was found. https://leopardo.com/projects/45-erieview-plaza-apartments/
- **Anthony J. Celebrezze Federal Building (140019113): still in use, sale announced.** GSA announced an accelerated disposition in May 2025 (to be vacated over about three years, then sold). Not flagged in the JSON because it is not empty yet. https://www.gsa.gov/about-us/newsroom/news-releases/gsa-announces-accelerated-disposition-of-celebrezze-federal-building-05012025 ; https://neo-trans.blog/?p=50330
- **Cleveland Police Department Headquarters (122151929, not in the JSON): name likely going stale.** The police division is moving out of the Justice Center to the ArtCraft Building at 2530 Superior Ave; a September 2026 report still describes the move as under way, no source found saying it is complete. The county is also studying replacing the Justice Center. https://www.news5cleveland.com/news/local-news/cuyahoga-county-executive-hints-at-future-of-justice-center-site ; https://www.clevelandohio.gov/news/city-cleveland-selects-artcraft-building-new-police-hq-site
- **AmTrust Financial Building (190952275):** occupied, but sold in May 2026 and its name tenant may leave (see names table).
- **Demolished: none found** among the buildings checked.
- Not checked this round (no search spent): 55 Public Square, 75 Public Square, May Company, Standard Building, Superior Building, Garfield, Fifth Third Center, Lausche (one search, nothing found).

## Not covered (no facade photo viewed, so not in the JSON)

| OSM id | OSM name | Why |
|---|---|---|
| 189749450 | 45 Erieview Plazza | No Commons photo found by name or coordinates; contractor page images did not load. A beige building with strip windows at the left of File:Erieview Tower 2023.jpg is probably it (would be `concrete`, about `#b5ada0`) but that was not confirmed. |
| 5410740 | (none) | Unnamed 14-level multipolygon south of Terminal Tower (two outlines, no tags): part of Tower City Center (Skylight Office Tower / hotel block?). Could not tell which structure. File:Tower City West 2nd.png (2022) shows the area: pale grey stone and green glass. |
| 255085691 | DoubleTree by Hilton Hotel Cleveland Downtown - Lakeside | No Commons photo found. |
| 122815144, 115798752 | Jack South Garage, Jack North Garage | No photo found (certainly `garage`, colour unknown). |
| 101535930 | The Archer Apartments | No Commons photo found. |
| 366731732 | (none) | Unnamed 16-level block just north of the Guardian Bank Building: probably its rear wing on Vincent Ave (red brick is visible there in File:Guardian Building.jpg) but not confirmed. |
| 122151929 | Cleveland Police Department Headquarters | Could not tell which block of the Justice Center complex it is in the photos; see status flags. |
| 135935699 | (none) | Probably the Arcade's glazed centre section; only an interior photo was viewed. |
| 207984535, 132844692, 366383682, 122844686, 207984526, 366345530, 366381016, 122844687, 333475722, 333475724, 150625540, 122815149, 366381010, 1191713345, 1019579489, 427402007, 1080340178 | Marion Building, Western Reserve II, Courthouse Square, Baker Building, W. T. Grant Lofts, Sincere Building, Commercial Building, Sherwin-Williams Pavilion, REBOL, Public Square / Tower City, and seven unnamed low blocks | Out of time (ranks 47 to 69), or no Commons photo by name. |

## Caveats

- Wikimedia rate-limited full-size files, so everything was viewed at 500 or 960 px: enough for material and colour, not for fine detail.
- Photo age: One Cleveland Center, Justice Center (second view), 55 Public Square, 75 Public Square, Society for Savings, Guardian, Park Building and The Bradley rest on photos from 2006 to 2012. Masonry does not change, but signs and storefronts in those photos are out of date.
- Family choices that could go either way are marked in the Notes column (Justice Center, AECOM, Perry-Payne, Society for Savings, The Bingham).
- Two ids were matched by position rather than a caption: Western Reserve Building (365743941) and Guardian Bank Building (207984537). IMG Center (190952280) was matched by position plus its roof sign.
