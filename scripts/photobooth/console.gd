extends ColorRect
signal start_requested
signal exit_requested
signal pose_chosen(pose: String)
signal invite_requested
const Print := preload("res://scripts/photobooth/print.gd")
const Portrait := preload("res://scripts/photobooth/portrait.gd")
const POSES := {"Still":"still","Wave":"wave","Heart hands":"heart","Jump":"jump","Silly face":"silly","Dance · 1":"dance1","Dance · 2":"dance2","Dance · 3":"dance3","Yawn":"yawn"}
var lens := Portrait.new()
var style := OptionButton.new()
var layout_picker := OptionButton.new()
var caption := LineEdit.new()
var status := Label.new()
var form := HFlowContainer.new()
var shutter := Button.new()
var invite := Button.new()
var pose := OptionButton.new()
var timer_text := Label.new()
var flash := ColorRect.new()
var click := AudioStreamPlayer.new()
var meter := Label.new()

func button(text_: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text_
	b.custom_minimum_size.y = 44
	b.pressed.connect(action)
	return b

func _ready() -> void:
	color = Color("#211a30")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(lens)
	var column := VBoxContainer.new()
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 16
	column.offset_right = -16
	column.offset_top = 9
	column.offset_bottom = -12
	column.add_theme_constant_override("separation",6)
	var header := HBoxContainer.new()
	column.add_child(header)
	var title := Label.new()
	title.text = "✦  PHOTO BOOTH"
	title.add_theme_color_override("font_color",Color("#ffacd5"))
	title.add_theme_font_size_override("font_size",22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(button("Exit",func(): exit_requested.emit()))
	column.add_child(status)
	var film := TextureRect.new()
	film.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	film.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	film.texture = lens.get_texture()
	film.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(film)
	film.add_child(flash)
	flash.color = Color(1,1,1,0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	film.add_child(timer_text)
	timer_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	timer_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	timer_text.add_theme_font_size_override("font_size",82)
	timer_text.add_theme_constant_override("outline_size",5)
	column.add_child(form)
	form.alignment = FlowContainer.ALIGNMENT_CENTER
	for s in Print.STYLES: style.add_item(s)
	layout_picker.add_item("Classic strip")
	layout_picker.add_item("2 × 2 square")
	for item in [style,layout_picker,caption]:
		item.custom_minimum_size.y = 44
		form.add_child(item)
	caption.custom_minimum_size.x = 165
	caption.placeholder_text = "Caption (optional)"
	caption.max_length = 40
	shutter.text = "Start · 4 shots"
	shutter.custom_minimum_size.y = 44
	shutter.pressed.connect(func(): start_requested.emit())
	form.add_child(shutter)
	var actions := HFlowContainer.new()
	actions.alignment = FlowContainer.ALIGNMENT_CENTER
	column.add_child(actions)
	for name_ in POSES: pose.add_item(name_)
	pose.custom_minimum_size.y = 44
	pose.item_selected.connect(func(index): pose_chosen.emit(POSES[pose.get_item_text(index)]))
	actions.add_child(meter)
	actions.add_child(pose)
	invite.text = "Invite nearby"
	invite.custom_minimum_size.y = 44
	invite.pressed.connect(func(): invite_requested.emit())
	actions.add_child(invite)
	add_child(click)
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_8_BITS
	sound.mix_rate = 22050
	var pcm := PackedByteArray()
	pcm.resize(2205)
	var rng := RandomNumberGenerator.new()
	rng.seed = 301
	for i in pcm.size():
		var t := i/22050.0
		var amp := exp(-90*t)+.55*exp(-120*absf(t-.048))
		pcm[i] = int(85*rng.randf_range(-1,1)*amp) & 255
	sound.data = pcm
	click.stream = sound

func configure(host: bool, online: bool, location: String, count: int) -> void:
	status.text = "%s   /   %d of 4 in frame" % [location,count]
	form.visible = host
	invite.visible = online and count<4
	meter.text = "Pose"
	if not host: meter.text = "Host picks the style   ·   Pose"

func settings() -> Dictionary:
	return {"style":style.selected,"layout":"square" if layout_picker.selected else "strip","caption":caption.text.strip_edges()}

func expose() -> void:
	click.play()
	flash.color.a = .9
	create_tween().tween_property(flash,"color:a",0.0,.19)
