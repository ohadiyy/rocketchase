class_name Game
extends Node3D
## One run: launch sequence, flight, hits, near-miss bonus, crash, results
## (Chapters 3.7-3.11, 4-7). The missile is hand-integrated in _physics_process
## through MissileModel; hits are sphere checks against plane positions.

signal exit_to_menu
signal open_upgrades

enum State { LAUNCH, FLYING, CRASHING, RESULTS }

const DT := 1.0 / 60.0
const RAIL_TIME := Tuning.LAUNCH_CONTROL_TIME
const RAIL_LENGTH := Tuning.LAUNCH_RAIL_LENGTH

var state: int = State.LAUNCH
var sky_index := 0
var world: World
var model: MissileModel
var missile: MissileVisual
var camera_rig: CameraRig
var spawner: Spawner
var hud: Hud

var levels: Dictionary = {}
var engine_level := 0
var fins_level := 0
var aero_level := 0
var warhead_level := 0
var sensors_level := 0
var hull_level := 0

var hull_max := 100.0
var hull := 100.0
var run_cash := 0
var planes_down := 0
var chain := 1
var best_chain := 1
var combo_time_left := 0.0
var flight_time := 0.0
var distance := 0.0
var time := 0.0
var near_miss_cd := 0.0
var shock_immunity := 0.0
var state_time := 0.0
var show_turn_back := false
var ceiling_active := false
var boost_frac := 0.0
var crashing_active := false
var paused := false
var tour := false
var tour_invulnerable := false

var _launch_dir := Vector3.FORWARD
var _pad_pos := Vector3.ZERO
var _pad_node: Node3D = null
var _rail_start := Vector3.ZERO
var _drag_id := -1
var _drag_start := Vector2.ZERO
var _steer_input := Vector2.ZERO
var _boost_touch := false
var _boost_button := false
var _slowmo_real := 0.0
var _slowmo_done := false
var _slowmo_start_msec := 0
var _whiteout := 0.0
var _hint_time := 0.0
var _missile_hidden := false
var _exited := false
var _rng := RandomNumberGenerator.new()


func setup(p_sky_index: int, p_tour: bool = false, p_world: World = null) -> void:
	sky_index = clampi(p_sky_index, 0, Economy.SKY_NAMES.size() - 1)
	tour = p_tour
	_rng.seed = 424242 + sky_index
	time = 0.0
	model = MissileModel.new()
	load_levels()
	process_mode = Node.PROCESS_MODE_PAUSABLE
	if p_world != null and is_instance_valid(p_world):
		# Android: the menu diorama is handed over instead of being freed and
		# rebuilt; freeing a 3D scene and loading another one can crash the
		# Compatibility (OpenGL) renderer on Android (v1.0.3).
		world = p_world
		if world.get_parent() != null:
			world.get_parent().remove_child(world)
		world.name = "World"
		world.visible = true
		add_child(world)
	else:
		world = World.new()
		world.name = "World"
		add_child(world)
		world.build(sky_index, String(Save.setting("quality")))
	spawner = Spawner.new()
	spawner.name = "Spawner"
	add_child(spawner)
	spawner.setup(world, sky_index)
	spawner.golden_spawned.connect(_on_golden_spawned)
	missile = MissileVisual.new()
	missile.name = "Missile"
	add_child(missile)
	camera_rig = CameraRig.new()
	camera_rig.name = "CameraRig"
	add_child(camera_rig)
	camera_rig.world = world
	camera_rig.shake_enabled = bool(Save.setting("shake"))
	hud = Hud.new()
	hud.name = "Hud"
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud)
	hud.game = self
	hud.camera_rig = camera_rig
	hud.flip_hud = bool(Save.setting("hud_flip"))
	hud.pause_pressed.connect(toggle_pause)
	hud.resume_pressed.connect(toggle_pause)
	hud.restart_pressed.connect(_restart_from_pause)
	hud.quit_pressed.connect(_quit_to_menu)
	hud.fly_again_pressed.connect(tour_restart)
	hud.upgrades_pressed.connect(_open_upgrades)
	hud.menu_pressed.connect(_quit_to_menu)
	hud.boost_down.connect(func(): _boost_button = true)
	hud.boost_up.connect(func(): _boost_button = false)
	_apply_loadout()
	start_launch()


