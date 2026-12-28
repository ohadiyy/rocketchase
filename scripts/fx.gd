class_name Fx
extends RefCounted
## Procedural effect textures (soft puffs, additive glows) and ready-made
## materials. No image files: works the same on OpenGL (Android) and desktop.

static var _soft_tex: ImageTexture = null
static var _glow_tex: ImageTexture = null
static var _soft_mat: StandardMaterial3D = null


## White soft-edged disc used for smoke, clouds and snow.
static func soft_texture() -> ImageTexture:
	if _soft_tex == null:
		var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
		for y in range(64):
			for x in range(64):
				var dx := (float(x) + 0.5) / 32.0 - 1.0
				var dy := (float(y) + 0.5) / 32.0 - 1.0
				var r := clampf(sqrt(dx * dx + dy * dy), 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, pow(1.0 - r, 1.8)))
		_soft_tex = ImageTexture.create_from_image(img)
	return _soft_tex


## Bright core with a wide halo, used additively for glow and embers.
static func glow_texture() -> ImageTexture:
	if _glow_tex == null:
		var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
		for y in range(64):
			for x in range(64):
				var dx := (float(x) + 0.5) / 32.0 - 1.0
				var dy := (float(y) + 0.5) / 32.0 - 1.0
				var r := clampf(sqrt(dx * dx + dy * dy), 0.0, 1.0)
				var a := clampf(pow(1.0 - r, 4.0) + pow(1.0 - r, 1.6) * 0.45, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_glow_tex = ImageTexture.create_from_image(img)
	return _glow_tex


## Shared billboard material for particle puffs. The particle colour ramp
## arrives as the instance colour, so one material serves every emitter.
static func puff_material() -> StandardMaterial3D:
	if _soft_mat == null:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.albedo_texture = soft_texture()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_soft_mat = m
	return _soft_mat


## Quad mesh for a particle emitter that uses Fx.puff_material().
static func puff_quad(size: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	return q


## Additive billboard material for a single glow sprite.
static func glow_material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = glow_texture()
	m.albedo_color = color
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.disable_fog = true
	return m


## A soft additive glow billboard (halo around flames, lamps, fireballs).
static func glow_sprite(size: float, color: Color) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = glow_material(color)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Quad mesh for an additive particle emitter (embers, sparks). The colour
## ramp of the emitter sets the colour.
static func additive_particle_quad(size: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := glow_material(Color.WHITE)
	m.vertex_color_use_as_albedo = true
	q.material = m
	return q
