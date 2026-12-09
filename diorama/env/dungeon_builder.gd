class_name DungeonBuilder
extends Node3D
## Builds the demo dungeon diorama from a hand-authored room layout.
##
## Walls are assembled from individually varied stones (instanced), corner
## pillars, a dark mortar core and coping stones, so every wall has real
## thickness and an irregular, hand-built silhouette.  Floors are laid
## flagstone by flagstone (or plank by plank).  The whole set sits on a
## rocky plinth floating in darkness.

const WALL_H := 1.38
const WALL_T := 0.3
const ROW_H := 0.172
const PILLAR := 0.4
const STEP_RISE := 0.18
const STEP_RUN := 0.5

## world-space anchor points the demo uses (figure spawns, lights...)
var anchors := {}
var torch_lights: Array[Light3D] = []
var room_bounds := {}
var walkable := {}   # Vector2i -> floor height

var cells := {}       # Vector2i -> room id
var openings := {}    # edge key -> kind ("door", "bars", "lintel", "open")
var rng := RandomNumberGenerator.new()
var batch := InstanceBatcher.new()
var _pillars := {}

var _brick_meshes: Array[Mesh] = []
var _tile_meshes := {}
var _plank_meshes: Array[Mesh] = []
var _block_mesh: Mesh

var room_tints := {
	"corridor": Color(0.56, 0.53, 0.5),
	"stairs": Color(0.56, 0.53, 0.5),
	"prison": Color(0.5, 0.5, 0.45),
	"storage": Color(0.6, 0.5, 0.42),
	"ritual": Color(0.4, 0.42, 0.47),
}


func build() -> void:
	rng.seed = 1337
	_make_meshes()
	_define_layout()
	_build_plinth()
	_build_floors()
	_build_walls()
	_build_stairs()
	var props := PropKit.new(self, batch, rng)
	props.dress(self)
	batch.build(self, "Set")


# ---------------------------------------------------------------- layout

func _rect(room: String, x0: int, z0: int, x1: int, z1: int) -> void:
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			cells[Vector2i(x, z)] = room
	room_bounds[room] = Rect2(x0, z0, x1 - x0 + 1, z1 - z0 + 1)


func _define_layout() -> void:
	_rect("stairs", -3, 3, -1, 4)
	_rect("corridor", 0, 3, 9, 4)
	_rect("prison", 1, 0, 5, 2)
	_rect("storage", 6, -1, 9, 2)
	_rect("ritual", 10, 0, 16, 7)
	# stairs flow straight into the corridor
	openings[_vkey(0, 3)] = "open"
	openings[_vkey(0, 4)] = "open"
	# prison: a row of iron bars onto the corridor, with a barred gate
	for x in range(2, 5):
		openings[_hkey(x, 3)] = "bars"
	anchors["prison_gate"] = Vector3(3.5, 0, 3.0)
	# storage room door
	openings[_hkey(7, 3)] = "door"
	# wide archway into the ritual chamber
	openings[_vkey(10, 3)] = "lintel"
	openings[_vkey(10, 4)] = "lintel"
	for c in cells.keys():
		if cells[c] != "stairs":
			walkable[c] = 0.0


func _hkey(x: int, z: int) -> String:
	return "h_%d_%d" % [x, z]


func _vkey(x: int, z: int) -> String:
	return "v_%d_%d" % [x, z]


func floor_height(x: float) -> float:
	# stairs rise toward -x
	if x >= 0.0:
		return 0.0
	var k := int(floor(-x / STEP_RUN))
	return minf(6, k + 1) * STEP_RISE


# ---------------------------------------------------------------- meshes

func _make_meshes() -> void:
	for i in 6:
		_brick_meshes.append(MeshKit.bevel_box(Vector3(1.0, ROW_H - 0.014, 1.0), 0.02, 0.014, 100 + i))
	for size_name in ["full", "half", "quarter"]:
		var sz := Vector3(0.95, 0.08, 0.95)
		if size_name == "half":
			sz = Vector3(0.95, 0.08, 0.455)
		elif size_name == "quarter":
			sz = Vector3(0.455, 0.08, 0.455)
		var arr: Array[Mesh] = []
		for i in 3:
			arr.append(MeshKit.bevel_box(sz, 0.03, 0.012, 200 + i * 7 + size_name.length()))
		_tile_meshes[size_name] = arr
	for i in 3:
		_plank_meshes.append(MeshKit.bevel_box(Vector3(1.0, 0.05, 0.22), 0.012, 0.006, 300 + i))
	_block_mesh = MeshKit.bevel_box(Vector3(1, 1, 1), 0.04, 0.02, 400)