func load_levels() -> void:
	levels = Save.levels().duplicate()
	engine_level = int(levels.get("engine", 0))
	fins_level = int(levels.get("fins", 0))
	aero_level = int(levels.get("aero", 0))
	warhead_level = int(levels.get("warhead", 0))
	sensors_level = int(levels.get("sensors", 0))
	hull_level = int(levels.get("hull", 0))
	hull_max = Economy.max_hull(hull_level)
	model.set_levels(engine_level, fins_level, aero_level)


func _apply_loadout() -> void:
	load_levels()
	missile.set_loadout(levels, String(Save.data["paint"]), Economy.rainbow_unlocked(int(Save.record("total_planes"))))


func sensor_range() -> float:
	return Economy.sensor_range(sensors_level)


func sensors_level_get() -> int:
	return sensors_level


## Helper property used by Hud.draw_markers (dynamic access).


func _find_pad() -> Vector3:
	for radius: float in [430.0, 360.0, 500.0, 280.0, 580.0, 200.0]:
		for i in range(24):
			var a := TAU * float(i) / 24.0 + radius * 0.01
			var x := cos(a) * radius
			var z := sin(a) * radius
			var h := world.terrain.height_at(x, z)
			if h > 8.0 and h < 70.0 and world.terrain.slope_at(x, z) < 0.13:
				return Vector3(x, h, z)
	return Vector3(0.0, maxf(world.terrain.height_at(0.0, 0.0), 12.0), 0.0)


func _build_pad(pad_pos: Vector3, dir: Vector3) -> void:
	if _pad_node != null:
		_pad_node.queue_free()
	_pad_node = Node3D.new()
	_pad_node.name = "LaunchPad"
	add_child(_pad_node)
	var parts: Array = [
		{"type": "box", "pos": Vector3(0, 0.6, 0), "size": Vector3(30.0, 2.4, 62.0), "color": Color("cfc3a6")},
		{"type": "box", "pos": Vector3(0, 0.0, 0), "size": Vector3(32.0, 1.4, 64.0), "color": Color("aaa193")},
		{"type": "box", "pos": Vector3(-4.6, 2.6, 0), "size": Vector3(1.3, 1.6, 52.0), "color": Color("56607a")},
		{"type": "box", "pos": Vector3(4.6, 2.6, 0), "size": Vector3(1.3, 1.6, 52.0), "color": Color("56607a")},
		{"type": "box", "pos": Vector3(-6.4, 2.0, -22), "size": Vector3(0.8, 3.4, 0.8), "color": Color("ff8a1e")},
		{"type": "box", "pos": Vector3(6.4, 2.0, -22), "size": Vector3(0.8, 3.4, 0.8), "color": Color("ff8a1e")},
		{"type": "box", "pos": Vector3(-6.4, 2.0, 20), "size": Vector3(0.8, 3.4, 0.8), "color": Color("ff8a1e")},
		{"type": "box", "pos": Vector3(6.4, 2.0, 20), "size": Vector3(0.8, 3.4, 0.8), "color": Color("ff8a1e")},
		# Flame deflector trench at the back.
		{"type": "box", "pos": Vector3(0, 1.2, 28), "size": Vector3(20.0, 0.6, 6.0), "color": Color("3a3f4e")},
	]
	var mi := MeshInstance3D.new()
	mi.mesh = World.build_colored_mesh(parts)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.85
	mat.metallic_specular = 0.1
	mi.material_override = mat
	_pad_node.add_child(mi)
	_pad_node.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), pad_pos)
	# The rail starts behind the pad center and runs along local -Z.
	_rail_start = _pad_node.transform * Vector3(0, 4.0, 22.0)


