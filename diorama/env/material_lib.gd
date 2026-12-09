class_name MaterialLib
extends RefCounted
## Shared, cached materials for the miniature set.

const MINI_SHADER := preload("res://diorama/env/miniature.gdshader")
const STONE_ALB := preload("res://art/textures/stone_albedo.png")
const STONE_NRM := preload("res://art/textures/stone_normal.png")
const WOOD_ALB := preload("res://art/textures/wood_albedo.png")
const WOOD_NRM := preload("res://art/textures/wood_normal.png")

static var _cache := {}


static func stone(key: String, tint: Color, cut := false, core := false, scale := 1.6, edge := 0.45) -> ShaderMaterial:
	var k := "stone_%s_%s_%s" % [key, cut, core]
	if _cache.has(k):
		return _cache[k]
	var m := ShaderMaterial.new()
	m.shader = MINI_SHADER
	m.set_shader_parameter("albedo_tex", STONE_ALB)
	m.set_shader_parameter("normal_tex", STONE_NRM)
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("tex_scale", scale)
	m.set_shader_parameter("edge_highlight", edge)
	m.set_shader_parameter("use_cutaway", cut)
	m.set_shader_parameter("core_mode", core)
	_cache[k] = m
	return m


static func wood(key: String, tint: Color, cut := false) -> ShaderMaterial:
	var k := "wood_%s_%s" % [key, cut]
	if _cache.has(k):
		return _cache[k]
	var m := ShaderMaterial.new()
	m.shader = MINI_SHADER
	m.set_shader_parameter("albedo_tex", WOOD_ALB)
	m.set_shader_parameter("normal_tex", WOOD_NRM)
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("tex_scale", 1.3)
	m.set_shader_parameter("grain_axis_y", 1.0)
	m.set_shader_parameter("edge_highlight", 0.3)
	m.set_shader_parameter("edge_color", Color(0.8, 0.66, 0.5))
	m.set_shader_parameter("roughness_val", 0.8)
	m.set_shader_parameter("normal_strength", 0.5)
	m.set_shader_parameter("use_cutaway", cut)
	_cache[k] = m
	return m


static func metal(key: String, albedo: Color, rough := 0.5, metallic := 0.75) -> StandardMaterial3D:
	var k := "metal_" + key
	if _cache.has(k):
		return _cache[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.metallic = metallic
	m.roughness = rough
	m.metallic_specular = 0.6
	_cache[k] = m
	return m


static func plain(key: String, albedo: Color, rough := 0.85, tex: Texture2D = null) -> StandardMaterial3D:
	var k := "plain_" + key
	if _cache.has(k):
		return _cache[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = rough
	if tex:
		m.albedo_texture = tex
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[k] = m
	return m


static func emissive(key: String, col: Color, energy := 2.0) -> StandardMaterial3D:
	var k := "emit_" + key
	if _cache.has(k):
		return _cache[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cache[k] = m
	return m


static func alpha_tex(key: String, tex: Texture2D, tint := Color.WHITE, unshaded := false, two_sided := true) -> StandardMaterial3D:
	var k := "alpha_" + key
	if _cache.has(k):
		return _cache[k]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = tint
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.35
	m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
	m.roughness = 0.9
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if two_sided:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cache[k] = m
	return m
