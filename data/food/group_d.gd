extends RefCounted
## Names and pre-tax prices checked 2026-12-04. See research/food-menus-2026-12-04.md.
const ITEMS := {
	"Viking Public House": [
		["Public Club", 1200, "d_public_club", false, "sandwich"],
		["Buffalo Chicken Pizza", 1200, "d_buffalo_pizza", false, "pizza"],
		["Mediterranean Salad", 1100, "d_mediterranean_salad", false, "salad"],
		["Signature Fish and Chips", 1800, "d_signature_fish", false, "plate"],
		["Fenn Onion Tower", 1000, "d_onion_tower", false, "plate"],
		["Big Texas Cheese Melt", 900, "d_texas_melt", false, "sandwich"],
	],
	"Bin 216": [
		["CAB Craft Sliders (2) + Patatas Bravas", 1800, "d_craft_sliders", false, "burger"],
		["Margherita Flatbread", 1800, "d_bin_flatbread", false, "pizza"],
		["Patatas Bravas", 1100, "d_patatas_bravas", false, "plate"],
		["Crab Cakes (3)", 2000, "d_crab_cakes", false, "plate"],
		["Chocolate Panna Cotta", 1000, "d_panna_cotta", false, "bowl"],
		["Salmon Wellington Bites (4)", 1900, "d_wellington_bites", false, "pastry"],
	],
	"Sushi En": [
		["Broadway Roll", 1650, "d_broadway_roll", false, "plate"],
		["Caterpillar Roll", 1500, "d_caterpillar_roll", false, "plate"],
		["California Roll", 575, "d_california_roll", false, "plate"],
		["Salmon (Sake) Nigiri", 350, "d_salmon_nigiri", false, "plate"],
		["Tamago (Sweet Egg) Nigiri", 275, "d_tamago_nigiri", false, "plate"],
		["Salmon Roe (Ikura) Nigiri", 550, "d_ikura_nigiri", false, "plate"],
	],
	"Republic Food and Drink": [
		["Roasted Half Chicken", 2499, "d_half_chicken", false, "plate"],
		["Republic Poutine", 1499, "d_republic_poutine", false, "fries"],
		["Potato-Cheddar Pierogi", 1499, "d_pierogi", false, "plate"],
		["French Onion Soup Crock", 899, "d_onion_crock", false, "bowl"],
		["Ahi Tuna “Nachos”", 1699, "d_ahi_nachos", false, "plate"],
		["Braised Short Rib", 3399, "d_short_rib", false, "plate"],
	],
	"Gochujang": [
		["Original 5pc Street Chicken", 750, "d_street_chicken", false, "plate"],
		["Sweet Fried Tteok (5pc)", 395, "d_sweet_tteok", false, "box"],
		["Potato Corn Dog", 600, "d_potato_corn_dog", false, "plate"],
		["Tteokbokki", 750, "d_tteokbokki", false, "bowl"],
		["Original Street Toast Sandwich", 850, "d_street_toast", false, "sandwich"],
		["Chicken Katsu Rice Bowl", 950, "d_chicken_katsu", false, "bowl"],
	],
	"Brel's": [
		["Shrimp Alfredo", 2800, "d_shrimp_alfredo", false, "bowl"],
		["Bourbon Glazed Norwegian Salmon", 3500, "d_bourbon_salmon", false, "plate"],
		["Chicken Gnocchi", 2500, "d_chicken_gnocchi", false, "bowl"],
		["Theater Steak Burger", 1900, "d_theater_burger", false, "burger"],
		["Lobster Bisque", 1100, "d_lobster_bisque", false, "bowl"],
		["Cleveland Cobb", 1900, "d_cleveland_cobb", false, "salad"],
	],
}
