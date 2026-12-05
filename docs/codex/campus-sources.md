# Student Center menu and price sources

These notes describe the initial campus catalog. The [dated field notes](../../research/food-menus-2026-12-04.md) cover the current items, verified floors, prices and photographic evidence.

Checked December 4, 2026 (Cleveland). The catalog covers seven modeled counters at 2121 Euclid Avenue. Prices are in US cents. The fourth field flags the price: `false` means a published CSU charge, `true` means an estimate for CSU. The food shapes are display props. [CSU Student Center](https://www.csuohio.edu/student-center)

## Viking Marketplace

Breakfast entry was $9, lunch or dinner $13, and weekend brunch $12 on the day checked. Each “+ entry” choice represents a visit with that food on the plate. The real dining hall charges once at the door and includes servings from multiple stations. The simulator sells one meal per purchase. The menu lists a selection from the week shown below. Breakfast, lunch, dinner and brunch orders unlock during their published meal periods on the Cleveland clock. [Viking Marketplace door rates and dated menus](https://vikingfoodco.mydininghub.com/en/location/viking-marketplace)

All four counters use the hours ID `viking_marketplace`. The four physical keys below come from the Student Center bake. The operator describes more than twelve stations. Across the five meal views for November 30–December 6 (Breakfast, Brunch, Lunch, Dinner and All Day), the published menu names eleven distinct sections after merging “Choolah” and “Choolaah.” The following arrangement covers every named section and makes no claim about its position in the real hall. [Marketplace weekly menu](https://vikingfoodco.mydininghub.com/en/location/viking-marketplace)

| Physical key | Published sections represented | Basis for the modeled dishes |
| --- | --- | --- |
| `market_0` | Home, Grill | Friday Home listed blueberry buttermilk pancakes at breakfast and General Tso’s chicken at lunch. Grill listed a hamburger and crispy chicken sandwich at lunch. Weekend brunch uses the published entry rate. |
| `market_1` | Pizza, Pasta | Friday lunch listed pepperoni and mushroom pizzas. The pasta choice pairs the listed penne and Alfredo sauce. |
| `market_2` | Choolaah, Vegan, Soup | Choolaah offered marinated chicken, paneer and basmati rice. Vegan listed three-bean chili. Soup listed chicken noodle soup at lunch and oatmeal at breakfast. |
| `market_3` | Deli, Salad, Fruit Bar, Dessert | The deli choice pairs listed turkey and Swiss. The salad uses spring mix, breakfast pairs fruit and yogurt, and the dessert choice represents a dinner with a fudge brownie. |

Crust & Co. To-Go also offers whole 16-inch cheese and pepperoni pizzas through Grubhub for front-desk pickup without hall admission. The simulator places these at `market_1` and displays both whole pies in takeout boxes. The operator page gave no pickup prices. The $14 cheese and $16 pepperoni amounts are game estimates as of December 4, 2026. [Viking Marketplace pickup description](https://vikingfoodco.mydininghub.com/en/location/viking-marketplace)

## Student Center retail

Each retail key is also its hours ID. The public CSU location pages confirmed the offerings below but supplied no shelf or counter prices when checked. All retail rows therefore have `true` in the fourth field.

| Key | CSU offering and modeled selection | Basis for prices on December 4, 2026 |
| --- | --- | --- |
| `chick_fil_a` | The licensed Manus Food Court page names the original sandwich, nuggets and waffle fries. The simulator offers those three as individual items. [Chick-fil-A at CSU](https://www.chick-fil-a.com/locations/oh/cleveland-state-university-manus-food-court) · [Campus operator](https://vikingfoodco.mydininghub.com/en/location/chick-fil-a) | $5.25 for the original sandwich uses a 2026 university food-court catering price as a proxy. Medium fries ($3) and eight nuggets ($6) are game estimates. [Utah Valley University, page 16](https://www.uvu.edu/catering/docs/2026-catering-menu_v10.pdf#page=16) |
| `viking_express` | The second-floor shop lists prepared meals, salty snacks and Botrista drinks. The sandwich and bag of chips represent its meal and snack categories. Boba tea and tropical smoothies are explicitly offered. [Viking Express](https://vikingfoodco.mydininghub.com/en/location/viking-express) | $5.99 for either Botrista drink uses another university’s published Botrista menu. The sandwich ($6.50) and chips ($2) are game estimates. [Northern Arizona University Green Scene menu, page 3](https://in.nau.edu/wp-content/uploads/sites/236/2025/09/2025_Green_Scene.pdf#page=3) |
| `starbucks` | CSU lists coffee, espresso drinks, breakfast sandwiches and pastries. The catalog selects representative Starbucks products within these categories. [CSU Starbucks](https://vikingfoodco.mydininghub.com/en/location/starbucks) | Prices use the University of Tennessee campus Starbucks menu: grande latte $5.45, grande brewed coffee $3.65, grande cold brew $4.45, bacon/Gouda/egg sandwich $5.45, butter croissant $3.65. Local sizes, stock and prices may differ. [Vol Dining Starbucks menu](https://dining.utk.edu/locations-and-menus/starbucks-menu/) |
