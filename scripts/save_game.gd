extends Node
## Autoload "Save": single JSON save file at user://save.json (Chapter 14).
## Writes atomically (temp file + rename). A bad or old file is backed up to
## user://save.bak.json and a fresh save is started; the game never crashes on it.

signal changed

const SAVE_PATH := "user://save.json"
const TMP_PATH := "user://save.json.tmp"
const BACKUP_PATH := "user://save.bak.json"
const SCHEMA_VERSION := 1

var data: Dictionary = {}
var load_notice: String = ""


func _ready() -> void:
	load_game()


func default_data() -> Dictionary:
	return {
		"version": SCHEMA_VERSION,
		"wallet": 0,
		"levels": {"engine": 0, "fins": 0, "hull": 0, "warhead": 0, "sensors": 0, "aero": 0},
		"unlocked_skies": [0],
		"selected_sky": 0,
		"paint": "red",
		"records": {
			"best_planes": 0,
			"best_cash": 0,
			"best_combo": 1,
			"total_planes": 0,
			"total_flight_time": 0.0,
			"total_distance": 0.0,
			"runs": 0,
		},
		"settings": {
			"music": 0.7,
			"sfx": 0.9,
			"vibration": true,
			"shake": true,
			"sensitivity": 1.0,
			"hud_flip": false,
			"quality": "Auto",
		},
	}


func load_game() -> void:
	load_notice = ""
	data = default_data()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		_backup_bad_file()
		return
	var text := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY or int((parsed as Dictionary).get("version", -1)) != SCHEMA_VERSION:
		_backup_bad_file()
		return
	_merge_into_defaults(parsed as Dictionary)
	_sanitize()


func _backup_bad_file() -> void:
	DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE_PATH), ProjectSettings.globalize_path(BACKUP_PATH))
	data = default_data()
	load_notice = "Save data could not be read. A fresh save was started (backup: save.bak.json)."
	write_game()


func _merge_into_defaults(src: Dictionary) -> void:
	var def := default_data()
	for key in def:
		if not src.has(key):
			continue
		if typeof(def[key]) == TYPE_DICTIONARY and typeof(src[key]) == TYPE_DICTIONARY:
			for sub in def[key]:
				if (src[key] as Dictionary).has(sub):
					data[key][sub] = src[key][sub]
		else:
			data[key] = src[key]


func _sanitize() -> void:
	data["wallet"] = clampi(int(data.get("wallet", 0)), 0, Tuning.WALLET_CAP)
	for track in Economy.TRACKS:
		data["levels"][track] = clampi(int(data["levels"].get(track, 0)), 0, Tuning.UPGRADE_MAX_LEVEL)
	var skies: Array = []
	for s in data.get("unlocked_skies", [0]):
		var idx := clampi(int(s), 0, Economy.SKY_NAMES.size() - 1)
		if not skies.has(idx):
			skies.append(idx)
	if not skies.has(0):
		skies.append(0)
	skies.sort()
	data["unlocked_skies"] = skies
	data["selected_sky"] = int(data.get("selected_sky", 0))
	if not skies.has(data["selected_sky"]):
		data["selected_sky"] = 0
	var allowed_paints := Economy.paints_for_total(int(data["records"].get("total_planes", 0)))
	if not allowed_paints.has(data.get("paint", "red")):
		data["paint"] = "red"
	data["records"]["best_planes"] = maxi(0, int(data["records"].get("best_planes", 0)))
	data["records"]["best_cash"] = maxi(0, int(data["records"].get("best_cash", 0)))
	data["records"]["best_combo"] = maxi(1, int(data["records"].get("best_combo", 1)))
	data["records"]["total_planes"] = maxi(0, int(data["records"].get("total_planes", 0)))
	data["records"]["total_flight_time"] = maxf(0.0, float(data["records"].get("total_flight_time", 0.0)))
	data["records"]["total_distance"] = maxf(0.0, float(data["records"].get("total_distance", 0.0)))
	data["records"]["runs"] = maxi(0, int(data["records"].get("runs", 0)))
	data["settings"]["music"] = clampf(float(data["settings"].get("music", 0.7)), 0.0, 1.0)
	data["settings"]["sfx"] = clampf(float(data["settings"].get("sfx", 0.9)), 0.0, 1.0)
	data["settings"]["vibration"] = bool(data["settings"].get("vibration", true))
	data["settings"]["shake"] = bool(data["settings"].get("shake", true))
	var sens := float(data["settings"].get("sensitivity", 1.0))
	if not Tuning.SENSITIVITY_OPTIONS.has(sens):
		sens = 1.0
	data["settings"]["sensitivity"] = sens
	data["settings"]["hud_flip"] = bool(data["settings"].get("hud_flip", false))
	if not Tuning.QUALITY_OPTIONS.has(data["settings"].get("quality", "Auto")):
		data["settings"]["quality"] = "Auto"


