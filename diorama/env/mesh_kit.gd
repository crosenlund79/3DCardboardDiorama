class_name MeshKit
extends RefCounted
## Procedural mesh helpers for hand-made-looking miniature pieces.
##
## Every mesh carries vertex colour alpha = "edge factor" (1 on bevels and
## corners, 0 on flat faces).  The miniature shader uses it to fake the
## dry-brushed highlights a model painter adds to the edges of a terrain
## piece.  Wobble offsets each corner a little so no two bricks are perfect.


static func bevel_box(size: Vector3, bevel: float, wobble: float = 0.0, seed: int = 0) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var h := size * 0.5
	var r := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.9)
	# per-corner offset so that the three vertices of a corner move together
	var offs := {}
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			for sz in [-1, 1]:
				offs[Vector3i(sx, sy, sz)] = Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1) * 0.6,
						rng.randf_range(-1, 1)) * wobble
	var P := func(sx: int, sy: int, sz: int, axis: int) -> Vector3:
		var v := Vector3(sx * (h.x - r), sy * (h.y - r), sz * (h.z - r))
		if axis == 0:
			v.x = sx * h.x
		elif axis == 1:
			v.y = sy * h.y
		else:
			v.z = sz * h.z
		return v + offs[Vector3i(sx, sy, sz)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces: Array = []
	# main faces
	for s in [-1, 1]:
		faces.append([[P.call(s, -1, -1, 0), P.call(s, 1, -1, 0), P.call(s, 1, 1, 0), P.call(s, -1, 1, 0)], Vector3(s, 0, 0), 0.0])
		faces.append([[P.call(-1, s, -1, 1), P.call(1, s, -1, 1), P.call(1, s, 1, 1), P.call(-1, s, 1, 1)], Vector3(0, s, 0), 0.0])
		faces.append([[P.call(-1, -1, s, 2), P.call(1, -1, s, 2), P.call(1, 1, s, 2), P.call(-1, 1, s, 2)], Vector3(0, 0, s), 0.0])
	# edge bevels
	for a in [-1, 1]:
		for b in [-1, 1]:
			# edges along z (between x and y faces)
			faces.append([[P.call(a, b, -1, 0), P.call(a, b, 1, 0), P.call(a, b, 1, 1), P.call(a, b, -1, 1)], Vector3(a, b, 0), 1.0])
			# edges along x (between y and z faces)
			faces.append([[P.call(-1, a, b, 1), P.call(1, a, b, 1), P.call(1, a, b, 2), P.call(-1, a, b, 2)], Vector3(0, a, b), 1.0])
			# edges along y (between x and z faces)
			faces.append([[P.call(a, -1, b, 0), P.call(a, 1, b, 0), P.call(a, 1, b, 2), P.call(a, -1, b, 2)], Vector3(a, 0, b), 1.0])
	# corners
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			for sz in [-1, 1]:
				faces.append([[P.call(sx, sy, sz, 0), P.call(sx, sy, sz, 1), P.call(sx, sy, sz, 2)], Vector3(sx, sy, sz), 1.0])
	for f in faces:
		_add_poly(st, f[0], f[1], f[2])
	return st.commit()


static func _add_poly(st: SurfaceTool, pts: Array, hint: Vector3, edge: float) -> void:
	# fan triangulation, oriented so the normal agrees with the outward hint
	var n: Vector3 = (pts[1] - pts[0]).cross(pts[2] - pts[0])
	if pts.size() > 3:
		n += (pts[2] - pts[0]).cross(pts[3] - pts[0])
	var flip: bool = n.dot(hint) < 0.0
	n = n.normalized() * (-1.0 if flip else 1.0)
	var col := Color(1, 1, 1, edge)
	for i in range(1, pts.size() - 1):
		var tri := [pts[0], pts[i], pts[i + 1]]
		if not flip:
			tri = [pts[0], pts[i + 1], pts[i]]
		for v in tri:
			st.set_normal(n)
			st.set_color(col)
			st.add_vertex(v)


## Surface of revolution. profile: Vector2(radius, height) from bottom to top.
## edge_rows: indices of profile points that should receive the edge highlight.
static func lathe(profile: PackedVector2Array, segments: int = 24, wobble: float = 0.0, seed: int = 0,
		cap_bottom: bool = true, cap_top: bool = true, edge_rows: Array = []) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var phase := rng.randf() * TAU
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array = []
	for i in profile.size():
		var row: Array = []
		for s in segments + 1:
			var a := float(s) / segments * TAU
			var rr := profile[i].x * (1.0 + wobble * sin(a * 3.0 + phase + i * 0.7) * 0.5
					+ wobble * 0.5 * sin(a * 5.0 + phase * 2.0))
			row.append(Vector3(cos(a) * rr, profile[i].y, sin(a) * rr))
		rows.append(row)
	# total length along profile for v coords
	var lens: Array = [0.0]
	for i in range(1, profile.size()):
		lens.append(lens[i - 1] + profile[i].distance_to(profile[i - 1]))
	var total: float = maxf(0.0001, lens[-1])
	for i in profile.size() - 1:
		var e0 := 1.0 if edge_rows.has(i) else 0.0
		var e1 := 1.0 if edge_rows.has(i + 1) else 0.0
		for s in segments:
			var a0: Vector3 = rows[i][s]
			var a1: Vector3 = rows[i][s + 1]
			var b0: Vector3 = rows[i + 1][s]
			var b1: Vector3 = rows[i + 1][s + 1]
			var u0 := float(s) / segments
			var u1 := float(s + 1) / segments
			var v0: float = lens[i] / total
			var v1: float = lens[i + 1] / total
			var dr := profile[i + 1] - profile[i]
			var ang0 := float(s) / segments * TAU
			var ang1 := float(s + 1) / segments * TAU
			var n0 := Vector3(cos(ang0) * dr.y, -dr.x, sin(ang0) * dr.y).normalized()
			var n1 := Vector3(cos(ang1) * dr.y, -dr.x, sin(ang1) * dr.y).normalized()
			_v(st, a0, n0, Vector2(u0, v0), e0)
			_v(st, b1, n1, Vector2(u1, v1), e1)
			_v(st, a1, n1, Vector2(u1, v0), e0)
			_v(st, a0, n0, Vector2(u0, v0), e0)
			_v(st, b0, n0, Vector2(u0, v1), e1)
			_v(st, b1, n1, Vector2(u1, v1), e1)
	if cap_bottom and profile[0].x > 0.0:
		_cap(st, rows[0], profile[0].y, Vector3.DOWN)
	if cap_top and profile[-1].x > 0.0:
		_cap(st, rows[-1], profile[-1].y, Vector3.UP)
	st.index()
	return st.commit()


static func _v(st: SurfaceTool, p: Vector3, n: Vector3, uv: Vector2, edge: float) -> void:
	st.set_normal(n)
	st.set_uv(uv)
	st.set_color(Color(1, 1, 1, edge))
	st.add_vertex(p)


static func _cap(st: SurfaceTool, ring: Array, y: float, n: Vector3) -> void:
	var c := Vector3(0, y, 0)
	for s in ring.size() - 1:
		var a: Vector3 = ring[s]
		var b: Vector3 = ring[s + 1]
		var tri := [c, a, b] if n.y < 0 else [c, b, a]
		for v in tri:
			_v(st, v, n, Vector2(v.x, v.z) * 0.5 + Vector2(0.5, 0.5), 0.0)


static var _rock_pool: Array[Mesh] = []


## One of a small pool of pre-built rocks (keeps draw calls low).
static func pooled_rock(seed: int) -> Mesh:
	if _rock_pool.is_empty():
		for i in 8:
			_rock_pool.append(rock(1.0, 1000 + i * 17, 0.7))
	return _rock_pool[absi(seed) % _rock_pool.size()]


## Irregular rock / rubble: a subdivided octahedron pushed by noise, flat shaded.
static func rock(radius: float, seed: int, squash: float = 0.7) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.frequency = 1.6
	var base := [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]
	var tris := [[0, 2, 4], [0, 4, 3], [0, 3, 5], [0, 5, 2], [1, 4, 2], [1, 3, 4], [1, 5, 3], [1, 2, 5]]
	var faces: Array = []
	for t in tris:
		faces.append([base[t[0]], base[t[1]], base[t[2]]])
	for _i in 2:
		var nf: Array = []
		for f in faces:
			var a: Vector3 = f[0]
			var b: Vector3 = f[1]
			var c: Vector3 = f[2]
			var ab := ((a + b) * 0.5).normalized()
			var bc := ((b + c) * 0.5).normalized()
			var ca := ((c + a) * 0.5).normalized()
			nf.append_array([[a, ab, ca], [ab, b, bc], [ca, bc, c], [ab, bc, ca]])
		faces = nf
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var disp := func(v: Vector3) -> Vector3:
		var d := 1.0 + noise.get_noise_3dv(v * 1.3) * 0.35
		var p := v * d * radius
		p.y *= squash
		return p
	for f in faces:
		var a: Vector3 = disp.call(f[0])
		var b: Vector3 = disp.call(f[1])
		var c: Vector3 = disp.call(f[2])
		var n := (b - a).cross(c - a).normalized()
		if n.dot(a + b + c) < 0:
			var tmp := b
			b = c
			c = tmp
			n = -n
		for v in [a, b, c]:
			st.set_normal(n)
			st.set_color(Color(1, 1, 1, 0.5))
			st.add_vertex(v)
	return st.commit()


## Thin box helper (no bevel) with UVs, for planks, books, shelves.
static func plank(size: Vector3) -> ArrayMesh:
	var bm := BoxMesh.new()
	bm.size = size
	return _with_vertex_alpha(bm, 0.0)


static func _with_vertex_alpha(m: PrimitiveMesh, a: float) -> ArrayMesh:
	var arr := m.get_mesh_arrays()
	var n: int = arr[Mesh.ARRAY_VERTEX].size()
	var cols := PackedColorArray()
	cols.resize(n)
	cols.fill(Color(1, 1, 1, a))
	arr[Mesh.ARRAY_COLOR] = cols
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


static func cylinder(radius: float, height: float, segments: int = 12) -> ArrayMesh:
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = segments
	cm.rings = 1
	return _with_vertex_alpha(cm, 0.0)


static func torus(inner: float, outer: float, rings: int = 16, ring_segments: int = 8) -> ArrayMesh:
	var tm := TorusMesh.new()
	tm.inner_radius = inner
	tm.outer_radius = outer
	tm.rings = rings
	tm.ring_segments = ring_segments
	return _with_vertex_alpha(tm, 0.6)
