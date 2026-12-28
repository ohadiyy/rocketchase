class_name Hud
extends CanvasLayer
## In-flight HUD, pause menu and results panel (Chapters 3.9-3.11, 10).
## Built in code. All HUD elements keep clear of the center 40% of the screen.

signal pause_pressed
signal boost_down
signal boost_up
signal resume_pressed
signal restart_pressed
signal quit_pressed
signal fly_again_pressed
signal upgrades_pressed
signal menu_pressed

const SAFE := 22.0
const MARGIN_EDGE := 48.0

var game: Node = null
var camera_rig: CameraRig = null
var flip_hud := false

var _root: Control
var _hud_layer: Control
var _overlay: ColorRect
var _damage_flash: ColorRect
var _markers: MarkerLayer
var _popup_layer: Control
var _popup_last_msec := 0
var _popup_stack := 0

var _hull_panel: PanelContainer
var _hull_bar: StatBar
var _hull_label: Label
var _wallet_panel: PanelContainer
var _cash_label: Label
var _total_label: Label
var _pause_btn: Button
var _speed_panel: PanelContainer
var _speed_label: Label
var _alt_label: Label
var _ceiling_label: Label
var _boost_btn: Button
var _combo_panel: PanelContainer
var _combo_label: Label
var _combo_bar: StatBar
var _hint_label: Label

var _pause_root: Control
var _pause_panel: PanelContainer
var _results_root: Control
var _results_panel: PanelContainer
var _res_headline: Label
var _res_values: Dictionary = {}
var _res_badges: Dictionary = {}
var _res_banner: Label
var _upgrades_btn: Button
var _upgrade_dot: Control
var _res_cash_shown := 0.0
var _time := 0.0
var _last_cash := -1
var _last_wallet := -1
var _last_speed := -1
var _last_alt := -99999
var _last_hull_text := ""
var _hull_pulse := 0.0
var _safe := Vector4.ZERO


func _ready() -> void:
	layer = 5
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(_root)
	add_child(_root)
	_root.resized.connect(_layout)
	_overlay = ColorRect.new()
	_overlay.color = Color(1, 1, 1, 0.0)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(_overlay)
	_root.add_child(_overlay)
	_damage_flash = ColorRect.new()
	_damage_flash.color = Color(1.0, 0.25, 0.2, 0.0)
	_damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(_damage_flash)
	_root.add_child(_damage_flash)
	# Markers sit under the HUD so panels and buttons are never covered by them.
	_markers = MarkerLayer.new()
	_markers.hud = self
	_root.add_child(_markers)
	UiKit.full_rect(_markers)
	_hud_layer = Control.new()
	_hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(_hud_layer)
	_root.add_child(_hud_layer)
	_popup_layer = Control.new()
	_popup_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(_popup_layer)
	_root.add_child(_popup_layer)
	_build_hud()
	_build_pause()
	_build_results()
	_layout()


