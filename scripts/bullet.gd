extends Area2D

signal enemy_hit(hit_position: Vector2)

@export var speed: float = 900.0

var direction: Vector2 = Vector2.RIGHT
var _has_hit: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func launch(new_direction: Vector2) -> void:
	if new_direction.length_squared() > 0.000001:
		direction = new_direction.normalized()
	else:
		direction = Vector2.RIGHT
	rotation = direction.angle()


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	if _is_outside_viewport(global_position):
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if _has_hit or not body.is_in_group(&"enemies"):
		return

	_has_hit = true
	enemy_hit.emit(global_position)
	if body.has_method("defeat"):
		body.defeat()
	queue_free()


func _is_outside_viewport(point: Vector2) -> bool:
	return not get_viewport_rect().has_point(point)
