class_name Vibrate
extends RefCounted
## Haptics helper (Chapter 11): 40 ms hit, 120 ms crash, 15 ms purchase.
## Respects the Settings toggle and is a no-op on desktop.


static func short(ms: int) -> void:
	if not bool(Save.setting("vibration")):
		return
	if OS.get_name() == "Android":
		Input.vibrate_handheld(ms)
