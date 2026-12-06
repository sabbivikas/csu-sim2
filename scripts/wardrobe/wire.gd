extends RefCounted
const Catalog := preload("res://scripts/wardrobe/catalog.gd")
const DETAIL := ["outerColor", "scarf", "eyes", "features"]

## A legacy reader sees an existing silhouette while a v1 reader restores the selection.
const LEGACY := {
	"hair":
	{
		"crop": "short", "designbuzz": "short", "curtain": "short", "wolf": "short", "mullet": "short", "flow": "short", "space": "short", "butterfly": "short", "knotless": "short", "tips": "short",  # wardrobe2

		"afro": "coily",
		"boxbraids": "braids",
		"cornrows": "braids",
		"twists": "locs",
		"taper": "fade",
		"waves": "buzz",
		"undercut": "short",
		"pixie": "short",
		"topknot": "bun"
	},
	"hat":
	{
		"bucket": "cap",  # wardrobe2

		"hijabwrap": "hijab",
		"sporthijab": "hijab",
		"niqab": "facecover",
		"patka": "turban",
		"headscarf": "hijab",
		"kippah": "cap",
		"gradcap": "cap"
	},
	"top":
	{
		"quarterzip": "sweater", "fleece": "sweater", "longpuffer": "sweater", "varsity": "sweater", "flannel": "sweater", "graphic": "sweater", "slip": "sweater",  # wardrobe2

		"kurta": "shirt",
		"kameez": "shirt",
		"sari": "shirt",
		"dashiki": "tee",
		"aodai": "shirt",
		"jeogori": "jacket",
		"thobe": "longcoat",
		"gown": "longcoat",
		"blazer": "jacket",
		"polo": "shirt", "halfzip": "sweater", "trackjacket": "jacket", "chorecoat": "shirt", "denimjacket": "jacket"
	},
	"bottom": {
		"baggy": "trousers", "cargo": "trousers", "jogger": "trousers", "legging": "trousers", "track": "trousers", "midi": "trousers",  # wardrobe2
		"salwar": "trousers", "chima": "skirt", "wide": "trousers", "parachute": "trousers", "barrel": "trousers", "pleated": "trousers",
		"cargoskirt": "skirt"},
	"bag": {
		"sling": "backpack", "crossbody": "backpack",  # wardrobe2
		"tote": "backpack"},
	"facialHair": {"chevron": "moustache", "pencil": "moustache", "fullbeard": "beard"},
	"shoes": {
		"runner": "sneakers", "platform": "sneakers", "slides": "sneakers",  # wardrobe2
		"loafers": "sneakers"}
}


static func unpack(raw: Dictionary) -> Dictionary:
	var styles = raw.get("wardrobe")
	if not styles is Dictionary or styles.get("v") != 1:
		return raw
	var expanded := raw.duplicate()
	if styles.has("dyes2"): # wardrobe2
		expanded.dyes2 = styles.dyes2
	for k in LEGACY.keys() + Catalog.FIELDS.keys() + DETAIL + Catalog.DYES.map(func(k): return k + "Color"):
		if styles.has(k):
			expanded[k] = styles[k]
	return expanded


static func attach(out: Dictionary, look: Dictionary) -> void:
	var expanded := unpack(look)
	var extension := {"v": 1}
	var dyes := preload("res://scripts/wardrobe2/colour.gd").clean(expanded.get("dyes2")) # wardrobe2
	if not dyes.is_empty():
		extension.dyes2 = dyes
	for key in LEGACY:
		var selected = expanded.get(key)
		if selected != null and LEGACY[key].has(selected):
			extension[key] = selected
			out[key] = LEGACY[key][selected]
	for key in Catalog.FIELDS:
		var value = expanded.get(key)
		if value != null and value != Catalog.FIELDS[key][0][0]:
			extension[key] = value
	for key in DETAIL:
		if (
			expanded.has(key)
			and expanded[key] != {"outerColor": 0x1e2024, "scarf": "no", "eyes": 0, "features": 0}[key]
		):
			extension[key] = expanded[key]
	for k in Catalog.DYES:
		if expanded.get(k + "Color", -1) != -1:
			extension[k + "Color"] = expanded[k + "Color"]
	if extension.size() > 1:
		out.wardrobe = extension
