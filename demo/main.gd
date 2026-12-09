extends Node3D
## Visual pilot entry point: assembles the diorama, the standees, the camera,
## the lighting / post stack and the demo UI, and wires the controls.
##
## Command line (after `--`):
##   --capture=<dir>   render the screenshot set + perf stats, then quit
##   --res=WxH         capture resolution (window size)

const FONT_UI := preload("res://art/fonts/BarlowCondensed-Medium.ttf")
const FONT_TITLE := preload("res://art/fonts/IMFellEnglishSC.ttf")

const CAST := [
	{"id": "knight", "name": "Sir Aldric", "title": "Knight of the Ember Gate", "team": "hero", "ranged": false, "cell": Vector2i(9, 3)},
	{"id": "ranger", "name": "Wren Ashvale", "title": "Warden of the Greywood", "team": "hero", "ranged": true, "cell": Vector2i(7, 4)},
	{"id": "wizard", "name": "Orrin Vael", "title": "Archivist of the Hollow Tower", "team": "hero", "ranged": true, "cell": Vector2i(8, 3)},
	{"id": "rogue", "name": "Nyx Calloway", "title": "Knife of the Lantern Guild", "team": "hero", "ranged": false, "cell": Vector2i(10, 4)},
	{"id": "ratman", "name": "Skrit Gnawtooth", "title": "Ratman Warrior", "team": "monster", "ranged": false, "cell": Vector2i(12, 4)},
	{"id": "undead", "name": "The Hollow Sentinel", "title": "Undead Warden", "team": "monster", "ranged": false, "cell": Vector2i(13, 5)},
]
const HERO_BASE := Color(0.2, 0.36, 0.4)
const MONSTER_BASE := Color(0.5, 0.17, 0.12)

var rig: TabletopCamera
var post: PostStack
var dungeon: DungeonBuilder
var ui: DemoUI
var figures: Array[Standee] = []
var selected: Standee
var target_override: Standee
var path_markers: Node3D
var capture_dir := ""
var showcase_running := false
var face_camera_follow := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--capture="):
			capture_dir = a.substr(10)
		elif a.begins_with("--res="):
			var p := a.substr(6).split("x")
			get_window().size = Vector2i(int(p[0]), int(p[1]))
	RenderingServer.set_default_clear_color(Color(0.012, 0.012, 0.018))
	dungeon = DungeonBuilder.new()
	dungeon.name = "Diorama"
	add_child(dungeon)
	dungeon.build()
	rig = TabletopCamera.new()
	rig.name = "CameraRig"
	add_child(rig)
	post = PostStack.new()
	post.name = "PostStack"
	add_child(post)
	post.setup(self, rig, self)
	path_markers = Node3D.new()
	add_child(path_markers)
	_spawn_cast()
	ui = DemoUI.new()
	ui.name = "DemoUI"
	add_child(ui)
	ui.setup(self)
	rig.apply_preset("cinematic", true)
	select(figures[0])
	if capture_dir != "":
		var cap := CaptureRunner.new()
		add_child(cap)
		cap.run(self, capture_dir)


# ------------------------------------------------------------------ setup

func cell_height(c: Vector2i) -> float:
	return dungeon.floor_height(c.x + 0.25) if dungeon.cells.get(c, "") == "stairs" else 0.0


func cell_pos(c: Vector2i) -> Vector3:
	if dungeon.cells.get(c, "") == "stairs":
		return Vector3(c.x + 0.25, cell_height(c), c.y + 0.5)
	return Vector3(c.x + 0.5, 0.0, c.y + 0.5)


