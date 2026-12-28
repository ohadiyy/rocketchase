extends Node
## Screen manager (scenes/main.tscn). Owns the live Start-screen diorama, the
## menu screens, the game run and the fade between them. Also runs the scripted
## screenshot tour when started with:  godot --path . -- --shots <dir>

var current: Control = null
var current_kind := ""

var _game: Game = null
var _fade_layer: CanvasLayer
var _fade: ColorRect
var _fade_busy := false

# Live Start-screen diorama.
var _menu_world: World = null
var _menu_rig: CameraRig = null
var _menu_missile: MissileVisual = null
var _menu_planes: Array[TargetPlane] = []
var _menu_center := Vector3.ZERO
var _menu_time := 0.0
var _splash_layer: CanvasLayer = null
var _menu_pad: Node3D = null
# Android only: 3D worlds are kept in a small cache and handed between the
# menu and a run, never freed on a screen change (v1.0.3).
var _keep_worlds := false
var _world_cache: Dictionary = {}
var _world_order: Array[String] = []

var shots_dir := ""
var _tour := false


func _ready() -> void:
	_keep_worlds = World.is_mobile()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 80
	add_child(_fade_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0.04, 0.08, 0.18, 1.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade)
	Diag.begin_run()
	var args := OS.get_cmdline_user_args()
	for i in range(args.size()):
		if args[i] == "--shots" and i + 1 < args.size():
			shots_dir = args[i + 1]
	if shots_dir != "":
		_run_tour.call_deferred()
	else:
		_boot.call_deferred()


func _boot() -> void:
	_show_splash()
	await get_tree().create_timer(0.75, true, false, true).timeout
	if _splash_layer != null:
		_splash_layer.queue_free()
		_splash_layer = null
	await _transition(_build_start)


