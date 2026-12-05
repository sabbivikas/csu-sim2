# Downtown building heights missing from OSM (2026-12-04)

Method. The 103 buildings in the downtown bake that have no height or level tag in OpenStreetMap were listed by OSM id. For every named one, and for unnamed ones over about 2500 m2, a published height or storey count was looked up on 2026-12-04. Unnamed footprints were identified first with a Nominatim reverse geocode and an Overpass query for neighbouring named features and building parts. Sources were Wikipedia building articles and "List of tallest buildings in Cleveland" (read as article wikitext), the CTBUH Skyscraper Center, owner, leasing and operator pages, and local news. Only pages that were actually opened are cited; figures seen only in a search-result snippet are listed under "Not sourced" as leads, not used. A sourced height in metres or feet is used as is (feet x 0.3048). Where only a storey count was found, height = storeys x a guessed metres per storey (offices and other commercial 4.0, hotels and apartments 3.2, parking decks 3.1), so those heights are approximate. Several ids are not a single building but a whole-block outline, a garage, or a building part; the "Applies to" column says which, and the same warning is in the `note` field of `data/downtown/height_refs.json`.

## Sourced

| OSM id | Building | Height used (m) | Storeys | Applies to | Source URL | Viewed | Verified height or approximate |
|---|---|---|---|---|---|---|---|
| 189749443 | Justice Center | 128.1 | 26 | Whole-block outline, not the tower. Courts Tower is separate part 333533679 (already 128 m) | https://en.wikipedia.org/wiki/Justice_Center_Complex | 2026-12-04 | Verified height (tower only) |
| 354191885 | Cuyahoga County Corrections Center (Jail I) | 40.0 | 10 | Building part of the Justice Center block | https://en.wikipedia.org/wiki/Justice_Center_Complex | 2026-12-04 | Approximate (storeys x 4.0) |
| 115175894 | "Fifth Third Center" | 135.94 | 27 | NOT the tower: this way is tagged multi-storey parking (the attached garage). Tower is way 207984529 | https://en.wikipedia.org/wiki/Fifth_Third_Center_(Cleveland) | 2026-12-04 | Verified height (of the tower, not of this id) |
| 111821511 | North Point Office Complex | 86.86 | 20 | Whole-complex outline: North Point Tower (20 storeys) plus North Point I (5 levels above grade) | https://en.wikipedia.org/wiki/North_Point_Office_Building_and_Tower | 2026-12-04 | Verified height (tower only) |
| 150720145 | Landmark Office Towers | 78.94 | 22 | Whole building (three joined 22-storey blocks) | https://en.wikipedia.org/wiki/Landmark_Office_Towers_Complex | 2026-12-04 | Verified height |
| 190952278 | Westin (Westin Hotel Cleveland) | 67.67 | 22 | Probably whole building, tower and low base in one outline | https://en.wikipedia.org/wiki/Westin_Hotel_Cleveland | 2026-12-04 | Verified height |
| 227780774 | Ernst & Young Tower (now Oswald Tower) | 85 | 22 | Tower footprint | https://www.skyscrapercenter.com/building/ernst-young-building/26430 | 2026-12-04 | Verified height, but sources conflict (see notes) |
| 333522139 | 200 Public Square (building part) | 201 | 45 | Part with no height tag; probably the base/full-outline part. Whole building 112985831 already has 201 m | https://en.wikipedia.org/wiki/200_Public_Square | 2026-12-04 | Verified height (overall building) |
| 333522138 | 200 Public Square (building part) | 201 | 45 | As above | https://en.wikipedia.org/wiki/200_Public_Square | 2026-12-04 | Verified height (overall building) |
| 615052745 | Dome Theater (Cleveland Clinic DOME Theater) | 24.1 | | Whole building | https://en.wikipedia.org/wiki/Great_Lakes_Science_Center | 2026-12-04 | Verified height (79 ft) |
| 1232813766 | Sherwin-Williams headquarters garage (unnamed in OSM) | 15.5 | 5 | Whole building | https://en.wikipedia.org/wiki/Sherwin-Williams_Headquarters | 2026-12-04 | Approximate (storeys x 3.1) |
| 1191713345 | Sherwin-Williams Pavilion | 8.0 | 2 | Whole building | https://en.wikipedia.org/wiki/Sherwin-Williams_Headquarters | 2026-12-04 | Approximate (storeys x 4.0), likely low |
| 229823875 | Flats East Bank phase 1 block with Aloft hotel (unnamed in OSM) | 25.6 | 8 | Block outline; overlaps the tower way 227780774 | https://en.wikipedia.org/wiki/The_Flats | 2026-12-04 | Approximate (storeys x 3.2) |
| 255085691 | DoubleTree by Hilton Hotel Cleveland Downtown - Lakeside | 57.6 | 18 | Probably whole building | https://hotelplanner.com/Hotels/290925/Reservations-Doubletree-by-Hilton-Cleveland-Downtown-Lakeside-Cleveland-1111-Lakeside-Ave-East-44114 | 2026-12-04 | Approximate (storeys x 3.2) |
| 190952280 | IMG Center, 1360 East 9th St (unnamed in OSM) | 60.0 | 15 | Whole building incl. parking levels; identified by position | https://commercialsearch.com/commercial-property/us/oh/cleveland/img-center | 2026-12-04 | Approximate (storeys x 4.0) |
| 126820682 | 5th Street Arcades | 24.0 | 6 | Whole-complex outline; 6 storeys is the tallest sourced part, arcades are 1 to 2 storeys | https://www.clevelandgatewaydistrict.com/east4th | 2026-12-04 | Approximate (storeys x 4.0) |
| 101458838 | Burke Lakefront Airport Terminal | 8.0 | 2 | Whole terminal; control tower is 57 ft | https://www.aviationcle.com/post/an-airport-rises-out-of-lake-erie-ii | 2026-12-04 | Approximate (storeys x 4.0) |
| 111821510 | North Point Parking Garage | 12.4 | 4 | Whole building | https://northpoint.hertzgroup.com/parking-3/ | 2026-12-04 | Approximate (storeys x 3.1) |
| 13081896 | Huntington Park Garage (unnamed in OSM; id is a relation) | 12.4 | 4 | Whole garage; weak, see notes | https://cuyahogacounty.gov/county-news/county-news-detail/2019/03/12/huntington-park-garage-update | 2026-12-04 | Approximate (storeys x 3.1), weak |
| 585215524 | Harbor Verandas | 9.6 | 3 | Whole building | https://www.news5cleveland.com/news/e-team/north-coast-harbor-harbor-verandas-project-development | 2026-12-04 | Approximate (storeys x 3.2) |
| 131429481 | Cleveland Lakefront Station | 4.0 | 1 | Whole building | https://subwaynut.com/amtrak/cleveland/index.php | 2026-12-04 | Approximate (storeys x 4.0) |
| 524120662 | Flat Iron Cafe | 8.0 | 2 | Whole building | https://www.flatironcafe.com/ | 2026-12-04 | Approximate (storeys x 4.0) |

