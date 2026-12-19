extends Control

const GAME_OVER_TEMPLATE := "GAME OVER\nFINAL SCORE: %d\nPRESS ENTER TO RESTART"
const PLAYER_HURT_SHAKE_STRENGTH := 1.0
const ENEMY_DEFEATED_SHAKE_STRENGTH := 0.55

@export_range(1, 100, 1) var upgrade_kill_threshold: int = 2

var score: int = 0
var is_game_over: bool = false
var upgrades_choice_open: bool = false
var kills_since_last_upgrade: int = 0
var upgrades_chosen: int = 0
var _last_player_health: int = 0

@onready var _score_label: Label = $HUD/ScoreLabel
@onready var _health_label: Label = $HUD/HealthLabel
@onready var _game_over_label: Label = $HUD/GameOverLabel
@onready var _player = $Player
@onready var _spawner = $EnemySpawner
@onready var _audio = $AudioManager
@onready var _visual_effects = $VisualEffects
@onready var _screen_shake = $ScreenShake
@onready var _upgrade_overlay: Control = $HUD/UpgradeOverlay
@onready var _rapid_fire_button: Button = (
	$HUD/UpgradeOverlay/Center/UpgradeBox/Options/RapidFireButton
)
@onready var _move_speed_button: Button = (
	$HUD/UpgradeOverlay/Center/UpgradeBox/Options/MoveSpeedButton
)
@onready var _projectile_speed_button: Button = (
	$HUD/UpgradeOverlay/Center/UpgradeBox/Options/ProjectileSpeedButton
)


func _ready() -> void:
	_game_over_label.visible = false
	_upgrade_overlay.visible = false
	_score_label.text = _format_score()
	_health_label.text = _format_health(_player.health, _player.max_health)
	_last_player_health = _player.health
	_player.health_changed.connect(_on_player_health_changed)
	_player.died.connect(_on_player_died)
	_player.shot_fired.connect(_on_player_shot_fired)
	_player.bullet_hit.connect(_on_player_bullet_hit)
	_spawner.enemy_defeated.connect(_on_enemy_defeated)
	_spawner.enemy_defeated_at.connect(_on_enemy_defeated_at)
	_rapid_fire_button.pressed.connect(_on_rapid_fire_pressed)
	_move_speed_button.pressed.connect(_on_move_speed_pressed)
	_projectile_speed_button.pressed.connect(_on_projectile_speed_pressed)


func _on_enemy_defeated(score_value: int) -> void:
	if is_game_over or upgrades_choice_open:
		return

	_audio.play_enemy_defeated()
	score += score_value
	_score_label.text = _format_score()
	kills_since_last_upgrade += 1
	if kills_since_last_upgrade >= upgrade_kill_threshold:
		_open_upgrade_choice()


func _open_upgrade_choice() -> void:
	upgrades_choice_open = true
	_upgrade_overlay.visible = true
	_player.set_paused_for_upgrade(true)
	_spawner.pause_spawning()

	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.set_physics_process(false)
	for bullet in get_tree().get_nodes_in_group(&"bullets"):
		if not bullet.is_queued_for_deletion():
			bullet.set_physics_process(false)


func _on_rapid_fire_pressed() -> void:
	_select_upgrade(&"rapid_fire")


func _on_move_speed_pressed() -> void:
	_select_upgrade(&"move_speed")


func _on_projectile_speed_pressed() -> void:
	_select_upgrade(&"projectile_speed")


func _select_upgrade(upgrade_id: StringName) -> void:
	if not upgrades_choice_open:
		return

	match upgrade_id:
		&"rapid_fire":
			_player.apply_rapid_fire_upgrade()
		&"move_speed":
			_player.apply_move_speed_upgrade()
		&"projectile_speed":
			_player.apply_projectile_speed_upgrade()
		_:
			return

	upgrades_choice_open = false
	kills_since_last_upgrade = 0
	upgrades_chosen += 1
	_upgrade_overlay.visible = false

	_player.block_shooting_until_release()
	_player.set_paused_for_upgrade(false)
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		if not enemy.is_queued_for_deletion():
			enemy.set_physics_process(true)
	for bullet in get_tree().get_nodes_in_group(&"bullets"):
		if not bullet.is_queued_for_deletion():
			bullet.set_physics_process(true)
	_spawner.resume_spawning()


func _on_player_health_changed(current_health: int, max_health: int) -> void:
	_health_label.text = _format_health(current_health, max_health)
	if current_health < _last_player_health:
		_screen_shake.trigger_shake(PLAYER_HURT_SHAKE_STRENGTH)
		if current_health > 0:
			_audio.play_player_hurt()
	_last_player_health = current_health


func _on_player_shot_fired() -> void:
	_audio.play_shoot()


func _on_player_bullet_hit(hit_position: Vector2) -> void:
	_audio.play_bullet_hit()
	_visual_effects.spawn_hit_flash(hit_position)


func _on_enemy_defeated_at(_score_value: int, world_position: Vector2) -> void:
	_visual_effects.spawn_defeat_particles(world_position)
	_screen_shake.trigger_shake(ENEMY_DEFEATED_SHAKE_STRENGTH)


func _on_player_died() -> void:
	if is_game_over:
		return

	is_game_over = true
	upgrades_choice_open = false
	_upgrade_overlay.visible = false
	_player.set_physics_process(false)
	_spawner.stop_spawning()

	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.set_physics_process(false)
	for bullet in get_tree().get_nodes_in_group(&"bullets"):
		bullet.set_physics_process(false)

	_audio.stop_music()
	_audio.play_game_over()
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
	upgrades_choice_open = false
	kills_since_last_upgrade = 0
	upgrades_chosen = 0
	_visual_effects.clear_effects()
	_screen_shake.reset_shake()
	_player.reset_run()
	_spawner.restart()
	_score_label.text = _format_score()
	_health_label.text = _format_health(_player.health, _player.max_health)
	_game_over_label.visible = false
	_upgrade_overlay.visible = false
	_audio.play_restart()
	_audio.start_music()


func _format_score() -> String:
	return "SCORE: %d" % score


func _format_health(current_health: int, max_health: int) -> String:
	return "HEALTH: %d / %d" % [current_health, max_health]