func _spawn_cast() -> void:
	for d in CAST:
		var s := Standee.new()
		s.name = d.name
		s.front_texture = load("res://art/characters/%s_front.png" % d.id)
		s.back_texture = load("res://art/characters/%s_back.png" % d.id)
		s.display_name = d.name
		s.subtitle = d.title
		s.team = d.team
		s.ranged = d.ranged
		s.base_color = HERO_BASE if d.team == "hero" else MONSTER_BASE
		s.set_meta("id", d.id)
		s.art_faces_right = d.team == "hero"
		s.cell = d.cell
		add_child(s)
		s.position = cell_pos(d.cell)
		s.impact.connect(_on_impact)
		figures.append(s)
	face_camera_all(true)


func portrait(id: String) -> Texture2D:
	return load("res://art/characters/%s_portrait.png" % id)


# ------------------------------------------------------------------ selection

func select(s: Standee) -> void:
	if selected:
		selected.selected = false
	selected = s
	if s:
		s.selected = true
	if ui:
		ui.refresh_selection()


func cycle_selection(step: int) -> void:
	var i := figures.find(selected)
	select(figures[(i + step + figures.size()) % figures.size()])


func current_target() -> Standee:
	if target_override and target_override != selected and not target_override.defeated:
		return target_override
	if selected == null:
		return null
	var best: Standee = null
	var bd := 1e9
	for f in figures:
		if f == selected or f.defeated:
			continue
		var pen := 0.0 if f.team != selected.team else 100.0
		var d := f.global_position.distance_to(selected.global_position) + pen
		if d < bd:
			bd = d
			best = f
	return best


func _pick(mouse: Vector2) -> Standee:
	var cam := rig.camera
	var from := cam.project_ray_origin(mouse)
	var dir := cam.project_ray_normal(mouse)
	var best: Standee = null
	var bd := 1e9
	for f in figures:
		var hit = f.pick_aabb().intersects_ray(from, dir)
		if hit != null:
			var d: float = (hit as Vector3).distance_to(from)
			if d < bd:
				bd = d
				best = f
	return best


func _floor_cell(mouse: Vector2) -> Variant:
	var cam := rig.camera
	var from := cam.project_ray_origin(mouse)
	var dir := cam.project_ray_normal(mouse)
	if absf(dir.y) < 0.0001:
		return null
	var t := -from.y / dir.y
	if t < 0:
		return null
	var p := from + dir * t
	return Vector2i(int(floor(p.x)), int(floor(p.z)))


# ------------------------------------------------------------------ movement

func _blocked_step(a: Vector2i, b: Vector2i) -> bool:
	var ra: String = dungeon.cells.get(a, "")
	var rb: String = dungeon.cells.get(b, "")
	if ra == "" or rb == "":
		return true
	if ra == rb:
		return false
	var key := ""
	if a.x == b.x:
		key = "h_%d_%d" % [a.x, maxi(a.y, b.y)]
	else:
		key = "v_%d_%d" % [maxi(a.x, b.x), a.y]
	return not (dungeon.openings.get(key, "") in ["open", "door", "lintel"])


func find_path(from: Vector2i, to: Vector2i, mover: Standee) -> Array[Vector2i]:
	# BFS respecting walls between rooms and other figures
	var occupied := {}
	for f in figures:
		if f != mover and not f.defeated:
			occupied[f.cell] = true
	if occupied.has(to) or not dungeon.cells.has(to):
		return []
	var prev := {from: from}
	var q: Array[Vector2i] = [from]
	while not q.is_empty():
		var c: Vector2i = q.pop_front()
		if c == to:
			break
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if prev.has(n) or occupied.has(n) or not dungeon.cells.has(n) or _blocked_step(c, n):
				continue
			prev[n] = c
			q.append(n)
	if not prev.has(to):
		return []
	var path: Array[Vector2i] = []
	var c := to
	while c != from:
		path.push_front(c)
		c = prev[c]
	return path


func move_selected_to(cell: Vector2i) -> void:
	if selected == null or selected.busy or selected.defeated:
		return
	var path := find_path(selected.cell, cell, selected)
	if path.is_empty() or path.size() > 12:
		return
	var pts: Array = []
	for c in path:
		pts.append(cell_pos(c))
	_show_path(pts)
	var who := selected
	who.cell = cell
	await who.move_path(pts, rig.camera)
	_clear_path()


