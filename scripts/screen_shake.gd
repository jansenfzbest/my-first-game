extends Camera2D

@export var max_offset: Vector2 = Vector2(4.0, 3.0)
@export var default_duration: float = 0.16
@export var oscillation_speed: float = 70.0

var _duration: float = 0.001
var _remaining: float = 0.0
var _strength: float = 0.0
var _elapsed: float = 0.0


func _ready() -> void:
	enabled = true
	_update_base_position()
	offset = Vector2.ZERO


func _process(delta: float) -> void:
	_update_base_position()
	if _remaining <= 0.0:
		offset = Vector2.ZERO
		return

	_elapsed += delta
	_remaining = maxf(_remaining - delta, 0.0)
	if _remaining <= 0.0:
		offset = Vector2.ZERO
		return

	_update_offset()


func trigger_shake(strength: float = 1.0, duration: float = -1.0) -> void:
	var requested_duration := duration if duration > 0.0 else default_duration
	_duration = maxf(requested_duration, 0.001)
	_remaining = _duration
	_strength = maxf(strength, 0.0)
	_elapsed = 0.0
	_update_base_position()
	if _strength <= 0.0:
		offset = Vector2.ZERO
	else:
		_update_offset()


func reset_shake() -> void:
	_remaining = 0.0
	_strength = 0.0
	_elapsed = 0.0
	offset = Vector2.ZERO


func is_shaking() -> bool:
	return _remaining > 0.0 and _strength > 0.0


func _update_base_position() -> void:
	position = get_viewport_rect().size * 0.5


func _update_offset() -> void:
	var decay := clampf(_remaining / _duration, 0.0, 1.0)
	var wave := Vector2(
		sin(_elapsed * oscillation_speed * 1.3 + 0.7),
		cos(_elapsed * oscillation_speed * 1.7 + 1.1)
	)
	offset = wave * max_offset * _strength * decay