func start_launch() -> void:
	_load_settings_only()
	_clear_effects()
	spawner.clear()
	hull = hull_max
	run_cash = 0
	planes_down = 0
	chain = 1
	best_chain = 1
	combo_time_left = 0.0
	flight_time = 0.0
	distance = 0.0
	near_miss_cd = 0.0
	shock_immunity = 0.0
	state_time = 0.0
	state = State.LAUNCH
	show_turn_back = false
	ceiling_active = false
	boost_frac = 0.0
	crashing_active = false
	_slowmo_real = 0.0
	_slowmo_done = false
	_whiteout = 0.0
	_missile_hidden = false
	_drag_id = -1
	_steer_input = Vector2.ZERO
	_boost_touch = false
	_boost_button = false
	_apply_loadout()
	missile.visible = true
	missile.set_trail(true)
	missile.set_damage_smoke(false)
	Engine.time_scale = 1.0
	get_tree().paused = false
	paused = false

	var pad_pos := _find_pad()
	var to_center := Vector3(-pad_pos.x, 0.0, -pad_pos.z)
	if to_center.length() < 120.0:
		to_center = Vector3.FORWARD
	_launch_dir = to_center.normalized()
	_pad_pos = pad_pos
	_build_pad(pad_pos, _launch_dir)

	model.reset(_rail_start, _launch_dir, 0.0)
	model.speed = 0.0
	model.vel = Vector3.ZERO
	camera_rig.snap_to(_rail_start + _launch_dir * 12.0, _launch_dir)
	hud.reset_for_run(hull_max, Save.wallet())
	hud.camera_rig = camera_rig
	Audio.set_flight(true)
	Audio.set_paused(false)
	Audio.play("ignition")
	camera_rig.shake(0.18)
	_hint_time = 0.0
	hud.set_hint("")
	if tour:
		pass


func _load_settings_only() -> void:
	load_levels()
	hud.flip_hud = bool(Save.setting("hud_flip"))
	camera_rig.shake_enabled = bool(Save.setting("shake"))
	if world != null:
		world.update_snow(Vector3.ZERO)


func _clear_effects() -> void:
	for c in get_children():
		if c is Explosion:
			c.queue_free()


func _restart_from_pause() -> void:
	get_tree().paused = false
	paused = false
	Audio.set_paused(false)
	Audio.set_flight(false)
	Engine.time_scale = 1.0
	start_launch()


## Used by the Results panel "Fly Again" button.
func tour_restart() -> void:
	Engine.time_scale = 1.0
	start_launch()


func _open_upgrades() -> void:
	_leave_game()
	open_upgrades.emit()


func _quit_to_menu() -> void:
	_leave_game()
	exit_to_menu.emit()


func _leave_game() -> void:
	if _exited:
		return
	_exited = true
	Engine.time_scale = 1.0
	get_tree().paused = false
	Audio.set_flight(false)
	Audio.set_paused(false)
	Audio.update_engine(0.0, false, false)


func toggle_pause() -> void:
	if state == State.RESULTS or state == State.CRASHING:
		return
	if _exited:
		return
	paused = not paused
	get_tree().paused = paused
	hud.show_pause(paused)
	Audio.set_paused(paused)
	if paused:
		_drag_id = -1
		_steer_input = Vector2.ZERO
		_boost_touch = false
		_boost_button = false


# --------------------------------------------------------------- Input --

func _unhandled_input(event: InputEvent) -> void:
	if _exited or paused:
		return
	if state == State.RESULTS:
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			if state == State.LAUNCH:
				_skip_launch()
				return
			if _drag_id == -1:
				_drag_id = t.index
				_drag_start = t.position
			else:
				_boost_touch = true
		else:
			if t.index == _drag_id:
				_drag_id = -1
				_steer_input = Vector2.ZERO
			else:
				_boost_touch = false
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _drag_id and state == State.FLYING:
			var px_scale: float = maxf(get_viewport().get_visible_rect().size.y / 720.0, 0.5)
			var v: Vector2 = (d.position - _drag_start) / px_scale
			var mag := v.length()
			if mag <= Tuning.DRAG_DEADZONE_PX:
				_steer_input = Vector2.ZERO
			else:
				var eff := clampf((mag - Tuning.DRAG_DEADZONE_PX) / (Tuning.DRAG_FULL_PX - Tuning.DRAG_DEADZONE_PX), 0.0, 1.0)
				var dirv := v / mag
				var sens := float(Save.setting("sensitivity"))
				_steer_input = Vector2(dirv.x, -dirv.y) * eff * sens


func _keyboard_input() -> Vector2:
	var kb := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		kb.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		kb.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		kb.y += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		kb.y -= 1.0
	if kb.length() > 1.0:
		kb = kb.normalized()
	return kb


