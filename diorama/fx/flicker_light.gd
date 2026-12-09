class_name FlickerLight
extends OmniLight3D
## Warm, irregular firelight: layered sines + noise on energy, a hint of
## colour temperature drift and a tiny positional jitter so shadows breathe.

static var flicker_enabled := true
static var global_energy := 1.0

@export var base_energy := 1.6
@export var flicker_amount := 0.22
@export var flicker_speed := 1.0
@export var jitter := 0.012

var _t := 0.0
var _seed := 0.0
var _origin := Vector3.ZERO
var _noise := FastNoiseLite.new()
var _base_color := Color.WHITE


func _ready() -> void:
	_seed = randf() * 100.0
	_origin = position
	_base_color = light_color
	_noise.seed = randi()
	_noise.frequency = 2.2


func _process(delta: float) -> void:
	if not flicker_enabled:
		light_energy = base_energy * global_energy
		position = _origin
		return
	_t += delta * flicker_speed
	var f := sin(_t * 7.1 + _seed) * 0.35 + sin(_t * 13.7 + _seed * 2.0) * 0.2 + _noise.get_noise_1d(_t * 9.0) * 0.9
	light_energy = base_energy * global_energy * (1.0 + f * flicker_amount)
	var w := _noise.get_noise_1d(_t * 3.0 + 50.0)
	light_color = _base_color.lerp(Color(1.0, 0.62, 0.3), clampf(w * 0.25, 0.0, 0.2))
	position = _origin + Vector3(_noise.get_noise_1d(_t * 5.0 + 10.0), _noise.get_noise_1d(_t * 5.0 + 20.0) * 0.6,
			_noise.get_noise_1d(_t * 5.0 + 30.0)) * jitter