func brick_mesh() -> Mesh:
	return _brick_meshes[rng.randi() % _brick_meshes.size()]


func vary(base: Color, amount := 0.1) -> Color:
	var v := 1.0 + rng.randf_range(-amount, amount)
	var warm := rng.randf_range(-0.03, 0.03)
	return Color(clampf(v + warm, 0, 2), clampf(v, 0, 2), clampf(v - warm, 0, 2))


# ---------------------------------------------------------------- plinth

func _build_plinth() -> void:
	var mat := MaterialLib.stone("plinth", Color(0.36, 0.33, 0.31), false, false, 0.9, 0.25)
	var grout := MaterialLib.stone("grout", Color(0.22, 0.2, 0.18), false, false, 2.0, 0.0)
	for c in cells.keys():
		var x := float(c.x)
		var z := float(c.y)
		var depth := 0.55 + rng.randf() * 0.12
		var xf := Transform3D(Basis.from_scale(Vector3(1.04, depth, 1.04)), Vector3(x + 0.5, -0.07 - depth * 0.5, z + 0.5))
		batch.add(_block_mesh, mat, xf, vary(Color.WHITE, 0.06))
		# dark grout bed the flagstones sit in
		var top := floor_height(x + 0.5) if cells[c] == "stairs" else 0.0
		var g := Transform3D(Basis.from_scale(Vector3(1.0, 0.06, 1.0)), Vector3(x + 0.5, top - 0.06, z + 0.5))
		batch.add(_block_mesh, grout, g, Color.WHITE)
		# rocky underside: the set is a chunk of earth suspended in the dark
		if rng.randf() < 0.55:
			var r := MeshKit.pooled_rock(rng.randi())
			var rs := rng.randf_range(0.3, 0.55)
			var rx := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(rs, rs * 0.85, rs)), Vector3(x + rng.randf(), -0.62 - rng.randf() * 0.15, z + rng.randf()))
			batch.add(r, mat, rx, vary(Color(0.85, 0.82, 0.8), 0.1))


# ---------------------------------------------------------------- floors

func _build_floors() -> void:
	for c in cells.keys():
		var room: String = cells[c]
		if room == "stairs":
			continue
		if room == "storage":
			continue
		_flagstones(c, room)
	_plank_floor("storage")


func _flagstones(c: Vector2i, room: String) -> void:
	var mat := MaterialLib.stone("floor_" + room, room_tints[room], false, false, 1.4, 0.5)
	var o := Vector3(c.x + 0.5, -0.04, c.y + 0.5)
	var pieces: Array = []
	var roll := rng.randf()
	if room == "ritual":
		roll *= 0.55
	if roll < 0.3:
		pieces = [["full", Vector2.ZERO]]
	elif roll < 0.6:
		pieces = [["half", Vector2(0, -0.245)], ["half", Vector2(0, 0.245)]]
	elif roll < 0.8:
		pieces = [["half", Vector2(0, -0.245)], ["quarter", Vector2(-0.245, 0.245)], ["quarter", Vector2(0.245, 0.245)]]
	else:
		pieces = [["quarter", Vector2(-0.245, -0.245)], ["quarter", Vector2(0.245, -0.245)],
				["quarter", Vector2(-0.245, 0.245)], ["quarter", Vector2(0.245, 0.245)]]
	var rot := (rng.randi() % 4) * PI * 0.5
	for p in pieces:
		var off: Vector2 = (p[1] as Vector2).rotated(-rot)
		var b := Basis(Vector3.UP, rot + rng.randf_range(-0.025, 0.025))
		b = Basis(Vector3.RIGHT, rng.randf_range(-0.012, 0.012)) * Basis(Vector3.FORWARD, rng.randf_range(-0.012, 0.012)) * b
		var pos := o + Vector3(off.x, rng.randf_range(-0.008, 0.006), off.y)
		var meshes: Array = _tile_meshes[p[0]]
		batch.add(meshes[rng.randi() % meshes.size()], mat, Transform3D(b, pos), vary(Color.WHITE, 0.13))