func _skip_launch() -> void:
	if state == State.LAUNCH and state_time < RAIL_TIME:
		state_time = RAIL_TIME
		_lift_off()


func _lift_off() -> void:
	var climb := Tuning.LAUNCH_CLIMB_DEG
	var up_dir := (_launch_dir * cos(deg_to_rad(climb)) + Vector3.UP * sin(deg_to_rad(climb))).normalized()
	model.reset(model.pos + Vector3(0, 0.6, 0), up_dir, 48.0)
	state = State.FLYING
	state_time = 0.0
	_steer_input = Vector2.ZERO
	_drag_id = -1
	_boost_touch = false
	spawner.populate_initial(model.pos, Vector3(_launch_dir.x, 0.0, _launch_dir.z).normalized())
	camera_rig.snap_to(model.pos, model.fwd)
	Audio.play("whoosh", 1.1, -4.0)
	var runs := int(Save.record("runs"))
	if runs == 0:
		hud.set_hint("Tap to fly. Drag to steer.")
		_hint_time = 4.5
	elif runs < Tuning.HINT_RUNS:
		hud.set_hint("Drag to steer")
		_hint_time = 3.5
	else:
		_hint_time = 0.0
		hud.set_hint("")


# --------------------------------------------------------- Physics loop --

func _physics_process(delta: float) -> void:
	if _exited:
		return
	time += delta
	state_time += delta
	match state:
		State.LAUNCH:
			_update_launch(delta)
		State.FLYING:
			_update_flight(delta)


func _update_launch(_delta: float) -> void:
	if state_time >= RAIL_TIME:
		# Finish the rail and lift off at 20 degrees (Chapter 3.7).
		model.pos = _rail_start + _launch_dir * RAIL_LENGTH
		model.fwd = _launch_dir
		model.vel = _launch_dir * 46.0
		_lift_off()
		return
	var u := state_time / RAIL_TIME
	var dist := RAIL_LENGTH * pow(u, 1.55)
	var spd := RAIL_LENGTH * 1.55 * pow(maxf(u, 0.001), 0.55) / RAIL_TIME
	model.pos = _rail_start + _launch_dir * dist
	model.fwd = _launch_dir
	model.vel = _launch_dir * spd
	model.speed = spd
	model.bank = 0.0
	model.yaw_rate = 0.0
	model.pitch_rate = 0.0


