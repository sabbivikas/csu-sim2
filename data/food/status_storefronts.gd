extends RefCounted
## Regular walk-in food hours in Cleveland local time. Checked 2026-12-04.
## See research/food-status-storefronts.md for house hours and exceptions.
const VENUES := {
	"Viking Public House": {
		"state": "active",
		"week": {"mon": "closed", "tue-sat": "11:00-21:00", "sun": "closed"},
		"note": "2300 Euclid Ave, CSU Administration Center. Pickup only 21:00–23:00 Tue–Sat. Campus breaks can change service.",
	},
	"Hofbräuhaus Cleveland": {
		"state": "active",
		"week": {"mon-thu": "11:00-21:00", "fri-sat": "11:00-23:00", "sun": "10:00-19:00"},
		"note": "1550 Chester Ave. The kitchen closes one hour before the beer hall. House closes at 22:00 Mon–Thu, midnight Fri–Sat and 20:00 Sun.",
	},
	"Moe's Tavern & Brewing": {
		"state": "active",
		"week": {"mon": "closed", "tue-thu": "16:00-21:00", "fri-sat": "16:00-23:00", "sun": "unknown"},
		"note": "1740 E 17th St. Wed–Thu bar close is unspecified. Fri–Sat bar closes at 02:00 the next day. Sun opens 12:30, closes around 18:00. Hours are flexible.",
	},
	"Corbo's Bakery": {
		"state": "active",
		"week": {"mon": "closed", "tue": "09:00-15:00", "wed-fri": "09:00-19:30", "sat": "12:00-19:30", "sun": "11:30-19:30"},
		"note": "1603 Euclid Ave, Playhouse Square bakery. Hours vary with performances. The September 2026 closure concerned the Little Italy pasta and pizza business.",
	},
	"Bin 216": {
		"state": "active",
		"week": {"mon": "closed", "tue-thu": "17:00-19:30", "fri-sat": "17:00-23:00", "sun": "16:00-19:00"},
		"note": "1515 Euclid Ave. Tue–Thu kitchen closes at 19:30 and bar closes at 23:00. Fri–Sun use house hours; Driftwood gives no separate kitchen close.",
	},
	"Sushi En": {
		"state": "active",
		"week": {"mon": "closed", "tue-thu": "11:00-15:00,16:00-20:30", "fri-sat": "11:00-15:00,16:00-21:00", "sun": "11:00-20:00"},
		"note": "1507 Euclid Ave, Sushi En Downtown. Tue–Sat has a 15:00–16:00 break. Sunday service is continuous.",
	},
	"Republic Food and Drink": {
		"state": "active",
		"week": {"mon": "closed", "tue-thu": "16:00-20:00", "fri-sat": "16:00-22:00", "sun": "15:00-19:00"},
		"note": "1425 Euclid Ave. Weekday lunch suspended during construction. Saturday and Sunday matinees can move opening to 11:00.",
	},
	"Gochujang": {
		"state": "active",
		"week": {"mon": "closed", "tue-sun": "11:00-20:00"},
		"note": "1350 Euclid Ave, Suite 110. The merchant ordering schedule and Playhouse Square dining guide agree.",
	},
	"Brel's": {
		"state": "active",
		"week": {"mon-thu": "06:30-10:30,17:00-21:00", "fri": "06:30-10:30,17:00-23:00", "sat": "07:00-11:00,16:00-23:00", "sun": "07:00-11:00,16:00-21:00"},
		"note": "1260 Euclid Ave, Crowne Plaza at Playhouse Square, lobby restaurant. Breakfast and dinner have separate sittings.",
	},
}
