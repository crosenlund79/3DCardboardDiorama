class_name TabletopCamera
extends Node3D
## Orbiting "player leaning over the table" camera.
##
## Keyboard (no mouse capture needed):
##   Q / E  rotate      R / F  tilt (viewing angle)     W A S D / arrows  pan
##   Z / X or - / =  zoom      P  perspective / orthographic
## Mouse: right-drag orbit, middle-drag (or shift+right) pan, wheel zoom.
## Movement is critically damped so every change glides into place.

signal preset_applied(name: String)

@export var target := Vector3(8.0, 0.0, 3.5)
@export var yaw := deg_to_rad(-20.0)
@export var pitch := deg_to_rad(48.0)
@export var distance := 9.0
@export var fov := 34.0
@export var min_distance := 1.4
@export var max_distance := 28.0
@export var min_pitch := deg_to_rad(12.0)
@export var max_pitch := deg_to_rad(86.0)
@export var bounds := AABB(Vector3(-4, -1, -2), Vector3(22, 3, 11))
@export var smoothing := 7.0

var camera: Camera3D
var attributes: CameraAttributesPractical
var orthographic := false
var dof_enabled := true
var dof_strength := 1.0
var cutaway_enabled := true
var input_enabled := true

var _cur := {}
var _drag_orbit := false
var _drag_pan := false

var presets := {
	"tactical": {"target": Vector3(9.6, 0.0, 3.8), "yaw": deg_to_rad(0.0), "pitch": deg_to_rad(64.0), "distance": 13.5, "ortho": false},
	"cinematic": {"target": Vector3(10.9, 0.3, 4.3), "yaw": deg_to_rad(-25.0), "pitch": deg_to_rad(29.0), "distance": 7.0, "ortho": false},
	"closeup": {"target": Vector3(13.1, 0.45, 4.9), "yaw": deg_to_rad(-74.0), "pitch": deg_to_rad(15.0), "distance": 2.6, "ortho": false},
}


func _ready() -> void:
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = fov
	camera.near = 0.05
	camera.far = 80.0
	attributes = CameraAttributesPractical.new()
	attributes.dof_blur_far_enabled = true
	attributes.dof_blur_near_enabled = true
	attributes.dof_blur_amount = 0.06
	camera.attributes = attributes
	add_child(camera)
	camera.make_current()
	_snap()


func _snap() -> void:
	_cur = {"target": target, "yaw": yaw, "pitch": pitch, "distance": distance}
	_update_transform(0.0)


func apply_preset(name: String, instant := false) -> void:
	if not presets.has(name):
		return
	var p: Dictionary = presets[name]
	target = p.target
	# take the short way round
	yaw = _cur.yaw + wrapf(p.yaw - _cur.yaw, -PI, PI) if not instant else p.yaw
	pitch = p.pitch
	distance = p.distance
	set_orthographic(p.ortho)
	if instant:
		_snap()
	preset_applied.emit(name)


func set_orthographic(on: bool) -> void:
	orthographic = on
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL if on else Camera3D.PROJECTION_PERSPECTIVE


func focus_on(point: Vector3, dist := -1.0) -> void:
	target = point
	if dist > 0.0:
		distance = dist


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			distance = clampf(distance * 0.9, min_distance, max_distance)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			distance = clampf(distance * 1.1, min_distance, max_distance)
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_drag_orbit = mb.pressed and not mb.shift_pressed
			_drag_pan = mb.pressed and mb.shift_pressed
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			_drag_pan = mb.pressed
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _drag_orbit:
			yaw -= mm.relative.x * 0.006
			pitch = clampf(pitch + mm.relative.y * 0.005, min_pitch, max_pitch)
		elif _drag_pan:
			var k := distance * 0.0016
			_pan(Vector2(-mm.relative.x, -mm.relative.y) * k)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_P:
				set_orthographic(not orthographic)


func _pan(v: Vector2) -> void:
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	target += right * v.x - fwd * v.y
	target.x = clampf(target.x, bounds.position.x, bounds.end.x)
	target.z = clampf(target.z, bounds.position.z, bounds.end.z)


func _process(delta: float) -> void:
	if input_enabled:
		_keyboard(delta)
	_update_transform(delta)


func _keyboard(delta: float) -> void:
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var rot := 0.0
	var tiltv := 0.0
	var zoom := 0.0
	var pan := Vector2.ZERO
	if Input.is_key_pressed(KEY_Q):
		rot += 1.0
	if Input.is_key_pressed(KEY_E):
		rot -= 1.0
	if Input.is_key_pressed(KEY_R):
		tiltv += 1.0
	if Input.is_key_pressed(KEY_F):
		tiltv -= 1.0
	if Input.is_key_pressed(KEY_Z) or Input.is_key_pressed(KEY_MINUS):
		zoom += 1.0
	if Input.is_key_pressed(KEY_X) or Input.is_key_pressed(KEY_EQUAL):
		zoom -= 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		pan.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		pan.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		pan.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		pan.x += 1.0
	yaw += rot * delta * 1.4
	pitch = clampf(pitch + tiltv * delta * 0.9, min_pitch, max_pitch)
	distance = clampf(distance * (1.0 + zoom * delta * 1.2), min_distance, max_distance)
	if pan != Vector2.ZERO:
		_pan(pan * delta * (1.2 + distance * 0.35))


func _update_transform(delta: float) -> void:
	var k := 1.0 if delta <= 0.0 else 1.0 - exp(-smoothing * delta)
	_cur.target = (_cur.target as Vector3).lerp(target, k)
	_cur.yaw = lerpf(_cur.yaw, yaw, k)
	_cur.pitch = lerpf(_cur.pitch, pitch, k)
	_cur.distance = lerpf(_cur.distance, distance, k)
	var d: float = _cur.distance
	var p: float = _cur.pitch
	var yw: float = _cur.yaw
	var offset := Vector3(sin(yw) * cos(p), sin(p), cos(yw) * cos(p)) * d
	var tgt: Vector3 = _cur.target
	camera.global_position = tgt + offset
	camera.look_at(tgt, Vector3.UP)
	camera.fov = fov
	if orthographic:
		camera.size = 2.0 * d * tan(deg_to_rad(fov) * 0.5)
	# tilt-shift style depth of field focused on the point we orbit
	attributes.dof_blur_far_enabled = dof_enabled and not orthographic
	attributes.dof_blur_near_enabled = dof_enabled and not orthographic
	attributes.dof_blur_far_distance = d + 0.6 + d * 0.12
	attributes.dof_blur_far_transition = maxf(1.5, d * 0.7)
	attributes.dof_blur_near_distance = maxf(0.05, d * 0.55)
	attributes.dof_blur_near_transition = maxf(0.3, d * 0.35)
	attributes.dof_blur_amount = 0.045 * dof_strength
	RenderingServer.global_shader_parameter_set("cut_camera_pos", camera.global_position)
	RenderingServer.global_shader_parameter_set("cut_focus", tgt)
	RenderingServer.global_shader_parameter_set("cut_enabled", 1.0 if cutaway_enabled else 0.0)


func current_state() -> Dictionary:
	return {"target": target, "yaw": rad_to_deg(yaw), "pitch": rad_to_deg(pitch), "distance": distance, "ortho": orthographic}
