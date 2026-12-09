class_name Standee
extends Node3D
## A cardboard character standee: a die-cut card with real thickness, printed
## front and back, slotted into a turned plastic base.
##
## The card mesh is extruded at runtime from the alpha channel of the front
## print (BitMap -> outline polygon -> triangulated faces + edge walls), so any
## RGBA illustration becomes a physical piece.  Animation is entirely rigid-
## body style: the piece hops, slides, rocks on the rim of its base (a damped
## spring), spins to turn and tips over when defeated — the way a real
## standee moves when a player pushes it around the table.

signal action_finished(standee: Standee)
signal impact(standee: Standee, target: Standee)

const CARD_SHADER := preload("res://diorama/standee/standee_card.gdshader")
const EDGE_TEX := preload("res://art/textures/card_edge.png")
const BLOB := preload("res://art/textures/blob_shadow.png")
const RING_SHADER := preload("res://diorama/standee/select_ring.gdshader")

static var idle_enabled := true
static var _mesh_cache := {}

@export var front_texture: Texture2D
@export var back_texture: Texture2D
@export var display_name := "Standee"
@export var subtitle := ""
@export var team := "hero"
@export var ranged := false
@export var px_to_world := 0.00092
@export var thickness := 0.016
@export var base_radius := 0.235
@export var base_color := Color(0.22, 0.38, 0.4)
## true if the character on the front print looks toward screen-right
@export var art_faces_right := true

var body: Node3D
var card: MeshInstance3D
var base_mesh: MeshInstance3D
var ring: MeshInstance3D
var shadow: Decal
var front_mat: ShaderMaterial
var back_mat: ShaderMaterial
var card_height := 1.0
var card_width := 0.5
var base_top := 0.05

var tilt := Vector2.ZERO          # lean, radians, local xz direction * angle
var tilt_vel := Vector2.ZERO
var tilt_target := Vector2.ZERO
var slide := Vector3.ZERO         # local offset
var hop := 0.0
var fall_dir := Vector2(0, 1)
var fall_angle := 0.0
var busy := false
var defeated := false
var selected := false
var hovered := false
var cell := Vector2i.ZERO
var floor_y := 0.0

var _t := 0.0
var _phase := 0.0
var _flash := 0.0
var _sel := 0.0


func _ready() -> void:
	_phase = randf() * TAU
	_t = randf() * 10.0
	_build()


# ---------------------------------------------------------------- building

