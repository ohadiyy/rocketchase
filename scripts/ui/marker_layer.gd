class_name MarkerLayer
extends Control
## Full-screen transparent layer. All target diamonds, brackets, the TURN BACK
## arrow and the combo pulse are drawn by Hud.draw_markers().

var hud: Hud


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	set_process(true)


func _process(_delta: float) -> void:
	if visible and hud != null:
		queue_redraw()


var _dbg := 0

func _draw() -> void:
	if OS.has_environment("RC_DEBUG_MARKERS") and _dbg < 3:
		_dbg += 1
		print("[markers] draw hud=", hud != null, " size=", size, " vis=", is_visible_in_tree(), " parent=", get_parent().get_class())
	if hud != null:
		hud.draw_markers(self)
