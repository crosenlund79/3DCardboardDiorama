class_name PropKit
extends RefCounted
## Furniture, clutter and light sources for the diorama.  Each prop is built
## from MeshKit primitives with painted-miniature materials; repeated pieces
## go through the InstanceBatcher.

const COBWEB := preload("res://art/textures/cobweb.png")
const STRAW := preload("res://art/textures/straw.png")
const PARCHMENT := preload("res://art/textures/parchment.png")
const BANNER_EYE := preload("res://art/textures/banner_eye.png")
const BANNER_SKULL := preload("res://art/textures/banner_skull.png")
const BOOKS := preload("res://art/textures/book_spines.png")
const RITUAL := preload("res://art/textures/ritual_circle.png")
const BANNER_SHADER := preload("res://diorama/env/banner.gdshader")
const RITUAL_SHADER := preload("res://diorama/env/ritual_circle.gdshader")

var root: Node3D
var batch: InstanceBatcher
var rng: RandomNumberGenerator
var b: DungeonBuilder

var wood_mat: ShaderMaterial
var dark_wood: ShaderMaterial
var stone_mat: ShaderMaterial
var iron: StandardMaterial3D
var bone_mat: StandardMaterial3D
var _barrel_mesh: Mesh
var _hoop_mesh: Mesh
var _crate_plank: Mesh
var _bone_mesh: Mesh
var _candle_mesh: Mesh
var _drip_mesh: Mesh


func _init(builder: DungeonBuilder, bt: InstanceBatcher, r: RandomNumberGenerator) -> void:
	b = builder
	root = builder
	batch = bt
	rng = r
	wood_mat = MaterialLib.wood("props", Color(0.56, 0.43, 0.32))
	dark_wood = MaterialLib.wood("props_dark", Color(0.38, 0.29, 0.22))
	stone_mat = MaterialLib.stone("props", Color(0.58, 0.55, 0.52), false, false, 1.6, 0.55)
	iron = MaterialLib.metal("iron", Color(0.16, 0.15, 0.15), 0.55, 0.8)
	bone_mat = MaterialLib.plain("bone", Color(0.78, 0.73, 0.62), 0.7)
	var prof := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		prof.append(Vector2(0.16 + sin(t * PI) * 0.035, t * 0.44))
	_barrel_mesh = MeshKit.lathe(prof, 18, 0.02, 3, true, true, [0, 8])
	_hoop_mesh = MeshKit.lathe(PackedVector2Array([Vector2(0.0, 0), Vector2(1.0, 0), Vector2(1.0, 0.028), Vector2(0.0, 0.028)]), 18, 0.0, 0, false, false)
	_crate_plank = MeshKit.bevel_box(Vector3(1, 1, 1), 0.06, 0.02, 12)
	_bone_mesh = MeshKit.lathe(PackedVector2Array([Vector2(0.0, 0), Vector2(0.018, 0.005), Vector2(0.011, 0.03),
			Vector2(0.009, 0.15), Vector2(0.011, 0.17), Vector2(0.018, 0.195), Vector2(0.0, 0.2)]), 8)