func _build() -> void:
	body = Node3D.new()
	body.name = "Body"
	add_child(body)
	# turned plastic base with a bevelled rim and a clip that grips the card
	var r := base_radius
	var prof := PackedVector2Array([Vector2(0.0, 0.0), Vector2(r - 0.006, 0.0), Vector2(r, 0.006), Vector2(r, 0.03),
			Vector2(r - 0.008, 0.042), Vector2(r - 0.03, 0.05), Vector2(0.0, 0.05)])
	base_top = 0.05
	base_mesh = MeshInstance3D.new()
	base_mesh.mesh = MeshKit.lathe(prof, 40, 0.0, 0, false, true, [3, 4])
	var bm := StandardMaterial3D.new()
	bm.albedo_color = base_color
	bm.roughness = 0.42
	bm.clearcoat_enabled = true
	bm.clearcoat = 0.4
	bm.clearcoat_roughness = 0.3
	bm.rim_enabled = true
	bm.rim = 0.15
	base_mesh.material_override = bm
	body.add_child(base_mesh)
	# a lighter engraved ring on top of the base
	var inlay := MeshInstance3D.new()
	inlay.mesh = MeshKit.lathe(PackedVector2Array([Vector2(r - 0.05, 0.0), Vector2(r - 0.04, 0.0)]), 40, 0.0, 0, false, false)
	var im := StandardMaterial3D.new()
	im.albedo_color = base_color.lightened(0.35)
	im.roughness = 0.5
	im.cull_mode = BaseMaterial3D.CULL_DISABLED
	inlay.material_override = im
	inlay.position.y = base_top + 0.0008
	body.add_child(inlay)
	var clip := MeshInstance3D.new()
	clip.mesh = MeshKit.bevel_box(Vector3(0.15, 0.03, 0.055), 0.008, 0.0, 1)
	var cm := StandardMaterial3D.new()
	cm.albedo_color = base_color.darkened(0.45)
	cm.roughness = 0.4
	clip.material_override = cm
	clip.position.y = base_top + 0.012
	body.add_child(clip)
	# the card itself
	card = MeshInstance3D.new()
	card.name = "Card"
	card.mesh = _card_mesh()
	front_mat = ShaderMaterial.new()
	front_mat.shader = CARD_SHADER
	front_mat.set_shader_parameter("tex", front_texture)
	back_mat = ShaderMaterial.new()
	back_mat.shader = CARD_SHADER
	back_mat.set_shader_parameter("tex", back_texture if back_texture else front_texture)
	var em := StandardMaterial3D.new()
	em.albedo_texture = EDGE_TEX
	em.roughness = 0.95
	em.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	card.set_surface_override_material(0, front_mat)
	card.set_surface_override_material(1, back_mat)
	card.set_surface_override_material(2, em)
	card.position.y = base_top - 0.008
	body.add_child(card)
	# soft contact shadow under the base (stays on the floor while the piece moves)
	shadow = Decal.new()
	shadow.texture_albedo = BLOB
	shadow.modulate = Color(0, 0, 0, 0.75)
	shadow.size = Vector3(base_radius * 3.0, 0.3, base_radius * 3.0)
	shadow.position.y = 0.05
	shadow.upper_fade = 0.2
	shadow.lower_fade = 0.2
	shadow.cull_mask = 1
	add_child(shadow)
	# selection ring
	ring = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.orientation = PlaneMesh.FACE_Y
	q.size = Vector2.ONE * base_radius * 3.2
	ring.mesh = q
	var rm := ShaderMaterial.new()
	rm.shader = RING_SHADER
	ring.material_override = rm
	ring.position.y = 0.008
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.visible = false
	add_child(ring)


func _card_mesh() -> ArrayMesh:
	var key := front_texture.resource_path + str(px_to_world) + str(thickness)
	if _mesh_cache.has(key):
		var cached: Array = _mesh_cache[key]
		card_height = cached[1]
		card_width = cached[2]
		return cached[0]
	var img := front_texture.get_image()
	if img.is_compressed():
		img.decompress()
	var size := img.get_size()
	var bmp := BitMap.new()
	bmp.create_from_image_alpha(img, 0.5)
	var polys := bmp.opaque_to_polygons(Rect2i(Vector2i.ZERO, size), 1.2)
	var poly := PackedVector2Array()
	var best := 0.0
	for p in polys:
		var a := absf(_area(p))
		if a > best:
			best = a
			poly = p
	# pivot: centre of the feet (bottom 6% of the outline)
	var ymax := -1e9
	var ymin := 1e9
	for p in poly:
		ymax = maxf(ymax, p.y)
		ymin = minf(ymin, p.y)
	var sx := 0.0
	var n := 0
	for p in poly:
		if p.y > ymax - (ymax - ymin) * 0.06:
			sx += p.x
			n += 1
	var cx := sx / maxf(1, n)
	var local := PackedVector2Array()
	var xmin := 1e9
	var xmax := -1e9
	for p in poly:
		var l := Vector2((p.x - cx) * px_to_world, (ymax - p.y) * px_to_world)
		local.append(l)
		xmin = minf(xmin, l.x)
		xmax = maxf(xmax, l.x)
	card_height = (ymax - ymin) * px_to_world
	card_width = xmax - xmin
	var mesh := _extrude(poly, local, Vector2(size))
	_mesh_cache[key] = [mesh, card_height, card_width]
	return mesh


static func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size():
		var j := (i + 1) % p.size()
		a += p[i].x * p[j].y - p[j].x * p[i].y
	return a * 0.5