func _build_hud() -> void:
	# --- Hull (top left, or top right when flipped) ---
	_hull_panel = UiKit.panel(UiKit.DARK_PANEL, 22)
	_hull_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(GameIcon.new("heart", 34, UiKit.RED))
	_hull_bar = StatBar.new(170, 24)
	_hull_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox.add_child(_hull_bar)
	_hull_label = UiKit.label("100", 28, UiKit.CREAM)
	hbox.add_child(_hull_label)
	_hull_panel.add_child(hbox)
	_hud_layer.add_child(_hull_panel)

	# --- Wallet (top right): run cash counting up, wallet below ---
	_wallet_panel = UiKit.panel(UiKit.DARK_PANEL, 22)
	_wallet_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(GameIcon.new("coin", 32, UiKit.GOLD))
	_cash_label = UiKit.label("+0", 36, UiKit.GOLD)
	h.add_child(_cash_label)
	v.add_child(h)
	_total_label = UiKit.label("Wallet 0", 19, UiKit.CREAM)
	_total_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_total_label)
	_wallet_panel.add_child(v)
	_hud_layer.add_child(_wallet_panel)

	# --- Pause button ---
	_pause_btn = UiKit.button("II", UiKit.SLATE, 26, Vector2(64, 64))
	_pause_btn.pressed.connect(func(): pause_pressed.emit())
	_hud_layer.add_child(_pause_btn)

	# --- Speed + altitude (bottom left) ---
	_speed_panel = UiKit.panel(UiKit.DARK_PANEL, 22)
	_speed_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", -4)
	sv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speed_label = UiKit.label("0 km/h", 44, UiKit.CREAM)
	sv.add_child(_speed_label)
	_alt_label = UiKit.label("0 m", 22, UiKit.MUTED)
	sv.add_child(_alt_label)
	_ceiling_label = UiKit.label("SERVICE CEILING", 20, UiKit.ORANGE)
	_ceiling_label.visible = false
	sv.add_child(_ceiling_label)
	_speed_panel.add_child(sv)
	_hud_layer.add_child(_speed_panel)

	# --- BOOST button (bottom right) ---
	_boost_btn = UiKit.button("BOOST", UiKit.ORANGE, 32, Vector2(160, 100))
	_boost_btn.text = "BOOST"
	_boost_btn.button_down.connect(func():
		Audio.play_ui()
		boost_down.emit())
	_boost_btn.button_up.connect(func(): boost_up.emit())
	_hud_layer.add_child(_boost_btn)

	# --- Combo meter (center top, after the second chained hit) ---
	_combo_panel = UiKit.panel(UiKit.DARK_PANEL, 20, true, UiKit.ORANGE, 2)
	_combo_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 4)
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_label = UiKit.label("COMBO ×1.1", 30, UiKit.GOLD)
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(_combo_label)
	_combo_bar = StatBar.new(220, 12)
	_combo_bar.fill_color = UiKit.ORANGE
	_combo_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cv.add_child(_combo_bar)
	_combo_panel.add_child(cv)
	_combo_panel.visible = false
	_hud_layer.add_child(_combo_panel)

	# --- Hint text (first runs) ---
	_hint_label = UiKit.label("", 36, UiKit.CREAM, 12)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.visible = false
	_hud_layer.add_child(_hint_label)


func _build_pause() -> void:
	_pause_root = Control.new()
	_pause_root.visible = false
	UiKit.full_rect(_pause_root)
	_root.add_child(_pause_root)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.06, 0.14, 0.66)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	UiKit.full_rect(dim)
	_pause_root.add_child(dim)
	_pause_panel = UiKit.panel(UiKit.DARK_PANEL, 34, true, UiKit.ORANGE, 4)
	_pause_root.add_child(_pause_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := UiKit.label("PAUSED", 58, UiKit.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var b_resume := UiKit.button("Resume", UiKit.ORANGE, 34, Vector2(360, 76))
	b_resume.pressed.connect(func(): resume_pressed.emit())
	v.add_child(b_resume)
	var b_restart := UiKit.button("Restart", UiKit.SLATE, 34, Vector2(360, 76))
	b_restart.pressed.connect(func(): restart_pressed.emit())
	v.add_child(b_restart)
	var b_quit := UiKit.button("Quit to Menu", UiKit.RED, 34, Vector2(360, 76))
	b_quit.pressed.connect(func(): quit_pressed.emit())
	v.add_child(b_quit)
	for c in v.get_children():
		if c is Button:
			(c as Button).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_pause_panel.add_child(v)


func _add_row(parent: VBoxContainer, key: String, title: String, value_size: int = 28) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var name_l := UiKit.label(title, 26, UiKit.CREAM)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_l)
	var badge := UiKit.label("New best!", 19, UiKit.ORANGE)
	badge.visible = false
	row.add_child(badge)
	var val := UiKit.label("", value_size, UiKit.GOLD)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(val)
	parent.add_child(row)
	_res_values[key] = val
	_res_badges[key] = badge


func _build_results() -> void:
	_results_root = Control.new()
	_results_root.visible = false
	UiKit.full_rect(_results_root)
	_root.add_child(_results_root)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.06, 0.14, 0.56)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	UiKit.full_rect(dim)
	_results_root.add_child(dim)
	_results_panel = UiKit.panel(UiKit.DARK_PANEL, 34, true, UiKit.ORANGE, 4)
	_results_root.add_child(_results_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_res_headline = UiKit.label("CRASHED!", 64, UiKit.GOLD)
	_res_headline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_res_headline)
	_add_row(v, "planes", "Planes downed")
	_add_row(v, "combo", "Best combo")
	_add_row(v, "time", "Flight time")
	_add_row(v, "distance", "Distance")
	var sep := HSeparator.new()
	sep.modulate = Color(1, 1, 1, 0.22)
	v.add_child(sep)
	_add_row(v, "cash", "Cash earned", 50)
	_add_row(v, "wallet", "Wallet total", 30)
	_res_banner = UiKit.label("", 25, UiKit.GREEN)
	_res_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_res_banner.visible = false
	v.add_child(_res_banner)
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 6)
	v.add_child(pad)
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 14)
	var b_fly := UiKit.button("Fly Again", UiKit.ORANGE, 30, Vector2(204, 72))
	b_fly.pressed.connect(func(): fly_again_pressed.emit())
	btns.add_child(b_fly)
	_upgrades_btn = UiKit.button("Upgrades", UiKit.SLATE, 30, Vector2(204, 72))
	_upgrades_btn.pressed.connect(func(): upgrades_pressed.emit())
	_upgrade_dot = ColorRect.new()
	_upgrade_dot.color = UiKit.RED
	_upgrade_dot.custom_minimum_size = Vector2(18, 18)
	_upgrade_dot.size = Vector2(18, 18)
	_upgrade_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_upgrade_dot.position = Vector2(204 - 12, -4)
	_upgrade_dot.visible = false
	_upgrades_btn.add_child(_upgrade_dot)
	btns.add_child(_upgrades_btn)
	var b_menu := UiKit.button("Menu", UiKit.SLATE, 30, Vector2(170, 72))
	b_menu.pressed.connect(func(): menu_pressed.emit())
	btns.add_child(b_menu)
	v.add_child(btns)
	_results_panel.add_child(v)


