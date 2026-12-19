extends CharacterBody2D

const BULLET_SCENE := preload("res://scenes/bullet.tscn")
const COOLDOWN_EPSILON := 0.0001

@export var move_speed: float = 260.0
@export var boundary_radius: float = 18.0
@export var fire_interval: float = 0.2
@export var bullet_spawn_distance: float = 24.0

@onready var _visual: Node2D = $Visual

var aim_direction: Vector2 = Vector2.RIGHT
var _shot_cooldown: float = 0.0


func _ready() -> void:
	global_position = get_viewport_rect().size * 0.5
	_update_aim()


func _physics_process(delta: float) -> void:
	_update_aim()
	_update_shooting(delta)
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = _limit_direction(direction) * move_speed
	move_and_slide()
	_clamp_to_viewport()


func _update_aim() -> void:
	_aim_at(get_global_mouse_position())


func _aim_at(target_position: Vector2) -> void:
	var offset := target_position - global_position
	if offset.length_squared() > 0.000001:
		aim_direction = offset.normalized()
	_visual.rotation = aim_direction.angle()


func _update_shooting(delta: float) -> void:
	_shot_cooldown = maxf(_shot_cooldown - delta, 0.0)
	if Input.is_action_pressed("shoot") and _shot_cooldown <= COOLDOWN_EPSILON:
		_fire_bullet()
		_shot_cooldown = fire_interval


func _fire_bullet() -> void:
	var bullet = BULLET_SCENE.instantiate()
	var bullet_parent := get_parent()
	if bullet_parent == null:
		bullet.free()
		return

	bullet_parent.add_child(bullet)
	bullet.global_position = global_position + aim_direction * bullet_spawn_distance
	bullet.launch(aim_direction)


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