func _extrude(px_poly: PackedVector2Array, poly: PackedVector2Array, img_size: Vector2) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var idx := Geometry2D.triangulate_polygon(poly)
	var hz := thickness * 0.5
	# --- front (+Z) and back (-Z) faces
	for side in [1, -1]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nrm := Vector3(0, 0, side)
		for i in range(0, idx.size(), 3):
			var tri := [idx[i], idx[i + 1], idx[i + 2]]
			var a := Vector3(poly[tri[0]].x, poly[tri[0]].y, hz * side)
			var b := Vector3(poly[tri[1]].x, poly[tri[1]].y, hz * side)
			var c := Vector3(poly[tri[2]].x, poly[tri[2]].y, hz * side)
			if (b - a).cross(c - a).dot(nrm) > 0.0:   # Godot: clockwise = front
				tri = [tri[0], tri[2], tri[1]]
			for k in tri:
				var uv := px_poly[k] / img_size
				if side < 0:
					uv.x = 1.0 - uv.x   # rear print is mirrored
				st.set_normal(nrm)
				st.set_uv(uv)
				st.add_vertex(Vector3(poly[k].x, poly[k].y, hz * side))
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
	# --- cut edge: smooth-shaded walls showing the layered board
	var orient := signf(_area(poly))
	var m := poly.size()
	var vnorm: Array[Vector3] = []
	for i in m:
		var p0 := poly[(i - 1 + m) % m]
		var p1 := poly[i]
		var p2 := poly[(i + 1) % m]
		var e0 := (p1 - p0).normalized()
		var e1 := (p2 - p1).normalized()
		var n0 := Vector2(e0.y, -e0.x) * orient
		var n1 := Vector2(e1.y, -e1.x) * orient
		var nn := (n0 + n1).normalized()
		vnorm.append(Vector3(nn.x, nn.y, 0))
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u := 0.0
	for i in m:
		var j := (i + 1) % m
		var a := poly[i]
		var b := poly[j]
		var du := a.distance_to(b) / 0.06
		var q := [Vector3(a.x, a.y, hz), Vector3(b.x, b.y, hz), Vector3(b.x, b.y, -hz), Vector3(a.x, a.y, -hz)]
		var qn := [vnorm[i], vnorm[j], vnorm[j], vnorm[i]]
		var quv := [Vector2(u, 0), Vector2(u + du, 0), Vector2(u + du, 1), Vector2(u, 1)]
		var face_n: Vector3 = (q[1] - q[0]).cross(q[3] - q[0])
		var order := [0, 1, 2, 0, 2, 3]
		if face_n.dot(vnorm[i] + vnorm[j]) > 0.0:
			order = [0, 2, 1, 0, 3, 2]
		for k in order:
			st2.set_normal(qn[k])
			st2.set_uv(quv[k])
			st2.add_vertex(q[k])
		u += du
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st2.commit_to_arrays())
	return mesh


# ---------------------------------------------------------------- per frame

func _process(delta: float) -> void:
	_t += delta
	# idle: the piece breathes very slightly on its rim, as if the table hums
	var idle := Vector2.ZERO
	if idle_enabled and not busy and not defeated:
		idle = Vector2(sin(_t * 0.9 + _phase) * 0.012, sin(_t * 0.67 + _phase * 1.7) * 0.008)
	var target := tilt_target + idle
	var k := 120.0
	var d := 9.0
	# sub-stepped so the spring stays stable even at very low frame rates
	var steps := clampi(int(ceil(delta / 0.006)), 1, 200)
	var h := delta / steps
	for i in steps:
		tilt_vel += (-(tilt - target) * k - tilt_vel * d) * h
		tilt += tilt_vel * h
	if not (is_finite(tilt.x) and is_finite(tilt.y)):
		tilt = Vector2.ZERO
		tilt_vel = Vector2.ZERO
	_apply_body()
	_flash = maxf(0.0, _flash - delta * 2.2)
	front_mat.set_shader_parameter("flash", _flash)
	back_mat.set_shader_parameter("flash", _flash)
	var sel_target := 1.0 if selected else (0.45 if hovered else 0.0)
	_sel = move_toward(_sel, sel_target, delta * 4.0)
	front_mat.set_shader_parameter("highlight", _sel)
	back_mat.set_shader_parameter("highlight", _sel)
	ring.visible = _sel > 0.01
	ring.material_override.set_shader_parameter("strength", _sel)
	# the blob shadow fades as the piece leaves the ground
	shadow.modulate.a = 0.75 * clampf(1.0 - hop * 5.0, 0.3, 1.0) * (1.0 - clampf(fall_angle, 0.0, 1.0) * 0.4)
	shadow.position = Vector3(slide.x, 0.05, slide.z)