Also viewed as a cross-check for the towers above: https://en.wikipedia.org/wiki/List_of_tallest_buildings_in_Cleveland (Justice Center 128 m / 26, Fifth Third Center 135.9 m / 27, North Point Tower 87 m / 20, Oswald Tower 85 m / 22, Landmark Office Towers 79 m / 22, Westin 68 m / 22, 200 Public Square 200.6 m / 46).

## Notes on conflicts and identification

- Ernst & Young Tower / Oswald Tower: the CTBUH page and the Wikipedia tallest-buildings list give 85 m and 22 floors. The Wikipedia article "Oswald Tower (building)" gives 330 ft (100.6 m) and 23 stories. 85 m is used.
- Justice Center: the Wikipedia infobox says 25 floors for the Courts Tower, the article text and the tallest-buildings list say 26.
- 200 Public Square: the article says 201 m and 45 floors; the tallest-buildings list says 200.6 m and 46.
- DoubleTree: the page viewed says 18 floors. Other booking listings that appeared only in search results say 17.
- North Point Parking Garage: the owner's parking page lists a "4-Story Garage" at 1111 East Ninth Street without naming it; parking sites give that address for the North Point Garage. A property listing seen only in search results says 5 storeys.
- Huntington Park Garage (13081896): the county notice names levels 1 to 4 but gives no total, and the identification rests on location (a fee-paying multi-storey garage north of the county courthouse at West 3rd Street). OSM id 13081896 here is a relation; the way with the same number is an unrelated road in Kansas.
- 190952280 is not the AECOM Building. AECOM (1300 East 9th) is way 190600104, with part 333533673 already tagged 77.11 m. 190952280 lies between 1300 and 1404 East 9th on the west side of the street, which is 1360 East 9th, the IMG Center.
- 229823875 and 227780774 overlap: the first is the Flats East Bank block, the second the tower inside it.

