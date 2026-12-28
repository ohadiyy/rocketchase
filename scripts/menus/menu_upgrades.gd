class_name MenuUpgrades
extends Control
## Upgrades / hangar (Chapters 3.5, 13): the missile on its pad on the left,
## six upgrade rows on the right with ten pips, plain-words effects and the
## exact Chapter 12.3 prices. Paint unlocks live here too.

signal back_pressed
signal launch_pressed

const ICONS := {"engine": "engine", "fins": "fins", "hull": "hull", "warhead": "warhead", "sensors": "sensors", "aero": "aero"}
const ICON_COLORS := {"engine": "ff8a1e", "fins": "6fc3ff", "hull": "4cc35a", "warhead": "ff5a5f", "sensors": "b48cff", "aero": "8fe3ff"}

var _title: Label
var _wallet_panel: PanelContainer
var _wallet_amount: Label
var _preview_frame: PanelContainer
var _preview_vp: SubViewport
var _preview_missile: MissileVisual
var _preview_icon: GameIcon = null
var _preview_paint: Label = null
var _preview_time := 0.0
var _paint_row: HBoxContainer
var _rows_box: VBoxContainer
var _back_btn: Button
var _launch_btn: Button
var _toast: Label
var _last_buy_msec := 0
var _toast_time := 0.0
var _left_w := 486.0


func _ready() -> void:
	UiKit.full_rect(self)
	add_child(UiKit.gradient_rect([Color("141d3a"), Color("1f355f"), Color("2c4a80")]))
	_build()
	resized.connect(_layout)
	_rebuild_all()
	_layout()


func _build() -> void:
	_back_btn = UiKit.button("Back", UiKit.SLATE, 26, Vector2(150, 52))
	_back_btn.pressed.connect(func(): back_pressed.emit())
	add_child(_back_btn)
	_title = UiKit.label("Upgrades", 52, UiKit.GOLD, 14, Color("0e1830"))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_title)
	_wallet_panel = UiKit.panel(UiKit.DARK_PANEL, 22)
	_wallet_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(GameIcon.new("coin", 32, UiKit.GOLD))
	_wallet_amount = UiKit.label("0", 30, UiKit.GOLD)
	h.add_child(_wallet_amount)
	_wallet_panel.add_child(h)
	add_child(_wallet_panel)

	# --- Missile preview on its pad (left half) ---
	_preview_frame = UiKit.panel(Color(0.07, 0.12, 0.25, 0.95), 26, true, Color(1, 1, 1, 0.14), 2)
	_preview_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if World.is_mobile():
		# Android: a drawn hangar card instead of a second 3D world. A
		# SubViewport with its own 3D scene crashed the OpenGL driver on some
		# tablets when the screen closed (v1.0.3).
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_preview_icon = GameIcon.new("rocket", 190, Color.WHITE)
		_preview_icon.set_anchors_preset(Control.PRESET_CENTER)
		_preview_icon.offset_left = -95
		_preview_icon.offset_top = -150
		_preview_icon.offset_right = 95
		_preview_icon.offset_bottom = 40
		holder.add_child(_preview_icon)
		_preview_paint = UiKit.label("", 24, UiKit.CREAM)
		_preview_paint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_preview_paint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		_preview_paint.offset_top = -92
		_preview_paint.offset_bottom = -50
		holder.add_child(_preview_paint)
		_preview_frame.add_child(holder)
	else:
		var container := SubViewportContainer.new()
		container.stretch = true
		container.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_preview_vp = SubViewport.new()
		_preview_vp.own_world_3d = true
		_preview_vp.transparent_bg = false
		_preview_vp.size = Vector2i(400, 380)
		_preview_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		container.add_child(_preview_vp)
		_preview_frame.add_child(container)
		_build_preview_scene()
	add_child(_preview_frame)

	_paint_row = HBoxContainer.new()
	_paint_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_paint_row.add_theme_constant_override("separation", 6)
	add_child(_paint_row)

	_launch_btn = UiKit.button("LAUNCH", UiKit.ORANGE, 34, Vector2(250, 68))
	var rocket := GameIcon.new("rocket", 42, Color.WHITE)
	rocket.position = Vector2(28, 13)
	rocket.size = Vector2(42, 42)
	_launch_btn.add_child(rocket)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sbx: StyleBox = _launch_btn.get_theme_stylebox(st)
		if sbx is StyleBoxFlat:
			(sbx as StyleBoxFlat).content_margin_left = 84
	_launch_btn.pressed.connect(func(): launch_pressed.emit())
	add_child(_launch_btn)

	_toast = UiKit.label("", 22, UiKit.GREEN, 8)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_toast)

	# --- Six upgrade rows (right half) ---
	_rows_box = VBoxContainer.new()
	_rows_box.add_theme_constant_override("separation", 6)
	add_child(_rows_box)


