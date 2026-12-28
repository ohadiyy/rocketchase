class_name MenuSkies
extends Control
## Skies / level select (Chapter 3.4): five sky cards with rendered-style
## thumbnails, name, cash multiplier, fastest plane type, and Selected / Select
## / lock + unlock price. Buying is permanent; the selected sky is remembered.

signal back_pressed
signal launch_pressed

var _title: Label
var _wallet_panel: PanelContainer
var _wallet_amount: Label
var _card_row: HBoxContainer
var _detail_panel: PanelContainer
var _detail_label: Label
var _detail_buy: Button
var _back_btn: Button
var _launch_btn: Button
var _toast: Label
var _detail_idx := -1
var _time := 0.0


func _ready() -> void:
	UiKit.full_rect(self)
	add_child(UiKit.gradient_rect([Color("1a4aa0"), Color("3f86d8"), Color("8fd0f2")]))
	_build()
	resized.connect(_layout)
	_rebuild()
	_layout()


func _build() -> void:
	_title = UiKit.label("Skies", 68, UiKit.GOLD, 16, Color("16305c"))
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
	_card_row = HBoxContainer.new()
	_card_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_card_row.add_theme_constant_override("separation", 16)
	add_child(_card_row)
	_detail_panel = UiKit.panel(UiKit.DARK_PANEL, 24)
	add_child(_detail_panel)
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 16)
	_detail_label = UiKit.label("", 26, UiKit.CREAM)
	_detail_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dh.add_child(_detail_label)
	_detail_buy = UiKit.button("Buy", UiKit.ORANGE, 28, Vector2(200, 60))
	_detail_buy.pressed.connect(_on_buy)
	dh.add_child(_detail_buy)
	_detail_panel.add_child(dh)
	_back_btn = UiKit.button("Back", UiKit.SLATE, 30, Vector2(200, 68))
	_back_btn.pressed.connect(func(): back_pressed.emit())
	add_child(_back_btn)
	_launch_btn = UiKit.button("LAUNCH", UiKit.ORANGE, 34, Vector2(250, 72))
	var rocket := GameIcon.new("rocket", 42, Color.WHITE)
	rocket.position = Vector2(30, 15)
	rocket.size = Vector2(42, 42)
	_launch_btn.add_child(rocket)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sbx: StyleBox = _launch_btn.get_theme_stylebox(st)
		if sbx is StyleBoxFlat:
			(sbx as StyleBoxFlat).content_margin_left = 84
	_launch_btn.pressed.connect(func(): launch_pressed.emit())
	add_child(_launch_btn)
	_toast = UiKit.label("", 26, UiKit.GREEN, 8)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_toast)


func _rebuild() -> void:
	for c in _card_row.get_children():
		c.queue_free()
	_wallet_amount.text = Economy.format_coins(Save.wallet())
	for i in range(Economy.SKY_NAMES.size()):
		_card_row.add_child(_make_card(i))
	if _detail_idx < 0 or _detail_idx >= Economy.SKY_NAMES.size():
		_detail_idx = Save.selected_sky()
	_refresh_detail()


