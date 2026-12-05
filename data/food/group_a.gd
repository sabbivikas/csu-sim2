extends RefCounted
## Prices in cents. The fourth field flags an approximate counter price.
const ITEMS := {
	"Bombay Chaat": [
		["Pani Puri", 1000, "a_pani_puri", true, "chaat"],
		["Samosa Ragda", 1300, "a_samosa_ragda", true, "chaat"],
		["Vada Pav", 1300, "a_vada_pav", true, "sandwich"],
		["Pav Bhaji", 1300, "a_pav_bhaji", true, "chaat"],
		["Chicken Biryani", 1800, "a_biryani", true, "bowl"],
		["Butter Chicken", 1950, "a_butter_chicken", true, "bowl"],
		["Masala Chai", 599, "a_masala_chai", true, "cup"],
	],
	"Rascal House Pizza": [
		["Pepperoni Extreme (medium)", 1699, "a_pepperoni_extreme", false, "pizza"],
		["Traditional Garlic Sesame Breadsticks", 649, "a_breadsticks", false, "plate"],
		["Waffle Fries", 349, "a_waffle_fries", false, "fries"],
		["Rascal Burger", 899, "a_rascal_burger", false, "burger"],
		["Roman Wrap", 799, "a_roman_wrap", false, "sandwich"],
		["Side Salad", 399, "a_side_salad", false, "salad"],
		["Pepperoni Pizza Slice", 412, "a_pepperoni_slice", true, "pizza"],
	],
	"Sittoo's Lebanese Grill": [
		["Chicken Shawarma Sandwich", 750, "a_shawarma", false, "sandwich"],
		["Falafel Sandwich", 725, "a_falafel", false, "sandwich"],
		["Lentil Soup", 495, "a_lentil", false, "bowl"],
		["Fattoush Salad", 795, "a_fattoush", false, "salad"],
		["Sittoo's Combo", 1275, "a_sittoos_combo", false, "plate"],
		["Small Signature Baklava Assortment", 700, "a_baklava", false, "pastry"],
	],
	"YumVillage": [
		["Sweet and Spicy Plantains", 600, "a_plantains", true, "plate"],
		["Ginger Curry Chickpeas", 600, "a_chickpeas", true, "bowl"],
		["Fufu", 350, "a_fufu", true, "bowl"],
		["Truffle Oil Greens", 600, "a_greens", true, "bowl"],
		["Egusi Soup", 600, "a_egusi", true, "bowl"],
		["Cool Village Meal", 1620, "a_cool_village", true, "plate"],
	],
	"Café Ah-Roma": [
		["Feisty Bagel Ah-Roma", 650, "a_feisty_bagel", false, "sandwich"],
		["Cleveland Bagel Ah-Roma", 550, "a_cleveland_bagel", false, "sandwich"],
		["Cranberry Turkey Wrap (full)", 975, "a_cranberry_wrap", false, "sandwich"],
		["Veggie Ah-Roma (full)", 775, "a_veggie_baguette", false, "sandwich"],
		["Café Mocha (small)", 500, "a_cafe_mocha", false, "coffee"],
		["Fruit Smoothie (small)", 545, "a_smoothie", false, "drink"],
	],
	"Yours Truly": [
		["Notso Fries (Notso size)", 950, "a_notso", false, "fries"],
		["Tuscan Chicken Wrap", 1350, "a_tuscan", false, "sandwich"],
		["Veggie Omelet", 1320, "a_veggie_omelet", false, "plate"],
		["Home Baked Apple Pie with ice cream", 830, "a_apple_pie", false, "pastry"],
		["YT Sliders", 1380, "a_sliders", false, "burger"],
		["Napa Spinach with grilled chicken", 1920, "a_napa", false, "salad"],
	],
}
