extends CharacterBody2D

@export var move_speed: float = 260.0
@export var boundary_radius: float = 18.0


func _ready() -> void:
	global_position = get_viewport_rect().size * 0.5


func _physics_process(_delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = _limit_direction(direction) * move_speed
	move_and_slide()
	_clamp_to_viewport()


func _limit_direction(direction: Vector2) -> Vector2:
	if direction.length_squared() > 1.0:
		return direction.normalized()
	return direction


func _clamp_to_viewport() -> void:
	var viewport_size := get_viewport_rect().size
	var minimum := Vector2(boundary_radius, boundary_radius)
	var maximum := viewport_size - minimum

	if maximum.x < minimum.x:
		minimum.x = viewport_size.x * 0.5
		maximum.x = minimum.x
	if maximum.y < minimum.y:
		minimum.y = viewport_size.y * 0.5
		maximum.y = minimum.y

	global_position = global_position.clamp(minimum, maximum)