func _plank_floor(room: String) -> void:
	var mat := MaterialLib.wood("floor_planks", Color(0.5, 0.4, 0.32))
	var r: Rect2 = room_bounds[room]
	var z := r.position.y + 0.12
	while z < r.end.y - 0.05:
		var x := r.position.x + rng.randf_range(-0.6, 0.0)
		while x < r.end.x:
			var L := rng.randf_range(0.9, 1.8)
			var x0 := maxf(x, r.position.x)
			var x1 := minf(x + L, r.end.x)
			if x1 - x0 > 0.12:
				var b := Basis(Vector3.UP, rng.randf_range(-0.008, 0.008))
				b = b.scaled(Vector3(x1 - x0 - 0.012, 1, 1))
				var pos := Vector3((x0 + x1) * 0.5, -0.025 + rng.randf_range(-0.005, 0.004), z)
				batch.add(_plank_meshes[rng.randi() % 3], mat, Transform3D(b, pos), vary(Color.WHITE, 0.16))
			x += L
		z += 0.232


# ---------------------------------------------------------------- walls

func _edges() -> Dictionary:
	var edges := {}
	for c in cells.keys():
		var room: String = cells[c]
		var dirs := [
			[Vector2i(0, -1), _hkey(c.x, c.y), "h", c.y, c.x],
			[Vector2i(0, 1), _hkey(c.x, c.y + 1), "h", c.y + 1, c.x],
			[Vector2i(-1, 0), _vkey(c.x, c.y), "v", c.x, c.y],
			[Vector2i(1, 0), _vkey(c.x + 1, c.y), "v", c.x + 1, c.y],
		]
		for d in dirs:
			var n: Vector2i = c + d[0]
			if cells.has(n) and cells[n] == room:
				continue
			var key: String = d[1]
			var kind: String = openings.get(key, "wall")
			if kind == "open":
				continue
			if room == "stairs" and d[0] == Vector2i(-1, 0):
				continue  # stairs exit into the dark
			edges[key] = {"kind": kind, "o": d[2], "line": d[3], "i": d[4]}
	return edges


func _build_walls() -> void:
	var edges := _edges()
	# group into straight runs of the same class
	var lines := {}
	for e in edges.values():
		var cls: String = "solid" if e.kind in ["wall", "door"] else e.kind
		var k := "%s_%d_%s" % [e.o, e.line, cls]
		if not lines.has(k):
			lines[k] = []
		lines[k].append(e)
	for k in lines.keys():
		var arr: Array = lines[k]
		arr.sort_custom(func(a, b): return a.i < b.i)
		var run: Array = [arr[0]]
		for j in range(1, arr.size()):
			if arr[j].i == run[-1].i + 1:
				run.append(arr[j])
			else:
				_build_run(run)
				run = [arr[j]]
		_build_run(run)
	_build_pillars()


func _run_geom(run: Array) -> Dictionary:
	var e0: Dictionary = run[0]
	var e1: Dictionary = run[-1]
	var p0: Vector2
	var p1: Vector2
	var ang: float
	if e0.o == "h":
		p0 = Vector2(e0.i, e0.line)
		p1 = Vector2(e1.i + 1, e0.line)
		ang = PI * 0.5
	else:
		p0 = Vector2(e0.line, e0.i)
		p1 = Vector2(e0.line, e1.i + 1)
		ang = 0.0
	return {"p0": p0, "p1": p1, "ang": ang}


func wall_top_at(p: Vector2) -> float:
	return WALL_H + floor_height(p.x)


