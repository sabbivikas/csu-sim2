extends RefCounted
## Viking Food Co. directory checked 2026-12-04. The key selects a schedule in data/hours.json.
## A directory listing records service even when the simulation has no mapped counter for it.
const VENUES := {
	"market_0": {"state": "active", "key": "viking_marketplace"},
	"market_1": {"state": "active", "key": "viking_marketplace"},
	"market_2": {"state": "active", "key": "viking_marketplace"},
	"market_3": {"state": "active", "key": "viking_marketplace"},
	"chick_fil_a": {"state": "active", "key": "chick_fil_a"},
	"starbucks": {"state": "active", "key": "starbucks"},
	"viking_express": {"state": "active", "key": "viking_express"},
	"hissho_sushi": {"state": "active", "key": "hissho_sushi", "note": "Grubhub pickup in Berkman Hall. Suite unverified."},
	"the_link": {"state": "active", "key": "the_link"},
	"fit_bites": {"state": "active", "key": "fit_bites"},
	"vike_bites": {"state": "active", "key": "vike_bites"},
	"biz_bites": {"state": "active", "key": "biz_bites"},
	"market_on_euclid": {"state": "active", "key": "market_on_euclid"},
	"Viking Public House": {"state": "active", "key": "viking_public_house", "note": "Use walk-in service hours."},
	"Barrio": {"state": "closed", "key": "barrio", "note": "Former campus outlet. Current tenant of the former bay unverified."},
}
