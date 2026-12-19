extends SceneTree

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SUPPORT := preload("res://tests/test_support.gd")
const AUDIO_PATHS := [
	"res://assets/audio/sfx/shoot.wav",
	"res://assets/audio/sfx/bullet_hit.wav",
	"res://assets/audio/sfx/enemy_defeated.wav",
	"res://assets/audio/sfx/player_hurt.wav",
	"res://assets/audio/sfx/game_over.wav",
	"res://assets/audio/sfx/restart.wav",
	"res://assets/audio/music/background_space_track.ogg",
]

var _failures: PackedStringArray = []


func _initialize() -> void:
	root.size = Vector2i(1152, 648)
	call_deferred("_run_tests")


func _run_tests() -> void:
	_test_audio_resources()
	await _test_audio_events_and_music_state()
	await process_frame
	await process_frame
	await create_timer(0.2).timeout

	if _failures.is_empty():
		print("M4b regression: PASS")
		quit(0)
		return

	for failure in _failures:
		push_error("M4b regression: " + failure)
	quit(1)


func _test_audio_resources() -> void:
	for path in AUDIO_PATHS:
		_expect(ResourceLoader.exists(path), "缺少音频资源：" + path)
		if ResourceLoader.exists(path):
			var stream := load(path)
			_expect(stream is AudioStream, "音频资源不是 AudioStream：" + path)


func _test_audio_events_and_music_state() -> void:
	var main = MAIN_SCENE.instantiate()
	var audio = main.get_node("AudioManager")
	audio.set("enable_in_headless", true)
	var temp_context := TEST_SUPPORT.prepare_main(main, "m4b")
	root.add_child(main)
	main.start_new_game()
	await process_frame
	await process_frame

	var player = main.get_node("Player")
	var spawner = main.get_node("EnemySpawner")
	var music: AudioStreamPlayer = audio.get_node("Music")
	var shoot: AudioStreamPlayer = audio.get_node("Shoot")
	var bullet_hit: AudioStreamPlayer = audio.get_node("BulletHit")
	var enemy_defeated: AudioStreamPlayer = audio.get_node("EnemyDefeated")
	var player_hurt: AudioStreamPlayer = audio.get_node("PlayerHurt")
	var game_over: AudioStreamPlayer = audio.get_node("GameOver")
	var restart: AudioStreamPlayer = audio.get_node("Restart")

	var setup_enemies := get_nodes_in_group(&"enemies")
	var setup_enemy
	if setup_enemies.size() == 1:
		setup_enemy = setup_enemies[0]
		setup_enemy.set_physics_process(false)
		setup_enemy.global_position = Vector2(1000.0, 1000.0)
		await physics_frame
	player.reset_run()
	player.set_physics_process(false)
	await process_frame

	for player_node in [music, shoot, bullet_hit, enemy_defeated, player_hurt, game_over, restart]:
		_expect(player_node.stream != null, "%s 没有绑定音频流" % player_node.name)
		_expect(player_node.volume_db < 0.0, "%s 初始音量应低于 0 dB" % player_node.name)

	var music_stream := music.stream as AudioStreamOggVorbis
	_expect(music_stream != null, "背景音乐应为 OGG Vorbis 流")
	_expect(music_stream != null and music_stream.loop, "背景音乐应启用循环")
	_expect(music.playing, "新游戏开始后背景音乐应播放")

	player.call("_fire_bullet")
	_expect(shoot.playing, "生成子弹后没有播放射击音效")
	var bullets := get_nodes_in_group(&"bullets")
	_expect(bullets.size() == 1, "射击后应生成 1 发用于音频链路的子弹")
	if bullets.size() == 1 and setup_enemy != null:
		bullets[0].call("_on_body_entered", setup_enemy)
		_expect(bullet_hit.playing, "子弹命中敌人后没有播放命中音效")
		_expect(enemy_defeated.playing, "敌人被击败后没有播放击败音效")
		_expect(main.score == 10, "音频链路不应破坏敌人击败计分")

	_expect(player.take_damage(1), "第一次受伤应生效")
	_expect(player_hurt.playing, "玩家实际扣血后没有播放受伤音效")
	player.call("_physics_process", 1.0002)
	_expect(player.take_damage(1), "第二次受伤应生效")
	player.call("_physics_process", 1.0002)
	_expect(player.take_damage(1), "第三次受伤应生效")

	_expect(main.is_game_over, "生命归零后应进入失败状态")
	_expect(game_over.playing, "失败后没有播放游戏失败音效")
	_expect(not music.playing, "失败后背景音乐应停止")

	var restart_event := InputEventAction.new()
	restart_event.action = &"restart"
	restart_event.pressed = true
	main.call("_unhandled_input", restart_event)

	_expect(restart.playing, "按 Enter 重新开始后没有播放重开音效")
	_expect(music.playing, "重新开始后背景音乐应重新播放")
	_expect(main.score == 0 and player.health == 3, "音频状态不应破坏重新开始逻辑")

	audio.stop_all()
	root.remove_child(main)
	main.free()
	TEST_SUPPORT.cleanup_main(temp_context)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
