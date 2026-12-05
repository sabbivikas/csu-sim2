extends RefCounted
## A person's look: the old game's `csu.look` JSON (three.js src/character.js OPTIONS / DEFAULT_LOOK / cleanLook),
## so looks saved by the old game, and looks sent by old clients through the relay, load unchanged.
##
## A look is a plain Dictionary. Choice fields hold an id string; colour fields hold an int 0xRRGGBB, exactly as
## the old game stored them. Fields added in this rebuild (old clients ignore them, and their cleanLook falls back
## to its default for a value it does not know):
##   face: 'square', 'heart' (two more neutral face shapes)      facialHair: 'stubble', 'goatee'
##   scarf: 'no' / 'yes'  (worn in winter automatically; colour = hatColor)
##   eyes: 0..5  (eye colour index into EYES)                     features: 0..7  (nose/brow/lip variant)
## Use:  const Look = preload("res://scripts/people/look.gd")
##       var l := Look.clean(raw);  Look.random_look(seed);  Look.from_old_json(text);  Look.to_json(l)

const Styles := preload("res://scripts/wardrobe/catalog.gd") # styles
const OPTIONS := {
	"body": [["m", "Classic"], ["f", "Narrow shoulders"], ["slim", "Slim"], ["broad", "Broad"]],
	"top": [["hoodie", "Hoodie"], ["tee", "T-shirt"], ["jacket", "Jacket"], ["coat", "Winter coat"], ["sweater", "Sweater"],
		["shirt", "Shirt"], ["puffer", "Puffer"], ["longcoat", "Long coat"]],
	"bottom": [["trousers", "Trousers"], ["shorts", "Shorts"], ["skirt", "Skirt"]],
	"hat": [["none", "None"], ["cap", "Cap"], ["beanie", "Beanie"], ["turban", "Turban"], ["hijab", "Hijab"]],
	"shoes": [["sneakers", "Sneakers"], ["hightops", "High-tops"], ["boots", "Boots"]],
	"bag": [["none", "None"], ["backpack", "Backpack"]],
	"glasses": [["none", "None"], ["shades", "Sunglasses"], ["frames", "Frames"]],
	"hair": [["short", "Short"], ["long", "Long"], ["pony", "Ponytail"], ["buzz", "Buzz"], ["wavy", "Wavy"],
		["curly", "Curly"], ["coily", "Coily"], ["fade", "Fade"], ["bob", "Bob"], ["bun", "Bun"], ["braids", "Braids"],
		["locs", "Locs"], ["bald", "Bald"]],
	"face": [["oval", "Oval"], ["round", "Round"], ["angular", "Angular"], ["narrow", "Narrow"], ["square", "Square"], ["heart", "Heart"]],
	"facialHair": [["none", "None"], ["beard", "Beard"], ["moustache", "Moustache"], ["stubble", "Stubble"], ["goatee", "Goatee"]],
	"height": [["medium", "Medium"], ["short", "Short"], ["tall", "Tall"]],
	"lanyard": [["no", "None"], ["yes", "Lanyard"]],
	"scarf": [["no", "None"], ["yes", "Scarf"]],
	"hairColor": [0x241c18, 0x0e0d0f, 0x4a3324, 0x7d5a3a, 0xb58a4e, 0xd8bb78, 0x8e3f26, 0xbcb7b0, 0x3f7a6a, 0x7a4a8f],
	"skin": [0xc99a76, 0xf1d3b8, 0xe0b48f, 0xa9764f, 0x7d5236, 0x54372a, 0x38261f, 0x694332, 0x93684d, 0xb28362, 0xd9ab88, 0xf5dcc8],
	# Colour lists only grow at the end (old saves store the int). Crowd shader limits: topColor 16, pants 8,
	# hatColor 8, shoeColor 8, skin 16, hairColor 16 (shaders/people_crowd.gdshader palette indices).
	"topColor": [0x006747, 0xf2efe7, 0x1e2024, 0x70757d, 0x27406b, 0x9c2b2b, 0xd7a739, 0xc7673c, 0x6a4c8c, 0x7fb1cf, 0xe0a3b6,
		0x6b1f2e, 0x5d6237, 0x4a6a8f, 0xb08a5e, 0xb9a7d0],
	"pants": [0x2c3646, 0x1c1d21, 0x6b6f76, 0x7a6a52, 0x3d4f3a, 0x3b5a80, 0x6d88a8, 0xb9a582],
	"hatColor": [0x1e2024, 0x006747, 0xf2efe7, 0x9c2b2b, 0x27406b, 0xd7a739, 0x70757d, 0xb08a5e],
	"shoeColor": [0xe9e6de, 0x1c1d21, 0x7a4a2c, 0x9c2b2b, 0x27406b, 0x006747, 0x70757d, 0xb08a5e],
}
## Choice fields (by id) and colour fields (by value), as in the old game, plus the new choice fields.
const KINDS := ["body", "top", "hair", "bottom", "hat", "shoes", "bag", "glasses", "height", "face", "facialHair", "lanyard", "scarf"]
const COLOURS := ["hairColor", "skin", "topColor", "pants", "hatColor", "shoeColor"]
const OLD_KINDS := ["body", "top", "hair", "bottom", "hat", "shoes", "bag", "glasses", "height", "face", "facialHair", "lanyard"]
const EYES := [0x2a1d16, 0x3b2a1e, 0x5a4026, 0x4d5a3a, 0x3e5a72, 0x5d6a70]     # dark brown .. grey: index field "eyes"
const N_FEATURES := 8
const GREEN := 0x006747                  # CSU green: at most 1 in 6 people wear it (owner, 3 Dec 2026)
const COATS := ["coat", "puffer", "longcoat"]
## Random-look colour weights (placed by rule, no survey): neutrals and dark colours most, CSU green 6%.
const TOP_W := {0x006747: 6, 0xf2efe7: 8, 0x1e2024: 12, 0x70757d: 10, 0x27406b: 10, 0x9c2b2b: 5, 0xd7a739: 5, 0xc7673c: 3,
	0x6a4c8c: 3, 0x7fb1cf: 5, 0xe0a3b6: 4, 0x6b1f2e: 6, 0x5d6237: 6, 0x4a6a8f: 6, 0xb08a5e: 6, 0xb9a7d0: 5}