func write_game() -> void:
	var f := FileAccess.open(TMP_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Cannot open save temp file")
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(TMP_PATH), ProjectSettings.globalize_path(SAVE_PATH))
	if err != OK:
		push_warning("Cannot replace save file: %d" % err)


# ------------------------------------------------------------------ Getters --

func wallet() -> int:
	return int(data["wallet"])


func level(track: String) -> int:
	return int(data["levels"][track])


func levels() -> Dictionary:
	return data["levels"]


func selected_sky() -> int:
	return int(data["selected_sky"])


func is_sky_unlocked(idx: int) -> bool:
	return (data["unlocked_skies"] as Array).has(idx)


func setting(key: String) -> Variant:
	return data["settings"][key]


func record(key: String) -> Variant:
	return data["records"][key]


func run_notice() -> String:
	var n := load_notice
	load_notice = ""
	return n


# ----------------------------------------------------------------- Actions --

func set_setting(key: String, value: Variant) -> void:
	data["settings"][key] = value
	write_game()
	changed.emit()


func buy_upgrade(track: String) -> bool:
	if not Economy.TRACKS.has(track):
		return false
	var lv := level(track)
	if lv >= Tuning.UPGRADE_MAX_LEVEL:
		return false
	var cost := Economy.track_cost(track, lv + 1)
	if wallet() < cost:
		return false
	data["wallet"] = wallet() - cost
	data["levels"][track] = lv + 1
	write_game()
	changed.emit()
	return true


func buy_sky(idx: int) -> bool:
	if idx < 0 or idx >= Economy.SKY_NAMES.size() or is_sky_unlocked(idx):
		return false
	var cost := Economy.sky_cost(idx)
	if wallet() < cost:
		return false
	data["wallet"] = wallet() - cost
	(data["unlocked_skies"] as Array).append(idx)
	(data["unlocked_skies"] as Array).sort()
	data["selected_sky"] = idx
	write_game()
	changed.emit()
	return true


func select_sky(idx: int) -> void:
	if is_sky_unlocked(idx):
		data["selected_sky"] = idx
		write_game()
		changed.emit()


func select_paint(paint: String) -> bool:
	if not Economy.paints_for_total(int(data["records"]["total_planes"])).has(paint):
		return false
	data["paint"] = paint
	write_game()
	changed.emit()
	return true


## Adds run cash and updates records. Returns which records fell this run.
func record_run(stats: Dictionary) -> Dictionary:
	var planes := int(stats.get("planes", 0))
	var cash := int(stats.get("cash", 0))
	var combo := int(stats.get("combo", 1))
	var best := {
		"new_best_planes": planes > int(data["records"]["best_planes"]),
		"new_best_cash": cash > int(data["records"]["best_cash"]),
		"new_best_combo": combo > int(data["records"]["best_combo"]),
	}
	if planes > int(data["records"]["best_planes"]):
		data["records"]["best_planes"] = planes
	if cash > int(data["records"]["best_cash"]):
		data["records"]["best_cash"] = cash
	if combo > int(data["records"]["best_combo"]):
		data["records"]["best_combo"] = combo
	data["records"]["total_planes"] = int(data["records"]["total_planes"]) + planes
	data["records"]["total_flight_time"] = float(data["records"]["total_flight_time"]) + float(stats.get("time", 0.0))
	data["records"]["total_distance"] = float(data["records"]["total_distance"]) + float(stats.get("distance", 0.0))
	data["records"]["runs"] = int(data["records"]["runs"]) + 1
	data["wallet"] = clampi(wallet() + cash, 0, Tuning.WALLET_CAP)
	write_game()
	changed.emit()
	return best


func reset_progress() -> void:
	var keep_settings: Dictionary = data.get("settings", default_data()["settings"])
	data = default_data()
	data["settings"] = keep_settings
	write_game()
	changed.emit()