func mi(mesh: Mesh, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	(parent if parent else root).add_child(m)
	return m


func dress(_builder: DungeonBuilder) -> void:
	_corridor()
	_stairs()
	_prison()
	_storage()
	_ritual()


# ------------------------------------------------------------------ lights

func wall_torch(pos: Vector3, normal: Vector3, energy := 1.7) -> Fire:
	var holder := Node3D.new()
	root.add_child(holder)
	holder.position = pos
	holder.basis = Basis.looking_at(-normal, Vector3.UP)
	# iron bracket
	var plate := mi(MeshKit.plank(Vector3(0.1, 0.18, 0.02)), iron, holder)
	plate.position = Vector3(0, 0, -0.01)
	var arm := mi(MeshKit.plank(Vector3(0.025, 0.025, 0.14)), iron, holder)
	arm.position = Vector3(0, -0.03, -0.07)
	var ring := mi(MeshKit.torus(0.028, 0.04, 12, 6), iron, holder)
	ring.position = Vector3(0, -0.02, -0.14)
	# torch stick, tilted out from the wall
	var stick := mi(MeshKit.cylinder(0.018, 0.3, 8), dark_wood, holder)
	stick.position = Vector3(0, 0.02, -0.15)
	stick.rotation.x = deg_to_rad(-20)
	var wrap := mi(MeshKit.cylinder(0.028, 0.07, 8), MaterialLib.plain("pitch", Color(0.12, 0.09, 0.07), 0.9), holder)
	wrap.position = Vector3(0, 0.15, -0.2)
	wrap.rotation.x = deg_to_rad(-20)
	var f := Fire.make(0.17, true, energy * 1.25, 5.6, true)
	f.position = Vector3(0, 0.18, -0.215)
	holder.add_child(f)
	f.light.position += Vector3(0, 0, -0.12)
	b.torch_lights.append(f.light)
	return f


func candle(pos: Vector3, h := 0.08, lit := true) -> void:
	var wax := MaterialLib.plain("wax", Color(0.86, 0.8, 0.66), 0.6)
	if _candle_mesh == null:
		_candle_mesh = MeshKit.cylinder(0.018, 1.0, 10)
		_drip_mesh = MeshKit.cylinder(0.026, 0.012, 10)
	batch.add(_candle_mesh, wax, Transform3D(Basis.from_scale(Vector3(1, h, 1)), pos + Vector3(0, h * 0.5, 0)))
	batch.add(_drip_mesh, wax, Transform3D(Basis.IDENTITY, pos + Vector3(0, 0.006, 0)))
	if lit:
		var f := Fire.make(0.05, false, 0, 0, false, false)
		f.position = pos + Vector3(0, h, 0)
		root.add_child(f)


func candle_cluster(pos: Vector3, light := true, energy := 0.35) -> void:
	for k in 3:
		var off := Vector3(rng.randf_range(-0.06, 0.06), 0, rng.randf_range(-0.06, 0.06))
		candle(pos + off, rng.randf_range(0.05, 0.12))
	if light:
		var l := FlickerLight.new()
		l.light_color = Color(1.0, 0.72, 0.45)
		l.base_energy = energy
		l.omni_range = 1.6
		l.flicker_amount = 0.3
		l.position = pos + Vector3(0, 0.22, 0)
		l.add_to_group("fire_lights")
		root.add_child(l)


# ------------------------------------------------------------------ props

func barrel(pos: Vector3, on_side := false, yaw := 0.0) -> void:
	var bs := Basis(Vector3.UP, yaw)
	var p := pos
	if on_side:
		bs = bs * Basis(Vector3.FORWARD, PI * 0.5)
		p += Vector3(0, 0.195, 0)
		p -= bs * Vector3(0, 0.22, 0)
	var xf := Transform3D(bs, p)
	batch.add(_barrel_mesh, wood_mat, xf, b.vary(Color.WHITE, 0.12))
	for hy in [0.06, 0.36]:
		var r := 0.16 + sin((hy / 0.44) * PI) * 0.035 + 0.004
		batch.add(_hoop_mesh, iron, xf * Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, hy, 0)))
	# a lid with plank seams on upright barrels
	if not on_side:
		var lid := mi(MeshKit.cylinder(0.165, 0.012, 18), dark_wood)
		lid.position = p + Vector3(0, 0.432, 0)


func crate(pos: Vector3, size := 0.42, yaw := 0.0) -> void:
	var bs := Basis(Vector3.UP, yaw)
	var xf := Transform3D(bs, pos + Vector3(0, size * 0.5, 0))
	var s := size
	# body
	batch.add(_crate_plank, wood_mat, xf * Transform3D(Basis.from_scale(Vector3(s - 0.03, s - 0.03, s - 0.03)), Vector3.ZERO), b.vary(Color.WHITE, 0.1))
	# frame battens on the visible faces
	var bt := 0.045
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			batch.add(_crate_plank, dark_wood, xf * Transform3D(Basis.from_scale(Vector3(bt, s, bt)), Vector3(sx * (s - bt) * 0.5, 0, sz * (s - bt) * 0.5)))
	for sy in [-1, 1]:
		for sz in [-1, 1]:
			batch.add(_crate_plank, dark_wood, xf * Transform3D(Basis.from_scale(Vector3(s, bt, bt)), Vector3(0, sy * (s - bt) * 0.5, sz * (s - bt) * 0.5)))
		for sx in [-1, 1]:
			batch.add(_crate_plank, dark_wood, xf * Transform3D(Basis.from_scale(Vector3(bt, bt, s)), Vector3(sx * (s - bt) * 0.5, sy * (s - bt) * 0.5, 0)))
	# diagonal brace on front and back
	for sz in [-1, 1]:
		var diag := Basis(Vector3.BACK, PI * 0.25).scaled(Vector3(s * 1.25, bt * 0.9, bt * 0.5))
		batch.add(_crate_plank, dark_wood, xf * Transform3D(diag, Vector3(0, 0, sz * (s * 0.5 - 0.005))))


