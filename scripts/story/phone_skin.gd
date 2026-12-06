extends RefCounted
const PAPERS := ["Dusk","Campus","Midnight","Y2K"]
const DOCK := ["Messages","Map","Camera","Contacts"]

static func box(color: Color, radius: int, margin: int = 0) -> StyleBoxFlat:
	var skin := StyleBoxFlat.new()
	skin.bg_color = color
	skin.set_corner_radius_all(radius)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]: skin.set_content_margin(side,margin)
	return skin

static func ink(dark: bool) -> Color:
	return Color("#f1f3fa") if dark else Color("#18233a")

static func card(dark: bool) -> StyleBoxFlat:
	var skin := box(Color("#252b39") if dark else Color.WHITE,13,10)
	skin.shadow_color = Color(0.06,0.1,0.18,0.10)
	skin.shadow_size = 2
	skin.shadow_offset = Vector2(0,1)
	return skin

static func theme(dark: bool) -> Theme:
	var th := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Inter","Helvetica Neue","Arial","sans-serif"])
	th.default_font = font
	th.default_font_size = 15
	var text := ink(dark)
	for type in ["Label","Button","LineEdit","OptionButton","TextEdit","RichTextLabel"]:
		for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color","default_color"]:
			th.set_color(key,type,text)
	th.set_color("font_placeholder_color","LineEdit",Color("#aab6cc") if dark else Color("#596981"))
	th.set_color("caret_color","LineEdit",text)
	var normal := card(dark)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#36415a") if dark else Color("#e7edfb")
	for type in ["Button","OptionButton","LineEdit","TextEdit"]:
		th.set_stylebox("normal",type,normal)
		th.set_stylebox("hover",type,hover)
		th.set_stylebox("pressed",type,hover)
	var focus := box(Color.TRANSPARENT,12)
	focus.set_border_width_all(2)
	focus.border_color = Color("#729cf1")
	th.set_stylebox("focus","Button",focus)
	return th

static func label(caption: String, points: int, color: Color, bold := false) -> Label:
	var l := Label.new()
	l.text = caption
	l.add_theme_font_size_override("font_size",points)
	l.add_theme_color_override("font_color",color)
	if bold:
		var font := SystemFont.new()
		font.font_names = PackedStringArray(["Inter","Helvetica Neue","Arial","sans-serif"])
		font.font_weight = 700
		l.add_theme_font_override("font",font)
	return l