func step_selected(screen_dir: Vector2) -> void:
	if selected == null:
		return
	var yaw := rig.yaw
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var w := right * screen_dir.x + fwd * -screen_dir.y
	var d := Vector2i(int(round(w.x)), int(round(w.z))) if absf(w.x) > absf(w.z) * 0.99 else Vector2i(0, int(signf(w.z)))
	if absf(w.x) > absf(w.z):
		d = Vector2i(int(signf(w.x)), 0)
	else:
		d = Vector2i(0, int(signf(w.z)))
	move_selected_to(selected.cell + d)


func _show_path(pts: Array) -> void:
	_clear_path()
	var m := MaterialLib.emissive("path_dot", Color(0.95, 0.9, 0.78), 0.9)
	for i in pts.size():
		var dot := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.045 if i < pts.size() - 1 else 0.07
		cm.bottom_radius = cm.top_radius
		cm.height = 0.008
		dot.mesh = cm
		dot.material_override = m
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		path_markers.add_child(dot)
		dot.global_position = (pts[i] as Vector3) + Vector3(0, 0.01, 0)


func _clear_path() -> void:
	for c in path_markers.get_children():
		c.queue_free()


# ------------------------------------------------------------------ actions

func do_melee() -> void:
	var t := current_target()
	if selected and t:
		await selected.melee(t, rig.camera)


func do_ranged() -> void:
	var t := current_target()
	if selected and t:
		await selected.ranged_attack(t, rig.camera, _launch)


func _launch(shooter: Standee, target: Standee) -> void:
	var magic: bool = shooter.get_meta("id") == "wizard"
	var from := shooter.chest_point() + Vector3(0, 0.1, 0)
	await FxKit.projectile(self, from, target.chest_point(), magic)
	_resolve_hit(shooter, target, magic)


func _on_impact(attacker: Standee, target: Standee) -> void:
	var p := target.chest_point().lerp(attacker.chest_point(), 0.35)
	FxKit.sparks(self, p)
	_resolve_hit(attacker, target, false)


func _resolve_hit(attacker: Standee, target: Standee, magic: bool) -> void:
	var dir := target.global_position - attacker.global_position
	dir.y = 0
	var lethal: bool = target.has_meta("lethal_next") and bool(target.get_meta("lethal_next"))
	target.set_meta("lethal_next", false)
	var dmg := randi_range(2, 5) if not lethal else 9
	FxKit.damage_number(self, target.top_point() + Vector3(0, 0.12, 0), "-%d" % dmg, FONT_TITLE,
			Color(0.75, 1.0, 0.95) if magic else Color(1.0, 0.82, 0.62))
	if lethal:
		await target.tip_over(dir.normalized())
		FxKit.dust(self, target.global_position + dir.normalized() * 0.6, 20, 1.2)
	else:
		target.take_hit(dir.normalized())
		FxKit.dust(self, target.global_position, 6, 0.6)


func do_hit() -> void:
	if selected == null or selected.defeated:
		return
	var from := -rig.camera.global_transform.basis.z
	from.y = 0
	FxKit.sparks(self, selected.chest_point())
	FxKit.damage_number(self, selected.top_point() + Vector3(0, 0.12, 0), "-%d" % randi_range(1, 4), FONT_TITLE)
	selected.take_hit(from.normalized())


func do_defeat_toggle() -> void:
	if selected == null or selected.busy:
		return
	if selected.defeated:
		await selected.stand_up()
	else:
		var from := -rig.camera.global_transform.basis.z
		from.y = 0
		await selected.tip_over(from.normalized())
		FxKit.dust(self, selected.global_position + from.normalized() * 0.6, 20, 1.2)