func _layout() -> void:
	if _root == null:
		return
	var vs := _root.size
	_safe = UiKit.safe_insets()
	var il := _safe.x
	var it := _safe.y
	var ir := _safe.z
	var ib := _safe.w
	var ml := SAFE + il
	var mt := SAFE + it
	var mr := SAFE + ir
	var mb := SAFE + ib
	var aw := vs.x - il - ir
	var ah := vs.y - it - ib
	# Hull panel: top left (top right when flipped).
	_hull_panel.position = Vector2(vs.x - mr - 344 if flip_hud else ml, mt)
	_hull_panel.size = Vector2(344, 62)
	# Wallet: top right (top left when flipped).
	_wallet_panel.position = Vector2(ml if flip_hud else vs.x - mr - 300, mt)
	_wallet_panel.size = Vector2(300, 80)
	# Pause button next to the wallet.
	if flip_hud:
		_pause_btn.position = Vector2(ml + 300 + 10, mt)
	else:
		_pause_btn.position = Vector2(vs.x - mr - 300 - 10 - 68, mt)
	_pause_btn.size = Vector2(68, 68)
	# Speed panel: bottom left (bottom right when flipped).
	_speed_panel.position = Vector2(vs.x - mr - 272 if flip_hud else ml, vs.y - mb - 104)
	_speed_panel.size = Vector2(272, 104)
	# BOOST button: bottom right (bottom left when flipped).
	if flip_hud:
		_boost_btn.position = Vector2(ml, vs.y - mb - 104)
	else:
		_boost_btn.position = Vector2(vs.x - mr - 164, vs.y - mb - 104)
	_boost_btn.size = Vector2(164, 104)
	# Combo meter: center top.
	_combo_panel.position = Vector2(il + (aw - 280.0) * 0.5, mt + 2.0)
	_combo_panel.size = Vector2(280, 64)
	# Hint: lower third, centered.
	_hint_label.position = Vector2(il, it + ah * 0.68)
	_hint_label.size = Vector2(aw, 54)
	# Pause and results panels centered inside the safe area.
	_pause_panel.size = Vector2(460, minf(430.0, ah))
	_pause_panel.position = Vector2(il + (aw - _pause_panel.size.x) * 0.5, it + (ah - _pause_panel.size.y) * 0.5)
	# Results panel grows to fit its text (banner, long values), then is clamped to the screen.
	var rsize := _results_panel.get_combined_minimum_size()
	rsize.x = clampf(maxf(rsize.x, 700.0), 640.0, maxf(aw, 640.0))
	rsize.y = minf(rsize.y, ah - 8.0)
	_results_panel.size = rsize
	_results_panel.position = Vector2(il + (aw - rsize.x) * 0.5, it + (ah - rsize.y) * 0.5)


# ------------------------------------------------------------ Run state --

