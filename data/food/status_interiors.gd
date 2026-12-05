extends RefCounted
## Regular service at the mapped Cleveland interiors, checked 2026-12-04.
## Sources and relocation details are in research/food-status-interiors.md.
const VENUES := {
	"Bombay Chaat": {
		"state": "active",
		"week": {"mon-sat": "11:30-00:30", "sun": "12:00-20:00"},
		"note": "2044 Euclid Ave, Cleveland, OH 44115. Destination Cleveland publishes the restaurant hours. Mon–Sat service continues past midnight.",
	},
	"Rascal House Pizza": {
		"state": "active",
		"week": {"mon-fri": "09:00-02:30", "sat-sun": "10:30-02:30"},
		"note": "1836 Euclid Ave, Cleveland, OH 44115. Downtown kitchen serves until 02:30 the following morning.",
	},
	"Sittoo's Lebanese Grill": {
		"state": "active",
		"week": {"daily": "11:00-20:00"},
		"note": "1625 Euclid Ave, Cleveland, OH 44115. Playhouse Square branch. The district dining guide supplies the closing time.",
	},
	"YumVillage": {
		"state": "closed",
		"week": {"daily": "closed"},
		"note": "Former interior at 2215 Chester Ave is closed. YumVillage moved to 2207 Chester Ave, Cleveland, OH 44114. Walk-in hours at the new address are unconfirmed.",
	},
	"Café Ah-Roma": {
		"state": "active",
		"week": {"mon-fri": "06:30-21:00", "sat": "06:30-17:30", "sun": "08:00-17:30"},
		"note": "2230 Euclid Ave, Cleveland, OH 44115. Cleveland café hours.",
	},
	"Yours Truly": {
		"state": "active",
		"week": {"mon-thu": "06:30-21:00", "fri-sat": "06:30-22:00", "sun": "07:30-21:00"},
		"note": "1228 Euclid Ave, Cleveland, OH 44115. Playhouse Square Kitchen & Bar.",
	},
	"Subway": {
		"state": "active",
		"week": {"mon-thu": "10:00-21:00", "fri": "10:00-20:00", "sat": "11:00-19:00", "sun": "closed"},
		"note": "2242 Euclid Avenue, Cleveland, OH 44115. Store 47302-0 lists Sunday closed.",
	},
	"Dunkin'": {
		"state": "active",
		"week": {"mon-sat": "06:00-15:45", "sun": "08:00-15:45"},
		"note": "1750 Euclid Avenue, Cleveland, OH 44115. Store 365608 lists a 15:45 close every day.",
	},
	"Pizza Hut": {
		"state": "active",
		"week": {"mon-thu": "10:30-24:00", "fri-sun": "10:30-01:00"},
		"note": "2211 Chester Ave, Suite B, Cleveland, OH 44114. Carryout counter hours. Fri–Sun service continues into the next morning.",
	},
}
