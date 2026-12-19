extends Control

const GAME_OVER_TEMPLATE := "GAME OVER\nFINAL SCORE: %d\nPRESS ENTER TO RESTART"

var score: int = 0
var is_game_over: bool = false

@onready var _score_label: Label = $ScoreLabel
@onready var _health_label: Label = $HealthLabel
@onready var _game_over_label: Label = $GameOverLabel
@onready var _player = $Player
@onready var _spawner = $EnemySpawner


func _ready() -> void:
	_game_over_label.visible = false
	_score_label.text = _format_score()
	_health_label.text = _format_health(_player.health, _player.max_health)
	_player.health_changed.connect(_on_player_health_changed)
	_player.died.connect(_on_player_died)
	_spawner.enemy_defeated.connect(_on_enemy_defeated)


func _on_enemy_defeated(score_value: int) -> void:
	if is_game_over:
		return

	score += score_value
	_score_label.text = _format_score()


func _on_player_health_changed(current_health: int, max_health: int) -> void:
	_health_label.text = _format_health(current_health, max_health)


func _on_player_died() -> void:
	if is_game_over:
		return

	is_game_over = true
	_player.set_physics_process(false)
	_spawner.stop_spawning()

	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.set_physics_process(false)
	for bullet in get_tree().get_nodes_in_group(&"bullets"):
		bullet.set_physics_process(false)

	_game_over_label.text = GAME_OVER_TEMPLATE % score
	_game_over_label.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if is_game_over and event.is_action_pressed(&"restart"):
		get_viewport().set_input_as_handled()
		_restart_run()


func _restart_run() -> void:
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		if not enemy.is_queued_for_deletion():
			enemy.queue_free()
	for bullet in get_tree().get_nodes_in_group(&"bullets"):
		if not bullet.is_queued_for_deletion():
			bullet.queue_free()

	score = 0
	is_game_over = false
	_player.reset_run()
	_spawner.restart()
	_score_label.text = _format_score()
	_health_label.text = _format_health(_player.health, _player.max_health)
	_game_over_label.visible = false


func _format_score() -> String:
	return "SCORE: %d" % score


func _format_health(current_health: int, max_health: int) -> String:
	return "HEALTH: %d / %d" % [current_health, max_health]
