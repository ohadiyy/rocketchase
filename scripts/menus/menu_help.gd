class_name MenuHelp
extends Control
## How to Play (Chapter 3.3): one screen, three panels, one "Got it" button.

signal back_pressed

var _title: Label
var _wallet_panel: PanelContainer
var _wallet_amount: Label
var _row: HBoxContainer
var _got_it: Button


func _ready() -> void:
	UiKit.full_rect(self)
	add_child(UiKit.gradient_rect([Color("1a4aa0"), Color("3f86d8"), Color("8fd0f2")]))
	_title = UiKit.label("How to Play", 66, UiKit.GOLD, 16, Color("16305c"))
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
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 22)
	add_child(_row)
	var panels := [
		["rocket", "\"You are the missile. Fuel is infinite.\"", Color("ffd23f")],
		["fins", "\"Drag your finger to steer. The missile follows with real momentum.\"", Color("6fc3ff")],
		["warhead", "\"Ram planes to earn cash. Don't hit the ground.\"", Color("ff8a1e")],
	]
	for p in panels:
		var card := UiKit.panel(Color(0.08, 0.13, 0.26, 0.9), 30, true, Color(1, 1, 1, 0.14), 2)
		card.custom_minimum_size = Vector2(370, 390)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 18)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		var icon_bg := PanelContainer.new()
		icon_bg.add_theme_stylebox_override("panel", UiKit.stylebox(p[2], 60, false))
		icon_bg.custom_minimum_size = Vector2(120, 120)
		icon_bg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var icon := GameIcon.new(p[0], 84, Color.WHITE)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon_bg.add_child(icon)
		v.add_child(icon_bg)
		var l := UiKit.label(p[1], 28, UiKit.CREAM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(310, 0)
		l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(l)
		card.add_child(v)
		_row.add_child(card)
	_got_it = UiKit.button("Got it", UiKit.ORANGE, 36, Vector2(280, 80))
	_got_it.pressed.connect(func(): back_pressed.emit())
	add_child(_got_it)
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	var vs := self.size
	if vs.x < 10.0:
		return
	_title.position = Vector2(0, 14)
	_title.size = Vector2(vs.x, 86)
	_wallet_panel.position = Vector2(vs.x - 24 - 262, 20)
	_wallet_panel.size = Vector2(262, 60)
	_row.position = Vector2(0, 112)
	_row.size = Vector2(vs.x, 400)
	_got_it.position = Vector2((vs.x - 280.0) * 0.5, vs.y - 116.0)
	_got_it.size = Vector2(280, 80)
