class_name MarkerLayer
extends Control
## Full-screen transparent layer. All target diamonds, brackets, the TURN BACK
## arrow and the combo pulse are drawn by Hud.draw_markers().

var hud: Hud


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(true)


func _process(_delta: float) -> void:
	if visible and hud != null:
		queue_redraw()


func _draw() -> void:
	if hud != null:
		hud.draw_markers(self)
