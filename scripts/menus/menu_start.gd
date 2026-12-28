class_name MenuStart
extends Control
## Start screen overlay (Chapter 3.2). The live 3D diorama behind it is built
## by the screen manager; this Control holds the title, wallet, menu buttons,
## the big LAUNCH button and the first-run hint.

signal start_pressed
signal open_upgrades
signal open_skies
signal open_settings
signal open_help

var _title: Label
var _tagline: Label
var _best: Label
var _hint: Label
var _notice: Label
var _wallet_panel: PanelContainer
var _wallet_amount: Label
var _launch: Button
var _row_buttons: Array[Button] = []
var _version: Label
var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(self)
	_build()
	resized.connect(_layout)
	_layout()


func _build() -> void:
	_title = UiKit.label("RocketChase", 100, UiKit.GOLD, 20, Color("16305c"))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_title)
	_tagline = UiKit.label("You are the missile.", 32, UiKit.CREAM, 10)
	_tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_tagline)
	var runs := int(Save.record("runs"))
	_best = UiKit.label("Best: %d planes · %s coins" % [int(Save.record("best_planes")), Economy.format_coins(int(Save.record("best_cash")))], 25, UiKit.CREAM, 8)
	_best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_best.visible = runs > 0
	add_child(_best)
	_notice = UiKit.label("", 22, UiKit.ORANGE, 8)
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_notice)

	# Wallet pill (top right, on every menu screen).
	_wallet_panel = UiKit.panel(UiKit.DARK_PANEL, 22)
	_wallet_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := GameIcon.new("coin", 32, UiKit.GOLD)
	h.add_child(icon)
	_wallet_amount = UiKit.label(Economy.format_coins(Save.wallet()), 30, UiKit.GOLD)
	h.add_child(_wallet_amount)
	_wallet_panel.add_child(h)
	add_child(_wallet_panel)

	# Secondary menu buttons (row above LAUNCH).
	var specs := [["Upgrades", open_upgrades], ["Skies", open_skies], ["How to Play", open_help], ["Settings", open_settings]]
	for sp in specs:
		var b := UiKit.button(sp[0], UiKit.SLATE, 28, Vector2(214, 62))
		var sig: Signal = sp[1]
		b.pressed.connect(func(): sig.emit())
		add_child(b)
		_row_buttons.append(b)

	# The most important pixel in the game.
	_launch = UiKit.button("LAUNCH", UiKit.ORANGE, 64, Vector2(400, 120))
	add_child(_launch)
	var rocket := GameIcon.new("rocket", 70, Color.WHITE)
	rocket.position = Vector2(46, 24)
	rocket.size = Vector2(70, 70)
	_launch.add_child(rocket)
	# Keep the word clear of the rocket icon.
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sbx: StyleBox = _launch.get_theme_stylebox(st)
		if sbx is StyleBoxFlat:
			(sbx as StyleBoxFlat).content_margin_left = 110
	_launch.pressed.connect(func(): start_pressed.emit())

	_hint = UiKit.label("Tap to fly. Drag to steer.", 30, UiKit.CREAM, 10)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.visible = runs == 0
	add_child(_hint)

	_version = UiKit.label("v1.0.0", 18, Color(1, 1, 1, 0.75), 6)
	add_child(_version)


func set_notice(text: String) -> void:
	_notice.text = text


func _layout() -> void:
	var vs := self.size
	if vs.x < 10.0:
		return
	_title.position = Vector2(0, 16)
	_title.size = Vector2(vs.x, 122)
	_tagline.position = Vector2(0, 132)
	_tagline.size = Vector2(vs.x, 44)
	_best.position = Vector2(0, 176)
	_best.size = Vector2(vs.x, 34)
	_notice.position = Vector2(0, 208)
	_notice.size = Vector2(vs.x, 30)
	_wallet_panel.position = Vector2(vs.x - 24 - 262, 20)
	_wallet_panel.size = Vector2(262, 60)
	# Row of secondary buttons.
	var bw := 214.0
	var gap := 14.0
	var total := bw * float(_row_buttons.size()) + gap * float(_row_buttons.size() - 1)
	var x0 := (vs.x - total) * 0.5
	var y0 := vs.y - 276.0
	for i in range(_row_buttons.size()):
		var b := _row_buttons[i]
		b.position = Vector2(x0 + float(i) * (bw + gap), y0)
		b.size = Vector2(bw, 62)
	_launch.position = Vector2((vs.x - 400.0) * 0.5, vs.y - 180.0)
	_launch.size = Vector2(400, 120)
	_hint.position = Vector2(0, vs.y - 224.0)
	_hint.size = Vector2(vs.x, 44)
	_version.position = Vector2(18, vs.y - 30)
	_version.size = Vector2(120, 24)


func _process(delta: float) -> void:
	_time += delta
	if _hint.visible:
		_hint.modulate = Color(1, 1, 1, 0.62 + 0.38 * sin(_time * 4.5))
	if _wallet_amount != null:
		var txt := Economy.format_coins(Save.wallet())
		if _wallet_amount.text != txt:
			_wallet_amount.text = txt