func _make_card(idx: int) -> PanelContainer:
	var unlocked := Save.is_sky_unlocked(idx)
	var selected := Save.selected_sky() == idx
	var border := UiKit.GREEN if selected else Color(1, 1, 1, 0.12)
	var card := UiKit.panel(Color(0.08, 0.13, 0.26, 0.9), 26, true, border, 4 if selected else 2)
	card.custom_minimum_size = Vector2(228, 424)
	if not unlocked:
		card.modulate = Color(0.66, 0.68, 0.74)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.alignment = BoxContainer.ALIGNMENT_BEGIN
	var thumb := SkyThumb.new(idx, Vector2(196, 124))
	thumb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(thumb)
	var name_l := UiKit.label(Economy.SKY_NAMES[idx], 25, UiKit.CREAM)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(name_l)
	var mult_l := UiKit.label("×%s cash" % str(Economy.SKY_MULT[idx]), 32, UiKit.GOLD)
	mult_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(mult_l)
	var fast_l := UiKit.label("Fastest: " + Economy.SKY_FASTEST[idx], 15, UiKit.MUTED)
	fast_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(fast_l)
	var pop_l := UiKit.label("%d planes in the sky" % int(Economy.SKY_POPULATION[idx]), 15, UiKit.MUTED)
	pop_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(pop_l)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	var b: Button
	if unlocked and selected:
		b = UiKit.button("Selected", UiKit.GREEN, 26, Vector2(192, 58))
		b.pressed.connect(func(): _on_card(idx))
	elif unlocked:
		b = UiKit.button("Select", UiKit.SLATE, 26, Vector2(192, 58))
		b.pressed.connect(func(): _on_card(idx))
	else:
		b = UiKit.button(Economy.format_coins(Economy.sky_cost(idx)), Color("5a6785"), 26, Vector2(192, 58))
		var lock := GameIcon.new("lock", 26, UiKit.GOLD)
		lock.position = Vector2(24, 16)
		lock.size = Vector2(26, 26)
		b.add_child(lock)
		b.pressed.connect(func(): _on_card(idx))
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	card.add_child(v)
	return card


func _on_card(idx: int) -> void:
	_detail_idx = idx
	if Save.is_sky_unlocked(idx):
		Save.select_sky(idx)
		Audio.play("ding", 1.1, -6.0)
	_toast.text = ""
	_rebuild()


func _refresh_detail() -> void:
	var idx := _detail_idx
	if idx < 0:
		_detail_panel.visible = false
		return
	_detail_panel.visible = true
	var wallet := Save.wallet()
	if Save.is_sky_unlocked(idx):
		if Save.selected_sky() == idx:
			_detail_label.text = "%s is selected. Ready for LAUNCH." % Economy.SKY_NAMES[idx]
		else:
			_detail_label.text = "%s unlocked. Tap Select on its card." % Economy.SKY_NAMES[idx]
		_detail_buy.visible = false
	else:
		var cost := Economy.sky_cost(idx)
		_detail_buy.visible = true
		if wallet >= cost:
			_detail_label.text = "%s — %s coins" % [Economy.SKY_NAMES[idx], Economy.format_coins(cost)]
			_detail_buy.text = "Buy"
			_detail_buy.disabled = false
		else:
			_detail_label.text = "%s — %s coins (need %s more)" % [Economy.SKY_NAMES[idx], Economy.format_coins(cost), Economy.format_coins(cost - wallet)]
			_detail_buy.text = "Buy"
			_detail_buy.disabled = true


func _on_buy() -> void:
	var idx := _detail_idx
	if idx < 0 or Save.is_sky_unlocked(idx):
		return
	if Save.buy_sky(idx):
		Audio.play("clank")
		Audio.play("sparkle", 1.1, -5.0)
		Vibrate.short(Tuning.HAPTIC_UI_MS)
		_toast.text = "%s unlocked!" % Economy.SKY_NAMES[idx]
		_rebuild()


func _layout() -> void:
	var vs := self.size
	if vs.x < 10.0:
		return
	_title.position = Vector2(0, 8)
	_title.size = Vector2(vs.x, 84)
	_wallet_panel.position = Vector2(vs.x - 24 - 262, 20)
	_wallet_panel.size = Vector2(262, 60)
	_card_row.position = Vector2(0, 100)
	_card_row.size = Vector2(vs.x, 432)
	_detail_panel.position = Vector2((vs.x - 660.0) * 0.5, vs.y - 150.0)
	_detail_panel.size = Vector2(660, 84)
	_back_btn.position = Vector2(24, vs.y - 104.0)
	_back_btn.size = Vector2(200, 68)
	_launch_btn.position = Vector2(vs.x - 24 - 250, vs.y - 106.0)
	_launch_btn.size = Vector2(250, 72)
	_toast.position = Vector2(0, 88)
	_toast.size = Vector2(vs.x, 32)


func _process(delta: float) -> void:
	_time += delta
	if _toast.text != "":
		_toast.modulate = Color(1, 1, 1, 0.6 + 0.4 * sin(_time * 5.0))