func reset_for_run(hull_max: float, wallet: int) -> void:
	_pause_root.visible = false
	_results_root.visible = false
	_hud_layer.visible = true
	_markers.visible = true
	_popup_layer.visible = true
	_combo_panel.visible = false
	_hint_label.visible = false
	_ceiling_label.visible = false
	_last_cash = -1
	_last_wallet = -1
	_last_speed = -1
	_last_alt = -99999
	_last_hull_text = ""
	_overlay.color.a = 0.0
	_damage_flash.color.a = 0.0
	_hull_bar.set_value(1.0)
	_hull_bar.set_fill_color(UiKit.GREEN)
	_hull_label.text = str(int(ceil(hull_max)))
	_cash_label.text = "+0"
	_total_label.text = "Wallet " + Economy.format_coins(wallet)
	_speed_label.text = "0 km/h"
	_alt_label.text = "0 m"


func set_hull(hp: float, max_hp: float) -> void:
	var pct := clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
	_hull_bar.set_value(pct)
	if pct < 0.2:
		var pulse := 0.6 + 0.4 * sin(_time * 9.0)
		_hull_bar.set_fill_color(Color(1.0, 0.25, 0.22).lerp(Color(1.0, 0.55, 0.45), pulse))
	elif pct < 0.4:
		_hull_bar.set_fill_color(Color("ffb020"))
	else:
		_hull_bar.set_fill_color(UiKit.GREEN)
	var txt := str(int(ceil(maxf(hp, 0.0))))
	if txt != _last_hull_text:
		_last_hull_text = txt
		_hull_label.text = txt


func set_cash(run_cash: int, wallet: int) -> void:
	if run_cash != _last_cash:
		_last_cash = run_cash
		_cash_label.text = "+" + Economy.format_coins(run_cash)
	if wallet != _last_wallet:
		_last_wallet = wallet
		_total_label.text = "Wallet " + Economy.format_coins(wallet)


func set_flight(speed_ms: float, altitude: float) -> void:
	var kmh := int(round(speed_ms * 3.6))
	if kmh != _last_speed:
		_last_speed = kmh
		_speed_label.text = "%d km/h" % kmh
	var alt := int(round(altitude))
	if alt != _last_alt:
		_last_alt = alt
		_alt_label.text = "%d m" % maxi(alt, 0)


func set_combo(chain: int, mult: float, time_left: float) -> void:
	if chain >= 2 and time_left > 0.0:
		_combo_panel.visible = true
		_combo_label.text = "COMBO ×%.1f" % mult
		_combo_bar.set_value(time_left / Tuning.COMBO_WINDOW)
	else:
		_combo_panel.visible = false


func set_ceiling(show: bool) -> void:
	if _ceiling_label.visible != show:
		_ceiling_label.visible = show


func set_hint(text: String) -> void:
	if text == "":
		_hint_label.visible = false
	else:
		_hint_label.visible = true
		_hint_label.text = text
		_hint_label.modulate = Color(1, 1, 1, 0.72 + 0.28 * sin(_time * 5.0))


func set_whiteout(alpha: float) -> void:
	_overlay.color.a = clampf(alpha, 0.0, 1.0)


func damage_flash() -> void:
	_damage_flash.color.a = 0.32
	var tw := create_tween()
	tw.tween_property(_damage_flash, "color:a", 0.0, 0.35)


func _process(delta: float) -> void:
	_time += delta


func show_pause(on: bool) -> void:
	_pause_root.visible = on


