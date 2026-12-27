class_name SkyThumb
extends Control
## Rendered-style thumbnail for a sky card: sky gradient, sun, layered island
## silhouettes and water, drawn in the sky's own palette (no photo textures).

var sky_index := 0


func _init(p_index: int = 0, p_size: Vector2 = Vector2(196, 124)) -> void:
	sky_index = p_index
	custom_minimum_size = p_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var sky: Dictionary = SkyData.get_sky(sky_index)
	var w := size.x
	var h := size.y
	var horizon := h * 0.58
	# Sky gradient (bands).
	var top: Color = sky["sky_top"]
	var mid: Color = sky["sky_horizon"]
	var bands := 24
	for i in range(bands):
		var t := float(i) / float(bands - 1)
		var c := top.lerp(mid, t * t)
		draw_rect(Rect2(0.0, horizon * float(i) / float(bands), w, horizon / float(bands) + 1.0), c)
	# Sun.
	var sun_pos := Vector2(w * (0.72 if sky_index != 4 else 0.62), horizon * (0.38 if sky_index != 4 else 0.62))
	draw_circle(sun_pos, h * 0.11, Color(1.0, 0.95, 0.78, 0.95))
	draw_circle(sun_pos, h * 0.16, Color(1.0, 0.92, 0.7, 0.28))
	# Clouds.
	draw_circle(Vector2(w * 0.22, horizon * 0.32), h * 0.07, Color(1, 1, 1, 0.75))
	draw_circle(Vector2(w * 0.30, horizon * 0.30), h * 0.09, Color(1, 1, 1, 0.75))
	draw_circle(Vector2(w * 0.38, horizon * 0.33), h * 0.06, Color(1, 1, 1, 0.75))
	# Water.
	draw_rect(Rect2(0.0, horizon, w, h - horizon), sky["water"])
	draw_rect(Rect2(0.0, horizon, w, 2.0), sky["water"].lightened(0.35))
	# Far island silhouette (rock / snow tinted).
	var far_col: Color = (sky["rock"] as Color).lerp(sky["sky_horizon"], 0.35)
	var far := PackedVector2Array([Vector2(w * 0.06, horizon), Vector2(w * 0.22, horizon - h * 0.16), Vector2(w * 0.34, horizon - h * 0.06), Vector2(w * 0.46, horizon - h * 0.22), Vector2(w * 0.60, horizon - h * 0.07), Vector2(w * 0.72, horizon - h * 0.13), Vector2(w * 0.88, horizon), Vector2(w * 0.88, horizon + 1.0), Vector2(w * 0.06, horizon + 1.0)])
	if sky_index == 2 or sky_index == 4:
		# Snow caps.
		far[1].y -= h * 0.02
		far[3].y -= h * 0.03
	draw_colored_polygon(far, far_col)
	# Near island.
	var near := PackedVector2Array([Vector2(-10, horizon + h * 0.04), Vector2(w * 0.18, horizon - h * 0.10), Vector2(w * 0.40, horizon - h * 0.18), Vector2(w * 0.56, horizon - h * 0.07), Vector2(w * 0.74, horizon - h * 0.02), Vector2(w * 0.86, horizon + h * 0.05), Vector2(w * 0.86, h + 1.0), Vector2(-10, h + 1.0)])
	draw_colored_polygon(near, sky["grass"])
	# Sand shore strip.
	var shore := PackedVector2Array([Vector2(-10, horizon + h * 0.05), Vector2(w * 0.86, horizon + h * 0.06), Vector2(w * 0.86, horizon + h * 0.14), Vector2(-10, horizon + h * 0.13)])
	draw_colored_polygon(shore, sky["sand"])
	# A little lighthouse / volcano accent.
	if sky_index == 4:
		draw_colored_polygon(PackedVector2Array([Vector2(w * 0.36, horizon - h * 0.16), Vector2(w * 0.42, horizon - h * 0.34), Vector2(w * 0.48, horizon - h * 0.16)]), sky["rock"])
		draw_circle(Vector2(w * 0.42, horizon - h * 0.34), h * 0.025, Color(1.0, 0.55, 0.25))
	elif sky_index == 0 or sky_index == 1 or sky_index == 3:
		draw_rect(Rect2(w * 0.60, horizon - h * 0.15, w * 0.035, h * 0.13), Color("f7f3ea"))
		draw_rect(Rect2(w * 0.60, horizon - h * 0.12, w * 0.035, h * 0.025), Color("e4473c"))
		draw_colored_polygon(PackedVector2Array([Vector2(w * 0.594, horizon - h * 0.15), Vector2(w * 0.6175, horizon - h * 0.21), Vector2(w * 0.641, horizon - h * 0.15)]), Color("e4473c"))
	# Snow band for arctic / peaks.
	if sky_index == 2 or sky_index == 4:
		var snow: PackedVector2Array = []
		for p in far:
			snow.append(Vector2(p.x, p.y))
		draw_colored_polygon(PackedVector2Array([Vector2(w * 0.16, horizon - h * 0.10), Vector2(w * 0.22, horizon - h * 0.17), Vector2(w * 0.27, horizon - h * 0.10)]), sky["snow"])
		draw_colored_polygon(PackedVector2Array([Vector2(w * 0.40, horizon - h * 0.15), Vector2(w * 0.46, horizon - h * 0.235), Vector2(w * 0.52, horizon - h * 0.15)]), sky["snow"])
	# Border.
	draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.25), false, 2.0)
