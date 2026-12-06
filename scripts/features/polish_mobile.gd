extends Node
## polish: on touchscreens the map and one Menu button stay on the HUD. The
## other actions open in a scrollable panel with finger-sized hit targets.
var main: Node
var button: Button
var panel: PanelContainer
var actions: VBoxContainer
var original: VBoxContainer

func setup(game: Node) -> void:
	main = game
	if not main._is_phone() and not main._args.has("phone"):
		return
	_install.call_deferred()

func _install() -> void:
	original = main.get_meta("ui_column", null)
	if not original: return
	button = Button.new()
	button.text = "Phone" if main.features.has("smartphone") else "Campus menu"
	button.theme = original.theme
	button.custom_minimum_size = Vector2(78,44) * main._hud_scale
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	original.add_child(button)
	panel = PanelContainer.new()
	panel.theme = original.theme
	panel.hide()
	main._hud_layer.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	actions = VBoxContainer.new()
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(actions)
	var close := Button.new()
	close.text = "Close menu"
	close.custom_minimum_size.y = 44 * main._hud_scale
	actions.add_child(close)
	close.pressed.connect(_close)
	for child in original.get_children():
		if child == button or child.name == "Minimap": continue
		child.reparent(actions, false)
		child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for action in [child] + child.find_children("*","BaseButton",true,false):
			if action is BaseButton:
				action.custom_minimum_size.y = maxf(action.custom_minimum_size.y, 44 * main._hud_scale)
				action.pressed.connect(_close)
	var food = main.features.get("food")
	if food and food.economy:
		# Contextual order/eat stays one tap away while the campus menu is shut.
		food.button.reparent(original,false)
		food.button.custom_minimum_size.y = 44 * main._hud_scale
	if main.features.has("smartphone"):
		button.pressed.connect(main.features.smartphone.toggle)
	else:
		button.pressed.connect(open_menu)
	get_viewport().size_changed.connect(_fit)
	main.interiors.entry_hint.visibility_changed.connect(_fit_hint)
	preload("res://scripts/ui/common.gd").modal(main,panel)

func open_menu() -> void:
	_fit()
	panel.show()
	panel.move_to_front()
	preload("res://scripts/ui/common.gd").hold(main,"polish_menu",true)

func _fit() -> void:
	var vp := get_viewport().get_visible_rect().size
	var s: float = main._hud_scale
	panel.size = Vector2(minf(vp.x - 16, 360 * s), minf(vp.y - 16, 425 * s))
	panel.position = (vp - panel.size) * 0.5
	_fit_hint.call_deferred()

func _fit_hint() -> void:
	var touch = main.features.player_extras.touch
	if main.interiors.entry_hint.visible and touch:
		preload("res://scripts/polish/entrances.gd").position_hint(main.interiors.entry_hint, touch)

func _close() -> void:
	if not panel.visible: return
	panel.hide()
	preload("res://scripts/ui/common.gd").hold(main,"polish_menu",false)
