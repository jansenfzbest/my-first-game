extends Node

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")

@export var edge_inset: float = 16.0

var _next_edge: int = 0


func _ready() -> void:
	call_deferred("spawn_enemy")


func spawn_enemy():
	var enemy_parent := get_parent()
	if enemy_parent == null:
		return null

	var enemy = ENEMY_SCENE.instantiate()
	enemy_parent.add_child(enemy)
	enemy.global_position = get_edge_spawn_position(
		get_viewport().get_visible_rect().size,
		_next_edge,
		edge_inset
	)
	_next_edge = (_next_edge + 1) % 4
	return enemy


func get_edge_spawn_position(
	viewport_size: Vector2,
	edge_index: int,
	inset: float
) -> Vector2:
	var safe_inset := minf(inset, minf(viewport_size.x, viewport_size.y) * 0.5)
	match edge_index % 4:
		0:
			return Vector2(viewport_size.x * 0.5, safe_inset)
		1:
			return Vector2(viewport_size.x - safe_inset, viewport_size.y * 0.5)
		2:
			return Vector2(viewport_size.x * 0.5, viewport_size.y - safe_inset)
		_:
			return Vector2(safe_inset, viewport_size.y * 0.5)