func sack(pos: Vector3, scale := 1.0) -> void:
	var prof := PackedVector2Array([Vector2(0.0, 0), Vector2(0.13, 0.01), Vector2(0.17, 0.08), Vector2(0.16, 0.18),
			Vector2(0.1, 0.26), Vector2(0.05, 0.29), Vector2(0.06, 0.33), Vector2(0.0, 0.34)])
	var m := MeshKit.lathe(prof, 14, 0.12, rng.randi(), false, false)
	var s := mi(m, MaterialLib.plain("burlap", Color(0.55, 0.46, 0.33), 0.95))
	s.position = pos
	s.scale = Vector3(scale * rng.randf_range(0.9, 1.15), scale, scale)
	s.rotation = Vector3(rng.randf_range(-0.15, 0.15), rng.randf() * TAU, rng.randf_range(-0.15, 0.15))


func pot(pos: Vector3, scale := 1.0, col := Color(0.55, 0.36, 0.26)) -> void:
	var prof := PackedVector2Array([Vector2(0.0, 0), Vector2(0.05, 0.0), Vector2(0.075, 0.04), Vector2(0.07, 0.1),
			Vector2(0.035, 0.14), Vector2(0.03, 0.16), Vector2(0.042, 0.17)])
	var m := MeshKit.lathe(prof, 14, 0.03, rng.randi(), true, false, [6])
	var p := mi(m, MaterialLib.plain("clay_%d" % int(col.r * 100), col, 0.75))
	p.position = pos
	p.scale = Vector3.ONE * scale


func rubble(center: Vector3, count: int, spread: float, size := 0.06) -> void:
	for i in count:
		var r := MeshKit.pooled_rock(rng.randi())
		var sc := size * rng.randf_range(0.5, 1.4)
		var p := center + Vector3(rng.randf_range(-spread, spread), sc * 0.3, rng.randf_range(-spread, spread))
		batch.add(r, stone_mat, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), p), b.vary(Color.WHITE, 0.15))


func bones(center: Vector3, count: int, spread: float) -> void:
	for i in count:
		var bs := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.FORWARD, PI * 0.5 + rng.randf_range(-0.1, 0.1))
		var p := center + Vector3(rng.randf_range(-spread, spread), 0.018, rng.randf_range(-spread, spread))
		batch.add(_bone_mesh, bone_mat, Transform3D(bs.scaled(Vector3.ONE * rng.randf_range(0.7, 1.2)), p))


func skull(pos: Vector3, yaw := 0.0, scale := 1.0) -> Node3D:
	var n := Node3D.new()
	root.add_child(n)
	n.position = pos
	n.rotation.y = yaw
	n.scale = Vector3.ONE * scale
	var cran := SphereMesh.new()
	cran.radius = 0.06
	cran.height = 0.11
	var c := mi(cran, bone_mat, n)
	c.position.y = 0.055
	var jaw := mi(MeshKit.plank(Vector3(0.06, 0.03, 0.05)), bone_mat, n)
	jaw.position = Vector3(0, 0.02, 0.03)
	var hole := MaterialLib.plain("socket", Color(0.05, 0.04, 0.04), 1.0)
	for sx in [-1, 1]:
		var e := SphereMesh.new()
		e.radius = 0.016
		e.height = 0.03
		var em := mi(e, hole, n)
		em.position = Vector3(sx * 0.022, 0.06, 0.048)
	return n


