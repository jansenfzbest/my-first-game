extends Node

signal enemy_defeated(score_value: int)
signal enemy_defeated_at(score_value: int, world_position: Vector2)

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")

@export var edge_inset: float = 16.0

var _next_edge: int = 0
var is_active: bool = true
var is_paused: bool = false
var _cancel_initial_spawn: bool = false


func _ready() -> void:
	call_deferred("_spawn_after_ready")


func _spawn_after_ready() -> void:
	if _cancel_initial_spawn:
		return
	spawn_enemy()


func spawn_enemy():
	if not is_active or is_paused:
		return null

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
	enemy.defeated.connect(_on_enemy_defeated.bind(enemy))
	_next_edge = (_next_edge + 1) % 4
	return enemy


func _on_enemy_defeated(score_value: int, enemy: Node2D) -> void:
	var world_position := enemy.global_position
	enemy_defeated.emit(score_value)
	enemy_defeated_at.emit(score_value, world_position)
	if is_active and not is_paused:
		call_deferred("spawn_enemy")


func stop_spawning() -> void:
	is_active = false
	_cancel_initial_spawn = true


func pause_spawning() -> void:
	is_paused = true


func unpause_spawning() -> void:
	is_paused = false


func resume_spawning() -> void:
	unpause_spawning()
	spawn_enemy()


func restart() -> void:
	is_active = true
	is_paused = false
	_cancel_initial_spawn = true
	_next_edge = 0
	spawn_enemy()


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
