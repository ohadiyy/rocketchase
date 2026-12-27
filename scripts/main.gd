extends Node
## M0 skeleton screen manager. Replaced by the full screen manager in M1.

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("14315e")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var title := Label.new()
	title.text = "RocketChase"
	title.add_theme_font_size_override("font_size", 96)
	title.add_theme_color_override("font_color", Color("ffd166"))
	title.set_anchors_preset(Control.PRESET_CENTER)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
