class_name UiKit
extends RefCounted
## Shared look for every screen: chunky rounded Fredoka text, rounded panels,
## drop shadows, orange primary / slate secondary / red destructive buttons
## (Chapter 10). Buttons scale to 0.96 on press and play a UI tap.

const ORANGE := Color("ff8a1e")
const ORANGE_DARK := Color("d96a08")
const SLATE := Color("3e5c8a")
const SLATE_DARK := Color("2b4268")
const RED := Color("e0453a")
const RED_DARK := Color("b5302a")
const GREEN := Color("4cc35a")
const GREEN_DARK := Color("2f9a45")
const CREAM := Color("fff6e0")
const NAVY := Color("16305c")
const NAVY_LIGHT := Color("24437a")
const GOLD := Color("ffd23f")
const DARK_PANEL := Color(0.07, 0.12, 0.24, 0.84)
const LIGHT_PANEL := Color(1.0, 0.97, 0.9, 0.96)
const INK := Color("22304a")
const MUTED := Color("8fa3c4")

static var _font: Font = null
static var _safe_cache := Vector4(-1, -1, -1, -1)


## Safe-area insets (left, top, right, bottom) in canvas units. On Android
## tablets this keeps text clear of the camera cutout and rounded corners.
static func safe_insets() -> Vector4:
	if _safe_cache.x >= 0.0:
		return _safe_cache
	_safe_cache = Vector4.ZERO
	if not OS.has_feature("mobile"):
		return _safe_cache
	var win_size := DisplayServer.window_get_size()
	var win_pos := DisplayServer.window_get_position()
	var safe := DisplayServer.get_display_safe_area()
	if win_size.x <= 0 or win_size.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
		return _safe_cache
	var vp := Vector2(1280.0, 720.0)
	var ml := Engine.get_main_loop()
	if ml is SceneTree and (ml as SceneTree).root != null:
		vp = (ml as SceneTree).root.get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return _safe_cache
	var sx := float(win_size.x) / vp.x
	var sy := float(win_size.y) / vp.y
	var l := maxf(float(safe.position.x - win_pos.x), 0.0) / sx
	var t := maxf(float(safe.position.y - win_pos.y), 0.0) / sy
	var r := maxf(float(win_pos.x + win_size.x - safe.end.x), 0.0) / sx
	var b := maxf(float(win_pos.y + win_size.y - safe.end.y), 0.0) / sy
	# Only cutout-sized insets are expected; cap them so a bad value cannot squeeze the UI.
	_safe_cache = Vector4(clampf(l, 0.0, 64.0), clampf(t, 0.0, 64.0), clampf(r, 0.0, 64.0), clampf(b, 0.0, 64.0))
	return _safe_cache


static func font() -> Font:
	if _font == null:
		var res = load("res://assets/fonts/Fredoka.ttf")
		if res is Font:
			_font = res
		else:
			_font = ThemeDB.fallback_font
	return _font


static func label(text: String, size: int = 28, color: Color = CREAM, outline_size: int = 0, outline_color: Color = Color(0.05, 0.08, 0.16, 0.9)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline_size > 0:
		l.add_theme_constant_override("outline_size", outline_size)
		l.add_theme_color_override("font_outline_color", outline_color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func stylebox(color: Color, radius: int = 24, shadow: bool = true, border_color: Color = Color(0, 0, 0, 0), border_width: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 6
	if shadow:
		sb.shadow_color = Color(0.0, 0.03, 0.1, 0.38)
		sb.shadow_size = 8
		sb.shadow_offset = Vector2(0, 5)
	if border_width > 0:
		sb.border_color = border_color
		sb.set_border_width_all(border_width)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.anti_aliasing = true
	return sb


static func panel(color: Color = DARK_PANEL, radius: int = 28, shadow: bool = true, border_color: Color = Color(0, 0, 0, 0), border_width: int = 0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", stylebox(color, radius, shadow, border_color, border_width))
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p


static func _lighten(c: Color, amount: float) -> Color:
	return c.lightened(amount)


static func button(text: String, color: Color = ORANGE, font_size: int = 32, min_size: Vector2 = Vector2(240, 72), text_color: Color = Color.WHITE) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", font())
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", text_color)
	b.add_theme_color_override("font_hover_color", text_color)
	b.add_theme_color_override("font_pressed_color", text_color)
	b.add_theme_color_override("font_focus_color", text_color)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.55))
	b.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.0, 0.35))
	b.add_theme_constant_override("outline_size", 4)
	var normal := stylebox(color, 22, true, _lighten(color, 0.28), 3)
	var hover := stylebox(_lighten(color, 0.1), 22, true, _lighten(color, 0.4), 3)
	var pressed := stylebox(color.darkened(0.14), 22, false, _lighten(color, 0.2), 3)
	var disabled := stylebox(Color(0.42, 0.48, 0.58, 0.9), 22, false, Color(1, 1, 1, 0.12), 3)
	normal.content_margin_left = 26
	normal.content_margin_right = 26
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.button_down.connect(func():
		b.pivot_offset = b.size * 0.5
		b.scale = Vector2(0.96, 0.96)
		Audio.play_ui())
	b.button_up.connect(func():
		b.scale = Vector2.ONE)
	b.pressed.connect(func():
		b.scale = Vector2.ONE)
	return b


static func gradient_rect(colors: Array, vertical: bool = true) -> TextureRect:
	var g := Gradient.new()
	var offs := PackedFloat32Array()
	var cols := PackedColorArray()
	for i in range(colors.size()):
		offs.append(float(i) / float(maxi(colors.size() - 1, 1)))
		cols.append(colors[i])
	g.offsets = offs
	g.colors = cols
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 64
	gt.height = 256
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1) if vertical else Vector2(1, 0)
	var tr := TextureRect.new()
	tr.texture = gt
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


static func full_rect(c: Control) -> Control:
	# The UI is laid out left-to-right (English copy). Without this, a tablet
	# set to a right-to-left system language (Hebrew, Arabic) mirrors every
	# container and pushes the screens off the left edge (v1.0.3).
	c.layout_direction = Control.LAYOUT_DIRECTION_LTR
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.offset_left = 0
	c.offset_top = 0
	c.offset_right = 0
	c.offset_bottom = 0
	return c
