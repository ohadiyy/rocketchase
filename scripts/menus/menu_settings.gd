class_name MenuSettings
extends Control
## Settings screen (Chapter 3.6): music, effects, vibration, camera shake,
## steering sensitivity, left/right-handed HUD, quality, two-step reset.

signal back_pressed

var _title: Label
var _wallet_panel: PanelContainer
var _wallet_amount: Label
var _back_btn: Button
var _list: VBoxContainer
var _toast: Label
var _toast_time := 0.0
var _reset_armed := false
var _music_slider: HSlider
var _sfx_slider: HSlider
var _music_val: Label
var _sfx_val: Label
var _note_labels: Array[Label] = []


func _ready() -> void:
	UiKit.full_rect(self)
	add_child(UiKit.gradient_rect([Color("141d3a"), Color("1f355f"), Color("2c4a80")]))
	_back_btn = UiKit.button("Back", UiKit.SLATE, 28, Vector2(170, 58))
	_back_btn.pressed.connect(func(): back_pressed.emit())
	add_child(_back_btn)
	_title = UiKit.label("Settings", 60, UiKit.GOLD, 16, Color("0e1830"))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_title)
	_wallet_panel = UiKit.panel(UiKit.DARK_PANEL, 22)
	_wallet_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(GameIcon.new("coin", 32, UiKit.GOLD))
	_wallet_amount = UiKit.label(Economy.format_coins(Save.wallet()), 30, UiKit.GOLD)
	h.add_child(_wallet_amount)
	_wallet_panel.add_child(h)
	add_child(_wallet_panel)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	add_child(_list)
	_toast = UiKit.label("", 24, UiKit.GREEN, 8)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_toast)
	_build_list()
	resized.connect(_layout)
	_layout()


func _row(title: String) -> HBoxContainer:
	var row := UiKit.panel(Color(0.1, 0.16, 0.31, 0.92), 20, false, Color(1, 1, 1, 0.1), 2)
	row.custom_minimum_size = Vector2(0, 58)
	var sb: StyleBoxFlat = row.get_theme_stylebox("panel")
	sb.content_margin_left = 20
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var l := UiKit.label(title, 26, UiKit.CREAM)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	row.add_child(h)
	_list.add_child(row)
	return h


func _toggle_button(on: bool, cb: Callable) -> Button:
	var b := UiKit.button("ON" if on else "OFF", UiKit.GREEN if on else Color("4a5670"), 24, Vector2(120, 46))
	b.pressed.connect(cb)
	return b


func _segmented(options: Array, current: Variant, cb: Callable, width: float = 104.0) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	for opt in options:
		var selected: bool = (str(opt) == str(current))
		var b := UiKit.button(str(opt), UiKit.ORANGE if selected else UiKit.SLATE, 22, Vector2(width, 46))
		var o: Variant = opt
		b.pressed.connect(func(): cb.call(o))
		h.add_child(b)
	return h


