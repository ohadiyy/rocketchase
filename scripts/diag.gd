class_name Diag
extends RefCounted
## Small text log per run at user://rocketchase.log. It records device info,
## screen changes and whether the run ended cleanly, so a crash on a real phone
## can be traced without a debugger.

const LOG_PATH := "user://rocketchase.log"
const RUNNING_PATH := "user://run.flag"
static var _file: FileAccess = null


static func begin_run() -> void:
	_file = FileAccess.open(LOG_PATH, FileAccess.WRITE)
	line("=== RocketChase %s ===" % str(ProjectSettings.get_setting("application/config/version", "?")))
	line("device=%s model=%s os=%s" % [OS.get_name(), OS.get_model_name(), OS.get_version()])
	line("renderer=%s adapter=%s" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name()])
	line("window=%s safe=%s" % [str(DisplayServer.window_get_size()), str(DisplayServer.get_display_safe_area())])
	line("previous run: %s" % ("ended without a clean exit" if FileAccess.file_exists(RUNNING_PATH) else "clean"))
	_mark_running()


static func resume_run() -> void:
	if _file != null:
		return
	_file = FileAccess.open(LOG_PATH, FileAccess.READ_WRITE)
	if _file != null:
		_file.seek_end()
		line("resumed")
	_mark_running()


static func _mark_running() -> void:
	var f := FileAccess.open(RUNNING_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string("running")
		f.close()


static func line(msg: String) -> void:
	if _file == null:
		return
	_file.store_line("%.2f %s" % [float(Time.get_ticks_msec()) / 1000.0, msg])
	_file.flush()


static func end_run() -> void:
	line("clean exit")
	if _file != null:
		_file.close()
		_file = null
	if FileAccess.file_exists(RUNNING_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RUNNING_PATH))