const COAT_W := {0x1e2024: 22, 0x27406b: 14, 0x70757d: 12, 0x5d6237: 8, 0xb08a5e: 8, 0x6b1f2e: 7, 0xf2efe7: 5, 0x4a6a8f: 4,
	0xd7a739: 4, 0x7fb1cf: 4, 0xe0a3b6: 3, 0xb9a7d0: 3, 0x9c2b2b: 3, 0x006747: 3}
const HAT_W := {0x1e2024: 22, 0x006747: 6, 0xf2efe7: 12, 0x9c2b2b: 10, 0x27406b: 14, 0xd7a739: 8, 0x70757d: 16, 0xb08a5e: 12}
const PANTS_W := {0x2c3646: 14, 0x1c1d21: 18, 0x6b6f76: 10, 0x7a6a52: 8, 0x3d4f3a: 6, 0x3b5a80: 22, 0x6d88a8: 12, 0xb9a582: 10}
const C := preload("res://scripts/ui/common.gd")
const STORE_KEY := "csu.look"
const DESKTOP_PATH := "user://csu.look.json"


static func defaults() -> Dictionary:
	var d := {"name": "", "outerColor": 0x1e2024} # styles
	for k in Styles.DYES: # styles: -1 keeps the original material
		d[k+"Color"] = -1
	for k in Styles.FIELDS:
		d[k] = Styles.FIELDS[k][0][0]
	for k in KINDS:
		d[k] = OPTIONS[k][0][0]
	for k in COLOURS:
		d[k] = OPTIONS[k][0]
	d["eyes"] = 0
	d["features"] = 0
	return d


static func ids(kind: String) -> Array:
	return Styles.choices(kind, OPTIONS).map(func(o): return o[0])


