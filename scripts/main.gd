extends Control

enum GameState { TITLE, PLAYING, PAUSED, UPGRADE, GAME_OVER }

const GAME_OVER_TEMPLATE := (
	"GAME OVER\nFINAL SCORE: %d\nBEST SCORE: %d\nPRESS ENTER TO RESTART"
)
const PLAYER_HURT_SHAKE_STRENGTH := 1.0
const ENEMY_DEFEATED_SHAKE_STRENGTH := 0.55

@export_range(1, 100, 1) var upgrade_kill_threshold: int = 3

var state: GameState = GameState.TITLE
var score: int = 0
var kills_since_last_upgrade: int = 0
var upgrades_chosen: int = 0
var _last_player_health: int = 0

var is_title_screen_open: bool:
	get:
		return state == GameState.TITLE
var is_pause_menu_open: bool:
	get:
		return state == GameState.PAUSED
var upgrades_choice_open: bool:
	get:
		return state == GameState.UPGRADE
var is_game_over: bool:
	get:
		return state == GameState.GAME_OVER

@onready var _hud: CanvasLayer = $HUD
@onready var _score_label: Label = $HUD/ScoreLabel
@onready var _health_label: Label = $HUD/HealthLabel
@onready var _game_over_label: Label = $HUD/GameOverLabel
@onready var _player = $Player
@onready var _spawner = $EnemySpawner
@onready var _audio = $AudioManager
@onready var _visual_effects = $VisualEffects
@onready var _screen_shake = $ScreenShake
@onready var _upgrade_overlay: Control = $HUD/UpgradeOverlay
@onready var _title_screen: Control = $HUD/TitleScreen
@onready var _pause_overlay: Control = $HUD/PauseOverlay
@onready var _rapid_fire_button: Button = (
	$HUD/UpgradeOverlay/Center/UpgradeBox/Options/RapidFireButton
)
@onready var _move_speed_button: Button = (
	$HUD/UpgradeOverlay/Center/UpgradeBox/Options/MoveSpeedButton
)
@onready var _projectile_speed_button: Button = (
	$HUD/UpgradeOverlay/Center/UpgradeBox/Options/ProjectileSpeedButton
)
@onready var _upgrade_options: HFlowContainer = (
	$HUD/UpgradeOverlay/Center/UpgradeBox/Options
)
@onready var _title_start_button: Button = $HUD/TitleScreen/Center/Menu/StartButton
@onready var _title_quit_button: Button = $HUD/TitleScreen/Center/Menu/QuitButton
@onready var _pause_resume_button: Button = $HUD/PauseOverlay/Center/Menu/ResumeButton
@onready var _pause_restart_button: Button = $HUD/PauseOverlay/Center/Menu/RestartButton
@onready var _pause_back_button: Button = (
	$HUD/PauseOverlay/Center/Menu/BackToTitleButton
)
@onready var _pause_quit_button: Button = $HUD/PauseOverlay/Center/Menu/QuitButton
@onready var _title_settings_button: Button = (
	$HUD/TitleScreen/Center/Menu/SettingsButton
)
@onready var _pause_settings_button: Button = (
	$HUD/PauseOverlay/Center/Menu/SettingsButton
)
@onready var _best_score_label: Label = (
	$HUD/TitleScreen/Center/Menu/BestScoreLabel
)
@onready var _settings_manager = $SettingsManager
@onready var _settings_overlay: Control = $HUD/SettingsOverlay
@onready var _master_slider: HSlider = (
	$HUD/SettingsOverlay/Center/Panel/MasterRow/MasterSlider
)
@onready var _master_value_label: Label = (
	$HUD/SettingsOverlay/Center/Panel/MasterRow/MasterValue
)
@onready var _music_slider: HSlider = (
	$HUD/SettingsOverlay/Center/Panel/MusicRow/MusicSlider
)
@onready var _music_value_label: Label = (
	$HUD/SettingsOverlay/Center/Panel/MusicRow/MusicValue
)
@onready var _sfx_slider: HSlider = (
	$HUD/SettingsOverlay/Center/Panel/SfxRow/SfxSlider
)
@onready var _sfx_value_label: Label = (
	$HUD/SettingsOverlay/Center/Panel/SfxRow/SfxValue
)
@onready var _mute_check: CheckButton = (
	$HUD/SettingsOverlay/Center/Panel/MuteCheck
)
@onready var _fullscreen_check: CheckButton = (
	$HUD/SettingsOverlay/Center/Panel/FullscreenCheck
)
@onready var _settings_back_button: Button = (
	$HUD/SettingsOverlay/Center/Panel/BackButton
)