func cobweb(pos: Vector3, basis: Basis, size := 0.7) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.center_offset = Vector3(size * 0.5, -size * 0.5, 0)
	var m := mi(q, MaterialLib.alpha_tex("cobweb", COBWEB, Color(0.9, 0.9, 0.88, 0.85)))
	m.transform = Transform3D(basis, pos)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func table(pos: Vector3, size: Vector2, h := 0.38, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	root.add_child(n)
	n.position = pos
	n.rotation.y = yaw
	var top := mi(MeshKit.bevel_box(Vector3(size.x, 0.04, size.y), 0.01, 0.004, rng.randi()), wood_mat, n)
	top.position.y = h
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var leg := mi(MeshKit.bevel_box(Vector3(0.045, h, 0.045), 0.008, 0.003, rng.randi()), dark_wood, n)
			leg.position = Vector3(sx * (size.x * 0.5 - 0.05), h * 0.5, sz * (size.y * 0.5 - 0.05))
	return n


func book(pos: Vector3, yaw: float, open := false) -> void:
	var cover := MaterialLib.plain("book_%d" % rng.randi_range(0, 3), [Color(0.4, 0.15, 0.12), Color(0.16, 0.22, 0.3),
			Color(0.25, 0.28, 0.16), Color(0.32, 0.22, 0.12)][rng.randi_range(0, 3)], 0.7)
	var n := Node3D.new()
	root.add_child(n)
	n.position = pos
	n.rotation.y = yaw
	if open:
		var page := MaterialLib.plain("pages", Color(0.92, 0.88, 0.76), 0.9, PARCHMENT)
		for s in [-1, 1]:
			var c := mi(MeshKit.plank(Vector3(0.13, 0.008, 0.17)), cover, n)
			c.position = Vector3(s * 0.066, 0.004, 0)
			c.rotation.z = s * -0.08
			var pg := mi(MeshKit.plank(Vector3(0.12, 0.012, 0.16)), page, n)
			pg.position = Vector3(s * 0.062, 0.014, 0)
			pg.rotation.z = s * -0.1
	else:
		var c := mi(MeshKit.bevel_box(Vector3(0.13, 0.035, 0.17), 0.006, 0.0, 1), cover, n)
		c.position.y = 0.018
		var pg := mi(MeshKit.plank(Vector3(0.118, 0.026, 0.16)), MaterialLib.plain("pages_side", Color(0.86, 0.8, 0.66), 0.9), n)
		pg.position = Vector3(0.008, 0.018, 0)


func shelf(pos: Vector3, yaw: float, width := 0.9, levels := 3, with_books := true) -> void:
	var n := Node3D.new()
	root.add_child(n)
	n.position = pos
	n.rotation.y = yaw
	var h := 0.32 * levels + 0.06
	for s in [-1, 1]:
		var side := mi(MeshKit.bevel_box(Vector3(0.04, h, 0.26), 0.008, 0.003, rng.randi()), dark_wood, n)
		side.position = Vector3(s * width * 0.5, h * 0.5, 0)
	var back := mi(MeshKit.plank(Vector3(width, h, 0.015)), dark_wood, n)
	back.position = Vector3(0, h * 0.5, -0.12)
	var spine_mat := MaterialLib.plain("spines", Color.WHITE, 0.8, BOOKS)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nbooks := 0
	for l in levels + 1:
		var sh := mi(MeshKit.bevel_box(Vector3(width, 0.03, 0.26), 0.006, 0.003, rng.randi()), wood_mat, n)
		sh.position = Vector3(0, 0.03 + l * 0.32, 0)
		if l == levels or not with_books:
			continue
		var x := -width * 0.5 + 0.04
		while x < width * 0.5 - 0.08:
			var bw := rng.randf_range(0.025, 0.045)
			var bh := rng.randf_range(0.16, 0.25)
			if rng.randf() < 0.12:
				x += bw * 2.0
				continue
			var lean := 0.0 if rng.randf() < 0.85 else rng.randf_range(-0.25, 0.25)
			var xf := Transform3D(Basis(Vector3.BACK, lean), Vector3(x + bw * 0.5, 0.045 + l * 0.32 + bh * 0.5, 0.0))
			var col := rng.randi_range(0, 7)
			_book_box(st, Vector3(bw, bh, rng.randf_range(0.15, 0.2)), xf, Rect2(col * 0.125 + 0.02, 0.0, 0.085, 1.0))
			nbooks += 1
			x += bw + 0.004
	if nbooks > 0:
		var books := mi(st.commit(), spine_mat, n)
		books.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Adds a box whose every face samples one painted spine of the atlas.
func _book_box(st: SurfaceTool, size: Vector3, xf: Transform3D, uv: Rect2) -> void:
	var h := size * 0.5
	var faces := [
		[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)],
		[Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
		[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)],
		[Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
		[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)],
		[Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
	]
	for f in faces:
		var nrm: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var c := nrm * h
		var su := absf(u.dot(h))
		var sv := absf(v.dot(h))
		var corners := [c - u * su - v * sv, c + u * su - v * sv, c + u * su + v * sv, c - u * su + v * sv]
		var uvs := [Vector2(uv.position.x, uv.end.y), Vector2(uv.end.x, uv.end.y), Vector2(uv.end.x, uv.position.y), uv.position]
		for k in [0, 2, 1, 0, 3, 2]:
			st.set_normal(xf.basis * nrm)
			st.set_uv(uvs[k])
			st.add_vertex(xf * corners[k])


func chain(top: Vector3, length: float, swing := 0.0) -> void:
	var link := MeshKit.torus(0.012, 0.024, 10, 5)
	var y := 0.0
	var k := 0
	while y < length:
		var bs := Basis(Vector3.UP, (PI * 0.5) * (k % 2)) * Basis(Vector3.RIGHT, PI * 0.5)
		batch.add(link, iron, Transform3D(bs, top + Vector3(sin(y * 3.0) * swing, -y, 0)))
		y += 0.038
		k += 1
	var cuff := MeshKit.torus(0.035, 0.05, 14, 6)
	batch.add(cuff, iron, Transform3D(Basis(Vector3.RIGHT, 0.3), top + Vector3(sin(length * 3.0) * swing, -length - 0.035, 0.01)))


func banner(pos: Vector3, normal: Vector3, tex: Texture2D) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(0.42, 1.05)
	q.subdivide_depth = 8
	q.subdivide_width = 3
	var mat := ShaderMaterial.new()
	mat.shader = BANNER_SHADER
	mat.set_shader_parameter("tex", tex)
	mat.set_shader_parameter("phase", rng.randf() * 10.0)
	var m := mi(q, mat)
	m.transform = Transform3D(Basis.looking_at(normal, Vector3.UP), pos)
	m.position += normal * 0.02


# ------------------------------------------------------------------ rooms

func _corridor() -> void:
	wall_torch(Vector3(1.5, 0.82, 3.0 + 0.16), Vector3(0, 0, 1))
	wall_torch(Vector3(5.5, 0.82, 3.0 + 0.16), Vector3(0, 0, 1))
	wall_torch(Vector3(8.5, 0.82, 3.0 + 0.16), Vector3(0, 0, 1), 1.5)
	rubble(Vector3(0.45, 0, 4.6), 9, 0.25, 0.05)
	rubble(Vector3(6.3, 0, 4.75), 5, 0.15, 0.04)
	bones(Vector3(4.6, 0, 4.7), 3, 0.15)
	skull(Vector3(4.4, 0, 4.75), 0.7, 0.8)
	# a puddle that catches the torchlight
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.05, 0.06, 0.07)
	pm.roughness = 0.04
	pm.metallic_specular = 1.0
	var poly := PackedVector2Array()
	for i in 18:
		var a := i / 18.0 * TAU
		var r := 0.32 + sin(a * 3.0) * 0.08 + sin(a * 5.0 + 1.0) * 0.04
		poly.append(Vector2(cos(a) * r * 1.4, sin(a) * r))
	var am := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var verts := PackedVector3Array()
	var idx := Geometry2D.triangulate_polygon(poly)
	for p in poly:
		verts.append(Vector3(p.x, 0, p.y))
	var nrm := PackedVector3Array()
	nrm.resize(verts.size())
	nrm.fill(Vector3.UP)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = nrm
	var inv := PackedInt32Array()
	for i in range(0, idx.size(), 3):
		inv.append_array([idx[i], idx[i + 2], idx[i + 1]])
	arr[Mesh.ARRAY_INDEX] = inv
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var pud := mi(am, pm)
	pud.position = Vector3(3.0, 0.004, 4.35)
	pud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _stairs() -> void:
	wall_torch(Vector3(-1.75, 0.36 + 0.82, 3.0 + 0.16), Vector3(0, 0, 1), 1.4)
	cobweb(Vector3(-3.0, 2.3, 3.16), Basis.looking_at(Vector3(-1, 0, 1).normalized(), Vector3.UP), 0.6)