func _update_flight(delta: float) -> void:
	var inp := _steer_input
	var kb := _keyboard_input()
	if _drag_id == -1 and kb != Vector2.ZERO:
		inp = kb * float(Save.setting("sensitivity"))
	inp = inp.limit_length(1.0)
	var boosting: bool = _boost_touch or _boost_button or Input.is_key_pressed(KEY_SHIFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)

	# World bounds: TURN BACK warning at 2,200 m, auto-bank toward center at 2,400 m.
	var flat := Vector3(model.pos.x, 0.0, model.pos.z)
	var d := flat.length()
	show_turn_back = d > Tuning.TURN_BACK_RADIUS
	if d > Tuning.TURN_BACK_RADIUS:
		var target_dir := (-flat).normalized()
		var fwd_flat := Vector3(model.fwd.x, 0.0, model.fwd.z)
		if fwd_flat.length() > 0.001:
			fwd_flat = fwd_flat.normalized()
			var ang := atan2(fwd_flat.cross(target_dir).y, fwd_flat.dot(target_dir))
			var strength := clampf((d - Tuning.TURN_BACK_RADIUS) / (Tuning.WORLD_RADIUS - Tuning.TURN_BACK_RADIUS), 0.0, 1.0)
			inp.x = lerpf(inp.x, clampf(ang * 2.2, -1.0, 1.0), strength)
			if strength >= 1.0:
				inp.y = lerpf(inp.y, clampf(0.25 - model.fwd.y * 1.4, -0.4, 0.5), 0.5)

	model.step(delta, inp, boosting)
	boost_frac = 1.0 if boosting else 0.0
	flight_time += delta
	distance += model.speed * delta
	combo_time_left = maxf(combo_time_left - delta, 0.0)
	near_miss_cd = maxf(near_miss_cd - delta, 0.0)
	shock_immunity = maxf(shock_immunity - delta, 0.0)
	if combo_time_left <= 0.0:
		chain = 1
	ceiling_active = model.pos.y > Tuning.CEILING_FADE_START

	# Planes.
	spawner.update_spawner(delta, model.pos, model.fwd, model.speed)

	if tour_invulnerable:
		return

	# Hits: sphere check of the nose hit sphere against every plane (Chapter 7.1).
	var hit_pos := model.pos + model.fwd * 2.4
	var hit_r := Economy.hit_radius(warhead_level)
	for pl in spawner.planes.duplicate():
		if not is_instance_valid(pl) or not pl.alive:
			continue
		if hit_pos.distance_to(pl.pos) <= hit_r + pl.hit_radius():
			_hit_plane(pl)
			if state != State.FLYING:
				return

	# Terrain, water and structure crashes (Chapter 7.3).
	var ground := world.terrain.height_at(model.pos.x, model.pos.z)
	if ground < 0.0:
		if model.pos.y <= 0.6:
			_start_crash("water")
			return
	elif model.pos.y <= ground + Tuning.TERRAIN_CRASH_CLEARANCE:
		_start_crash("ground")
		return
	if world.hit_structure(model.pos, 1.8):
		_start_crash("structure")
		return

	# Near-miss bonus: within 12 m of terrain or a structure above 90 m/s.
	if near_miss_cd <= 0.0 and model.speed > Tuning.NEAR_MISS_MIN_SPEED:
		if world.clearance(model.pos) < Tuning.NEAR_MISS_RADIUS:
			near_miss_cd = Tuning.NEAR_MISS_COOLDOWN
			run_cash += Tuning.NEAR_MISS_BONUS
			hud.popup("CLOSE! +%d" % Tuning.NEAR_MISS_BONUS, model.pos + Vector3(0, 4, 0), Color("8fe3ff"), 42)
			Audio.play("whoosh", 1.15, -2.0)


func _hit_plane(pl: TargetPlane) -> void:
	var impact := pl.pos
	var ptype := pl.type
	var was_golden := ptype == "golden"
	# Combo: each hit within 6 s increments the chain; multiplier caps at x1.5.
	if combo_time_left > 0.0:
		chain += 1
	else:
		chain = 1
	var mult := Economy.combo_mult(chain)
	combo_time_left = Tuning.COMBO_WINDOW
	best_chain = maxi(best_chain, chain)
	var cash := Economy.plane_cash(ptype, sky_index, mult)
	run_cash += cash
	planes_down += 1

	# Hull shock with 0.6 s of invulnerability to further shock.
	if shock_immunity <= 0.0:
		hull -= Economy.shock_damage(ptype, warhead_level)
		shock_immunity = Tuning.SHOCK_IMMUNITY_TIME
		hud.damage_flash()

	# Missile punches through with a speed loss.
	model.vel *= Tuning.HIT_SPEED_KEEP
	model.speed = model.vel.length()

	spawner.remove_plane(pl)
	Explosion.spawn(self, impact, "plane", TargetPlane.type_color(ptype), 1.0 if not was_golden else 1.25)
	hud.popup("+%d" % cash, impact + Vector3(0, 3, 0), UiKit.GOLD, 52 if not was_golden else 60)
	hud.fly_coin(impact)
	if chain >= 2:
		hud.popup("COMBO ×%.1f" % mult, impact + Vector3(0, 12, 0), UiKit.ORANGE, 38)
	Audio.play("boom", _rng.randf_range(0.92, 1.08))
	Audio.play("ding", 1.0 + 0.05 * float(mini(chain - 1, 8)), -6.0)
	if was_golden:
		Audio.play("sparkle", 1.0, -2.0)
	Vibrate.short(Tuning.HAPTIC_HIT_MS)
	camera_rig.shake(0.42)
	if hull <= 0.0:
		hull = 0.0
		_start_crash("hull")


func _on_golden_spawned(pl: TargetPlane) -> void:
	Audio.play("sparkle", 1.05, -6.0)
	if not tour:
		hud.popup("GOLDEN PLANE!", pl.pos, UiKit.GOLD, 38)