## Not sourced

Named buildings with no height or storey count on any page that could be opened:

- 41020259 Willard Park Garage. The engineer's project page (osborn-eng.com) only says "multi-level parking structure adjacent to City Hall". No level count found.
- 364566424 The Powerhouse (Woodland Avenue and West Side Railroad powerhouse, now the Greater Cleveland Aquarium). Pages viewed give floor area (70,000 sq ft) but no height.
- 172623124 SS William G. Mather. Wikipedia gives length 618 ft and beam 62 ft; no height above the water found.
- 166174337 USS Cod Submarine Memorial. No height looked up beyond the Wikipedia article, which gives none in the lines checked.
- 140019115 1301 E. 6th Street Garage. The operator page (propark.com) gives the address only.
- 341228765 The Sherwin-Williams Company - Breen Technical Center (601 Canal Rd). neo-trans.blog gives a 1948 laboratory building of 92,600 sq ft plus 1998 and 2005 additions, about 140,000 sq ft in all, but no storey count.
- 140019109 Cleveland Water (Carl B. Stokes Public Utilities Building, 1201 Lakeside Ave).
- 207984534 Otis Terminal.
- 449792050 Bardons and Oliver Building (1133 West 9th St, now Water Street Apartments per case.edu/ech). Lead only: listings in search results say 6 storeys (some say 7), built 1913; none could be opened.
- 190952277 Lincoln Building (1367 East 6th St). Lead only: an offering brochure in search results calls it "six-story", built 1917, with parking on floors 2 to 5; the brochure could not be opened.
- 429729038 Cleveland Thermal.
- 333522113 Old Stone Church. Sources give only the height of the steeple lost in 1857 (250 ft or 228 ft, they disagree); nothing for the present building or its 1999 steeple.
- 966237697 House of Blues, 366390729 McCrory Building, 1015118584 BrewDog Cleveland Outpost, 145629462 Mars Electric, 467463980 Cleveland Fire Station 5, 774730582 Cleveland Fire Department, 380025201 Barge 225, 968312896 Cro-Bar, 1087649749 Frank Morrison Building, 427402007 REBOL, 473435981 Slyman's, 7568504 Sunoco (appears twice in the input with the same id), 1080340178 Public Square / Tower City.
- Coast Guard and port buildings: 843333003 U.S. Coast Guard - Marine Safety Unit Cleveland, 843333004 U.S. Coast Guard - Station Cleveland Harbor, 843333005 Coast Guard Exchange, 843333015 U.S. Army Corps of Engineers, 1199260387 Port of Cleveland Main Gate, 1199260388 ILA Local 1317, 651742144 Hiring Hall, 1199260386 USCBP Cruise Terminal.

Unnamed footprints over about 2500 m2, identified but with no height source:

- 135935699: multi-storey garage of 200 Public Square (entrances on Superior and Euclid per abmparking.com; no level count).
- 101535932: parking structure on West 9th/West 10th beside The Archer Apartments (1215 West 10th St).
- 107493147: parking structure off West 9th St beside Crittenden Court.
- 13790740 and 1030233527: industrial buildings near 1391 to 1396 East 36th St.
- 968312899: near 3244 Hamilton Ave. 968312897: near 3598 Hamilton Ave. 968312898: near 3312 St. Clair Ave. 945559412: near 3252 Lakeside Ave East. 945560334: near 1457 East 40th St.
- 524120660: Flats west bank, reverse geocode 1641 Fall St. 1449929145: near 1856 Scranton Rd. 429729034: near 2360 Canal Rd. 220788491: Flats, beside the Towpath Trail.

Unnamed footprints under 2500 m2 were not researched.