func _ready() -> void:
	_player.health_changed.connect(_on_player_health_changed)
	_player.died.connect(_on_player_died)
	_player.shot_fired.connect(_on_player_shot_fired)
	_player.bullet_hit.connect(_on_player_bullet_hit)
	_spawner.enemy_defeated.connect(_on_enemy_defeated)
	_spawner.enemy_defeated_at.connect(_on_enemy_defeated_at)
	_rapid_fire_button.pressed.connect(_on_rapid_fire_pressed)
	_move_speed_button.pressed.connect(_on_move_speed_pressed)
	_projectile_speed_button.pressed.connect(_on_projectile_speed_pressed)
	_title_start_button.pressed.connect(_on_title_start_pressed)
	_title_quit_button.pressed.connect(_on_quit_pressed)
	_pause_resume_button.pressed.connect(_on_pause_resume_pressed)
	_pause_restart_button.pressed.connect(_on_pause_restart_pressed)
	_pause_back_button.pressed.connect(_on_pause_back_pressed)
	_pause_quit_button.pressed.connect(_on_quit_pressed)
	_title_settings_button.pressed.connect(_on_settings_pressed)
	_pause_settings_button.pressed.connect(_on_settings_pressed)
	_settings_back_button.pressed.connect(_on_settings_back_pressed)
	_master_slider.value_changed.connect(_on_master_volume_changed)
	_music_slider.value_changed.connect(_on_music_volume_changed)
	_sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	_mute_check.toggled.connect(_on_mute_toggled)
	_fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	_settings_manager.settings_changed.connect(_sync_settings_ui)
	_settings_manager.high_score_changed.connect(_on_high_score_changed)
	get_viewport().size_changed.connect(_layout_upgrade_options)
	_layout_upgrade_options()
	_enter_title_state()


func start_new_game() -> void:
	_clear_transient_nodes()
	_restore_visual_processors()
	_reset_run_data()
	state = GameState.PLAYING
	_spawner.restart()
	_title_screen.visible = false
	_pause_overlay.visible = false
	_upgrade_overlay.visible = false
	_settings_overlay.visible = false
	_game_over_label.visible = false
	_score_label.visible = true
	_health_label.visible = true
	_player.block_gameplay_inputs_until_release()
	_audio.play_restart()
	_audio.start_music()


func _enter_title_state() -> void:
	_clear_transient_nodes()
	_restore_visual_processors()
	_visual_effects.clear_effects()
	_screen_shake.reset_shake()
	state = GameState.TITLE
	score = 0
	kills_since_last_upgrade = 0
	upgrades_chosen = 0
	_last_player_health = 0
	_player.reset_run()
	_last_player_health = _player.health
	_player.set_paused_for_upgrade(true)
	_spawner.stop_spawning()
	_title_screen.visible = true
	_pause_overlay.visible = false
	_upgrade_overlay.visible = false
	_settings_overlay.visible = false
	_game_over_label.visible = false
	_score_label.visible = false
	_health_label.visible = false
	_score_label.text = _format_score()
	_health_label.text = _format_health(_player.health, _player.max_health)
	_refresh_upgrade_buttons()
	_sync_settings_ui()


func _reset_run_data() -> void:
	score = 0
	kills_since_last_upgrade = 0
	upgrades_chosen = 0
	_game_over_label.visible = false
	_upgrade_overlay.visible = false
	_last_player_health = 0
	_player.reset_run()
	_last_player_health = _player.health
	_score_label.text = _format_score()
	_health_label.text = _format_health(_player.health, _player.max_health)
	_refresh_upgrade_buttons()


