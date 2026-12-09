class_name CaptureRunner
extends Node
## Automated screenshot + performance capture, used to produce the delivery
## images.  Run:  godot --path . -- --capture=shots --res=2560x1440
## Optional: --only=name1,name2 to render a subset, --quick to skip the
## post-off comparisons and timing (fast iteration), --perf to only time
## the selected views (no images).

var main: Node
var dir := ""
var only: PackedStringArray = []
var stats := {}
var quick := false
var perf_only := false


func run(m: Node, out_dir: String) -> void:
	main = m
	dir = out_dir
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7).split(",")
		if a == "--quick":
			quick = true
		if a == "--perf":
			perf_only = true
	DirAccess.make_dir_recursive_absolute(dir)
	main.ui.root.visible = false
	await _frames(30)
	var shots := [
		["tactical", "tactical", {}],
		["cinematic", "cinematic", {}],
		["closeup", "closeup", {}],
		["angle_northwest", "", {"target": Vector3(8.5, 0.2, 2.0), "yaw": 215.0, "pitch": 38.0, "distance": 9.5}],
		["angle_ritual_low", "", {"target": Vector3(13.4, 0.3, 3.2), "yaw": 168.0, "pitch": 22.0, "distance": 5.2}],
		["angle_storage", "", {"target": Vector3(7.9, 0.3, 0.6), "yaw": -10.0, "pitch": 44.0, "distance": 4.2}],
		["angle_prison", "", {"target": Vector3(3.2, 0.3, 1.6), "yaw": 12.0, "pitch": 30.0, "distance": 4.4}],
		["angle_stairs", "", {"target": Vector3(-1.2, 0.6, 4.0), "yaw": -60.0, "pitch": 34.0, "distance": 4.6}],
		["overview", "", {"target": Vector3(7.0, 0.0, 3.6), "yaw": 0.0, "pitch": 70.0, "distance": 21.0}],
		["overview_ortho", "", {"target": Vector3(7.0, 0.0, 3.6), "yaw": 0.0, "pitch": 70.0, "distance": 21.0, "ortho": true}],
	]
	for s in shots:
		if not _want(s[0]):
			continue
		_set_view(s[1], s[2])
		await _frames(18)
		if perf_only:
			stats[s[0]] = await _measure(10)
			continue
		await _save(s[0] + "_post")
		if quick:
			continue
		if s[0] in ["tactical", "cinematic", "closeup", "angle_ritual_low"]:
			var snap: Dictionary = main.post.snapshot()
			main.post.all_post_off()
			await _frames(10)
			await _save(s[0] + "_raw")
			main.post.restore(snap)
			await _frames(6)
		if s[0] in ["tactical", "cinematic", "closeup"]:
			stats[s[0]] = await _measure(20)
	if _want("ui"):
		_set_view("cinematic", {})
		main.ui.root.visible = true
		await _frames(18)
		await _save("ui_overview")
		main.ui.root.visible = false
	if _want("anim"):
		await _animation_shots()
	if not stats.is_empty():
		stats["scene"] = _scene_stats()
		var f := FileAccess.open(dir.path_join("perf.json"), FileAccess.WRITE)
		f.store_string(JSON.stringify(stats, "  "))
	get_tree().quit()


func _want(name: String) -> bool:
	return only.is_empty() or name in only


func _set_view(preset: String, o: Dictionary) -> void:
	var rig: TabletopCamera = main.rig
	if preset != "":
		rig.apply_preset(preset, true)
	if o.has("target"):
		rig.target = o.target
		rig.yaw = deg_to_rad(o.yaw)
		rig.pitch = deg_to_rad(o.pitch)
		rig.distance = o.distance
	rig.set_orthographic(o.get("ortho", false))
	rig._snap()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(dir.path_join(name + ".png"))
	print("saved ", name)


func _measure(n: int) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	for i in n:
		await RenderingServer.frame_post_draw
	var ms := (Time.get_ticks_usec() - t0) / 1000.0 / n
	return {
		"avg_frame_ms_software_renderer": snappedf(ms, 0.1),
		"draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"objects": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		"primitives": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		"draw_calls_main_pass": get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		"draw_calls_shadow_passes": get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		"primitives_main_pass": get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
	}


func _scene_stats() -> Dictionary:
	var instances := 0
	var mmi := 0
	var lights := 0
	var shadowed := 0
	var stack: Array[Node] = [main]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MultiMeshInstance3D:
			mmi += 1
			instances += (n as MultiMeshInstance3D).multimesh.instance_count
		if n is Light3D:
			lights += 1
			if (n as Light3D).shadow_enabled:
				shadowed += 1
		stack.append_array(n.get_children())
	return {"multimesh_nodes": mmi, "instanced_pieces": instances, "lights": lights, "shadowed_lights": shadowed,
		"video_memory_mb": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, 0.1),
		"adapter": RenderingServer.get_video_adapter_name()}


func _animation_shots() -> void:
	var rig: TabletopCamera = main.rig
	var by_id := {}
	for f in main.figures:
		by_id[f.get_meta("id")] = f
	_set_view("", {"target": Vector3(11.2, 0.4, 4.4), "yaw": -24.0, "pitch": 27.0, "distance": 5.6})
	await _frames(10)
	# melee lunge: knight -> ratman, captured at impact
	var knight: Standee = by_id.knight
	var rat: Standee = by_id.ratman
	main.select(knight)
	knight.position = main.cell_pos(Vector2i(11, 4))
	knight.cell = Vector2i(11, 4)
	await _frames(8)
	knight.melee(rat, rig.camera)
	await get_tree().create_timer(0.36).timeout
	await _save("anim_melee_lunge")
	await get_tree().create_timer(1.2).timeout
	# ranged: wizard bolt in flight
	var wiz: Standee = by_id.wizard
	var und: Standee = by_id.undead
	main.select(wiz)
	main.do_ranged.call_deferred()
	main.target_override = und
	await get_tree().create_timer(0.95).timeout
	await _save("anim_magic_bolt")
	await get_tree().create_timer(1.4).timeout
	main.target_override = null
	# hit reaction mid-wobble
	main.select(rat)
	main.do_hit()
	await get_tree().create_timer(0.09).timeout
	await _save("anim_hit_reaction")
	await get_tree().create_timer(1.0).timeout
	# defeat: ratman tipping over, then lying on the floor
	main.select(knight)
	rat.set_meta("lethal_next", true)
	knight.melee(rat, rig.camera)
	await get_tree().create_timer(0.75).timeout
	await _save("anim_tipping_over")
	await get_tree().create_timer(1.6).timeout
	await _save("anim_defeated")
	# movement hop along a path
	var rogue: Standee = by_id.rogue
	main.select(rogue)
	main.move_selected_to(Vector2i(10, 6))
	await get_tree().create_timer(0.62).timeout
	await _save("anim_move_hop")
	await get_tree().create_timer(1.6).timeout
	# turn: mid-spin showing the card edge
	main.select(knight)
	knight.turn_around()
	await get_tree().create_timer(0.1).timeout
	await _save("anim_turning")
	await get_tree().create_timer(0.8).timeout
	await _save("anim_turned_back_print")
