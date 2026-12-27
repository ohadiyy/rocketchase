class_name GameIcon
extends Control
## Small vector icons drawn in code (no icon font, no emoji dependency).

var kind := "coin"
var base_color := Color.WHITE


func _init(p_kind: String = "coin", p_size: float = 40.0, p_color: Color = Color.WHITE) -> void:
	kind = p_kind
	base_color = p_color
	custom_minimum_size = Vector2(p_size, p_size)
	size = Vector2(p_size, p_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _pt(x: float, y: float, s: float, ox: float, oy: float) -> Vector2:
	return Vector2(ox + x / 100.0 * s, oy + y / 100.0 * s)


func _poly(pts: Array, color: Color, s: float, ox: float, oy: float) -> void:
	var arr := PackedVector2Array()
	for p in pts:
		arr.append(_pt(p[0], p[1], s, ox, oy))
	draw_colored_polygon(arr, color)


func _draw() -> void:
	var s := minf(size.x, size.y)
	var ox := (size.x - s) * 0.5
	var oy := (size.y - s) * 0.5
	match kind:
		"coin":
			var c := _pt(50, 50, s, ox, oy)
			draw_circle(c, s * 0.46, Color("c9860a"))
			draw_circle(c - Vector2(0, s * 0.03), s * 0.41, Color("ffd23f"))
			draw_circle(c - Vector2(0, s * 0.03), s * 0.30, Color("ffe886"))
			draw_circle(c - Vector2(0, s * 0.03), s * 0.12, Color("f0a51c"))
		"rocket":
			# White body, red nose and fins, orange flame, orange window. Points up.
			_poly([[50, 4], [68, 30], [70, 62], [62, 70], [38, 70], [30, 62], [32, 30]], Color("f7f4ee"), s, ox, oy)
			_poly([[50, 4], [64, 24], [36, 24]], Color("e8382e"), s, ox, oy)
			_poly([[30, 48], [12, 76], [30, 70]], Color("e8382e"), s, ox, oy)
			_poly([[70, 48], [88, 76], [70, 70]], Color("e8382e"), s, ox, oy)
			draw_circle(_pt(50, 42, s, ox, oy), s * 0.085, Color("3fa9f5"))
			_poly([[42, 70], [50, 98], [58, 70]], Color("ff9a1f"), s, ox, oy)
			_poly([[46, 70], [50, 88], [54, 70]], Color("ffe14d"), s, ox, oy)
		"heart":
			var c2 := _pt(50, 50, s, ox, oy)
			var r := s * 0.22
			draw_circle(c2 + Vector2(-r * 0.85, -r * 0.45), r * 1.05, Color("ff5a5f"))
			draw_circle(c2 + Vector2(r * 0.85, -r * 0.45), r * 1.05, Color("ff5a5f"))
			_poly([[14, 46], [86, 46], [50, 92]], Color("ff5a5f"), s, ox, oy)
			draw_circle(c2 + Vector2(-r * 0.95, -r * 0.6), r * 0.35, Color(1, 1, 1, 0.55))
		"lock":
			var body := Rect2(_pt(24, 44, s, ox, oy), Vector2(s * 0.52, s * 0.44))
			draw_rect(body, base_color)
			draw_arc(_pt(50, 46, s, ox, oy), s * 0.17, PI, TAU, 16, base_color, s * 0.085)
			draw_circle(_pt(50, 62, s, ox, oy), s * 0.07, Color(0.1, 0.12, 0.2, 0.85))
			draw_rect(Rect2(_pt(47.5, 64, s, ox, oy), Vector2(s * 0.05, s * 0.14)), Color(0.1, 0.12, 0.2, 0.85))
		"plane":
			_poly([[50, 4], [60, 34], [96, 58], [96, 68], [60, 58], [58, 80], [74, 92], [74, 98], [50, 90], [26, 98], [26, 92], [42, 80], [40, 58], [4, 68], [4, 58], [40, 34]], base_color, s, ox, oy)
		"engine":
			draw_rect(Rect2(_pt(28, 22, s, ox, oy), Vector2(s * 0.44, s * 0.4)), base_color)
			_poly([[34, 64], [44, 96], [50, 76], [56, 96], [66, 64]], Color("ff9a1f"), s, ox, oy)
		"fins":
			_poly([[10, 84], [40, 26], [56, 26], [34, 84]], base_color, s, ox, oy)
			_poly([[46, 84], [62, 26], [78, 26], [68, 84]], base_color, s, ox, oy)
			_poly([[70, 84], [80, 48], [92, 48], [88, 84]], base_color, s, ox, oy)
		"hull":
			_poly([[50, 6], [86, 20], [84, 58], [50, 94], [16, 58], [14, 20]], base_color, s, ox, oy)
			_poly([[50, 18], [74, 28], [72, 54], [50, 78], [28, 54], [26, 28]], Color(1, 1, 1, 0.32), s, ox, oy)
		"warhead":
			_poly([[50, 8], [68, 40], [80, 70], [20, 70], [32, 40]], base_color, s, ox, oy)
			draw_rect(Rect2(_pt(16, 72, s, ox, oy), Vector2(s * 0.68, s * 0.14)), Color(1, 1, 1, 0.5))
		"sensors":
			var c3 := _pt(50, 78, s, ox, oy)
			draw_circle(c3, s * 0.08, base_color)
			for i in range(3):
				draw_arc(c3, s * (0.2 + 0.17 * i), -PI * 0.82, -PI * 0.18, 16, base_color, s * 0.07)
		"aero":
			for i in range(3):
				var y := 28.0 + i * 22.0
				draw_line(_pt(10 + i * 8, y, s, ox, oy), _pt(82 - i * 8, y, s, ox, oy), base_color, s * 0.085, true)
				draw_circle(_pt(88 - i * 8, y, s, ox, oy), s * 0.055, base_color)
		"spark":
			_poly([[50, 6], [60, 40], [94, 50], [60, 60], [50, 94], [40, 60], [6, 50], [40, 40]], base_color, s, ox, oy)
		"boost":
			_poly([[54, 4], [20, 54], [44, 54], [34, 96], [82, 42], [56, 42]], base_color, s, ox, oy)
		_:
			draw_circle(Vector2(size.x, size.y) * 0.5, s * 0.3, base_color)