func _build_run(run: Array) -> void:
	var g := _run_geom(run)
	var p0: Vector2 = g.p0
	var p1: Vector2 = g.p1
	var ang: float = g.ang
	var kind: String = run[0].kind
	var dir := (p1 - p0).normalized()
	var length := p0.distance_to(p1)
	var mid := (p0 + p1) * 0.5
	var custom := Color(ang, mid.x, mid.y, 0)
	var bit := 0 if kind == "bars" else (1 if run[0].o == "h" else 2)
	for p in [p0, p1]:
		_pillars[p] = int(_pillars.get(p, 0)) | bit
	if kind == "bars":
		_build_bars(p0, p1, custom)
		return
	var wall_mat := MaterialLib.stone("wall", Color(0.55, 0.52, 0.49), true, false, 1.5, 0.5)
	var core_mat := MaterialLib.stone("wall_core", Color(0.33, 0.31, 0.28), true, true, 2.0, 0.0)
	# door gaps along the run (in run-local distance)
	var gaps: Array = []
	for j in run.size():
		if run[j].kind == "door":
			gaps.append(Vector2(j + 0.14, j + 0.86))
			var dc := p0 + dir * (j + 0.5)
			_build_door(dc, dir, custom)
	var lintel_only := kind == "lintel"
	var inset := PILLAR * 0.5
	var basis_dir := Basis(Vector3.UP, -atan2(dir.y, dir.x))
	# dark core so mortar gaps never show daylight
	var core_len := length - inset * 2.0
	var top_mid := wall_top_at(mid)
	if not lintel_only:
		var cb := basis_dir * Basis.from_scale(Vector3(core_len, top_mid - 0.06, WALL_T - 0.05))
		batch.add(_block_mesh, core_mat, Transform3D(cb, Vector3(mid.x, (top_mid - 0.06) * 0.5 - 0.03, mid.y)), Color.WHITE, custom)
	var rows := int(ceil((WALL_H + 1.2) / ROW_H))
	for r in rows:
		var y0 := -0.03 + r * ROW_H
		if lintel_only and y0 < 1.02:
			continue
		var t := inset - (r % 2) * 0.16 - rng.randf() * 0.1
		while t < length - inset:
			var L := rng.randf_range(0.16, 0.52) if rng.randf() < 0.8 else rng.randf_range(0.5, 0.66)
			var a := maxf(t, inset)
			var b := minf(t + L, length - inset)
			t += L
			if b - a < 0.06:
				continue
			var cmid := p0 + dir * ((a + b) * 0.5)
			var top := wall_top_at(cmid)
			if y0 + ROW_H * 0.5 > top:
				continue
			var in_gap := false
			for gp in gaps:
				if b > gp.x and a < gp.y and y0 < 1.02:
					in_gap = true
			if in_gap:
				# split brick around the gap edges
				for gp in gaps:
					if a < gp.x and b > gp.x:
						_brick(p0, dir, a, gp.x, y0, custom, wall_mat, basis_dir, top)
					if b > gp.y and a < gp.y:
						_brick(p0, dir, gp.y, b, y0, custom, wall_mat, basis_dir, top)
				continue
			_brick(p0, dir, a, b, y0, custom, wall_mat, basis_dir, top)
	if lintel_only:
		# heavy timber lintel under the stones of the archway
		var beam_mat := MaterialLib.wood("beam", Color(0.42, 0.32, 0.25), true)
		var bb := basis_dir * Basis.from_scale(Vector3(length - inset * 2.0 + 0.1, 0.12, WALL_T + 0.04))
		batch.add(_block_mesh, beam_mat, Transform3D(bb, Vector3(mid.x, 1.0, mid.y)), Color.WHITE, custom)


func _brick(p0: Vector2, dir: Vector2, a: float, b: float, y0: float, custom: Color, mat: Material,
		basis_dir: Basis, top: float) -> void:
	var len := b - a - 0.014
	var c := p0 + dir * ((a + b) * 0.5)
	var is_top := y0 + ROW_H * 1.5 > top
	var depth := WALL_T * rng.randf_range(0.94, 1.0) + (0.05 if is_top else 0.0)
	var h_scale := 1.0
	if is_top:
		h_scale = clampf((top - y0) / ROW_H, 0.6, 1.0)
	var normal_off := rng.randf_range(-0.02, 0.016)
	var nrm := Vector2(-dir.y, dir.x)
	var pos := Vector3(c.x + nrm.x * normal_off, y0 + ROW_H * 0.5 * h_scale, c.y + nrm.y * normal_off)
	var bs := basis_dir * Basis(Vector3.UP, rng.randf_range(-0.035, 0.035)) * Basis(Vector3.RIGHT, rng.randf_range(-0.03, 0.03)) * Basis(Vector3.BACK, rng.randf_range(-0.02, 0.02))
	bs = bs * Basis.from_scale(Vector3(len, h_scale, depth))
	var cc := custom
	cc.a = rng.randf()
	# a few odd stones: damp moss-darkened, warm sandstone, pale limestone
	var tint := Color.WHITE
	var roll := rng.randf()
	if roll < 0.07:
		tint = Color(0.78, 0.84, 0.74)
	elif roll < 0.14:
		tint = Color(1.12, 1.0, 0.86)
	elif roll < 0.2:
		tint = Color(1.16, 1.14, 1.1)
	batch.add(brick_mesh(), mat, Transform3D(bs, pos), vary(tint, 0.16), cc)