func show_results(data: Dictionary) -> void:
	_pause_root.visible = false
	_results_root.visible = true
	_hud_layer.visible = false
	_markers.visible = false
	_combo_panel.visible = false
	_hint_label.visible = false
	var head: String = data.get("headline", "CRASHED!")
	_res_headline.text = head
	if head == "LEGENDARY RUN!":
		_res_headline.add_theme_color_override("font_color", UiKit.GOLD)
	elif head == "SPLASHDOWN!":
		_res_headline.add_theme_color_override("font_color", Color("8fe3ff"))
	else:
		_res_headline.add_theme_color_override("font_color", UiKit.CREAM)
	(_res_values["planes"] as Label).text = str(int(data.get("planes", 0)))
	(_res_values["combo"] as Label).text = "×%.1f" % float(data.get("best_combo_mult", 1.0))
	(_res_values["time"] as Label).text = _fmt_time(float(data.get("time", 0.0)))
	(_res_values["distance"] as Label).text = Economy.format_coins(int(data.get("distance", 0.0))) + " m"
	(_res_values["wallet"] as Label).text = Economy.format_coins(int(data.get("wallet", 0)))
	_res_badges["planes"].visible = bool(data.get("new_best_planes", false))
	_res_badges["combo"].visible = bool(data.get("new_best_combo", false))
	_res_badges["cash"].visible = bool(data.get("new_best_cash", false))
	_res_badges["time"].visible = false
	_res_badges["distance"].visible = false
	_res_badges["wallet"].visible = false
	var banner: String = data.get("banner", "")
	_res_banner.visible = banner != ""
	_res_banner.text = banner
	_upgrade_dot.visible = bool(data.get("upgrade_affordable", false))
	# Cash earned counts up.
	var cash := int(data.get("cash", 0))
	_res_cash_shown = 0.0
	(_res_values["cash"] as Label).text = "+0"
	var tw := create_tween()
	tw.tween_method(_set_results_cash, 0.0, float(cash), 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_layout()


func _set_results_cash(v: float) -> void:
	_res_cash_shown = v
	(_res_values["cash"] as Label).text = "+" + Economy.format_coins(int(round(v)))


func _fmt_time(t: float) -> String:
	var s := int(t)
	return "%d:%02d" % [s / 60, s % 60]


# ---------------------------------------------------- Popups and coins --

func _world_to_screen(world_pos: Vector3) -> Vector2:
	if camera_rig == null or camera_rig.cam == null:
		return Vector2.ZERO
	var cam := camera_rig.cam
	if cam.is_position_behind(world_pos):
		return Vector2(_root.size.x * 0.5, _root.size.y * 0.42)
	return cam.unproject_position(world_pos)


func _safe_rect() -> Rect2:
	var vs := _root.size
	return Rect2(_safe.x, _safe.y, vs.x - _safe.x - _safe.z, vs.y - _safe.y - _safe.w)


func popup(text: String, world_pos: Vector3, color: Color = UiKit.GOLD, size: int = 46) -> void:
	var sp := _world_to_screen(world_pos)
	var l := UiKit.label(text, size, color, 10)
	_popup_layer.add_child(l)
	# Stagger popups that appear together so the texts do not pile up.
	var now := Time.get_ticks_msec()
	if now - _popup_last_msec < 700:
		_popup_stack = (_popup_stack + 1) % 4
	else:
		_popup_stack = 0
	_popup_last_msec = now
	var stagger := Vector2(0.0, -48.0 * float(_popup_stack))
	if _popup_stack % 2 == 1:
		stagger.x = 88.0
	# Keep the whole text on screen and inside the safe area.
	var ls := l.get_combined_minimum_size()
	var area := _safe_rect()
	var pos := sp - Vector2(40, 40) + stagger
	pos.x = clampf(pos.x, area.position.x + 8.0, maxf(area.position.x + 8.0, area.end.x - ls.x - 8.0))
	pos.y = clampf(pos.y, area.position.y + 8.0, maxf(area.position.y + 8.0, area.end.y - ls.y - 8.0))
	var rise := clampf(pos.y - area.position.y - 8.0, 18.0, 96.0)
	l.position = pos
	l.pivot_offset = Vector2(ls.x * 0.5, ls.y * 0.5)
	l.scale = Vector2(0.6, 0.6)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(l, "position:y", pos.y - rise, 0.95).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 0.55).set_delay(0.4)
	tw.set_parallel(false)
	tw.tween_callback(l.queue_free)


