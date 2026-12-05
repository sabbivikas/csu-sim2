extends RefCounted
## Rows are [menu label, US cents, display shape, approximate price].
## Marketplace meals include entry. Sources and counter assignments: docs/codex/campus-sources.md.

const ITEMS := {
	# Home, Grill
	"market_0": [
		["Blueberry pancake breakfast + entry", 900, "plate", false],
		["Hamburger lunch + entry", 1300, "burger", false],
		["General Tso's chicken lunch + entry", 1300, "bowl", false],
		["Crispy chicken sandwich lunch + entry", 1300, "sandwich", false],
		["Weekend brunch entry", 1200, "plate", false],
	],
	# Pizza, Pasta. Whole pizzas are separate front-desk pickup orders.
	"market_1": [
		["Pepperoni slice lunch + entry", 1300, "pizza", false],
		["Penne Alfredo lunch + entry", 1300, "bowl", false],
		["Mushroom slice lunch + entry", 1300, "pizza", false],
		["16-inch cheese pizza to go", 1400, "box", true],
		["16-inch pepperoni pizza to go", 1600, "box", true],
	],
	# Choolaah, Vegan, Soup
	"market_2": [
		["Choolaah chicken bowl lunch + entry", 1300, "bowl", false],
		["Three-bean chili lunch + entry", 1300, "bowl", false],
		["Chicken noodle soup lunch + entry", 1300, "bowl", false],
		["Paneer and rice lunch + entry", 1300, "bowl", false],
		["Oatmeal breakfast + entry", 900, "bowl", false],
	],
	# Deli, Salad, Fruit Bar, Dessert
	"market_3": [
		["Turkey and Swiss deli lunch + entry", 1300, "sandwich", false],
		["Spring mix salad lunch + entry", 1300, "salad", false],
		["Fruit and yogurt breakfast + entry", 900, "fruit", false],
		["Brownie with dinner + entry", 1300, "pastry", false],
	],
	"chick_fil_a": [
		["Original chicken sandwich", 525, "sandwich", true],
		["Waffle potato fries (medium)", 300, "fries", true],
		["Chicken nuggets (8 count)", 600, "box", true],
	],
	"viking_express": [
		["Grab-and-go sandwich", 650, "sandwich", true],
		["Botrista boba tea", 599, "cup", true],
		["Bag of chips", 200, "bag", true],
		["Botrista tropical smoothie", 599, "cup", true],
	],
	"starbucks": [
		["Caffè latte (grande)", 545, "coffee", true],
		["Bacon, Gouda and egg sandwich", 545, "sandwich", true],
		["Brewed coffee (grande)", 365, "coffee", true],
		["Butter croissant", 365, "pastry", true],
		["Cold brew (grande)", 445, "coffee", true],
	],
}
