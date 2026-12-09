class_name PostStack
extends Node
## Owns the WorldEnvironment (tonemap, SSAO, SSIL, glow, haze, volumetric
## fog) and the film-finish overlay, and exposes every effect as a named
## toggle + parameter so a UI (or another project) can drive it at runtime.

const FILM_SHADER := preload("res://diorama/post/film_post.gdshader")

var env: Environment
var world_env: WorldEnvironment
var overlay: ColorRect
var film: ShaderMaterial
var key_light: DirectionalLight3D
var camera_rig: TabletopCamera

## name -> {on: bool, value: float, min, max, label}
var settings := {
	"ssao": {"on": true, "value": 1.3, "min": 0.0, "max": 4.0, "label": "Ambient occlusion"},
	"ssil": {"on": true, "value": 0.6, "min": 0.0, "max": 2.0, "label": "Indirect bounce (SSIL)"},
	"shadows": {"on": true, "value": 1.0, "min": 0.0, "max": 1.0, "label": "Shadows"},
	"glow": {"on": true, "value": 0.7, "min": 0.0, "max": 2.0, "label": "Bloom"},
	"haze": {"on": true, "value": 0.014, "min": 0.0, "max": 0.08, "label": "Atmospheric haze"},
	"volumetric": {"on": true, "value": 0.03, "min": 0.0, "max": 0.12, "label": "Volumetric light"},
	"dof": {"on": true, "value": 1.0, "min": 0.0, "max": 3.0, "label": "Depth of field"},
	"grade": {"on": true, "value": 0.9, "min": 0.3, "max": 1.2, "label": "Colour grade (saturation)"},
	"vignette": {"on": true, "value": 0.28, "min": 0.0, "max": 0.9, "label": "Vignette"},
	"grain": {"on": true, "value": 0.055, "min": 0.0, "max": 0.2, "label": "Film grain"},
	"aberration": {"on": true, "value": 0.9, "min": 0.0, "max": 4.0, "label": "Lens aberration"},
	"exposure": {"on": true, "value": 1.12, "min": 0.4, "max": 2.0, "label": "Exposure"},
	"torches": {"on": true, "value": 1.0, "min": 0.0, "max": 2.5, "label": "Torch intensity (flicker)"},
	"ambient": {"on": true, "value": 1.0, "min": 0.0, "max": 3.0, "label": "Cool ambient"},
}


func setup(scene_root: Node, rig: TabletopCamera, canvas_parent: Node) -> void:
	camera_rig = rig
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.012, 0.018)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.4, 0.42, 0.5)
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.tonemap_exposure = 1.0
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.ssao_intensity = 1.3
	env.ssao_power = 1.4
	env.ssao_detail = 0.6
	env.ssao_light_affect = 0.15
	env.ssil_enabled = true
	env.ssil_radius = 2.0
	env.ssil_intensity = 0.6
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.set_glow_level(0, 0.0)
	env.set_glow_level(1, 0.6)
	env.set_glow_level(2, 1.0)
	env.set_glow_level(3, 0.8)
	env.set_glow_level(4, 0.4)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.13, 0.13, 0.15)
	env.fog_light_energy = 1.0
	env.fog_density = 0.014
	env.fog_sky_affect = 0.0
	env.fog_height = -0.6
	env.fog_height_density = 0.25
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.03
	env.volumetric_fog_albedo = Color(0.75, 0.72, 0.68)
	env.volumetric_fog_emission = Color(0.0, 0.0, 0.0)
	env.volumetric_fog_anisotropy = 0.35
	env.volumetric_fog_length = 32.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_ambient_inject = 0.25
	env.volumetric_fog_sky_affect = 0.0
	env.adjustment_enabled = false
	world_env = WorldEnvironment.new()
	world_env.environment = env
	scene_root.add_child(world_env)
	# cool "moonlight through a grate" key light: soft PCSS-style shadows
	key_light = DirectionalLight3D.new()
	key_light.name = "CoolKey"
	key_light.light_color = Color(0.7, 0.75, 0.9)
	key_light.light_energy = 0.75
	key_light.light_angular_distance = 3.0
	key_light.shadow_enabled = true
	key_light.shadow_blur = 1.5
	key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key_light.directional_shadow_max_distance = 40.0
	key_light.shadow_bias = 0.03
	key_light.shadow_normal_bias = 1.0
	key_light.light_volumetric_fog_energy = 0.4
	key_light.rotation_degrees = Vector3(-58, -32, 0)
	scene_root.add_child(key_light)
	# film finish overlay
	var layer := CanvasLayer.new()
	layer.layer = 1
	layer.name = "FilmLayer"
	canvas_parent.add_child(layer)
	overlay = ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	film = ShaderMaterial.new()
	film.shader = FILM_SHADER
	overlay.material = film
	layer.add_child(overlay)
	apply_all()


func set_on(name: String, on: bool) -> void:
	settings[name].on = on
	apply(name)


func set_value(name: String, v: float) -> void:
	settings[name].value = v
	apply(name)


func apply_all() -> void:
	for k in settings.keys():
		apply(k)


func apply(name: String) -> void:
	var s: Dictionary = settings[name]
	var on: bool = s.on
	var v: float = s.value
	match name:
		"ssao":
			env.ssao_enabled = on
			env.ssao_intensity = v
		"ssil":
			env.ssil_enabled = on
			env.ssil_intensity = v
		"shadows":
			key_light.shadow_enabled = on
			for l in get_tree().get_nodes_in_group("fire_lights"):
				if l is OmniLight3D and l.has_meta("casts"):
					l.shadow_enabled = on
		"glow":
			env.glow_enabled = on
			env.glow_intensity = v
		"haze":
			env.fog_enabled = on
			env.fog_density = v
		"volumetric":
			env.volumetric_fog_enabled = on
			env.volumetric_fog_density = v
		"dof":
			camera_rig.dof_enabled = on
			camera_rig.dof_strength = v
		"grade":
			film.set_shader_parameter("grade_on", on)
			film.set_shader_parameter("saturation", v)
		"vignette":
			film.set_shader_parameter("vignette_on", on)
			film.set_shader_parameter("vignette", v)
		"grain":
			film.set_shader_parameter("grain_on", on)
			film.set_shader_parameter("grain", v)
		"aberration":
			film.set_shader_parameter("aberration_on", on)
			film.set_shader_parameter("aberration", v)
		"exposure":
			env.tonemap_exposure = v if on else 1.0
		"torches":
			FlickerLight.flicker_enabled = on
			FlickerLight.global_energy = v
		"ambient":
			env.ambient_light_energy = 0.8 * v if on else 0.0
			key_light.light_energy = 0.75 * v if on else 0.0
	overlay.visible = settings.grade.on or settings.vignette.on or settings.grain.on or settings.aberration.on


## Snapshot / restore, used for "post-processing off" comparison captures.
func snapshot() -> Dictionary:
	var out := {}
	for k in settings.keys():
		out[k] = settings[k].duplicate()
	return out


func restore(snap: Dictionary) -> void:
	for k in snap.keys():
		settings[k] = snap[k].duplicate()
	apply_all()


func all_post_off() -> void:
	for k in ["ssao", "ssil", "glow", "haze", "volumetric", "dof", "grade", "vignette", "grain", "aberration"]:
		settings[k].on = false
	apply_all()