## Anything (saved data, a relay message, null) -> a valid look; unknown fields and values fall back to defaults
## (old cleanLook). Colours must be one of the listed swatches, as before; JSON numbers arrive as floats.
static func clean(raw) -> Dictionary:
	var o: Dictionary = preload("res://scripts/wardrobe/wire.gd").unpack(raw) if raw is Dictionary else {} # styles
	var out := defaults()
	var dyes := preload("res://scripts/wardrobe2/colour.gd").clean(o.get("dyes2")) # wardrobe2
	if not dyes.is_empty():
		out.dyes2 = dyes
	for k in Styles.DYES: # styles
		var v = o.get(k+"Color")
		if (v is int or v is float) and OPTIONS.hatColor.has(int(v)):
			out[k+"Color"] = int(v)
	if o.get("outerColor") is float or o.get("outerColor") is int: # styles
		if OPTIONS.topColor.has(int(o.outerColor)):
			out.outerColor = int(o.outerColor)
	for k in KINDS + Styles.FIELDS.keys():
		if o.has(k) and o[k] is String and ids(k).has(o[k]):
			out[k] = o[k]
	if o.get("hat") == "facecover": # styles: reserved wire placeholder
		out.hat = "facecover"
	for k in COLOURS:
		if o.has(k) and (o[k] is float or o[k] is int) and OPTIONS[k].has(int(o[k])):
			out[k] = int(o[k])
	if o.has("name") and o.name is String:
		var re := RegEx.create_from_string("[^\\p{L}\\p{N} _.-]")
		out.name = re.sub(String(o.name), "", true).strip_edges().substr(0, 16)
	for k in [["eyes", EYES.size()], ["features", N_FEATURES]]:
		if o.has(k[0]) and (o[k[0]] is float or o[k[0]] is int):
			out[k[0]] = clampi(int(o[k[0]]), 0, k[1] - 1)
	return out


static func from_old_json(text: String) -> Dictionary:
	var j := JSON.new()
	return clean(j.data if text != "" and j.parse(text) == OK else null)


## Same field names and value types as the old game: old clients can read what this writes.
static func to_json(look: Dictionary) -> String:
	return JSON.stringify(clean(look))