func _prison() -> void:
	var r: Rect2 = b.room_bounds["prison"]
	# straw bedding
	var straw_mat := MaterialLib.alpha_tex("straw", STRAW, Color(0.95, 0.9, 0.8))
	for i in 6:
		var q := QuadMesh.new()
		q.size = Vector2(0.9, 0.7)
		q.orientation = PlaneMesh.FACE_Y
		var s := mi(q, straw_mat)
		s.position = Vector3(4.6 + rng.randf_range(-0.2, 0.2), 0.01 + i * 0.012, 0.75 + rng.randf_range(-0.15, 0.15))
		s.rotation.y = rng.randf() * TAU
	var mound := MeshKit.lathe(PackedVector2Array([Vector2(0.42, 0), Vector2(0.32, 0.05), Vector2(0.15, 0.08), Vector2(0.0, 0.09)]), 14, 0.15, 3)
	var mm := mi(mound, MaterialLib.plain("straw_mound", Color(0.5, 0.42, 0.25), 1.0, STRAW))
	mm.position = Vector3(4.6, 0, 0.7)
	mm.scale = Vector3(1.2, 1, 0.9)
	# plank cot against the back wall
	var cot := table(Vector3(2.2, 0, 0.42), Vector2(1.0, 0.42), 0.22)
	var blanket := mi(MeshKit.bevel_box(Vector3(0.6, 0.03, 0.4), 0.012, 0.01, 5), MaterialLib.plain("blanket", Color(0.32, 0.3, 0.26), 0.95), cot)
	blanket.position = Vector3(0.15, 0.255, 0.0)
	blanket.rotation.y = 0.08
	# chains & shackles on the back wall
	chain(Vector3(3.3, 1.05, 0.18), 0.42, 0.02)
	chain(Vector3(3.65, 1.05, 0.18), 0.5, -0.03)
	# bucket
	var bucket := MeshKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.11, 0.18), Vector2(0.1, 0.18),
			Vector2(0.08, 0.02), Vector2(0.0, 0.02)]), 14, 0.02, 9, false, false, [2])
	var bk := mi(bucket, wood_mat)
	bk.position = Vector3(5.45, 0, 2.35)
	# remains of a former prisoner
	skull(Vector3(1.38, 0.0, 1.55), 1.2)
	bones(Vector3(1.45, 0, 1.75), 6, 0.18)
	rubble(Vector3(1.3, 0, 0.35), 4, 0.15, 0.04)
	cobweb(Vector3(1.16, 1.42, 0.16), Basis.looking_at(Vector3(-1, 0, 1).normalized(), Vector3.UP), 0.55)
	candle(Vector3(2.8, 0.0, 1.9), 0.04, true)