func _build_preview_scene() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color("2565c8")
	mat.sky_horizon_color = Color("a9e0ff")
	mat.ground_bottom_color = Color("5a8cc0")
	mat.ground_horizon_color = Color("a9e0ff")
	sky.sky_material = mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("bcd6ff")
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	_preview_vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("fff2d6")
	sun.light_energy = 1.0
	# No shadow map in the small preview: cheaper and safer on GL drivers.
	sun.shadow_enabled = false
	sun.rotation_degrees = Vector3(-48, 35, 0)
	_preview_vp.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("9fc8ff")
	fill.light_energy = 0.3
	fill.shadow_enabled = false
	fill.rotation_degrees = Vector3(20, -140, 0)
	_preview_vp.add_child(fill)
	var cam := Camera3D.new()
	cam.fov = 38.0
	cam.position = Vector3(0, 3.8, 12.6)
	_preview_vp.add_child(cam)
	cam.look_at(Vector3(0, 1.3, 0), Vector3.UP)
	# Pad.
	var pad_mesh := World.build_colored_mesh([
		{"type": "cyl", "pos": Vector3(0, -0.35, 0), "r": 4.4, "top": 4.0, "h": 0.7, "color": Color("cfc3a6"), "segments": 20},
		{"type": "cyl", "pos": Vector3(0, -0.75, 0), "r": 4.8, "top": 4.6, "h": 0.5, "color": Color("8d9ab5"), "segments": 20},
		{"type": "box", "pos": Vector3(-2.2, -0.02, 0), "size": Vector3(0.5, 0.22, 7.0), "color": Color("56607a")},
		{"type": "box", "pos": Vector3(2.2, -0.02, 0), "size": Vector3(0.5, 0.22, 7.0), "color": Color("56607a")},
		{"type": "box", "pos": Vector3(-3.6, 0.25, 0), "size": Vector3(0.5, 1.0, 0.5), "color": Color("ff8a1e")},
		{"type": "box", "pos": Vector3(3.6, 0.25, 0), "size": Vector3(0.5, 1.0, 0.5), "color": Color("ff8a1e")},
	])
	var pmat := StandardMaterial3D.new()
	pmat.vertex_color_use_as_albedo = true
	pmat.roughness = 0.85
	var pad := MeshInstance3D.new()
	pad.mesh = pad_mesh
	pad.material_override = pmat
	_preview_vp.add_child(pad)
	# Decorative clouds.
	var cloud := World.build_colored_mesh([
		{"type": "sphere", "pos": Vector3(-7, 8, -14), "r": 2.6, "h": 2.2, "color": Color("ffffff"), "segments": 8, "rings": 4},
		{"type": "sphere", "pos": Vector3(-4.4, 8.4, -14), "r": 2.0, "h": 1.8, "color": Color("ffffff"), "segments": 8, "rings": 4},
		{"type": "sphere", "pos": Vector3(8, 10, -20), "r": 3.2, "h": 2.4, "color": Color("ffffff"), "segments": 8, "rings": 4},
		{"type": "sphere", "pos": Vector3(5.4, 10.3, -20), "r": 2.2, "h": 1.8, "color": Color("ffffff"), "segments": 8, "rings": 4},
	])
	var cmat := StandardMaterial3D.new()
	cmat.vertex_color_use_as_albedo = true
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var cl := MeshInstance3D.new()
	cl.mesh = cloud
	cl.material_override = cmat
	_preview_vp.add_child(cl)
	_preview_missile = MissileVisual.new()
	_preview_vp.add_child(_preview_missile)
	_preview_missile.position = Vector3(0, 1.7, 0)
	_preview_missile.rotation = Vector3(0.12, 0.0, 0.0)
	_preview_missile.set_process(true)


