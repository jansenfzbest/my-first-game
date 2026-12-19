extends Node

@export var enable_in_headless: bool = false

@onready var _music: AudioStreamPlayer = $Music
@onready var _shoot: AudioStreamPlayer = $Shoot
@onready var _bullet_hit: AudioStreamPlayer = $BulletHit
@onready var _enemy_defeated: AudioStreamPlayer = $EnemyDefeated
@onready var _player_hurt: AudioStreamPlayer = $PlayerHurt
@onready var _game_over: AudioStreamPlayer = $GameOver
@onready var _restart: AudioStreamPlayer = $Restart

var _playback_enabled: bool = true


func _ready() -> void:
	_playback_enabled = DisplayServer.get_name() != "headless" or enable_in_headless
	if not _playback_enabled:
		return

	var music_stream := _music.stream as AudioStreamOggVorbis
	if music_stream != null:
		music_stream.loop = true
	start_music()


func _exit_tree() -> void:
	stop_all()


func play_shoot() -> void:
	_play(_shoot)


func play_bullet_hit() -> void:
	_play(_bullet_hit)


func play_enemy_defeated() -> void:
	_play(_enemy_defeated)


func play_player_hurt() -> void:
	_play(_player_hurt)


func play_game_over() -> void:
	_play(_game_over)


func play_restart() -> void:
	_play(_restart)


func stop_music() -> void:
	_music.stop()


func start_music() -> void:
	if not _playback_enabled or _music.stream == null:
		return
	_music.stop()
	_music.play()


func stop_all() -> void:
	for child in get_children():
		if child is AudioStreamPlayer:
			(child as AudioStreamPlayer).stop()


func _play(player: AudioStreamPlayer) -> void:
	if not _playback_enabled or player.stream == null:
		return
	player.play()
