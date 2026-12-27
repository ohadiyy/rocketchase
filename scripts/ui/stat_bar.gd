class_name StatBar
extends Control
## Rounded progress bar used for hull and the combo timer.

var value := 1.0
var fill_color := Color("4cc35a")
var back_color := Color(0.0, 0.0, 0.0, 0.38)
var _sb_back: StyleBoxFlat
var _sb_fill: StyleBoxFlat


func _init(w: float = 160.0, h: float = 20.0) -> void:
	custom_minimum_size = Vector2(w, h)
	size = Vector2(w, h)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sb_back = StyleBoxFlat.new()
	_sb_back.bg_color = back_color
	_sb_back.set_corner_radius_all(int(h * 0.5))
	_sb_fill = StyleBoxFlat.new()
	_sb_fill.bg_color = fill_color
	_sb_fill.set_corner_radius_all(int(h * 0.5))


func set_value(v: float) -> void:
	if absf(v - value) < 0.002:
		return
	value = clampf(v, 0.0, 1.0)
	queue_redraw()


func set_fill_color(c: Color) -> void:
	if c != fill_color:
		fill_color = c
		_sb_fill.bg_color = c
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_style_box(_sb_back, r)
	if value > 0.001:
		var w := maxf(size.x * value, float(size.y))
		draw_style_box(_sb_fill, Rect2(Vector2.ZERO, Vector2(w, size.y)))