func _on_title_start_pressed() -> void:
	if state != GameState.TITLE:
		return
	start_new_game()


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_settings_pressed() -> void:
	if state != GameState.TITLE and state != GameState.PAUSED:
		return
	_sync_settings_ui()
	_settings_overlay.visible = true


func _on_settings_back_pressed() -> void:
	_settings_overlay.visible = false
	_sync_settings_ui()


func _on_master_volume_changed(value: float) -> void:
	_settings_manager.set_master_volume(value)


func _on_music_volume_changed(value: float) -> void:
	_settings_manager.set_music_volume(value)


func _on_sfx_volume_changed(value: float) -> void:
	_settings_manager.set_sfx_volume(value)


func _on_mute_toggled(toggled_on: bool) -> void:
	_settings_manager.set_muted(toggled_on)


func _on_fullscreen_toggled(toggled_on: bool) -> void:
	_settings_manager.set_fullscreen(toggled_on)


func _sync_settings_ui() -> void:
	_master_slider.set_value_no_signal(_settings_manager.master_volume)
	_music_slider.set_value_no_signal(_settings_manager.music_volume)
	_sfx_slider.set_value_no_signal(_settings_manager.sfx_volume)
	_master_value_label.text = _format_percent(_settings_manager.master_volume)
	_music_value_label.text = _format_percent(_settings_manager.music_volume)
	_sfx_value_label.text = _format_percent(_settings_manager.sfx_volume)
	_mute_check.set_pressed_no_signal(_settings_manager.muted)
	_fullscreen_check.set_pressed_no_signal(_settings_manager.fullscreen)
	_best_score_label.text = _format_best_score(_settings_manager.high_score)


func _on_high_score_changed(new_high_score: int) -> void:
	_best_score_label.text = _format_best_score(new_high_score)
	if _game_over_label.visible:
		_game_over_label.text = GAME_OVER_TEMPLATE % [
			score,
			_settings_manager.high_score,
		]


func _on_enemy_defeated(score_value: int) -> void:
	if state != GameState.PLAYING:
		return

	_audio.play_enemy_defeated()
	score += score_value
	_score_label.text = _format_score()
	kills_since_last_upgrade += 1
	if kills_since_last_upgrade >= upgrade_kill_threshold:
		if _player.has_any_upgrade_available():
			_open_upgrade_choice()
		else:
			kills_since_last_upgrade = 0


func _open_upgrade_choice() -> void:
	_refresh_upgrade_buttons()
	_layout_upgrade_options()
	state = GameState.UPGRADE
	_upgrade_overlay.visible = true
	_player.set_paused_for_upgrade(true)
	_spawner.pause_spawning()
	_set_enemies_and_bullets_processing(false)
	_freeze_visual_processors()


func _on_rapid_fire_pressed() -> void:
	_select_upgrade(&"rapid_fire")


func _on_move_speed_pressed() -> void:
	_select_upgrade(&"move_speed")


func _on_projectile_speed_pressed() -> void:
	_select_upgrade(&"projectile_speed")


func _refresh_upgrade_buttons() -> void:
	_rapid_fire_button.disabled = not _player.is_upgrade_available(&"rapid_fire")
	_move_speed_button.disabled = not _player.is_upgrade_available(&"move_speed")
	_projectile_speed_button.disabled = not _player.is_upgrade_available(
		&"projectile_speed"
	)


func _layout_upgrade_options() -> void:
	_layout_upgrade_options_for_width(get_viewport_rect().size.x)


func _layout_upgrade_options_for_width(viewport_width: float) -> void:
	const REQUIRED_WIDTH := 240.0 * 3.0 + 16.0 * 2.0
	var available_width := maxf(240.0, viewport_width - 32.0)
	_upgrade_options.custom_minimum_size = Vector2(
		minf(REQUIRED_WIDTH, available_width),
		_upgrade_options.custom_minimum_size.y
	)