func _start_crash(reason: String) -> void:
	if state != State.FLYING:
		return
	state = State.CRASHING
	state_time = 0.0
	_last_crash_reason = reason
	crashing_active = true
	_slowmo_real = 0.0
	_slowmo_done = false
	_slowmo_start_msec = Time.get_ticks_msec()
	Engine.time_scale = Tuning.CRASH_SLOWMO_SCALE
	_steer_input = Vector2.ZERO
	_drag_id = -1
	boost_frac = 0.0
	show_turn_back = false
	ceiling_active = false
	camera_rig.enter_crash()
	camera_rig.shake(0.9)
	missile.set_damage_smoke(false)
	if reason == "water":
		Explosion.spawn(self, Vector3(model.pos.x, 0.4, model.pos.z), "splash", Color("bfe9ff"), 1.2)
		Audio.play("splash", 1.0, 2.0)
		Vibrate.short(Tuning.HAPTIC_CRASH_MS)
	elif reason == "hull":
		Explosion.spawn(self, model.pos, "hull", Color("f4f1ea"), 1.0)
		Audio.play("boom", 0.8, 2.0)
		Vibrate.short(Tuning.HAPTIC_CRASH_MS)
	else:
		Explosion.spawn(self, model.pos, "crash", Color("ff8a2a"), 1.0)
		Audio.play("crash", 1.0, 2.0)
		Vibrate.short(Tuning.HAPTIC_CRASH_MS)
	_hide_missile()
	hud.set_hint("")
	hud.show_pause(false)


func _hide_missile() -> void:
	_missile_hidden = true
	missile.set_trail(false)


func _finish_run() -> void:
	state = State.RESULTS
	Engine.time_scale = 1.0
	crashing_active = false
	Audio.set_flight(false)
	var wallet_before := clampi(Save.wallet() - run_cash, 0, Tuning.WALLET_CAP)
	var flags := Save.record_run({"planes": planes_down, "cash": run_cash, "combo": best_chain, "time": flight_time, "distance": distance})
	var wallet_after := Save.wallet()
	# Headline rotates by performance (Chapter 3.11).
	var headline := "CRASHED!"
	if planes_down >= Tuning.RESULT_HEADLINE_PLANES:
		headline = "LEGENDARY RUN!"
	elif _last_crash_reason == "water":
		headline = "SPLASHDOWN!"
	elif _last_crash_reason == "hull":
		headline = "HULL GONE!"
	# Banner when the next locked sky just became affordable.
	var banner := ""
	for i in range(1, Economy.SKY_NAMES.size()):
		if not Save.is_sky_unlocked(i):
			var cost := Economy.sky_cost(i)
			if wallet_after >= cost and wallet_before < cost:
				banner = "%s unlocked for purchase!" % Economy.SKY_NAMES[i]
			break
	hud.show_results({
		"headline": headline,
		"planes": planes_down,
		"best_combo_mult": Economy.combo_mult(best_chain),
		"time": flight_time,
		"distance": distance,
		"cash": run_cash,
		"wallet": wallet_after,
		"new_best_planes": bool(flags["new_best_planes"]),
		"new_best_cash": bool(flags["new_best_cash"]),
		"new_best_combo": bool(flags["new_best_combo"]),
		"banner": banner,
		"upgrade_affordable": Economy.any_upgrade_affordable(wallet_after, Save.levels()),
	})


var _last_crash_reason := "ground"


# ---------------------------------------------------------- Frame loop --