func _rebuild_all() -> void:
	_wallet_amount.text = Economy.format_coins(Save.wallet())
	_rebuild_rows()
	_rebuild_paints()
	if _preview_missile != null:
		_preview_missile.set_loadout(Save.levels(), String(Save.data["paint"]), Economy.rainbow_unlocked(int(Save.record("total_planes"))))
	if _preview_paint != null:
		_preview_paint.text = "Your missile · %s paint" % String(Save.data["paint"]).capitalize()


func _rebuild_paints() -> void:
	for c in _paint_row.get_children():
		c.queue_free()
	var total := int(Save.record("total_planes"))
	var unlocked := Economy.paints_for_total(total)
	var current := String(Save.data["paint"])
	var defs := [["red", "Red", 0], ["blue", "Blue", Tuning.BLUE_PAINT_PLANES], ["gold", "Gold", Tuning.GOLD_PAINT_PLANES]]
	for d in defs:
		var key: String = d[0]
		var need: int = d[2]
		var b: Button
		if unlocked.has(key):
			b = UiKit.button(String(d[1]) + (" ✓" if key == current else ""), UiKit.GREEN if key == current else UiKit.SLATE, 18, Vector2(94, 46))
			b.pressed.connect(func(): _on_paint(key))
		else:
			b = UiKit.button("%s · %d" % [String(d[1]), need], Color("4a5670"), 16, Vector2(94, 46))
			b.disabled = true
		_paint_row.add_child(b)
	var rb := UiKit.button("Rainbow trail · %d" % Tuning.RAINBOW_PLANES, UiKit.GREEN if Economy.rainbow_unlocked(total) else Color("4a5670"), 15, Vector2(166, 46))
	rb.disabled = true
	_paint_row.add_child(rb)


func _on_paint(key: String) -> void:
	if Save.select_paint(key):
		Audio.play("tap", 1.2, -4.0)
		_rebuild_all()


func _effect_text(track: String, lv: int) -> String:
	match track:
		"engine":
			return "Thrust %.1f m/s² · Cruise %.0f m/s" % [Economy.thrust(lv), Economy.cruise_speed(lv, int(Save.level("aero")))]
		"fins":
			return "Turn rate %.0f°/s" % Economy.max_turn_deg(lv)
		"hull":
			return "Hull %d HP" % int(round(Economy.max_hull(lv)))
		"warhead":
			return "Blast radius %.1f m · Shock −%d%%" % [Economy.hit_radius(lv), int(round((1.0 - Economy.shock_multiplier(lv)) * 100.0))]
		"sensors":
			var extra := ""
			if lv >= Tuning.SENSOR_STEALTH_FULL_LEVEL:
				extra = " · stealth revealed"
			return "Marker range %.0f m%s" % [Economy.sensor_range(lv), extra]
		"aero":
			return "Drag k %.4f" % Economy.drag_k(lv)
	return ""


func _next_text(track: String, lv: int) -> String:
	if lv >= Tuning.UPGRADE_MAX_LEVEL:
		return "MAX LEVEL"
	match track:
		"engine": return "Next: +1.6 m/s² thrust, +2.2 m/s cruise"
		"fins": return "Next: +2.6°/s turn rate, more grip"
		"hull": return "Next: +14 HP armour"
		"warhead": return "Next: +0.18 m blast, −4% shock taken"
		"sensors":
			if lv + 1 == Tuning.SENSOR_STEALTH_FULL_LEVEL:
				return "Next: +70 m, reveals stealth at full range"
			return "Next: +70 m marker range"
		"aero": return "Next: −3.5% drag"
	return ""