func _select_upgrade(upgrade_id: StringName) -> void:
	if state != GameState.UPGRADE:
		return

	match upgrade_id:
		&"rapid_fire":
			if not _player.apply_rapid_fire_upgrade():
				return
		&"move_speed":
			if not _player.apply_move_speed_upgrade():
				return
		&"projectile_speed":
			if not _player.apply_projectile_speed_upgrade():
				return
		_:
			return

	state = GameState.PLAYING
	kills_since_last_upgrade = 0
	upgrades_chosen += 1
	_upgrade_overlay.visible = false
	_restore_visual_processors()
	_player.block_shooting_until_release()
	_player.set_paused_for_upgrade(false)
	_set_enemies_and_bullets_processing(true)
	_spawner.resume_spawning()


func _on_player_health_changed(current_health: int, max_health: int) -> void:
	_health_label.text = _format_health(current_health, max_health)
	if current_health < _last_player_health and state == GameState.PLAYING:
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
	if state != GameState.PLAYING:
		return

	state = GameState.GAME_OVER
	_upgrade_overlay.visible = false
	_pause_overlay.visible = false
	_settings_overlay.visible = false
	_player.set_physics_process(false)
	_spawner.stop_spawning()
	_set_enemies_and_bullets_processing(false)
	_audio.stop_music()
	_audio.play_game_over()
	_settings_manager.update_high_score(score)
	_game_over_label.text = GAME_OVER_TEMPLATE % [
		score,
		_settings_manager.high_score,
	]
	_game_over_label.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and state == GameState.PLAYING:
		get_viewport().set_input_as_handled()
		_open_pause_menu()
	elif event.is_action_pressed(&"restart") and state == GameState.GAME_OVER:
		get_viewport().set_input_as_handled()
		start_new_game()


func _open_pause_menu() -> void:
	if state != GameState.PLAYING:
		return
	state = GameState.PAUSED
	_pause_overlay.visible = true
	_settings_overlay.visible = false
	_player.set_paused_for_upgrade(true)
	_spawner.pause_spawning()
	_set_enemies_and_bullets_processing(false)
	_freeze_visual_processors()


func _on_pause_resume_pressed() -> void:
	if state != GameState.PAUSED:
		return
	state = GameState.PLAYING
	_pause_overlay.visible = false
	_restore_visual_processors()
	_player.block_gameplay_inputs_until_release()
	_player.set_paused_for_upgrade(false)
	_set_enemies_and_bullets_processing(true)
	_spawner.unpause_spawning()
	if _count_live_enemies() == 0:
		_spawner.spawn_enemy()


func _on_pause_restart_pressed() -> void:
	if state != GameState.PAUSED:
		return
	start_new_game()


func _on_pause_back_pressed() -> void:
	if state != GameState.PAUSED:
		return
	_enter_title_state()


func _set_enemies_and_bullets_processing(active: bool) -> void:
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
			enemy.set_physics_process(active)
	for bullet in get_tree().get_nodes_in_group(&"bullets"):
		if is_instance_valid(bullet) and not bullet.is_queued_for_deletion():
			bullet.set_physics_process(active)


func _freeze_visual_processors() -> void:
	_visual_effects.process_mode = Node.PROCESS_MODE_DISABLED
	_screen_shake.set_process(false)


func _restore_visual_processors() -> void:
	_visual_effects.process_mode = Node.PROCESS_MODE_INHERIT
	_screen_shake.set_process(true)


func _clear_transient_nodes() -> void:
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
			enemy.queue_free()
	for bullet in get_tree().get_nodes_in_group(&"bullets"):
		if is_instance_valid(bullet) and not bullet.is_queued_for_deletion():
			bullet.queue_free()


func _count_live_enemies() -> int:
	var count := 0
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
			count += 1
	return count


func _format_score() -> String:
	return "SCORE: %d" % score


func _format_health(current_health: int, max_health: int) -> String:
	return "HEALTH: %d / %d" % [current_health, max_health]


func _format_percent(value: float) -> String:
	return "%d%%" % roundi(clampf(value, 0.0, 1.0) * 100.0)


func _format_best_score(value: int) -> String:
	return "BEST SCORE: %d" % value