func _process(delta: float) -> void:
	if _exited:
		return
	if state == State.CRASHING:
		# Real-time slow motion (independent of frame rate and time scale).
		_slowmo_real = float(Time.get_ticks_msec() - _slowmo_start_msec) / 1000.0
		if _slowmo_real >= Tuning.CRASH_SLOWMO_TIME and not _slowmo_done:
			_slowmo_done = true
			_finish_run()
	# Missile visuals follow the model.
	if not _missile_hidden:
		missile.visible = true
		missile.transform = Transform3D(model.visual_basis(), model.pos)
		var cruise := model.cruise_speed()
		var power := clampf(model.speed / cruise, 0.0, 1.7)
		var engine_on := state == State.LAUNCH or state == State.FLYING
		missile.set_flame(power, boost_frac * 0.8, engine_on)
		missile.set_damage_smoke(engine_on and hull > 0.0 and hull / hull_max < 0.3)
	else:
		missile.visible = false
		missile.set_trail(false)
	# Camera.
	if state != State.RESULTS:
		camera_rig.update_chase(model.pos, model.fwd, model.speed, boost_frac, delta)
	world.update_snow(camera_rig.cam.global_position)

	# HUD.
	hud.set_hull(maxf(hull, 0.0), hull_max)
	var shown_wallet := Save.wallet()
	if state != State.RESULTS:
		shown_wallet = clampi(shown_wallet + run_cash, 0, Tuning.WALLET_CAP)
	hud.set_cash(run_cash, shown_wallet)
	hud.set_flight(model.speed, model.pos.y)
	hud.set_combo(chain, Economy.combo_mult(chain), combo_time_left if state == State.FLYING else 0.0)
	hud.set_ceiling(ceiling_active and state == State.FLYING)
	if _hint_time > 0.0 and state == State.FLYING:
		_hint_time -= delta
		if _hint_time <= 0.0:
			hud.set_hint("")
	# Cloud fly-through whiteout.
	var target_white := 0.0
	if state == State.FLYING and world.cloud_whited_out(model.pos):
		target_white = 0.82
	_whiteout = lerpf(_whiteout, target_white, 1.0 - exp(-delta / 0.08))
	hud.set_whiteout(_whiteout)
	# Engine, wind and boost loops.
	var active_engine := state == State.LAUNCH or state == State.FLYING
	Audio.update_engine(model.speed / maxf(model.cruise_speed(), 1.0), boost_frac > 0.5 and state == State.FLYING, active_engine)


# ------------------------------------------------------ Tour helpers --
# Used only by the scripted CI screenshot tour (tools/tour).

func tour_skip_to_flight(sim_seconds: float = 5.0) -> void:
	tour_invulnerable = true
	if state == State.LAUNCH:
		model.pos = _rail_start + _launch_dir * RAIL_LENGTH
		_lift_off()
	state = State.FLYING
	# Fill the population immediately so the shot shows a busy sky.
	var guard := 0
	while spawner.planes.size() < spawner.target_population() and guard < 40:
		spawner._timers.clear()
		spawner._spawn_replacement(model.pos, model.fwd)
		guard += 1
	var steps := int(sim_seconds * 60.0)
	for i in range(steps):
		time += DT
		_update_flight(DT)
		# Gently hold a level line for a clean screenshot.
		if model.pos.y < 220.0:
			model.pos.y = 220.0
	hud.set_hint("")
	_hint_time = 0.0


func tour_god_mode(on: bool) -> void:
	tour_invulnerable = on


func tour_place_plane_ahead(dist: float, type_override: String = "") -> TargetPlane:
	var p := spawner.nearest_to(model.pos, false)
	if p == null or type_override != "":
		var pos := model.pos + model.fwd * dist
		p = spawner._spawn(type_override if type_override != "" else "prop", pos, model.fwd.rotated(Vector3.UP, 1.2))
	spawner._timers.clear()
	p.pos = model.pos + model.fwd * dist
	p.fwd = (model.fwd * 0.35 + model.fwd.cross(Vector3.UP).normalized() * 0.95).normalized()
	p.fwd.y = 0.0
	p.fwd = p.fwd.normalized()
	p._evade_timer = 0.0
	p._apply_transform()
	return p


## Put a target ahead, hit it once (cash popup + explosion), leave the blast
## visible for the screenshot. Returns the impact position.
func tour_hit_ahead(dist: float = 30.0, type_override: String = "") -> Vector3:
	tour_invulnerable = true
	var p := tour_place_plane_ahead(dist, type_override)
	var impact := p.pos
	_hit_plane(p)
	return impact


func tour_crash_now(reason: String = "water") -> void:
	tour_invulnerable = false
	if state == State.FLYING:
		_last_crash_reason = reason
		_start_crash(reason)


## Force the results panel immediately (after a scripted crash).
func tour_finish_now(reason: String = "water") -> void:
	_last_crash_reason = reason
	if state != State.RESULTS:
		Engine.time_scale = 1.0
		_finish_run()
