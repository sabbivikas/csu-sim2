extends PanelContainer
## One shift's playable task (jobs agent, 4 Dec 2026): a short game that stands for the whole shift. Counter kinds
## (serve, orders, sandwich, pizza, coffee, tables, info, shelve, swipe, scan, idcheck, tutor) show a ticket and
## buttons; walking kinds (tour, rounds) list stops the player walks to (within STOP_R metres). Content comes from
## scripts/jobs/content.gd, seeded by the job and the shift, so it is the same on every device.
## The task runs at least MIN_SECS (the rules refuse a clock-out sooner: data/jobs.json rules.min_real_s) and at most
## MAX_SECS (walking kinds: WALK_SECS); then finished(done, errors) and the caller sends jobs.shift_end.
##   var t = preload("res://scripts/jobs/task.gd").new()
##   t.begin(main, job, task_def, seed); t.finished.connect(...)

signal finished(done: int, errors: int)

const C := preload("res://scripts/ui/common.gd")
const Content := preload("res://scripts/jobs/content.gd")
const MIN_SECS := 62.0
const MAX_SECS := 150.0
const WALK_SECS := 300.0
const STOP_R := 9.0

var main: Node
var job: Dictionary
var kind := ""
var target := 10
var done := 0
var errors := 0
var elapsed := 0.0
var walking := false
var over := false
var rng := RandomNumberGenerator.new()
var _round := {}
var _marked := []
var _step := 0
var _title: Label
var _ticket: Label
var _status: Label
var _grid: GridContainer
var _stops: Array = []
var _stop_i := 0


func begin(m: Node, j: Dictionary, def: Dictionary, seed: int) -> void:
	main = m
	job = j
	kind = str(j.get("task", "orders"))
	target = int(def.get("target", 10))
	rng.seed = seed
	walking = kind in ["tour", "rounds"]
	var s: float = main._hud_scale
	theme = C.theme(s)
	add_theme_stylebox_override("panel", C.panel_box(s, 14))
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	if walking:
		grow_vertical = Control.GROW_DIRECTION_END
		set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		offset_top = 96 * s
		offset_bottom = 96 * s
		custom_minimum_size = Vector2(420, 0) * s
	else:
		set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		custom_minimum_size = Vector2(560, 0) * s
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(8 * s))
	add_child(v)
	_title = C.label("%s · %s" % [str(j.get("place", "")), str(def.get("label", ""))], 16 * s)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_title)
	_ticket = C.label("", 20 * s)
	_ticket.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_ticket)
	_grid = GridContainer.new()
	_grid.columns = 3 if not C.is_phone(main) else 2
	_grid.add_theme_constant_override("h_separation", int(8 * s))
	_grid.add_theme_constant_override("v_separation", int(8 * s))
	v.add_child(_grid)
	_status = C.label("", 13 * s, C.DIM)
	v.add_child(_status)
	if walking:
		_stops = j.get("stops", [])
		_show_stop()
	else:
		_next_round()
	_update_status()


func _process(dt: float) -> void:
	if over:
		return
	elapsed += dt
	if walking and _stop_i < _stops.size() and main.player:
		var at: Array = _stops[_stop_i].at
		var p: Vector3 = main.player.global_position
		if Vector2(p.x - float(at[0]), p.z - float(at[1])).length() < STOP_R:
			done += 1
			_stop_i += 1
			_show_stop()
	var limit := WALK_SECS if walking else MAX_SECS
	if (done >= target and elapsed >= MIN_SECS) or elapsed >= limit:
		_finish()
	_update_status()


func _finish() -> void:
	over = true
	finished.emit(done, errors)


func _update_status() -> void:
	var limit := WALK_SECS if walking else MAX_SECS
	var left := maxf(0.0, limit - elapsed)
	var t := "Done %d of %d · mistakes %d · %d:%02d left" % [done, target, errors, int(left) / 60, int(left) % 60]
	if done >= target and elapsed < MIN_SECS:
		t = "All done. Wrapping up the shift… %d s" % int(ceil(MIN_SECS - elapsed))
	if walking and _stop_i < _stops.size() and main.player:
		var at: Array = _stops[_stop_i].at
		var p: Vector3 = main.player.global_position
		t += " · next stop %d m" % int(Vector2(p.x - float(at[0]), p.z - float(at[1])).length())
	_status.text = t


func _show_stop() -> void:
	if _stop_i < _stops.size():
		_ticket.text = "Stop %d of %d: %s" % [_stop_i + 1, _stops.size(), str(_stops[_stop_i].name)]
	else:
		_ticket.text = "Tour complete. Thank your group!"


# ---- counter rounds -------------------------------------------------------------------------------------------

func _next_round() -> void:
	if done >= target:
		_ticket.text = "Shift task complete."
		for c in _grid.get_children():
			c.queue_free()
		return
	_round = Content.make_round(kind, str(job.get("id", "")), rng)
	_marked = []
	_step = 0
	_ticket.text = str(_round.prompt)
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	var s: float = main._hud_scale
	for i in _round.options.size():
		var b := Button.new()
		b.text = str(_round.options[i])
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(168, 44) * s
		b.pressed.connect(_pick.bind(i, b))
		_grid.add_child(b)


## Test hook: answer the current round right (or wrong).
func auto(right := true) -> void:
	if walking or over or done >= target:
		return
	var ans: Array = _round.answer
	var btns := _grid.get_children()
	if not right:
		for i in _round.options.size():
			if not ans.has(i) and i != int(_round.get("final", -1)):
				_pick(i, btns[i])
				return
	var mode := str(_round.mode)
	if mode == "one":
		_pick(int(ans[0]), btns[int(ans[0])])
		return
	var fin := int(_round.get("final", -1))
	for i in ans:
		_pick(int(i), btns[int(i)])
	if mode == "set":
		_pick(fin, btns[fin])


func _pick(i: int, b: Button) -> void:
	if over:
		return
	var mode := str(_round.mode)
	var ans: Array = _round.answer
	if mode == "one":
		if ans.has(i):
			done += 1
		else:
			errors += 1
		_next_round()
	elif mode == "seq":
		if i == int(ans[_step]):
			_step += 1
			b.disabled = true
			if _step >= ans.size():
				done += 1
				_next_round()
		else:
			errors += 1
	elif mode == "set":
		if i == int(_round.final):
			if _marked.size() == ans.size():
				done += 1
				_next_round()
			else:
				errors += 1
		elif ans.has(i) and not _marked.has(i):
			_marked.append(i)
			b.disabled = true
		else:
			errors += 1
	_update_status()
