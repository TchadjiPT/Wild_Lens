class_name CrosshairDot
extends Control

var _highlighted: bool = false
var _blend: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func set_highlighted(highlight: bool) -> void:
	if _highlighted == highlight:
		return
	_highlighted = highlight
	set_process(true)


func _process(delta: float) -> void:
	var target := 1.0 if _highlighted else 0.0
	_blend = lerpf(_blend, target, clampf(delta * 16.0, 0.0, 1.0))
	if absf(_blend - target) < 0.005:
		_blend = target
		set_process(false)
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var dot_r := lerpf(3.0, 4.6, _blend)
	var outline_col := Color(0.04, 0.06, 0.05, lerpf(0.58, 0.78, _blend))
	var dot_col := Color(0.98, 0.97, 0.92, 0.80).lerp(Color(0.99, 0.86, 0.40, 0.98), _blend)

	if _blend > 0.02:
		var ring_r := lerpf(12.5, 9.2, _blend)
		var ring_col := Color(0.99, 0.86, 0.40, _blend * 0.62)
		draw_arc(center, ring_r, 0.0, TAU, 24, ring_col, 1.5, true)

	draw_circle(center, dot_r + 1.3, outline_col)
	draw_circle(center, dot_r, dot_col)
