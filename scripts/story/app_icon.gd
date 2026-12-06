extends Control
## Original single-stroke glyphs, drawn at the current UI scale.
const STROKES := {
	"Messages":[[3,4,21,4,21,16,11,16,6,21,6,16,3,16,3,4]],
	"Contacts":[[4,3,20,3,20,21,4,21,4,3],[8,16,10,13,14,13,16,16],[10,8,12,6,14,8,12,11,10,8]],
	"Calendar":[[3,6,21,6,21,21,3,21,3,6],[3,10,21,10],[8,3,8,8],[16,3,16,8],[9,16,11,18,16,13]],
	"Map":[[2,6,9,3,15,6,22,3,22,18,15,21,9,18,2,21,2,6],[9,3,9,18],[15,6,15,21]],
	"School":[[2,8,12,3,22,8,12,13,2,8],[6,11,6,16,12,20,18,16,18,11]],
	"Jobs":[[3,7,21,7,21,20,3,20,3,7],[8,7,8,4,16,4,16,7],[3,12,12,15,21,12]],
	"Bank":[[2,9,12,3,22,9,2,9],[5,12,5,18],[12,12,12,18],[19,12,19,18],[2,21,22,21]],
	"Housing":[[2,12,12,3,22,12],[5,10,5,21,10,21,10,15,14,15,14,21,19,21,19,10]],
	"Tickets":[[2,6,21,6,21,10,18,12,21,14,21,18,2,18,2,14,5,12,2,10,2,6],[14,8,14,10],[14,14,14,16]],
	"Camera":[[2,7,7,7,9,4,15,4,17,7,22,7,22,20,2,20,2,7],[8,13,10,10,14,10,16,13,14,16,10,16,8,13]],
	"Photos":[[3,4,21,4,21,20,3,20,3,4],[4,17,10,11,14,15,17,12,21,16],[15,8,16,8]],
	"Settings":[[3,6,9,6],[13,6,21,6],[9,3,9,9,13,9,13,3,9,3],[3,17,13,17],[17,17,21,17],[13,14,13,20,17,20,17,14,13,14]]
}
const PALETTES := {
	"Messages":["5adb92","087b56"], "Contacts":["a9b8bf","52616e"], "Calendar":["f57780","ca3658","fff1e7"],
	"Map":["44c09c","409db6","8c76da"], "School":["ab83f4","6344be"], "Jobs":["c29577","79513e"],
	"Bank":["60b0ff","2857b5"], "Housing":["50cfc8","15776f"], "Tickets":["ffbb6a","da6723"],
	"Camera":["8794ac","3c465c"], "Photos":["ed76b3","b885dd","549ed0","55ba9c"], "Settings":["8794a9","505e73"]
}
static var textures := {}
var app := ""
var badge := 0
var max_side := 47.0

static func texture_for(name_: String) -> Texture2D:
	if textures.has(name_): return textures[name_]
	var stops := ""
	var colors: Array = PALETTES.get(name_,PALETTES.Messages)
	for i in colors.size():
		stops += '<stop offset="%f" stop-color="#%s"/>' % [float(i)/(colors.size()-1),colors[i]]
	var glyph := ""
	for stroke in STROKES.get(name_,STROKES.Messages):
		var points := ""
		for i in range(0,stroke.size(),2): points += "%s,%s " % [stroke[i],stroke[i+1]]
		glyph += '<polyline points="%s"/>' % points
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="112" height="112" viewBox="0 0 32 32"><defs><linearGradient id="wash" x2="0.7" y2="1">%s</linearGradient></defs><rect x=".5" y=".5" width="31" height="31" rx="8" fill="url(#wash)" stroke="#ffffff" stroke-opacity=".32" stroke-width=".5"/><g transform="translate(6,6) scale(.833)" fill="none" stroke="#fff" stroke-width="1.65" stroke-linecap="round" stroke-linejoin="round">%s</g></svg>' % [stops,glyph]
	var img := Image.new()
	img.load_svg_from_string(svg)
	textures[name_] = ImageTexture.create_from_image(img)
	return textures[name_]

func _draw() -> void:
	var side := minf(max_side,minf(size.x-4,size.y-2))
	if side <= 0: return
	var rect := Rect2((size-Vector2.ONE*side)/2,Vector2.ONE*side)
	draw_texture_rect(texture_for(app),rect,false)
	if badge > 0:
		var centre := Vector2(rect.end.x-3,rect.position.y+7)
		draw_circle(centre,9,Color("#c9324d"),true,-1,true)
		draw_string(ThemeDB.fallback_font,centre+Vector2(-9,4),str(mini(99,badge)),HORIZONTAL_ALIGNMENT_CENTER,18,11,Color.WHITE)
