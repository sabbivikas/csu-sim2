extends RefCounted
## IDs in established look fields remain short lowercase words accepted by the relay.
const EXTRA := {
	"hair":
	[
		["afro", "Afro"],
		["boxbraids", "Box braids"],
		["cornrows", "Cornrows"],
		["twists", "Two-strand twists"],
		["taper", "Taper"],
		["waves", "Waves"],
		["undercut", "Undercut"],
		["pixie", "Pixie"],
		["topknot", "Top knot"]
	],
	"hat":
	[
		["hijabwrap", "Wrapped hijab"],
		["sporthijab", "Sport hijab"],
		["niqab", "Niqab"],
		["patka", "Patka"],
		["kippah", "Kippah"],
		["headscarf", "Tied headscarf"],
		["gradcap", "Mortarboard"]
	],
	"top":
	[
		["kurta", "Kurta"],
		["kameez", "Kameez"],
		["sari", "Sari with blouse"],
		["dashiki", "Dashiki"],
		["aodai", "Áo dài"],
		["jeogori", "Jeogori"],
		["thobe", "Thobe"],
		["gown", "Academic gown"],
		["blazer", "Blazer"],
		["polo", "Work polo"]
	],
	"bottom": [["salwar", "Salwar"], ["chima", "Chima"], ["wide", "Wide trousers"]],
	"bag": [["tote", "Tote bag"]],
	"facialHair": [["chevron", "Chevron moustache"], ["pencil", "Pencil moustache"], ["fullbeard", "Full beard"]],
	"shoes": [["loafers", "Loafers"]]
}
const DYES := [
	"gloves",
	"bag",
	"audio",
	"hearing",
	"earring",
	"nose",
	"forehead",
	"scarf",
	"wrist",
	"neckwear",
	"glasses",
	"lanyard"
]
const FIELDS := {
	"makeup": [["none", "None"], ["rose", "Rose lip tint"], ["berry", "Berry lip tint"]], # wardrobe2
	"hatclip": [["none","None"],["claw","Claw clip"]], # wardrobe2
	"gloves": [["none", "None"], ["mittens", "Knit mittens"]],
	"ceremony": [["none", "None"], ["gradcap", "Mortarboard over headwear"]],
	"texture":
	[["natural", "As cut"], ["straight", "Straight"], ["wavy", "Wavy"], ["curly", "Curly"], ["coily", "Coily"]],
	"outerwear":
	[["none", "None"], ["jacket", "Jacket"], ["puffer", "Puffer"], ["coat", "Parka"], ["longcoat", "Long coat"], ["longpuffer", "Long quilted puffer"], ["varsity", "Varsity jacket"], ["fleece", "Sherpa fleece"], ["flannel", "Flannel overshirt"]],
	"textile": [["plain", "Plain"], ["stripe", "Stripes"], ["plaid", "Plaid"], ["print", "Geometric print"]],
	"audio": [["none", "None"], ["headphones", "Headphones"], ["earbuds", "Earbuds"]],
	"hearing": [["none", "None"], ["pair", "Behind-ear aids"]],
	"wrist": [["none", "None"], ["watch", "Watch"], ["bangle", "Bangle"], ["rings", "Stacked rings"]],
	"earring": [["none", "None"], ["studs", "Stud earrings"]],
	"nose": [["none", "None"], ["nosering", "Nose ring"]],
	"forehead": [["none", "None"], ["bindi", "Bindi"]],
	"cut": [["regular", "Regular"], ["boxed", "Boxy"], ["waisted", "Waisted"], ["relaxed", "Relaxed"]],
	"neckwear": [["none", "None"], ["keffiyeh", "Folded keffiyeh"], ["chain", "Oval-link chain"]]
}
const COVERS := ["facecover", "turban", "hijab", "hijabwrap", "sporthijab", "niqab", "patka", "headscarf"]
const PRESETS := {
	"Library layers": {"top":"graphic","bottom":"baggy","bag":"sling","shoes":"runner","topColor":0xd7a739,"pants":0x6d88a8,"hair":"flow"},
	"Studio critique": {"top":"flannel","textile":"plaid","bottom":"wide","shoes":"hightops","bag":"tote","topColor":0x9c2b2b},
	"Cold walk to class": {"top":"quarterzip","outerwear":"longpuffer","bottom":"cargo","shoes":"boots","hat":"beanie"},
	"Matching sweats": {"top":"hoodie","bottom":"jogger","pants":0x1c1d21,"topColor":0x1e2024,"shoes":"slides"},
	"Gallery opening": {"top":"slip","bottom":"midi","shoes":"platform","hair":"space","bag":"crossbody"}, # wardrobe2
	"Campus casual": {"top": "hoodie", "bag": "backpack", "topColor": 0x4a6a8f},
	"Green and white": {"top": "sweater", "topColor": 0x006747, "shoeColor": 0xe9e6de},
	"Snow day":
	{
		"gloves": "mittens",
		"top": "sweater",
		"outerwear": "puffer",
		"shoes": "boots",
		"hat": "beanie",
		"scarf": "yes"
	},
	"Rec Center": {"top": "tee", "bottom": "shorts", "shoes": "sneakers", "topColor": 0x70757d},
	"Interview": {"top": "blazer", "shoes": "loafers", "topColor": 0x1e2024, "pants": 0x1c1d21},
	"Campus shift": {"top": "polo", "lanyard": "yes", "pants": 0x1c1d21, "topColor": 0x27406b},
	"Graduation": {"top": "gown", "hat": "gradcap", "hatColor": 0x1e2024, "topColor": 0x1e2024},
	"Wrapped hijab and tunic": {"top": "kurta", "hat": "hijabwrap", "bottom": "wide"},
	"Modest activewear": {"top": "sweater", "bottom": "trousers", "hat": "sporthijab"},
	"Niqab and long sleeves": {"hat": "niqab", "top": "thobe", "hatColor": 0x1e2024},
	"Dastaar and sweater": {"hat": "turban", "top": "sweater"},
	"Kippah and shirt": {"hat": "kippah", "top": "shirt"},
	"Kurta and jeans": {"top": "kurta", "pants": 0x3b5a80},
	"Salwar kameez": {"top": "kameez", "bottom": "salwar", "topColor": 0x6a4c8c},
	"Occasion sari": {"top": "sari", "topColor": 0x6b1f2e},
	"Dashiki and trousers": {"top": "dashiki", "textile": "print", "topColor": 0xd7a739},
	"Wax-print shirt": {"top": "shirt", "textile": "print", "topColor": 0x5d6237},
	"Áo dài and trousers": {"top": "aodai", "bottom": "wide", "topColor": 0x7fb1cf},
	"Celebration hanbok": {"top": "jeogori", "bottom": "chima", "topColor": 0xf2efe7, "pants": 0x6d88a8},
	"Thobe": {"top": "thobe", "topColor": 0xf2efe7},
	"Keffiyeh and jacket": {"neckwear": "keffiyeh", "top": "jacket"}
}