func _storage() -> void:
	# barrels
	barrel(Vector3(6.4, 0, -0.55))
	barrel(Vector3(6.78, 0, -0.62))
	barrel(Vector3(6.55, 0, -0.2))
	barrel(Vector3(6.6, 0.44, -0.45))
	barrel(Vector3(7.4, 0, 0.1), true, 0.6)
	# crate stacks
	crate(Vector3(9.5, 0, -0.5), 0.46, 0.05)
	crate(Vector3(9.0, 0, -0.55), 0.42, -0.1)
	crate(Vector3(9.45, 0.46, -0.48), 0.38, 0.25)
	crate(Vector3(9.5, 0, 0.05), 0.36, 0.4)
	crate(Vector3(8.3, 0, 2.5), 0.34, 0.3)
	# broken crate
	for i in 4:
		var pl := MeshKit.bevel_box(Vector3(0.36, 0.02, 0.07), 0.006, 0.004, i)
		var p := mi(pl, wood_mat)
		p.position = Vector3(8.3 + rng.randf_range(-0.2, 0.2), 0.012 + i * 0.006, 1.2 + rng.randf_range(-0.2, 0.2))
		p.rotation = Vector3(0, rng.randf() * TAU, rng.randf_range(-0.1, 0.1))
	# sacks
	sack(Vector3(8.1, 0, -0.65), 1.0)
	sack(Vector3(8.4, 0, -0.6), 0.9)
	sack(Vector3(8.25, 0.0, -0.3), 0.85)
	# shelves with pots on the west wall
	shelf(Vector3(6.18, 0, 1.4), PI * 0.5, 0.9, 3, false)
	for l in 3:
		for k in 3:
			pot(Vector3(6.2, 0.045 + l * 0.32, 1.1 + k * 0.28 + rng.randf_range(-0.04, 0.04)), rng.randf_range(0.8, 1.2),
					[Color(0.55, 0.36, 0.26), Color(0.42, 0.4, 0.36), Color(0.6, 0.5, 0.36)][(l + k) % 3])
	# rope coil and lantern on a crate
	var rope := mi(MeshKit.torus(0.06, 0.11, 16, 8), MaterialLib.plain("rope", Color(0.55, 0.45, 0.3), 0.95))
	rope.position = Vector3(9.0, 0.44, -0.55)
	rope.scale = Vector3(1, 0.6, 1)
	var lantern := Node3D.new()
	root.add_child(lantern)
	lantern.position = Vector3(9.5, 0.92, -0.48)
	var cage := mi(MeshKit.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.055, 0.02), Vector2(0.045, 0.13), Vector2(0.02, 0.17), Vector2(0.0, 0.18)]), 8), iron, lantern)
	cage.transparency = 0.0
	var glass := mi(MeshKit.cylinder(0.04, 0.1, 10), MaterialLib.emissive("lantern_glass", Color(1.0, 0.7, 0.35), 1.6), lantern)
	glass.position.y = 0.07
	var lf := Fire.make(0.05, true, 1.2, 3.6, false, false)
	lf.position.y = 0.04
	lantern.add_child(lf)
	b.torch_lights.append(lf.light)
	cobweb(Vector3(6.16, 1.42, -0.84), Basis.looking_at(Vector3(-1, 0, 1).normalized(), Vector3.UP), 0.75)
	cobweb(Vector3(9.84, 1.42, -0.84), Basis.looking_at(Vector3(1, 0, 1).normalized(), Vector3.UP), 0.6)
	table(Vector3(7.6, 0, 1.6), Vector2(0.7, 0.45), 0.36, 0.2)
	book(Vector3(7.55, 0.38, 1.58), 0.3, false)
	candle(Vector3(7.8, 0.38, 1.7), 0.05, false)


