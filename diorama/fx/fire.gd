class_name Fire
extends Node3D
## A self-contained flame: billboard flame(s), rising embers and an optional
## flickering light.  Used by torches, braziers, candles and the lantern.

const FLAME_SHADER := preload("res://diorama/fx/flame.gdshader")
const SPARK_TEX := preload("res://art/textures/spark.png")

static var _noise_tex: NoiseTexture2D
static var embers_enabled := true

var light: FlickerLight


static func noise_texture() -> NoiseTexture2D:
	if _noise_tex == null:
		_noise_tex = NoiseTexture2D.new()
		var n := FastNoiseLite.new()
		n.frequency = 0.02
		n.fractal_octaves = 3
		_noise_tex.noise = n
		_noise_tex.seamless = true
		_noise_tex.width = 128
		_noise_tex.height = 128
	return _noise_tex


static func make(size: float, with_light: bool, energy := 1.6, light_range := 4.0, shadows := true,
		embers := true, color := Color(1.0, 0.64, 0.34)) -> Fire:
	var f := Fire.new()
	f._build(size, with_light, energy, light_range, shadows, embers, color)
	return f


func _build(size: float, with_light: bool, energy: float, light_range: float, shadows: bool, embers: bool,
		color: Color) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = FLAME_SHADER
	mat.set_shader_parameter("noise_tex", noise_texture())
	mat.set_shader_parameter("seed", randf())
	mat.set_shader_parameter("speed", 1.0 + randf() * 0.3)
	var q := QuadMesh.new()
	q.size = Vector2(size * 0.7, size * 1.3)
	for i in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = mat if i == 0 else mat.duplicate()
		if i == 1:
			mi.material_override.set_shader_parameter("seed", randf())
			mi.material_override.set_shader_parameter("intensity", 1.6)
			mi.scale = Vector3(1.4, 0.8, 1.4)
		mi.position.y = size * 0.55 * mi.scale.y
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	if embers and size > 0.12:
		var p := GPUParticles3D.new()
		p.name = "Embers"
		p.amount = int(clampf(size * 40.0, 4, 24))
		p.lifetime = 1.6
		p.preprocess = 2.0
		p.local_coords = false
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3.UP
		pm.spread = 18.0
		pm.initial_velocity_min = size * 1.2
		pm.initial_velocity_max = size * 3.0
		pm.gravity = Vector3(0, size * 0.6, 0)
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 0.6
		pm.turbulence_noise_scale = 2.0
		pm.scale_min = 0.4
		pm.scale_max = 1.0
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = size * 0.2
		var grad := Gradient.new()
		grad.set_color(0, Color(1.0, 0.75, 0.35, 1.0))
		grad.set_color(1, Color(1.0, 0.3, 0.05, 0.0))
		var gt := GradientTexture1D.new()
		gt.gradient = grad
		pm.color_ramp = gt
		p.process_material = pm
		var dm := QuadMesh.new()
		dm.size = Vector2.ONE * 0.022
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.albedo_texture = SPARK_TEX
		sm.vertex_color_use_as_albedo = true
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		sm.albedo_color = Color(3, 2, 1.2)
		dm.material = sm
		p.draw_pass_1 = dm
		p.position.y = size * 0.6
		p.visibility_aabb = AABB(Vector3(-1, -0.5, -1), Vector3(2, 3, 2))
		add_to_group("embers")
		add_child(p)
	if with_light:
		light = FlickerLight.new()
		light.light_color = color
		light.base_energy = energy
		light.light_energy = energy
		light.omni_range = light_range
		light.omni_attenuation = 1.1
		light.shadow_enabled = shadows
		if shadows:
			light.set_meta("casts", true)
		light.shadow_bias = 0.04
		light.shadow_normal_bias = 1.2
		light.light_size = 0.08
		light.light_volumetric_fog_energy = 1.2
		light.position.y = size * 0.9
		light.add_to_group("fire_lights")
		add_child(light)
