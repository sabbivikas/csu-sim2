extends Control
## A visit to the fictional gate lane lasts until the wallet closes.
const GREETING := "Welcome! Set your bag on the tray and walk through the arch."
const READY := "Bag check complete. You're through the arch! Please show your ticket."
const INK := Color("#c8eadc")
const GOLD := Color("#ffd28a")
const DURATION := 1.0

signal ready_to_present

var venue := ""
var event := ""
var progress := 0.0
var confirmed := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)

func begin(id: String, eid: String) -> void:
	venue = id
	event = eid
	progress = 0.0
	confirmed = false
	set_process(true)
	queue_redraw()

func cancel() -> void:
	venue = ""
	event = ""
	confirmed = false
	set_process(false)

func _process(delta: float) -> void:
	progress = minf(progress + delta / DURATION, 1.0)
	queue_redraw()
	if progress == 1.0:
		set_process(false)
		ready_to_present.emit()

# Showing the pass also finishes the symbolic walk for players advancing the conversation.
func confirm(id: String, eid: String) -> bool:
	if venue.is_empty() or venue != id or event != eid: return false
	progress = 1.0
	set_process(false)
	confirmed = true
	return true

func consume(id: String, eid: String) -> bool:
	var accepted := confirmed and venue == id and event == eid
	if accepted: cancel()
	return accepted

func _draw() -> void:
	# The bag settles onto its tray, then the visitor crosses the arch.
	var scale_factor := size.y / 44.0
	draw_set_transform(Vector2((size.x - 142.0 * scale_factor) * 0.5, 0), 0, Vector2.ONE * scale_factor)
	var bag_y := lerpf(5, 16, smoothstep(0, 0.4, progress))
	draw_arc(Vector2(25, bag_y + 3), 4, PI, TAU, 12, GOLD, 2, true)
	draw_rect(Rect2(16, bag_y + 3, 18, 13), GOLD)
	draw_polyline(PackedVector2Array([Vector2(4, 28), Vector2(8, 35), Vector2(42, 35), Vector2(46, 28)]), INK, 3, true)
	draw_polyline(PackedVector2Array([Vector2(91, 37), Vector2(91, 7), Vector2(117, 7), Vector2(117, 37)]), INK, 3, true)
	var walker_x := lerpf(68, 131, smoothstep(0.4, 1, progress))
	draw_circle(Vector2(walker_x, 17), 4, GOLD, true, -1, true)
	draw_line(Vector2(walker_x, 23), Vector2(walker_x, 30), GOLD, 5, true)
	draw_polyline(PackedVector2Array([Vector2(walker_x - 4, 37), Vector2(walker_x, 29), Vector2(walker_x + 4, 37)]), GOLD, 2, true)