func _ritual() -> void:
	var c := Vector3(13.5, 0.0, 4.3)
	# circle painted on the floor, glowing faintly
	var q := QuadMesh.new()
	q.size = Vector2(4.4, 4.4)
	q.orientation = PlaneMesh.FACE_Y
	var rm := ShaderMaterial.new()
	rm.shader = RITUAL_SHADER
	rm.set_shader_parameter("tex", RITUAL)
	var circle := mi(q, rm)
	circle.name = "RitualCircle"
	circle.position = c + Vector3(0, 0.006, 0)
	circle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.anchors["ritual_center"] = c
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.45, 0.9, 0.85)
	glow.light_energy = 0.5
	glow.omni_range = 3.2
	glow.position = c + Vector3(0, 0.35, 0)
	glow.add_to_group("ritual_light")
	root.add_child(glow)
	# candles on the star points
	for k in 7:
		var a := -PI * 0.5 + k * TAU / 7.0
		candle_cluster(c + Vector3(cos(a) * 1.45, 0, sin(a) * 1.45), k % 2 == 0, 0.28)
	# altar
	var altar := MeshKit.bevel_box(Vector3(1.5, 0.62, 0.7), 0.04, 0.012, 31)
	var am := mi(altar, MaterialLib.stone("altar", Color(0.45, 0.44, 0.46), false, false, 1.2, 0.6))
	am.position = Vector3(13.5, 0.31, 0.85)
	var top := mi(MeshKit.bevel_box(Vector3(1.62, 0.08, 0.8), 0.03, 0.01, 32), MaterialLib.stone("altar_top", Color(0.5, 0.48, 0.5), false, false, 1.2, 0.7))
	top.position = Vector3(13.5, 0.66, 0.85)
	var runner := mi(MeshKit.plank(Vector3(0.5, 0.012, 0.84)), MaterialLib.plain("runner", Color(0.38, 0.08, 0.08), 0.9))
	runner.position = Vector3(13.5, 0.705, 0.85)
	var drape := mi(MeshKit.plank(Vector3(0.5, 0.42, 0.012)), MaterialLib.plain("runner", Color(0.38, 0.08, 0.08), 0.9))
	drape.position = Vector3(13.5, 0.5, 1.27)
	skull(Vector3(13.5, 0.71, 0.8), 0.2, 1.1)
	book(Vector3(13.0, 0.71, 0.9), -0.3, true)
	for x in [12.9, 14.1, 14.25]:
		candle(Vector3(x, 0.71, 0.65 + (0.1 if x > 14.2 else 0.0)), rng.randf_range(0.08, 0.16))
	var dagger := mi(MeshKit.plank(Vector3(0.2, 0.008, 0.025)), MaterialLib.metal("blade", Color(0.6, 0.6, 0.62), 0.3, 0.9))
	dagger.position = Vector3(13.85, 0.715, 1.0)
	dagger.rotation.y = 0.5
	var al := FlickerLight.new()
	al.light_color = Color(1.0, 0.7, 0.42)
	al.base_energy = 0.7
	al.omni_range = 2.4
	al.position = Vector3(13.5, 1.05, 0.9)
	al.add_to_group("fire_lights")
	root.add_child(al)
	# braziers flanking the altar
	for x in [12.15, 14.85]:
		_brazier(Vector3(x, 0, 1.3), x < 13.0)
	# great round pillars
	for p in [Vector2(11.0, 1.0), Vector2(16.0, 1.0), Vector2(11.0, 7.0), Vector2(16.0, 7.0)]:
		_round_pillar(Vector3(p.x, 0, p.y))
	# banners on the back wall
	banner(Vector3(11.9, 1.22, 0.16), Vector3(0, 0, 1), BANNER_EYE)
	banner(Vector3(15.1, 1.22, 0.16), Vector3(0, 0, 1), BANNER_SKULL)
	# library corner
	shelf(Vector3(16.84, 0, 3.3), -PI * 0.5, 1.0, 3)
	shelf(Vector3(16.84, 0, 4.45), -PI * 0.5, 1.0, 3)
	var lect := Node3D.new()
	root.add_child(lect)
	lect.position = Vector3(16.25, 0, 5.7)
	lect.rotation.y = -PI * 0.6
	var post := mi(MeshKit.bevel_box(Vector3(0.08, 0.5, 0.08), 0.01, 0.004, 3), dark_wood, lect)
	post.position.y = 0.25
	var foot := mi(MeshKit.bevel_box(Vector3(0.3, 0.04, 0.24), 0.01, 0.004, 4), dark_wood, lect)
	foot.position.y = 0.02
	var desk := mi(MeshKit.bevel_box(Vector3(0.34, 0.03, 0.26), 0.008, 0.003, 5), wood_mat, lect)
	desk.position.y = 0.52
	desk.rotation.x = -0.35
	var bookn := Node3D.new()
	lect.add_child(bookn)
	book(Vector3(16.25, 0.55, 5.7), -PI * 0.6, true)
	wall_torch(Vector3(17.0 - 0.16, 0.86, 2.0), Vector3(-1, 0, 0), 1.6)
	wall_torch(Vector3(17.0 - 0.16, 0.86, 6.2), Vector3(-1, 0, 0), 1.4)
	wall_torch(Vector3(10.0 + 0.16, 0.86, 1.6), Vector3(1, 0, 0), 1.3)
	bones(Vector3(15.3, 0, 6.2), 5, 0.25)
	skull(Vector3(15.2, 0, 6.3), 2.2, 0.9)
	rubble(Vector3(11.8, 0, 6.9), 7, 0.25, 0.05)
	cobweb(Vector3(16.84, 1.42, 0.16), Basis.looking_at(Vector3(1, 0, 1).normalized(), Vector3.UP), 0.8)
	# a broken urn
	pot(Vector3(10.6, 0, 6.5), 1.6, Color(0.42, 0.38, 0.34))