## A random look, the same for the same seed. Every option is open to every body type: hair, skirts, colours and
## head coverings are not tied to build or skin tone. Rates (approximate, chosen for a busy US campus, not from a
## survey): facial hair 22%, lanyard 13%, backpack 60%, sunglasses 8%, glasses 18%, cap/beanie 18%, hijab 5%,
## turban 2.5%. Colours are weighted (TOP_W ...): CSU green on about 6% of tops and hats, not the old crowd's
## quarter (owner, 3 Dec 2026: at most 1 in 6). Only csu.look fields: the crowd's extra clothing fields
## (pattern, wcoat, wcoatColor, indoorCoat) are added by crowd_mm.gd wardrobe_look().
static func random_look(seed_value: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash(seed_value) ^ 0x2121
	var l := defaults()
	for k in KINDS:
		var opts: Array = Styles.choices(k, OPTIONS) # styles
		l[k] = opts[r.randi() % opts.size()][0]
	for k in COLOURS:
		var opts: Array = OPTIONS[k]
		l[k] = opts[r.randi() % opts.size()]
	if l.top in COATS:                        # coats come from winter_dress(), not from the wardrobe
		l.top = ["hoodie", "tee", "jacket", "sweater", "shirt"][r.randi() % 5]
	l.scarf = "no"
	l.facialHair = "none" if r.randf() >= 0.22 else ["beard", "moustache", "stubble", "goatee"][r.randi() % 4]
	l.lanyard = "yes" if r.randf() < 0.13 else "no"
	l.bag = "backpack" if r.randf() < 0.6 else "none"
	var g := r.randf()
	l.glasses = "shades" if g < 0.08 else ("frames" if g < 0.26 else "none")
	var h := r.randf()
	l.hat = "hijab" if h < 0.05 else ("turban" if h < 0.075 else ("cap" if h < 0.165 else ("beanie" if h < 0.255 else "none")))
	if h >= 0.315 and h < 0.35: # wardrobe2
		l.hat = "bucket"
	if h >= 0.255 and h < 0.315: # styles: editor randomisation
		l.hat = Styles.EXTRA.hat[r.randi() % Styles.EXTRA.hat.size()][0]
	if l.facialHair != "none" and r.randf() < 0.25:
		l.facialHair = Styles.EXTRA.facialHair[r.randi() % Styles.EXTRA.facialHair.size()][0]
	if l.bag == "backpack" and r.randf() < 0.15:
		l.bag = "tote"
	l.topColor = pick(TOP_W, r.randf())
	l.hatColor = pick(HAT_W, r.randf())
	l.pants = pick(PANTS_W, r.randf())
	if r.randf() < 0.55:                       # natural hair colours most of the time
		l.hairColor = OPTIONS.hairColor[r.randi() % 5]
	l.eyes = r.randi() % EYES.size()
	l.features = r.randi() % N_FEATURES
	return l


## A weighted choice from {value: weight} with u in 0..1.
static func pick(weights: Dictionary, u: float) -> int:
	var total := 0.0
	for k in weights:
		total += weights[k]
	var acc := 0.0
	for k in weights:
		acc += weights[k] / total
		if u < acc:
			return k
	return weights.keys()[-1]


## The look with its coat on (the crowd's wcoat / wcoatColor, else a plain winter coat in the top colour).
static func coat_on(look: Dictionary) -> Dictionary:
	var w := look.duplicate()
	var style: String = look.get("wcoat", "coat")
	if look.get("outerwear", "none") != "none": # styles
		return outer_layer(look)
	if style != "none":
		w.innerTop = look.top # styles: keep longer hems visible beneath a coat
		w.innerColor = look.topColor
		w.top = style
		w.topColor = int(look.get("wcoatColor", look.topColor))
		w.pattern = 0
		w.textile = "plain" # styles: base print stays underneath
	elif w.top == "tee":
		w.top = "sweater"          # no coat, but not in a T-shirt either
	return w


## styles: a closed coat covers the base top but the saved selection remains available.
static func outer_layer(look: Dictionary) -> Dictionary:
	if look.get("outerwear", "none") == "none" or look.has("innerTop"):
		return look
	var dressed := look.duplicate()
	dressed.innerTop = look.top
	dressed.innerColor = look.topColor
	dressed.top = look.outerwear
	dressed.topColor = look.outerColor
	dressed.textile = "plain"
	return dressed

## Winter clothes: a coat, a scarf, trousers and boots, and a beanie for anyone bareheaded (old crowd.js dress()).
## Hijabs, turbans and caps are kept. A look without wcoat (the player's) gets the plain winter coat, as before.
static func winter_dress(look: Dictionary) -> Dictionary:
	var w := coat_on(look)
	w.scarf = "yes"
	if w.bottom == "shorts":
		w.bottom = "trousers"
	w.shoes = "boots"
	w.gloves = "mittens" # styles
	w.tights = "yes"            # skirts stay; legs are covered in the bottoms colour
	if w.hat == "none":
		w.hat = "beanie"
	return w


## Winter by the game date: November to March (Cleveland's cold months; owner, 3 Dec 2026), or deep snow.
static func is_winter(month: int, snow_cover := 0.0) -> bool:
	return cold_month(month) or snow_cover > 0.3


static func cold_month(month: int) -> bool:
	return month >= 11 or month <= 3


## The key of everything that changes the mesh (colours do not): looks with one key share one mesh.
static func shape_key(l: Dictionary) -> String:
	return str(l.get("innerTop","")) + "|" + Styles.signature(l) + "|" + "%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%d|%s" % [l.body, l.top, l.bottom, l.hat, l.shoes, l.bag, l.glasses,
		hair_shown(l), l.face, l.facialHair, l.lanyard, l.scarf, l.features, l.get("tights", "no")]


## Hair under a turban or hijab is not drawn (old people.js); a cap or beanie shows it below the brim.
static func hair_shown(l: Dictionary) -> String:
	return "bald" if l.hat in Styles.COVERS else l.hair


static func load_saved() -> Dictionary:
	var private_save := C.load_text("csu.look.covered") # styles: older renderers must not load this identity
	if not private_save.is_empty():
		return from_old_json(private_save)
	var look := from_old_json(C.load_text(STORE_KEY, DESKTOP_PATH))
	if look.hat in ["niqab", "facecover"]:
		save(look)
	return look


static func save(look: Dictionary) -> void:
	if look.get("hat") in ["niqab", "facecover"]: # styles
		C.save_text("csu.look.covered", to_json(look))
		C.save_text(STORE_KEY, "{}", DESKTOP_PATH)
	else:
		C.save_text(STORE_KEY, to_json(look), DESKTOP_PATH)
		if not C.load_text("csu.look.covered").is_empty():
			C.save_text("csu.look.covered", "")


static func rgb(hex: int) -> Color:
	return Color8((hex >> 16) & 255, (hex >> 8) & 255, hex & 255)