func _apply_body() -> void:
	var total := tilt + fall_dir * fall_angle
	var ang := total.length()
	var xf := Transform3D()
	if ang > 0.0001:
		var dir := total / ang
		var d3 := Vector3(dir.x, 0, dir.y)
		var axis := Vector3.UP.cross(d3).normalized()
		var rot := Basis(axis, ang)
		var c := d3 * base_radius
		xf = Transform3D(rot, c - rot * c)
	xf.origin += slide + Vector3(0, hop, 0)
	body.transform = xf


# ---------------------------------------------------------------- helpers

func to_local_dir(world_dir: Vector3) -> Vector2:
	var l := global_transform.basis.inverse() * Vector3(world_dir.x, 0, world_dir.z)
	var v := Vector2(l.x, l.z)
	return v.normalized() if v.length() > 0.0001 else Vector2(0, 1)


func top_point() -> Vector3:
	return body.global_transform * Vector3(0, base_top + card_height * 0.9, 0)


func chest_point() -> Vector3:
	return body.global_transform * Vector3(0, base_top + card_height * 0.55, 0)


func pick_aabb() -> AABB:
	var w := maxf(card_width, base_radius * 2.0)
	return AABB(global_position + Vector3(-w * 0.5, 0, -w * 0.5), Vector3(w, base_top + card_height, w))


func flash(strength := 1.0) -> void:
	_flash = strength


func impulse(world_dir: Vector3, strength: float) -> void:
	tilt_vel += to_local_dir(world_dir) * strength


## yaw that puts the printed front (local +Z) toward a horizontal direction
static func yaw_facing(dir: Vector3) -> float:
	return atan2(dir.x, dir.z)


# ---------------------------------------------------------------- actions

func _tw() -> Tween:
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_IDLE)
	return tw


## Turns the piece around (180° spin with a small hop), showing the other print.
func turn_around() -> void:
	await spin_to(rotation.y + PI)


func spin_to(yaw: float) -> void:
	var cur := rotation.y
	var diff := wrapf(yaw - cur, -PI, PI)
	if absf(diff) < 0.05:
		return
	var tw := _tw()
	tw.set_parallel(true)
	tw.tween_property(self, "rotation:y", cur + diff, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(t: float): hop = sin(t * PI) * 0.06, 0.0, 1.0, 0.36)
	await tw.finished
	hop = 0.0
	tilt_vel += Vector2(0, 1.6)


## Chooses which print faces the camera so the drawn character looks the way
## it is about to move (front = art faces screen-right, back = screen-left).
func face_for(world_dir: Vector3, cam: Camera3D) -> void:
	if cam == null:
		return
	var right := cam.global_transform.basis.x
	right.y = 0
	var s := right.normalized().dot(Vector3(world_dir.x, 0, world_dir.z).normalized())
	if absf(s) < 0.2:
		return
	var to_cam := cam.global_position - global_position
	to_cam.y = 0
	var yaw := yaw_facing(to_cam.normalized())
	if (s < 0) == art_faces_right:
		yaw += PI
	await spin_to(yaw)