func _build_list() -> void:
	_note_labels.clear()
	for c in _list.get_children():
		c.queue_free()
	# Music volume.
	var r1 := _row("Music volume")
	_music_val = UiKit.label("", 22, UiKit.GOLD)
	_music_val.custom_minimum_size = Vector2(64, 0)
	_music_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_music_slider = HSlider.new()
	_music_slider.min_value = 0.0
	_music_slider.max_value = 1.0
	_music_slider.step = 0.05
	_music_slider.value = float(Save.setting("music"))
	_music_slider.custom_minimum_size = Vector2(320, 40)
	_music_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_music_slider.value_changed.connect(func(v: float): _on_volume("music", v))
	r1.add_child(_music_slider)
	r1.add_child(_music_val)
	# Effects volume.
	var r2 := _row("Effects volume")
	_sfx_val = UiKit.label("", 22, UiKit.GOLD)
	_sfx_val.custom_minimum_size = Vector2(64, 0)
	_sfx_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_sfx_slider = HSlider.new()
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 1.0
	_sfx_slider.step = 0.05
	_sfx_slider.value = float(Save.setting("sfx"))
	_sfx_slider.custom_minimum_size = Vector2(320, 40)
	_sfx_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_sfx_slider.value_changed.connect(func(v: float): _on_volume("sfx", v))
	r2.add_child(_sfx_slider)
	r2.add_child(_sfx_val)
	_refresh_volume_labels()
	# Vibration.
	var r3 := _row("Vibration")
	r3.add_child(_toggle_button(bool(Save.setting("vibration")), func(): _on_toggle("vibration")))
	# Camera shake.
	var r4 := _row("Camera shake")
	r4.add_child(_toggle_button(bool(Save.setting("shake")), func(): _on_toggle("shake")))
	# Steering sensitivity.
	var r5 := _row("Steering sensitivity")
	var labels := [0.7, 1.0, 1.3]
	var disp := ["0.7×", "1.0×", "1.3×"]
	var seg := HBoxContainer.new()
	seg.add_theme_constant_override("separation", 6)
	for i in range(3):
		var sel: bool = absf(float(Save.setting("sensitivity")) - float(labels[i])) < 0.01
		var b := UiKit.button(disp[i], UiKit.ORANGE if sel else UiKit.SLATE, 22, Vector2(98, 46))
		var val: float = labels[i]
		b.pressed.connect(func(): _on_sensitivity(val))
		seg.add_child(b)
	r5.add_child(seg)
	# Left/right-handed HUD.
	var r6 := _row("HUD layout")
	var flip_now: bool = bool(Save.setting("hud_flip"))
	var seg2 := HBoxContainer.new()
	seg2.add_theme_constant_override("separation", 6)
	var b_right := UiKit.button("Right-handed", UiKit.ORANGE if not flip_now else UiKit.SLATE, 20, Vector2(140, 46))
	b_right.pressed.connect(func(): _on_flip(false))
	seg2.add_child(b_right)
	var b_left := UiKit.button("Left-handed", UiKit.ORANGE if flip_now else UiKit.SLATE, 20, Vector2(140, 46))
	b_left.pressed.connect(func(): _on_flip(true))
	seg2.add_child(b_left)
	r6.add_child(seg2)
	# Quality.
	var r7 := _row("Quality")
	r7.add_child(_segmented(Tuning.QUALITY_OPTIONS, Save.setting("quality"), _on_quality, 88.0))
	# Reset progress with a two-step confirm.
	var r8 := _row("Progress")
	if not _reset_armed:
		var b_reset := UiKit.button("Reset progress", UiKit.RED, 22, Vector2(190, 46))
		b_reset.pressed.connect(func(): _arm_reset(true))
		r8.add_child(b_reset)
	else:
		var b_yes := UiKit.button("Yes, reset", UiKit.RED, 22, Vector2(150, 46))
		b_yes.pressed.connect(_on_reset_confirm)
		r8.add_child(b_yes)
		var b_no := UiKit.button("Cancel", UiKit.SLATE, 22, Vector2(120, 46))
		b_no.pressed.connect(func(): _arm_reset(false))
		r8.add_child(b_no)
	var note := UiKit.label("Models: Kenney & Quaternius (CC0)", 20, UiKit.MUTED)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_list.add_child(note)
	_note_labels.append(note)
	var note2 := UiKit.label("Version 1.0.1 · No ads, no purchases, no account. Uninstalling deletes your progress.", 18, UiKit.MUTED)
	note2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_list.add_child(note2)
	_note_labels.append(note2)


func _refresh_volume_labels() -> void:
	_music_val.text = "%d%%" % int(round(float(Save.setting("music")) * 100.0))
	_sfx_val.text = "%d%%" % int(round(float(Save.setting("sfx")) * 100.0))


func _on_volume(key: String, v: float) -> void:
	Save.set_setting(key, snappedf(v, 0.05))
	Audio.apply_settings()
	_refresh_volume_labels()


func _on_toggle(key: String) -> void:
	Save.set_setting(key, not bool(Save.setting(key)))
	Audio.play_ui()
	_build_list()


func _on_sensitivity(v: float) -> void:
	Save.set_setting("sensitivity", v)
	Audio.play_ui()
	_build_list()


func _on_flip(v: bool) -> void:
	Save.set_setting("hud_flip", v)
	Audio.play_ui()
	_build_list()


func _on_quality(v: Variant) -> void:
	Save.set_setting("quality", String(v))
	Audio.play_ui()
	_build_list()


func _arm_reset(on: bool) -> void:
	_reset_armed = on
	_build_list()


func _on_reset_confirm() -> void:
	Save.reset_progress()
	_reset_armed = false
	Audio.apply_settings()
	_toast.text = "Progress reset. Everything starts fresh."
	_toast_time = 2.5
	_wallet_amount.text = Economy.format_coins(Save.wallet())
	_build_list()


func _layout() -> void:
	var vs := self.size
	if vs.x < 10.0:
		return
	_back_btn.position = Vector2(20, 16)
	_back_btn.size = Vector2(170, 58)
	_title.position = Vector2(0, 8)
	_title.size = Vector2(vs.x, 72)
	_wallet_panel.position = Vector2(vs.x - 24 - 262, 16)
	_wallet_panel.size = Vector2(262, 60)
	var w := 780.0
	_list.position = Vector2((vs.x - w) * 0.5, 84)
	_list.size = Vector2(w, vs.y - 100.0)
	_toast.position = Vector2(0, vs.y - 36.0)
	_toast.size = Vector2(vs.x, 30)


func _process(delta: float) -> void:
	# The toast shares the bottom edge with the credit notes; hide the notes while it shows.
	for n in _note_labels:
		if is_instance_valid(n):
			n.modulate.a = 0.0 if _toast_time > 0.0 else 1.0
	if _toast_time > 0.0:
		_toast_time -= delta
		_toast.modulate = Color(1, 1, 1, clampf(_toast_time, 0.0, 1.0))
		if _toast_time <= 0.0:
			_toast.text = ""