func fly_coin(world_pos: Vector3) -> void:
	var start := _world_to_screen(world_pos)
	var area := _safe_rect()
	start.x = clampf(start.x, area.position.x + 12.0, area.end.x - 12.0)
	start.y = clampf(start.y, area.position.y + 20.0, area.end.y - 20.0)
	var target := _wallet_panel.position + Vector2(44, _wallet_panel.size.y * 0.5)
	var l := UiKit.label("●", 34, UiKit.GOLD, 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup_layer.add_child(l)
	l.position = start - Vector2(12, 20)
	var tw := l.create_tween()
	tw.tween_property(l, "position", target - Vector2(12, 20), 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(l.queue_free)


# ------------------------------------------------------- Marker drawing --

func draw_markers(ci: Control) -> void:
	if game == null or camera_rig == null or not _hud_layer.visible:
		return
	var cam: Camera3D = camera_rig.cam
	if cam == null or not cam.is_inside_tree():
		return
	var vs := ci.size
	if vs.x < 10.0:
		return
	var ins := _safe
	var sl := MARGIN_EDGE + ins.x
	var st := MARGIN_EDGE + ins.y
	var sr := vs.x - MARGIN_EDGE - ins.z
	var sb := vs.y - MARGIN_EDGE - ins.w
	var center := Vector2((sl + sr) * 0.5, (st + sb) * 0.5)
	var font := UiKit.font()
	var nearest: TargetPlane = game.spawner.nearest_to(game.model.pos) if game.spawner != null else null
	var sensor_r: float = game.sensor_range()
	var sens_lv: int = game.sensors_level
	for pl: TargetPlane in game.spawner.planes:
		var p: Vector3 = pl.pos
		var dist: float = p.distance_to(game.model.pos)
		if dist > sensor_r:
			continue
		if pl.type == "stealth" and sens_lv < Tuning.SENSOR_STEALTH_FULL_LEVEL and dist > 260.0:
			continue
		var col: Color = pl.marker_color()
		var sp := cam.unproject_position(p)
		var behind := cam.is_position_behind(p)
		var on_screen := (not behind) and sp.x > sl and sp.x < sr and sp.y > st and sp.y < sb
		if on_screen:
			var is_near: bool = pl == nearest
			var r := 22.0 if is_near else 15.0
			var a := 9.0
			var c2 := col
			c2.a = 0.95 if is_near else 0.7
			var w := 3.5 if is_near else 2.5
			for sx in [-1.0, 1.0]:
				for sy in [-1.0, 1.0]:
					var corner := sp + Vector2(sx * r, sy * r)
					ci.draw_line(corner, corner - Vector2(sx * a, 0), c2, w)
					ci.draw_line(corner, corner - Vector2(0, sy * a), c2, w)
			if is_near:
				var pulse := 0.5 + 0.5 * sin(game.time * 6.0)
				ci.draw_arc(sp, r + 6.0 + pulse * 4.0, 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.35 + 0.3 * pulse), 2.0)
		else:
			var dir := sp - center
			if behind:
				dir = -dir
			if dir.length() < 1.0:
				dir = Vector2(0, -1)
			dir = dir.normalized()
			var hx := ((sr - sl) * 0.5) / maxf(absf(dir.x), 0.0001)
			var hy := ((sb - st) * 0.5 - 14.0) / maxf(absf(dir.y), 0.0001)
			var t := maxf(minf(hx, hy), 0.0)
			var mp := center + dir * t
			var is_near2: bool = pl == nearest
			var rr := 15.0 if is_near2 else 11.0
			var diamond := PackedVector2Array([mp + Vector2(0, -rr), mp + Vector2(rr * 0.82, 0), mp + Vector2(0, rr), mp + Vector2(-rr * 0.82, 0)])
			ci.draw_colored_polygon(diamond, Color(col.r, col.g, col.b, 0.92))
			var outline := PackedVector2Array([diamond[0], diamond[1], diamond[2], diamond[3], diamond[0]])
			ci.draw_polyline(outline, Color(0.05, 0.08, 0.16, 0.85), 2.5)
			if is_near2:
				var pulse2 := 0.5 + 0.5 * sin(game.time * 6.0)
				ci.draw_arc(mp, rr + 6.0 + pulse2 * 5.0, 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.35 + 0.35 * pulse2), 2.5)
			var dtxt := "%d m" % int(round(dist))
			var tsize := font.get_string_size(dtxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
			var lx := clampf(mp.x - tsize.x * 0.5, sl, maxf(sl, sr - tsize.x))
			var ly := mp.y + rr + 24.0
			if ly > sb:
				ly = mp.y - rr - 8.0
			ci.draw_string_outline(font, Vector2(lx, ly), dtxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(0.04, 0.07, 0.15, 0.9))
			ci.draw_string(font, Vector2(lx, ly), dtxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.95))
	# TURN BACK warning with an arrow toward the center (Chapter 5.2).
	if game.show_turn_back:
		var target := cam.unproject_position(Vector3(0, game.model.pos.y, 0))
		var d2 := target - center
		if cam.is_position_behind(Vector3(0, game.model.pos.y, 0)):
			d2 = -d2
		if d2.length() < 1.0:
			d2 = Vector2(0, 1)
		d2 = d2.normalized()
		var txt := "TURN BACK"
		var ts := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 34)
		var ty := maxf(st + 60.0, 128.0)
		var tp := Vector2(center.x - ts.x * 0.5, ty)
		ci.draw_string_outline(font, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 10, Color(0.1, 0.05, 0.0, 0.9))
		ci.draw_string(font, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, UiKit.ORANGE)
		var base := Vector2(center.x, ty + 26.0)
		var perp := Vector2(-d2.y, d2.x)
		var tri := PackedVector2Array([base + d2 * 26.0, base - d2 * 10.0 + perp * 15.0, base - d2 * 10.0 - perp * 15.0])
		ci.draw_colored_polygon(tri, UiKit.ORANGE)