func move_path(points: Array, cam: Camera3D) -> void:
	if busy or defeated or points.is_empty():
		return
	busy = true
	var first: Vector3 = points[0]
	await face_for(first - global_position, cam)
	for p: Vector3 in points:
		var start := position
		var dir := (p - start)
		dir.y = 0
		var ldir := to_local_dir(dir)
		tilt_target = ldir * 0.14
		var tw := _tw()
		tw.tween_method(func(t: float):
			position = start.lerp(p, t)
			hop = sin(t * PI) * 0.085
			, 0.0, 1.0, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await tw.finished
		hop = 0.0
		# little clack on landing
		tilt_vel += ldir * -1.6
	tilt_target = Vector2.ZERO
	busy = false
	action_finished.emit(self)


func melee(target: Standee, cam: Camera3D) -> void:
	if busy or defeated or target == null:
		return
	busy = true
	var to := target.global_position - global_position
	to.y = 0
	await face_for(to, cam)
	var dist := to.length()
	var wdir := to.normalized()
	var ldir := to_local_dir(wdir)
	var lunge := minf(dist - base_radius * 2.2, 0.42)
	# anticipation: lean back and draw away
	tilt_target = -ldir * 0.16
	var tw := _tw()
	tw.tween_property(self, "slide", Vector3(-ldir.x, 0, -ldir.y) * 0.05, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw.finished
	# lunge
	tilt_target = ldir * 0.32
	tw = _tw()
	tw.tween_property(self, "slide", Vector3(ldir.x, 0, ldir.y) * lunge, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_method(func(t: float): hop = sin(t * PI) * 0.05, 0.0, 1.0, 0.11)
	await tw.finished
	impact.emit(self, target)
	tilt_vel += -ldir * 3.0
	await get_tree().create_timer(0.08).timeout
	tilt_target = Vector2.ZERO
	tw = _tw()
	tw.tween_property(self, "slide", Vector3.ZERO, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	busy = false
	action_finished.emit(self)


func ranged_attack(target: Standee, cam: Camera3D, launch: Callable) -> void:
	if busy or defeated or target == null:
		return
	busy = true
	var to := target.global_position - global_position
	to.y = 0
	await face_for(to, cam)
	var ldir := to_local_dir(to.normalized())
	# draw: lean back slowly with a tremble of tension
	tilt_target = -ldir * 0.13
	var tw := _tw()
	tw.tween_method(func(t: float): tilt_target = -ldir * 0.13 + Vector2(sin(t * 60.0), cos(t * 47.0)) * 0.01 * t, 0.0, 1.0, 0.5)
	await tw.finished
	# release: snap forward and hop
	tilt_target = ldir * 0.05
	tilt_vel += ldir * 4.0
	tw = _tw()
	tw.tween_method(func(t: float): hop = sin(t * PI) * 0.03, 0.0, 1.0, 0.16)
	await launch.call(self, target)
	tilt_target = Vector2.ZERO
	busy = false
	action_finished.emit(self)


func take_hit(from_world_dir: Vector3, lethal := false) -> void:
	var away := to_local_dir(from_world_dir)
	flash(1.0)
	if lethal:
		await tip_over(from_world_dir)
		return
	tilt_vel += away * 5.5
	var tw := _tw()
	tw.tween_property(self, "slide", Vector3(away.x, 0, away.y) * 0.07, 0.08).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "slide", Vector3.ZERO, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await tw.finished


func tip_over(from_world_dir: Vector3) -> void:
	if defeated:
		return
	defeated = true
	busy = true
	fall_dir = to_local_dir(from_world_dir)
	tilt_target = Vector2.ZERO
	# rest angle: the card top touches the floor beyond the base rim
	var rest := PI - atan2(base_top + card_height, base_radius)
	var tw := _tw()
	tw.tween_property(self, "fall_angle", rest, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "fall_angle", rest - 0.16, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "fall_angle", rest, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "fall_angle", rest - 0.04, 0.06).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "fall_angle", rest, 0.06).set_ease(Tween.EASE_IN)
	await tw.finished
	busy = false
	action_finished.emit(self)


func stand_up() -> void:
	if not defeated:
		return
	busy = true
	var tw := _tw()
	tw.tween_property(self, "fall_angle", 0.0, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_method(func(t: float): hop = sin(t * PI) * 0.05, 0.0, 1.0, 0.45)
	await tw.finished
	hop = 0.0
	defeated = false
	busy = false
	tilt_vel += fall_dir * -2.0
	action_finished.emit(self)
