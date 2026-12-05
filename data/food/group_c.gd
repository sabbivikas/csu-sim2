extends RefCounted
## Menu prices in US cents. Sources and price qualifications in research/food-menus-2026-12-04.md.
const ITEMS := {
	"Subway": [
		["Steak Philly (6-inch)", 899, "c_steak_philly", false, "sandwich"],
		["Black Forest Ham (6-inch)", 699, "c_black_forest_ham", false, "sandwich"],
		["Meatball (6-inch)", 699, "c_meatball_sub", false, "sandwich"],
		["B.M.T. (6-inch)", 819, "c_bmt", false, "sandwich"],
		["Doritos Chicken Nachos", 649, "c_chicken_nachos", false, "box"],
		["All American Club (footlong)", 1429, "c_footlong_club", false, "sandwich"],
		["6 Pack Cookie Box", 479, "c_cookie_box", false, "box"],
	],
	"Dunkin'": [
		["Original Blend Iced Coffee (medium)", 415, "c_iced_coffee", true, "coffee"],
		["Bacon, Egg and Cheese (plain bagel)", 595, "c_bacon_egg_bagel", true, "sandwich"],
		["Hash Browns", 185, "c_hash_browns", true, "bag"],
		["Loaded Hash Browns", 485, "c_loaded_hash", true, "bowl"],
		["Bacon-Topped Avocado Toast", 525, "c_avocado_toast", true, "sandwich"],
		["Strawberry Frosted with Sprinkles Donut", 160, "c_strawberry_donut", true, "pastry"],
	],
	"Pizza Hut": [
		["Personal Pan Pizza", 719, "c_personal_pan", true, "pizza"],
		["Breadsticks", 767, "c_breadsticks", true, "box"],
		["Cinnamon Sticks", 816, "c_cinnamon_sticks", true, "box"],
		["Boneless Wings", 1133, "c_boneless_wings", true, "bowl"],
		["Cinnabon Mini Rolls", 914, "c_mini_rolls", true, "pastry"],
		["Big Dinner Box", 2439, "c_dinner_box", true, "box"],
	],
	"Hofbräuhaus Cleveland": [
		["Jumbo Pretzel", 1199, "c_jumbo_pretzel", false, "plate"],
		["Flammenkuchen Classic", 1699, "c_flammenkuchen", false, "pizza"],
		["Cleveland Style Beef Stroganoff", 2499, "c_stroganoff", false, "plate"],
		["Bratwurst", 1799, "c_bratwurst", false, "sandwich"],
		["Goulash Soup (bowl)", 799, "c_goulash", false, "bowl"],
		["Potato and Cheese Pierogi", 1899, "c_pierogi", false, "plate"],
	],
	"Moe's Tavern & Brewing": [
		["Meat at Moe's (10-inch)", 1900, "c_moes_meat", false, "pizza"],
		["Margherita (10-inch)", 1700, "c_moes_margherita", false, "pizza"],
		["Sourdough Pretzel", 1100, "c_sourdough_pretzel", false, "plate"],
		["Basket of Waffle Fries", 600, "c_waffle_basket", false, "fries"],
		["Gyro", 1400, "c_gyro", false, "sandwich"],
		["Mozzarella Triangles", 1100, "c_mozz_triangles", false, "plate"],
	],
	"Corbo's Bakery": [
		["Cassata Cake (slice)", 650, "c_cassata", true, "pastry"],
		["Sfogliatelle", 425, "c_sfogliatelle", true, "pastry"],
		["Traditional Cannoli", 500, "c_cannoli", true, "pastry"],
		["Lobster Tail (large)", 650, "c_lobster_tail", true, "pastry"],
		["Tiramisu", 750, "c_tiramisu", true, "pastry"],
		["Cream Puff", 300, "c_cream_puff", true, "pastry"],
	],
}