func _rebuild_rows() -> void:
	for c in _rows_box.get_children():
		c.queue_free()
	var wallet := Save.wallet()
	for track in Economy.TRACKS:
		var lv := int(Save.level(track))
		var maxed := lv >= Tuning.UPGRADE_MAX_LEVEL
		var cost := Economy.track_cost(track, lv + 1) if not maxed else -1
		var affordable := (not maxed) and wallet >= cost
		var border := UiKit.ORANGE if affordable else Color(1, 1, 1, 0.1)
		var row := UiKit.panel(Color(0.1, 0.16, 0.31, 0.92), 20, false, border, 2)
		var sb: StyleBoxFlat = row.get_theme_stylebox("panel")
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		var icon := GameIcon.new(ICONS[track], 42, Color(ICON_COLORS[track]))
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(icon)
		var mid := VBoxContainer.new()
		mid.add_theme_constant_override("separation", 0)
		mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var name_l := UiKit.label(Economy.TRACK_NAMES[track], 22, UiKit.CREAM)
		mid.add_child(name_l)
		var pips := Pips.new(lv, Tuning.UPGRADE_MAX_LEVEL, Vector2(170, 12))
		pips.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		mid.add_child(pips)
		var eff := UiKit.label(_effect_text(track, lv), 16, UiKit.MUTED)
		mid.add_child(eff)
		var next_l := UiKit.label(_next_text(track, lv), 14, UiKit.GOLD if not maxed else UiKit.GREEN)
		next_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		mid.add_child(next_l)
		h.add_child(mid)
		var right := VBoxContainer.new()
		right.add_theme_constant_override("separation", 3)
		right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var buy: Button
		if maxed:
			buy = UiKit.button("MAX", UiKit.GREEN, 24, Vector2(150, 46))
			buy.disabled = true
		else:
			buy = UiKit.button(Economy.format_coins(cost), UiKit.ORANGE if affordable else Color("4a5670"), 24, Vector2(150, 46))
			buy.disabled = not affordable
			buy.pressed.connect(func(): _on_buy(track))
		buy.size_flags_horizontal = Control.SIZE_SHRINK_END
		right.add_child(buy)
		h.add_child(right)
		row.add_child(h)
		_rows_box.add_child(row)


func _on_buy(track: String) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_buy_msec < 220:
		return
	_last_buy_msec = now
	if Save.buy_upgrade(track):
		Audio.play("clank")
		Audio.play("sparkle", 1.0 + 0.05 * float(Save.level(track)), -4.0)
		Vibrate.short(Tuning.HAPTIC_UI_MS)
		_toast.text = "%s upgraded to level %d" % [Economy.TRACK_NAMES[track], int(Save.level(track))]
		_toast_time = 2.0
		_rebuild_all()


func _layout() -> void:
	var vs := self.size
	if vs.x < 10.0:
		return
	_back_btn.position = Vector2(20, 16)
	_back_btn.size = Vector2(150, 52)
	_title.position = Vector2(180, 10)
	_title.size = Vector2(vs.x - 360, 66)
	_wallet_panel.position = Vector2(vs.x - 24 - 262, 14)
	_wallet_panel.size = Vector2(262, 60)
	# Left column: preview, paint buttons, LAUNCH. It grows/shrinks with the
	# screen so the layout holds on 16:10 tablets as well as 16:9.
	_left_w = clampf(vs.x * 0.38, 360.0, 486.0)
	var launch_y := vs.y - 84.0
	_preview_frame.position = Vector2(22, 86)
	_paint_row.position = Vector2(22, launch_y - 68.0)
	_paint_row.size = Vector2(_left_w, 50)
	var preview_h := clampf(_paint_row.position.y - 8.0 - 86.0, 240.0, 474.0)
	_preview_frame.size = Vector2(_left_w, preview_h)
	_launch_btn.position = Vector2(22, launch_y)
	_launch_btn.size = Vector2(252, 68)
	_toast.position = Vector2(286, launch_y + 16.0)
	_toast.size = Vector2(250, 40)
	# Right column: the six rows share all the free height, so the last row
	# always ends above the bottom edge of the safe area.
	var rx := 22.0 + _left_w + 18.0
	_rows_box.position = Vector2(rx, 86)
	_rows_box.size = Vector2(vs.x - rx - 18.0, maxf(vs.y - 86.0 - 12.0, 200.0))


func _process(delta: float) -> void:
	_preview_time += delta
	if _preview_missile != null:
		_preview_missile.rotation.y = sin(_preview_time * 0.9) * 0.9 + 0.25
		_preview_missile.position.y = 1.75 + 0.18 * sin(_preview_time * 1.8)
		_preview_missile.set_flame(0.35, 0.0, true)
	if _preview_icon != null:
		_preview_icon.pivot_offset = _preview_icon.size * 0.5
		_preview_icon.rotation = sin(_preview_time * 0.9) * 0.10
	if _toast_time > 0.0:
		_toast_time -= delta
		_toast.modulate = Color(1, 1, 1, clampf(_toast_time, 0.0, 1.0))
		if _toast_time <= 0.0:
			_toast.text = ""