func _build_pillars() -> void:
	var mat := MaterialLib.stone("pillar", Color(0.6, 0.57, 0.53), true, false, 1.5, 0.55)
	for p: Vector2 in _pillars.keys():
		var top := wall_top_at(p) + 0.05
		var y := -0.03
		var custom := Color(-10.0 - float(_pillars[p]), p.x, p.y, 0)
		var k := 0
		while y < top - 0.05:
			var h := minf(ROW_H * 2.0, top - y)
			var w := PILLAR + (0.04 if k % 2 == 0 else 0.0) + rng.randf_range(-0.01, 0.01)
			var b := Basis(Vector3.UP, rng.randf_range(-0.06, 0.06)).scaled(Vector3(w, h / (ROW_H - 0.016) * 0.95, w))
			var cc := custom
			cc.a = rng.randf()
			batch.add(brick_mesh(), mat, Transform3D(b, Vector3(p.x, y + h * 0.5, p.y)), vary(Color.WHITE, 0.1), cc)
			y += h
			k += 1
		# cap stone
		var cap := Basis(Vector3.UP, rng.randf_range(-0.1, 0.1)).scaled(Vector3(PILLAR + 0.08, 0.6, PILLAR + 0.08))
		var cc2 := custom
		cc2.a = 0.9
		batch.add(brick_mesh(), mat, Transform3D(cap, Vector3(p.x, top + 0.04, p.y)), vary(Color(1.08, 1.06, 1.04), 0.05), cc2)


func _build_bars(p0: Vector2, p1: Vector2, custom: Color) -> void:
	var iron := MaterialLib.metal("iron", Color(0.16, 0.15, 0.15), 0.55, 0.8)
	var bar := MeshKit.cylinder(0.018, 1.0, 8)
	var flat := MeshKit.plank(Vector3(1, 0.04, 0.022))
	var dir := (p1 - p0).normalized()
	var length := p0.distance_to(p1)
	var basis_dir := Basis(Vector3.UP, -atan2(dir.y, dir.x))
	var inset := PILLAR * 0.5
	var gate_from := 1.0 + 0.1
	var gate_to := 2.0 - 0.1
	var t := inset + 0.06
	while t < length - inset - 0.03:
		var gate := t > gate_from and t < gate_to
		if not gate:
			var c := p0 + dir * t
			var lean := Basis(Vector3.RIGHT, rng.randf_range(-0.02, 0.02))
			batch.add(bar, iron, Transform3D(lean.scaled(Vector3(1, WALL_H - 0.02, 1)), Vector3(c.x, WALL_H * 0.5 - 0.02, c.y)))
		t += 0.105
	for y in [0.1, 0.62, WALL_H - 0.12]:
		for seg in [[inset, gate_from], [gate_to, length - inset]]:
			var a: float = seg[0]
			var b: float = seg[1]
			var c := p0 + dir * ((a + b) * 0.5)
			batch.add(flat, iron, Transform3D(basis_dir.scaled(Vector3(b - a, 1, 1)), Vector3(c.x, y, c.y)))
	# the gate: a swung-open frame of bars hinged at gate_from
	var hinge := p0 + dir * gate_from
	var gate := Node3D.new()
	gate.name = "PrisonGate"
	add_child(gate)
	gate.position = Vector3(hinge.x, 0, hinge.y)
	gate.rotation.y = -atan2(dir.y, dir.x) + deg_to_rad(-38)
	var gw := gate_to - gate_from
	var gmm := MeshInstance3D.new()
	var st := Node3D.new()
	gate.add_child(st)
	var tt := 0.06
	while tt < gw:
		var m := MeshInstance3D.new()
		m.mesh = bar
		m.material_override = iron
		m.scale = Vector3(1, 1.15, 1)
		m.position = Vector3(tt, 0.6, 0)
		st.add_child(m)
		tt += 0.105
	for y in [0.08, 0.62, 1.16]:
		var m := MeshInstance3D.new()
		m.mesh = flat
		m.material_override = iron
		m.scale = Vector3(gw, 1, 1)
		m.position = Vector3(gw * 0.5, y, 0)
		st.add_child(m)
	gmm.queue_free()