func _brazier(pos: Vector3, shadows := true) -> void:
	var n := Node3D.new()
	root.add_child(n)
	n.position = pos
	var bowl := MeshKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.2, 0.08), Vector2(0.23, 0.13),
			Vector2(0.21, 0.13), Vector2(0.18, 0.09), Vector2(0.0, 0.06)]), 16, 0.0, 0, false, false, [3])
	var bm := mi(bowl, MaterialLib.metal("bronze", Color(0.3, 0.22, 0.14), 0.5, 0.7), n)
	bm.position.y = 0.42
	for k in 3:
		var a := k * TAU / 3.0
		var leg := mi(MeshKit.cylinder(0.014, 0.5, 6), iron, n)
		leg.position = Vector3(cos(a) * 0.12, 0.22, sin(a) * 0.12)
		leg.rotation = Vector3(sin(a) * 0.3, 0, -cos(a) * 0.3)
	for k in 7:
		var coal := mi(MeshKit.pooled_rock(k), MaterialLib.emissive("coal", Color(1.0, 0.35, 0.08), 1.4), n)
		coal.scale = Vector3.ONE * 0.045
		coal.position = Vector3(rng.randf_range(-0.1, 0.1), 0.5, rng.randf_range(-0.1, 0.1))
	var f := Fire.make(0.3, true, 2.0, 5.0, shadows)
	f.position.y = 0.48
	n.add_child(f)
	b.torch_lights.append(f.light)


var _drums: Array[Mesh] = []


func _drum(i: int) -> Mesh:
	if _drums.is_empty():
		for k in 4:
			_drums.append(MeshKit.lathe(PackedVector2Array([Vector2(0.205, 0), Vector2(0.215, 0.015), Vector2(0.215, 0.185), Vector2(0.205, 0.2)]), 18, 0.025, k * 13, false, true, [1, 2]))
	return _drums[i % _drums.size()]


func _round_pillar(pos: Vector3) -> void:
	var mat := MaterialLib.stone("pillar_round", Color(0.52, 0.5, 0.48), true, false, 1.4, 0.55)
	var y := 0.0
	# engaged pillar: collapses with the nearest horizontal wall when it
	# stands between the camera and the focus point
	var custom := Color(-11.0, pos.x, pos.z, rng.randf())
	var base := MeshKit.lathe(PackedVector2Array([Vector2(0.3, 0), Vector2(0.3, 0.08), Vector2(0.26, 0.1), Vector2(0.24, 0.16)]), 18, 0.02, 1, false, true, [1, 2])
	batch.add(base, mat, Transform3D(Basis.IDENTITY, pos), b.vary(Color.WHITE, 0.05), custom)
	y = 0.16
	var k := 0
	while y < 1.25:
		var drum := _drum(k + int(pos.x * 7))
		batch.add(drum, mat, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), pos + Vector3(rng.randf_range(-0.01, 0.01), y, rng.randf_range(-0.01, 0.01))), b.vary(Color.WHITE, 0.1), custom)
		y += 0.2
		k += 1
	var cap := MeshKit.lathe(PackedVector2Array([Vector2(0.22, 0), Vector2(0.3, 0.1), Vector2(0.32, 0.18)]), 18, 0.02, 3, true, true, [2])
	batch.add(cap, mat, Transform3D(Basis.IDENTITY, pos + Vector3(0, y, 0)), b.vary(Color.WHITE, 0.05), custom)
