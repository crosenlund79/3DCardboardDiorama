class_name FxKit
extends RefCounted
## One-shot effects for the animation demo: dust puffs, impact sparks,
## magic bursts, arrows / bolts and floating damage numbers.

const SOFT := preload("res://art/textures/soft_particle.png")
const SPARK := preload("res://art/textures/spark.png")


static func _particles(parent: Node, pos: Vector3, amount: int, tex: Texture2D, color: Color, additive: bool,
		vel: Vector2, size: Vector2, life: float, spread := 180.0, gravity := Vector3(0, -2, 0),
		dir := Vector3.UP) -> void:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = life
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = vel.x
	p.initial_velocity_max = vel.y
	p.gravity = gravity
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.scale_amount_min = size.x
	p.scale_amount_max = size.y
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, color)
	grad.set_color(1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = grad
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.1
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if additive else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.disable_receive_shadows = true
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)


static func dust(parent: Node, pos: Vector3, amount := 14, scale := 1.0) -> void:
	_particles(parent, pos + Vector3(0, 0.03, 0), amount, SOFT, Color(0.62, 0.58, 0.52, 0.55), false,
			Vector2(0.4, 1.1) * scale, Vector2(1.2, 2.8) * scale, 1.1, 80.0, Vector3(0, 0.25, 0))


static func sparks(parent: Node, pos: Vector3, color := Color(3.0, 1.9, 0.9)) -> void:
	_particles(parent, pos, 22, SPARK, color, true, Vector2(1.2, 3.2), Vector2(0.25, 0.6), 0.45, 180.0, Vector3(0, -6, 0))


static func magic_burst(parent: Node, pos: Vector3) -> void:
	_particles(parent, pos, 36, SPARK, Color(0.9, 2.6, 2.4), true, Vector2(0.6, 2.2), Vector2(0.4, 1.0), 0.8, 180.0, Vector3(0, 0.6, 0))
	_particles(parent, pos, 10, SOFT, Color(0.4, 1.0, 0.95, 0.5), true, Vector2(0.2, 0.6), Vector2(2.0, 3.5), 0.7, 180.0, Vector3.ZERO)
	var l := OmniLight3D.new()
	l.light_color = Color(0.5, 1.0, 0.95)
	l.light_energy = 3.0
	l.omni_range = 2.5
	parent.add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.5)
	tw.tween_callback(l.queue_free)


static func damage_number(parent: Node, pos: Vector3, text: String, font: Font, color := Color(1.0, 0.85, 0.7)) -> void:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font = font
	lbl.font_size = 64
	lbl.pixel_size = 0.0028
	lbl.outline_size = 14
	lbl.outline_modulate = Color(0.08, 0.04, 0.03)
	lbl.modulate = color
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.shaded = false
	parent.add_child(lbl)
	lbl.global_position = pos
	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "global_position", pos + Vector3(0, 0.45, 0), 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.5).set_delay(0.6)
	tw.chain().tween_callback(lbl.queue_free)


## Flies an arrow (or a magic bolt) in an arc; resolves when it lands.
static func projectile(parent: Node, from: Vector3, to: Vector3, magic: bool) -> void:
	var node := Node3D.new()
	parent.add_child(node)
	if magic:
		var orb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.05
		sm.height = 0.1
		orb.mesh = sm
		orb.material_override = MaterialLib.emissive("bolt", Color(0.6, 1.0, 0.95), 6.0)
		node.add_child(orb)
		var l := OmniLight3D.new()
		l.light_color = Color(0.45, 1.0, 0.9)
		l.light_energy = 1.8
		l.omni_range = 2.0
		node.add_child(l)
		var trail := CPUParticles3D.new()
		trail.amount = 40
		trail.lifetime = 0.35
		trail.local_coords = false
		trail.gravity = Vector3.ZERO
		trail.initial_velocity_max = 0.1
		trail.scale_amount_min = 0.5
		trail.scale_amount_max = 1.0
		var g := Gradient.new()
		g.set_color(0, Color(0.7, 2.4, 2.2, 1.0))
		g.set_color(1, Color(0.2, 0.8, 0.8, 0.0))
		trail.color_ramp = g
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 0.06
		var m := StandardMaterial3D.new()
		m.albedo_texture = SPARK
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		q.material = m
		trail.mesh = q
		node.add_child(trail)
	else:
		var wood := MaterialLib.plain("arrow_shaft", Color(0.62, 0.5, 0.34), 0.7)
		var shaft := MeshInstance3D.new()
		shaft.mesh = MeshKit.cylinder(0.006, 0.36, 6)
		shaft.material_override = wood
		shaft.rotation.x = PI * 0.5
		node.add_child(shaft)
		var head := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.014
		cm.height = 0.045
		cm.radial_segments = 6
		head.mesh = cm
		head.material_override = MaterialLib.metal("arrowhead", Color(0.4, 0.4, 0.42), 0.4, 0.9)
		head.rotation.x = -PI * 0.5
		head.position.z = -0.2
		node.add_child(head)
		for k in 3:
			var f := MeshInstance3D.new()
			var fq := QuadMesh.new()
			fq.size = Vector2(0.018, 0.06)
			f.mesh = fq
			f.material_override = MaterialLib.plain("fletch", Color(0.85, 0.82, 0.74), 0.9)
			f.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
			f.position.z = 0.15
			f.rotation = Vector3(PI * 0.5, 0, k * TAU / 3.0)
			node.add_child(f)
	var dist := from.distance_to(to)
	var arc := dist * (0.04 if magic else 0.16)
	var dur := 0.25 + dist * (0.07 if magic else 0.06)
	var tw := node.create_tween()
	var prev := [from]
	tw.tween_method(func(t: float):
		var p := from.lerp(to, t) + Vector3(0, sin(t * PI) * arc, 0)
		if magic:
			p += Vector3(0, sin(t * 18.0) * 0.02, 0)
		node.global_position = p
		var v: Vector3 = p - prev[0]
		if v.length() > 0.0001:
			node.look_at(p + v, Vector3.UP)
		prev[0] = p
		, 0.0, 1.0, dur)
	await tw.finished
	if magic:
		magic_burst(parent, to)
	else:
		sparks(parent, to, Color(2.0, 1.6, 1.1))
	node.queue_free()
