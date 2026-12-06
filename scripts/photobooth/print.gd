extends Control
const STYLES := ["Y2K flash","Chrome","Glitter pink","Black & white film","Disposable camera","Pixel webcam"]
const TITLES := ["AFTERIMAGE","STAR CHROME","GLITTER CLUB","CONTACT SHEET","SUN BLEACHED","WEBCAM 2K"]
const PAPER := ["#f9eddb","#bccae0","#f69ac1","#282727","#f2bb5b","#cbd7bc"]
const INK := ["#462f40","#253257","#5a1749","#f5eee0","#593e26","#2c453d"]
const FILTER := preload("res://scripts/photobooth/print_filter.gdshader")
var style: int
var square: bool
var caption: String
var place: String
var date: String
var frames: Array[Rect2] = []
var font := ThemeDB.fallback_font
var heavy := FontVariation.new()

static func compose(parent: Node, photos: Array, options: Dictionary, location: String) -> Image:
	var viewport := SubViewport.new()
	var cols := 2 if options.layout == "square" else 1
	viewport.size = Vector2i(1240,1240) if cols==2 else Vector2i(640,2100)
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	parent.add_child(viewport)
	var sheet = load("res://scripts/photobooth/print.gd").new()
	sheet.style = int(options.style)
	sheet.square = cols==2
	sheet.date = options.date
	sheet.caption = options.caption
	sheet.place = location
	sheet.size = Vector2(viewport.size)
	viewport.add_child(sheet)
	sheet.assemble(photos,cols)
	await RenderingServer.frame_post_draw
	var result := viewport.get_texture().get_image()
	viewport.queue_free()
	return result

func assemble(photos: Array, cols: int) -> void:
	heavy.base_font = font
	heavy.variation_embolden = .7
	heavy.variation_transform = Transform2D(Vector2(1,0),Vector2(-.15,1),Vector2.ZERO)
	var width := (size.x-64.0-(cols-1)*16.0)/cols
	for i in 4:
		var rect := Rect2(Vector2(32+(i%cols)*(width+16),72+floori(float(i)/cols)*(width*.75+16)),Vector2(width,width*.75))
		frames.append(rect)
		var image := TextureRect.new()
		image.texture = ImageTexture.create_from_image(photos[i])
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.position = rect.position
		image.size = rect.size
		var effect := ShaderMaterial.new()
		effect.shader = FILTER
		effect.set_shader_parameter("style",style)
		effect.set_shader_parameter("exposure",float(i))
		image.material = effect
		add_child(image)
	# Borders, timestamps and type sit on top of the four exposures.
	var ink := Control.new()
	ink.draw.connect(_lettering.bind(ink))
	add_child(ink)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(PAPER[style]))
	if style == 1:
		for x in int(size.x):
			var value := .76+.22*cos(TAU*(x/size.x*1.3+.1))
			draw_line(Vector2(x,0),Vector2(x,size.y),Color(value*.94,value*.97,value),1.0)
	if style == 2:
		for i in 1400:
			var p := Vector2(fposmod(i*451.3,size.x),fposmod(i*757.77,size.y))
			draw_circle(p,1.0+i%3,Color("#fff0f8"))

func _lettering(ink: Control) -> void:
	var tint := Color(INK[style])
	ink.draw_string(heavy,Vector2(31,49),TITLES[style],HORIZONTAL_ALIGNMENT_LEFT,-1,36,tint)
	ink.draw_string(font,Vector2(size.x-203,45),"CSU   /   04",HORIZONTAL_ALIGNMENT_RIGHT,170,22,tint)
	for i in 4:
		var r := frames[i]
		ink.draw_rect(r.grow(2),tint,false,3)
		if style==0 or style==4:
			var stamp := date.replace("-",".")
			ink.draw_string_outline(font,r.end-Vector2(166,17),stamp,HORIZONTAL_ALIGNMENT_RIGHT,150,22,4,Color("#663728"))
			ink.draw_string(font,r.end-Vector2(166,17),stamp,HORIZONTAL_ALIGNMENT_RIGHT,150,22,Color("#ffbd68"))
		elif style==1 or style==2:
			for j in 3:
				var pos := r.position+Vector2(13+j*17,9+abs(j-1)*10) if i%2==0 else r.end-Vector2(12+j*18,11+abs(j-1)*10)
				var radius := 18.0 if j==1 else 9.0
				var pts := PackedVector2Array()
				for k in 8:
					pts.append(pos+Vector2.UP.rotated(k*PI/4)*(radius if k%2==0 else radius*.23))
				ink.draw_colored_polygon(pts,Color.WHITE)
		elif style==3:
			for y in range(int(r.position.y),int(r.end.y),44):
				ink.draw_rect(Rect2(8,y,11,17),Color("#ddd7cc"))
		else:
			ink.draw_string(font,r.position+Vector2(12,28),"REC   •   CAM 0%d" % (i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("#d8ffa7"))
	var foot := frames[-1].end.y+54
	ink.draw_string(heavy,Vector2(32,foot),"CSU  /  "+place,HORIZONTAL_ALIGNMENT_LEFT,size.x-60,31,tint)
	ink.draw_string(font,Vector2(32,foot+39),date,HORIZONTAL_ALIGNMENT_LEFT,-1,24,tint)
	if caption!="":
		ink.draw_multiline_string(font,Vector2(32,foot+83),caption,HORIZONTAL_ALIGNMENT_LEFT,size.x-64,25,2,tint)
