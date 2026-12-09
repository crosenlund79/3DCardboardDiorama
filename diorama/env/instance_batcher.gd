class_name InstanceBatcher
extends RefCounted
## Collects many small pieces (bricks, tiles, planks) and emits one
## MultiMeshInstance3D per (mesh, material) pair: thousands of individually
## varied stones for a handful of draw calls.

var _batches := {}


func add(mesh: Mesh, material: Material, xform: Transform3D, color := Color.WHITE,
		custom := Color(-100, 0, 0, 0)) -> void:
	var key := "%d_%d" % [mesh.get_instance_id(), material.get_instance_id()]
	if not _batches.has(key):
		_batches[key] = {"mesh": mesh, "mat": material, "x": [], "c": [], "d": []}
	var b: Dictionary = _batches[key]
	b.x.append(xform)
	b.c.append(color)
	b.d.append(custom)


func count() -> int:
	var n := 0
	for b in _batches.values():
		n += b.x.size()
	return n


func build(parent: Node3D, name_prefix := "Batch", cast_shadows := true) -> void:
	var i := 0
	for b in _batches.values():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = b.mesh
		mm.instance_count = b.x.size()
		for k in b.x.size():
			mm.set_instance_transform(k, b.x[k])
			mm.set_instance_color(k, b.c[k])
			mm.set_instance_custom_data(k, b.d[k])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "%s_%d" % [name_prefix, i]
		mmi.multimesh = mm
		mmi.material_override = b.mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mmi)
		i += 1
	_batches.clear()