func do_turn() -> void:
	if selected and not selected.busy and not selected.defeated:
		selected.busy = true
		await selected.turn_around()
		selected.busy = false


func face_camera_all(instant := false) -> void:
	for f in figures:
		if f.defeated or f.busy:
			continue
		var to := rig.camera.global_position - f.global_position if rig and rig.camera else Vector3(0, 0, 1)
		to.y = 0
		var yaw := Standee.yaw_facing(to.normalized()) if to.length() > 0.01 else 0.0
		if instant:
			f.rotation.y = yaw
		else:
			f.spin_to(yaw)


func reset_scene() -> void:
	for i in figures.size():
		var f := figures[i]
		var d: Dictionary = CAST[i]
		if f.defeated:
			f.stand_up()
		f.cell = d.cell
		var tw := f.create_tween()
		tw.tween_property(f, "position", cell_pos(d.cell), 0.5).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.7).timeout
	face_camera_all()


## A short scripted skirmish that strings every animation together.
func play_showcase() -> void:
	if showcase_running:
		return
	showcase_running = true
	await reset_scene()
	var by_id := {}
	for f in figures:
		by_id[f.get_meta("id")] = f
	var knight: Standee = by_id.knight
	var ranger: Standee = by_id.ranger
	var wizard: Standee = by_id.wizard
	var rogue: Standee = by_id.rogue
	var rat: Standee = by_id.ratman
	var und: Standee = by_id.undead
	select(knight)
	await move_selected_to(Vector2i(11, 4))
	await knight.melee(rat, rig.camera)
	await get_tree().create_timer(0.3).timeout
	select(rat)
	await rat.melee(knight, rig.camera)
	select(ranger)
	rat.set_meta("lethal_next", true)
	await ranger.ranged_attack(rat, rig.camera, _launch)
	await get_tree().create_timer(0.6).timeout
	select(und)
	await move_selected_to(Vector2i(12, 3))
	select(wizard)
	await wizard.ranged_attack(und, rig.camera, _launch)
	select(rogue)
	await move_selected_to(Vector2i(11, 3))
	und.set_meta("lethal_next", true)
	await rogue.melee(und, rig.camera)
	await get_tree().create_timer(0.8).timeout
	select(knight)
	await knight.turn_around()
	showcase_running = false


# ------------------------------------------------------------------ input

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var f := _pick(event.position)
		if f:
			if event.shift_pressed or event.ctrl_pressed:
				target_override = f
				ui.refresh_selection()
			else:
				select(f)
			return
		var c = _floor_cell(event.position)
		if c != null:
			move_selected_to(c)
	elif event is InputEventMouseMotion:
		var h := _pick(event.position)
		for f in figures:
			f.hovered = f == h
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				rig.apply_preset("tactical")
			KEY_2:
				rig.apply_preset("cinematic")
			KEY_3:
				rig.apply_preset("closeup")
			KEY_TAB:
				cycle_selection(-1 if event.shift_pressed else 1)
			KEY_H:
				ui.toggle_hidden()
			KEY_U:
				rig.cutaway_enabled = not rig.cutaway_enabled
				ui.refresh_selection()
			KEY_I:
				step_selected(Vector2(0, -1))
			KEY_K:
				step_selected(Vector2(0, 1))
			KEY_J:
				step_selected(Vector2(-1, 0))
			KEY_L:
				step_selected(Vector2(1, 0))
			KEY_T:
				do_turn()
			KEY_V:
				do_melee()
			KEY_B:
				do_ranged()
			KEY_N:
				do_hit()
			KEY_G:
				do_defeat_toggle()
			KEY_C:
				face_camera_all()
			KEY_O:
				Standee.idle_enabled = not Standee.idle_enabled
				ui.refresh_selection()
			KEY_SPACE:
				play_showcase()
			KEY_BACKSPACE:
				reset_scene()
			KEY_ESCAPE:
				get_tree().quit()