func _build_door(center: Vector2, dir: Vector2, custom: Color) -> void:
	var frame_mat := MaterialLib.wood("door_frame", Color(0.4, 0.3, 0.23), true)
	var door_mat := MaterialLib.wood("door", Color(0.5, 0.38, 0.28))
	var iron := MaterialLib.metal("iron", Color(0.16, 0.15, 0.15), 0.55, 0.8)
	var basis_dir := Basis(Vector3.UP, -atan2(dir.y, dir.x))
	var nrm := Vector2(-dir.y, dir.x)
	# frame posts and lintel (part of the wall: they collapse with cutaway)
	for s in [-1, 1]:
		var pc: Vector2 = center + dir * (0.36 * s)
		var b := basis_dir * Basis.from_scale(Vector3(0.09, 1.08, WALL_T + 0.06))
		batch.add(_block_mesh, frame_mat, Transform3D(b, Vector3(pc.x, 0.5, pc.y)), Color.WHITE, Color(custom.r, custom.g, custom.b, 0.0))
	var lb := basis_dir * Basis.from_scale(Vector3(0.92, 0.12, WALL_T + 0.08))
	batch.add(_block_mesh, frame_mat, Transform3D(lb, Vector3(center.x, 1.07, center.y)), Color.WHITE, Color(custom.r, custom.g, custom.b, 0.0))
	# door leaf swung open into the room
	var hinge := center - dir * 0.32 + nrm * (-WALL_T * 0.5)
	var door := Node3D.new()
	door.name = "Door"
	add_child(door)
	door.position = Vector3(hinge.x, 0, hinge.y)
	door.rotation.y = -atan2(dir.y, dir.x) - deg_to_rad(105)
	var plank := MeshKit.bevel_box(Vector3(0.155, 0.98, 0.05), 0.012, 0.005, 77)
	for i in 4:
		var m := MeshInstance3D.new()
		m.mesh = plank
		m.material_override = door_mat
		m.position = Vector3(0.08 + i * 0.16, 0.5, 0)
		m.rotation.z = rng.randf_range(-0.01, 0.01)
		door.add_child(m)
	for y in [0.2, 0.8]:
		var band := MeshInstance3D.new()
		band.mesh = MeshKit.plank(Vector3(0.66, 0.05, 0.065))
		band.material_override = iron
		band.position = Vector3(0.32, y, 0)
		door.add_child(band)
	var ring := MeshInstance3D.new()
	ring.mesh = MeshKit.torus(0.03, 0.045)
	ring.material_override = iron
	ring.rotation.x = PI * 0.5
	ring.position = Vector3(0.55, 0.5, 0.045)
	door.add_child(ring)


# ---------------------------------------------------------------- stairs

func _build_stairs() -> void:
	var r: Rect2 = room_bounds["stairs"]
	var mat := MaterialLib.stone("steps", Color(0.58, 0.55, 0.51), false, false, 1.4, 0.6)
	for k in 6:
		var x1 := -STEP_RUN * k
		var x0 := x1 - STEP_RUN
		var top := (k + 1) * STEP_RISE
		var z := r.position.y + 0.02
		while z < r.end.y - 0.05:
			var L := rng.randf_range(0.6, 1.1)
			var z1 := minf(z + L, r.end.y - 0.02)
			if r.end.y - 0.02 - z1 < 0.3:
				z1 = r.end.y - 0.02
			var b := Basis(Vector3.UP, rng.randf_range(-0.015, 0.015)).scaled(Vector3(STEP_RUN + 0.02, (top + 0.06) / (ROW_H - 0.016), z1 - z - 0.012))
			batch.add(brick_mesh(), mat, Transform3D(b, Vector3((x0 + x1) * 0.5, (top - 0.06) * 0.5, (z + z1) * 0.5)), vary(Color.WHITE, 0.12))
			z = z1
	# landing slab at the top, where the stairs vanish into the dark
	var land := Basis.from_scale(Vector3(0.9, 0.2 / (ROW_H - 0.016), r.size.y))
	batch.add(brick_mesh(), mat, Transform3D(land, Vector3(-3.4, 6 * STEP_RISE - 0.1, r.get_center().y)), vary(Color.WHITE, 0.05))
	anchors["stairs_top"] = Vector3(-2.75, 6 * STEP_RISE, 4.0)