static func choices(key: String, legacy: Dictionary) -> Array:
	if FIELDS.has(key):
		return FIELDS[key]
	var base: Array = legacy[key] + EXTRA.get(key, [])
	var items: Dictionary = preload("res://scripts/wardrobe2/inventory.gd").ITEMS.get(key,{}) # wardrobe2
	var seen := {}
	var options := []
	for entry in base:
		seen[entry[0]] = true
		options.append([entry[0], items.get(entry[0],entry[1])])
	for id in items:
		if not seen.has(id):
			options.append([id,items[id]])
	return options


static func preset(label: String, current: Dictionary) -> Dictionary:
	var result := current.duplicate()
	for key in [
		"gloves", "top", "bottom", "shoes", "bag", "hat", "scarf", "lanyard", "outerwear", "textile", "neckwear"
	]:
		result[key] = (
			{
				"top": "tee",
				"bottom": "trousers",
				"shoes": "sneakers",
				"scarf": "no",
				"lanyard": "no",
				"textile": "plain"
			}
			. get(key, "none")
		)
	result.ceremony = "none"
	result.merge(PRESETS[label], true)
	if (
		current.hat in COVERS + ["kippah"]
		and (not PRESETS[label].has("hat") or label in ["Snow day", "Graduation"])
	):
		result.hat = current.hat
		result.hatColor = current.hatColor
		if label == "Graduation":
			result.ceremony = "gradcap"

	return result


static func signature(look: Dictionary) -> String:
	var parts := PackedStringArray()
	for key in FIELDS:
		parts.append(look.get(key, FIELDS[key][0][0]))
	for k in DYES:
		if look.get(k + "Color", -1) != -1:
			parts.append(k + str(look[k + "Color"]))
	return "|".join(parts)


static func campus(look: Dictionary, shape: int, place: String) -> Dictionary:
	# Shape index limits draw calls. No wardrobe decision reads skin, body, name or origin.
	if look.hat == "gradcap":
		look.hat = "none"
	if look.bottom == "chima":
		look.bottom = "trousers"
	if shape in [0,5,8,12,15,21]: # wardrobe2
		var presets := [["graphic","baggy","sling"],["quarterzip","wide","tote"],["flannel","cargo","backpack"],["fleece","jogger","none"],["varsity","track","crossbody"],["hoodie","legging","backpack"]]
		var choice: Array = presets[[0,5,8,12,15,21].find(shape)]
		look.top = choice[0]
		look.bottom = choice[1]
		look.bag = choice[2]
	if shape in [4, 14, 19]:
		look.top = ["kurta", "dashiki", "kameez"][[4, 14, 19].find(shape)]
	if look.hat in ["hijab", "hijabwrap", "niqab", "sporthijab"]:
		if look.top == "tee":
			look.top = "sweater"
		if look.bottom == "shorts":
			look.bottom = "trousers"
	if shape == 14:
		look.textile = "print"
	if shape == 10:
		look.neckwear = "keffiyeh"
	# A finite set of independent shapes keeps the two crowd batches reusable.
	if shape in [1, 8, 15]:
		look.audio = "earbuds" if shape == 8 else "headphones"
	if shape == 11:
		look.hearing = "pair"
	if shape in [3, 9, 17]:
		look.wrist = "bangle" if shape == 17 else "watch"
	if shape in [0, 7, 12]:
		look.earring = "studs"
	if shape == 16:
		look.nose = "nosering"
	if shape == 2:
		look.forehead = "bindi"
	if place == "rec":
		look.top = "sweater" if shape % 3 == 0 or look.hat in COVERS else "tee"
		look.bottom = "trousers" if look.top == "sweater" else "shorts"
		look.bag = "none"
		look.lanyard = "no"
		look.shoes = "sneakers"
		look.neckwear = "none"
		look.indoorCoat = false
	elif place == "shift":
		look.top = "polo"
		look.lanyard = "yes"
		look.indoorCoat = false
	return look


static func for_weather(look: Dictionary, weather: String) -> Dictionary:
	var dressed := look.duplicate()
	if weather == "rain":
		dressed.outerwear = "jacket"
		dressed.outerColor = look.get("wcoatColor", look.topColor)
	elif weather == "warm" and look.top in ["sweater", "hoodie", "jacket"]:
		dressed.top = "shirt" if look.hat in COVERS else "tee"
	return dressed
