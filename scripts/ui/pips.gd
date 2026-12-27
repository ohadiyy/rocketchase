class_name Pips
extends Control
## Ten level pips for an upgrade row.

var value := 0
var max_value := Tuning.UPGRADE_MAX_LEVEL
var fill := Color("ffb31f")
var empty := Color(1, 1, 1, 0.16)


func _init(p_value: int = 0, p_max: int = Tuning.UPGRADE_MAX_LEVEL, p_size: Vector2 = Vector2(170, 16)) -> void:
	value = p_value
	max_value = p_max
	custom_minimum_size = p_size
	size = p_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var n := max_value
	var gap := 4.0
	var w := (size.x - gap * float(n - 1)) / float(n)
	for i in range(n):
		var r := Rect2(float(i) * (w + gap), 0.0, w, size.y)
		var sb := StyleBoxFlat.new()
		sb.bg_color = fill if i < value else empty
		sb.set_corner_radius_all(int(minf(w, size.y) * 0.5))
		draw_style_box(sb, r)