func _show_splash() -> void:
	_splash_layer = CanvasLayer.new()
	_splash_layer.layer = 40
	add_child(_splash_layer)
	var root := Control.new()
	UiKit.full_rect(root)
	_splash_layer.add_child(root)
	root.add_child(UiKit.gradient_rect([Color("1c4fa8"), Color("3f86d8"), Color("a9e0ff")]))
	var vs := get_viewport().get_visible_rect().size
	var icon := GameIcon.new("rocket", 150, Color.WHITE)
	icon.position = Vector2(vs.x * 0.5 - 75.0, vs.y * 0.5 - 170.0)
	icon.size = Vector2(150, 150)
	root.add_child(icon)
	var title := UiKit.label("RocketChase", 96, UiKit.GOLD, 20, Color("16305c"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, vs.y * 0.5 - 10.0)
	title.size = Vector2(vs.x, 120)
	root.add_child(title)
	var tag := UiKit.label("You are the missile.", 32, UiKit.CREAM, 10)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.position = Vector2(0, vs.y * 0.5 + 112.0)
	tag.size = Vector2(vs.x, 48)
	root.add_child(tag)


# ------------------------------------------------------------- Fading --

func _fade_to(alpha: float, dur: float) -> void:
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP if alpha > 0.01 else Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", alpha, dur)
	await tw.finished


func _transition(builder: Callable) -> void:
	if _fade_busy:
		return
	_fade_busy = true
	await _fade_to(1.0, 0.14)
	_clear_screen()
	# Let the old 3D scene finish freeing before the next one builds.
	await get_tree().process_frame
	builder.call()
	await get_tree().process_frame
	await get_tree().process_frame
	await _fade_to(0.0, 0.18)
	_fade_busy = false


## Keep menu content inside the screen safe area (camera cutout, rounded corners).
func _apply_safe_area(c: Control) -> void:
	var ins := UiKit.safe_insets()
	if ins == Vector4.ZERO:
		return
	c.offset_left = ins.x
	c.offset_top = ins.y
	c.offset_right = -ins.z
	c.offset_bottom = -ins.w


func _drop_menu_extras() -> void:
	if _menu_missile != null and is_instance_valid(_menu_missile):
		_menu_missile.queue_free()
	_menu_missile = null
	for pl in _menu_planes:
		if is_instance_valid(pl):
			pl.queue_free()
	_menu_planes.clear()
	if _menu_pad != null and is_instance_valid(_menu_pad):
		_menu_pad.queue_free()
	_menu_pad = null


func _stash_world(w: World) -> void:
	if w == null or not is_instance_valid(w):
		return
	var key := "%d|%s" % [w.sky_index, w.quality]
	if _world_cache.has(key) and _world_cache[key] != w and is_instance_valid(_world_cache[key]):
		w.queue_free()
		return
	var p := w.get_parent()
	if p != null and p != self:
		p.remove_child(w)
	if w.get_parent() == null:
		add_child(w)
	w.visible = false
	_world_cache[key] = w
	_world_order.erase(key)
	_world_order.append(key)
	while _world_order.size() > 2:
		var old_key: String = _world_order.pop_front()
		var old: World = _world_cache.get(old_key)
		_world_cache.erase(old_key)
		if old != null and is_instance_valid(old):
			old.queue_free()


func _take_world(sky_index: int, quality: String) -> World:
	var key := "%d|%s" % [sky_index, quality]
	if not _world_cache.has(key):
		return null
	var w: World = _world_cache[key]
	_world_cache.erase(key)
	_world_order.erase(key)
	if w == null or not is_instance_valid(w):
		return null
	if w.get_parent() == self:
		remove_child(w)
	return w


func _clear_screen() -> void:
	Diag.line("clear_screen (%s)" % current_kind)
	get_tree().paused = false
	Engine.time_scale = 1.0
	Audio.set_flight(false)
	Audio.set_paused(false)
	if _game != null:
		if _keep_worlds and _game.world != null and is_instance_valid(_game.world):
			_stash_world(_game.world)
		_game.queue_free()
		_game = null
	if current != null:
		current.queue_free()
		current = null
	current_kind = ""
	_drop_menu_extras()
	if _menu_world != null:
		if _keep_worlds:
			_stash_world(_menu_world)
		else:
			_menu_world.queue_free()
		_menu_world = null
	if _menu_rig != null:
		_menu_rig.queue_free()
		_menu_rig = null


# ---------------------------------------------------------- Navigation --

func goto_start() -> void:
	if _tour:
		return
	_transition(_build_start)


func goto_skies() -> void:
	_transition(_build_skies)


func goto_upgrades() -> void:
	_transition(_build_upgrades)


func goto_settings() -> void:
	_transition(_build_settings)


func goto_help() -> void:
	_transition(_build_help)


func goto_game(sky_index: int, tour: bool = false) -> void:
	_transition(func(): _start_game(sky_index, tour))


func _on_game_exit() -> void:
	_transition(_build_start)


func _on_game_upgrades() -> void:
	_transition(_build_upgrades)


func _on_back() -> void:
	if _tour or _fade_busy:
		return
	if _game != null:
		if _game._exited:
			return
		if _game.state == Game.State.RESULTS:
			_game._quit_to_menu()
		else:
			_game.toggle_pause()
		return
	if current_kind in ["skies", "upgrades", "settings", "help"]:
		goto_start()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_on_back()
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED:
			Diag.end_run()
		NOTIFICATION_APPLICATION_RESUMED:
			Diag.resume_run()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		if (event as InputEventKey).keycode == KEY_ESCAPE:
			_on_back()
			get_viewport().set_input_as_handled()


# ------------------------------------------------------- Screen builders --

func _build_start() -> void:
	current_kind = "start"
	Diag.line("build start (quality=%s)" % str(Save.setting("quality")))
	var sky := Save.selected_sky()
	var quality := String(Save.setting("quality"))
	_menu_world = _take_world(sky, quality) if _keep_worlds else null
	if _menu_world != null:
		_menu_world.name = "MenuWorld"
		_menu_world.visible = true
	else:
		_menu_world = World.new()
		_menu_world.name = "MenuWorld"
		add_child(_menu_world)
		_menu_world.build(sky, quality)
	var pad := World.add_launch_pad(_menu_world, _menu_world)
	_menu_pad = pad["node"]
	var start_pos: Vector3 = pad["start"]
	var dir: Vector3 = pad["dir"]
	_menu_center = start_pos + dir * 10.0

	_menu_missile = MissileVisual.new()
	_menu_world.add_child(_menu_missile)
	_menu_missile.set_loadout(Save.levels(), String(Save.data["paint"]), Economy.rainbow_unlocked(int(Save.record("total_planes"))))
	var mpos := start_pos + dir * 7.0 + Vector3(0, 0.9, 0)
	_menu_missile.transform = Transform3D(Basis.looking_at(dir, Vector3.UP) * Basis(Vector3.RIGHT, 0.0), mpos)
	_menu_missile.set_flame(0.32, 0.0, true)

	# Two or three planes circle in the distance.
	var types := ["prop", "cargo", "prop"] if sky == 0 else ["jet", "cargo", "prop"]
	for i in range(3):
		var pl := TargetPlane.new()
		_menu_world.add_child(pl)
		pl.setup(types[i], sky, _menu_world, _menu_center + Vector3(180.0 + i * 40.0, 80.0 + i * 25.0, 60.0), Vector3.FORWARD, 500 + i)
		_menu_planes.append(pl)
		_update_menu_plane(i, 0.0)

	_menu_rig = CameraRig.new()
	_menu_rig.name = "MenuCamera"
	add_child(_menu_rig)
	_menu_rig.world = _menu_world
	_menu_rig.enter_orbit(_menu_center + Vector3(0, 7.0, 0), 30.0, 10.0, 0.6)

	var menu := MenuStart.new()
	menu.name = "MenuStart"
	add_child(menu)
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_apply_safe_area(menu)
	menu.start_pressed.connect(func(): goto_game(Save.selected_sky()))
	menu.open_upgrades.connect(goto_upgrades)
	menu.open_skies.connect(goto_skies)
	menu.open_settings.connect(goto_settings)
	menu.open_help.connect(goto_help)
	var notice := Save.run_notice()
	if notice != "":
		menu.set_notice(notice)
	current = menu


func _build_skies() -> void:
	current_kind = "skies"
	var menu := MenuSkies.new()
	menu.name = "MenuSkies"
	add_child(menu)
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_apply_safe_area(menu)
	menu.back_pressed.connect(goto_start)
	menu.launch_pressed.connect(func(): goto_game(Save.selected_sky()))
	current = menu


func _build_upgrades() -> void:
	current_kind = "upgrades"
	Diag.line("build upgrades")
	var menu := MenuUpgrades.new()
	menu.name = "MenuUpgrades"
	add_child(menu)
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_apply_safe_area(menu)
	menu.back_pressed.connect(goto_start)
	menu.launch_pressed.connect(func(): goto_game(Save.selected_sky()))
	current = menu


func _build_settings() -> void:
	current_kind = "settings"
	var menu := MenuSettings.new()
	menu.name = "MenuSettings"
	add_child(menu)
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_apply_safe_area(menu)
	menu.back_pressed.connect(goto_start)
	current = menu


func _build_help() -> void:
	current_kind = "help"
	var menu := MenuHelp.new()
	menu.name = "MenuHelp"
	add_child(menu)
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_apply_safe_area(menu)
	menu.back_pressed.connect(goto_start)
	current = menu


func _start_game(sky_index: int, tour: bool = false) -> void:
	current_kind = "game"
	Diag.line("build game sky=%d" % sky_index)
	var g := Game.new()
	g.name = "Game"
	add_child(g)
	_game = g
	g.exit_to_menu.connect(_on_game_exit)
	g.open_upgrades.connect(_on_game_upgrades)
	var reused: World = null
	if _keep_worlds:
		reused = _take_world(sky_index, String(Save.setting("quality")))
	g.setup(sky_index, tour, reused)


# ------------------------------------------------------------- Frame loop --

func _process(delta: float) -> void:
	if _menu_world != null and not _menu_planes.is_empty():
		_menu_time += delta
		for i in range(_menu_planes.size()):
			_update_menu_plane(i, _menu_time)
		var vis := _menu_world.terrain != null
		if vis:
			_menu_world.update_snow(_menu_rig.cam.global_position)


func _update_menu_plane(i: int, t: float) -> void:
	if i >= _menu_planes.size():
		return
	var pl := _menu_planes[i]
	if not is_instance_valid(pl):
		return
	var ang := t * 0.22 + float(i) * 2.2
	var radius := 190.0 + float(i) * 45.0
	var alt := _menu_center.y + 70.0 + float(i) * 26.0
	pl.pos = _menu_center + Vector3(cos(ang) * radius, alt, sin(ang) * radius)
	pl.pos.y = maxf(pl.pos.y, _menu_world.ground_y(pl.pos.x, pl.pos.z) + 70.0)
	pl.fwd = Vector3(-sin(ang), 0.02, cos(ang)).normalized()
	pl.bank = -0.28
	pl._apply_transform()
	pl._prop_angle = t * 38.0
	for r in pl._rotors:
		r.rotation.z = t * 38.0


# ----------------------------------------------------- Screenshot tour --
# Deterministic, scripted run used by CI to capture docs/screenshots/*.png.

func _tour_frames(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame


func _tour_wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _shot(shot_name: String) -> void:
	if DisplayServer.get_name() == "headless":
		print("[tour] headless renderer: capture skipped for ", shot_name)
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		print("[tour] WARNING: empty viewport image for ", shot_name)
		return
	var path := shots_dir.path_join(shot_name + ".png")
	var err := img.save_png(path)
	print("[tour] saved %s (%dx%d) err=%d" % [path, img.get_width(), img.get_height(), err])


func _run_tour() -> void:
	_tour = true
	DirAccess.make_dir_recursive_absolute(shots_dir)
	# Fixed demo state: no dependency on (and no change to) a real player save.
	Save.data = Save.default_data()
	Save.data["wallet"] = 3480
	Save.data["records"] = {"best_planes": 14, "best_cash": 3210, "best_combo": 5, "total_planes": 160, "total_flight_time": 900.0, "total_distance": 52000.0, "runs": 23}
	Save.data["levels"] = {"engine": 4, "fins": 5, "hull": 3, "warhead": 2, "sensors": 3, "aero": 4}
	Save.data["unlocked_skies"] = [0, 1]
	Save.data["selected_sky"] = 0
	Save.data["paint"] = "blue"
	Save.data["settings"]["vibration"] = false
	Audio.apply_settings()
	_fade.color.a = 0.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	await _tour_frames(4)

	# Menu screens.
	_clear_screen()
	_build_start()
	await _tour_frames(40)
	await _shot("01_start")
	_clear_screen()
	_build_skies()
	await _tour_frames(10)
	await _shot("02_skies")
	_clear_screen()
	_build_upgrades()
	await _tour_frames(30)
	await _shot("03_upgrades")
	_clear_screen()
	_build_help()
	await _tour_frames(8)
	await _shot("04_how_to_play")
	_clear_screen()
	_build_settings()
	await _tour_frames(8)
	await _shot("05_settings")

	# In-game screens.
	_clear_screen()
	_start_game(0, true)
	await _tour_frames(3)
	var guard := 0
	while _game != null and _game.state == Game.State.LAUNCH and _game.state_time < 0.8 and guard < 900:
		await get_tree().process_frame
		guard += 1
	await _shot("06_launch")
	_game.tour_skip_to_flight(7.0)
	_game.camera_rig.snap_to(_game.model.pos, _game.model.fwd)
	_game.tour_place_plane_ahead(38.0, "prop")
	await _tour_wait(0.4)
	await _shot("07_chase")
	_game.tour_hit_ahead(34.0, "prop")
	await _tour_wait(0.15)
	await _shot("08_explosion")
	await _tour_wait(0.95)
	_game.tour_hit_ahead(46.0, "cargo")
	await _tour_wait(0.22)
	await _shot("09_combo_hit")
	await _tour_wait(0.5)
	# Water crash: big splash, slow motion, then the results panel.
	_game.tour_god_mode(true)
	_game.model.pos = Vector3(2010.0, 170.0, 240.0)
	_game.model.fwd = Vector3(0.3, -0.3, 0.9).normalized()
	_game.model.vel = _game.model.fwd * 100.0
	await _tour_wait(0.9)
	_game.camera_rig.snap_to(_game.model.pos, _game.model.fwd)
	await _tour_frames(2)
	_game.tour_crash_now("water")
	await _tour_wait(0.3)
	await _shot("10_crash_splash")
	# Wait for the slow-motion crash to finish, then for the cash count-up.
	var wait_start := Time.get_ticks_msec()
	while _game != null and _game.state != Game.State.RESULTS and Time.get_ticks_msec() - wait_start < 8000:
		await get_tree().process_frame
	await _tour_wait(1.3)
	await _tour_frames(2)
	await _shot("11_results")
	print("[tour] finished")
	await _tour_frames(2)
	get_tree().quit(0)
