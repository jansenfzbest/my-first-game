extends SceneTree

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SUPPORT := preload("res://tests/test_support.gd")

var _failures: PackedStringArray = []


func _initialize() -> void:
	root.size = Vector2i(1152, 648)
	call_deferred("_run_tests")


func _run_tests() -> void:
	await _test_settings_and_high_score()

	if _failures.is_empty():
		print("M5b regression: PASS")
		quit(0)
		return

	for failure in _failures:
		push_error("M5b regression: " + failure)
	quit(1)


func _test_settings_and_high_score() -> void:
	var main = MAIN_SCENE.instantiate()
	var temp_context := TEST_SUPPORT.prepare_main(main, "m5b")
	root.add_child(main)
	await process_frame
	await process_frame

	var settings = main.get_node("SettingsManager")
	var audio = main.get_node("AudioManager")
	var hud: CanvasLayer = main.get_node("HUD")
	var title_screen: Control = hud.get_node("TitleScreen")
	var pause_overlay: Control = hud.get_node("PauseOverlay")
	var settings_overlay: Control = hud.get_node("SettingsOverlay")
	var game_over_label: Label = hud.get_node("GameOverLabel")
	var best_score_label: Label = title_screen.get_node("Center/Menu/BestScoreLabel")
	var title_start: Button = title_screen.get_node("Center/Menu/StartButton")
	var title_settings: Button = title_screen.get_node("Center/Menu/SettingsButton")
	var pause_settings: Button = pause_overlay.get_node("Center/Menu/SettingsButton")
	var master_slider: HSlider = settings_overlay.get_node(
		"Center/Panel/MasterRow/MasterSlider"
	)
	var music_slider: HSlider = settings_overlay.get_node(
		"Center/Panel/MusicRow/MusicSlider"
	)
	var sfx_slider: HSlider = settings_overlay.get_node(
		"Center/Panel/SfxRow/SfxSlider"
	)
	var master_value: Label = settings_overlay.get_node(
		"Center/Panel/MasterRow/MasterValue"
	)
	var music_value: Label = settings_overlay.get_node(
		"Center/Panel/MusicRow/MusicValue"
	)
	var sfx_value: Label = settings_overlay.get_node(
		"Center/Panel/SfxRow/SfxValue"
	)
	var mute_check: CheckButton = settings_overlay.get_node("Center/Panel/MuteCheck")
	var fullscreen_check: CheckButton = settings_overlay.get_node(
		"Center/Panel/FullscreenCheck"
	)
	var settings_back: Button = settings_overlay.get_node("Center/Panel/BackButton")
	var player = main.get_node("Player")
	var spawner = main.get_node("EnemySpawner")

	for bus_name in ["Master", "Music", "SFX"]:
		_expect(
			AudioServer.get_bus_index(StringName(bus_name)) >= 0,
			"缺少音频总线：%s" % bus_name
		)
	_expect(audio.get_node("Music").bus == &"Music", "背景音乐播放器应路由到 Music 总线")
	for sfx_name in [
		"Shoot",
		"BulletHit",
		"EnemyDefeated",
		"PlayerHurt",
		"GameOver",
		"Restart",
	]:
		_expect(
			audio.get_node(sfx_name).bus == &"SFX",
			"%s 播放器应路由到 SFX 总线" % sfx_name
		)

	_expect(is_equal_approx(settings.master_volume, 1.0), "Master 默认音量应为 100%")
	_expect(is_equal_approx(settings.music_volume, 1.0), "Music 默认音量应为 100%")
	_expect(is_equal_approx(settings.sfx_volume, 1.0), "SFX 默认音量应为 100%")
	_expect(not settings.muted, "Mute 默认应关闭")
	_expect(not settings.fullscreen, "Fullscreen 默认应关闭")
	_expect(settings.high_score == 0, "首次运行最高分应为 0")
	_expect(best_score_label.text == "BEST SCORE: 0", "标题最高分初始文本不正确")
	_expect(is_equal_approx(master_slider.value, 1.0), "Master 滑块初始值不正确")
	_expect(is_equal_approx(music_slider.value, 1.0), "Music 滑块初始值不正确")
	_expect(is_equal_approx(sfx_slider.value, 1.0), "SFX 滑块初始值不正确")
	_expect(master_value.text == "100%", "Master 百分比初始文本不正确")
	_expect(not mute_check.button_pressed, "Mute 开关初始状态应为关闭")
	_expect(not fullscreen_check.button_pressed, "Fullscreen 开关初始状态应为关闭")
	_expect(not settings_overlay.visible, "设置面板初始应隐藏")

	title_settings.emit_signal(&"pressed")
	_expect(settings_overlay.visible, "标题界面 Settings 应打开设置面板")
	_expect(main.is_title_screen_open, "打开设置不应改变标题状态")

	_set_slider(master_slider, 0.5)
	_set_slider(music_slider, 0.25)
	_set_slider(sfx_slider, 0.75)
	_expect(is_equal_approx(settings.master_volume, 0.5), "Master 音量没有更新")
	_expect(is_equal_approx(settings.music_volume, 0.25), "Music 音量没有更新")
	_expect(is_equal_approx(settings.sfx_volume, 0.75), "SFX 音量没有更新")
	_expect(
		is_equal_approx(
			AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Master")),
			linear_to_db(0.5)
		),
		"Master 总线没有即时应用音量"
	)
	_expect(
		is_equal_approx(
			AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music")),
			linear_to_db(0.25)
		),
		"Music 总线没有即时应用音量"
	)
	_expect(
		is_equal_approx(
			AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"SFX")),
			linear_to_db(0.75)
		),
		"SFX 总线没有即时应用音量"
	)
	_expect(master_value.text == "50%", "Master 百分比文本未更新")
	_expect(music_value.text == "25%", "Music 百分比文本未更新")
	_expect(sfx_value.text == "75%", "SFX 百分比文本未更新")
	_expect(FileAccess.file_exists(settings.settings_path), "修改设置后没有写入文件")

	_set_check(mute_check, true)
	_expect(settings.muted, "点击 Mute 后设置状态应为静音")
	_expect(
		AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Master")),
		"Mute 应立即静音 Master 总线"
	)
	_expect(is_equal_approx(settings.master_volume, 0.5), "静音不应破坏保存的 Master 音量")
	_set_check(mute_check, false)
	_expect(not settings.muted, "取消 Mute 后设置状态应恢复")
	_expect(
		not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Master")),
		"取消 Mute 应恢复 Master 输出"
	)
	_expect(
		is_equal_approx(
			AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Master")),
			linear_to_db(0.5)
		),
		"取消静音后应恢复原 Master 音量"
	)

	_set_check(fullscreen_check, true)
	_expect(settings.fullscreen, "Fullscreen 设置应更新")
	_expect(
		DisplayServer.get_name() == "headless"
		or not settings.apply_window_mode,
		"自动测试不应改变实际窗口模式"
	)
	_set_check(fullscreen_check, false)
	_expect(not settings.fullscreen, "Fullscreen 关闭状态应更新")

	settings_back.emit_signal(&"pressed")
	_expect(not settings_overlay.visible, "点击 Back 应关闭设置面板")
	_expect(main.is_title_screen_open, "关闭设置后应保持标题界面")

	settings.reset_to_defaults(false)
	_expect(is_equal_approx(settings.master_volume, 1.0), "内存重置应恢复默认音量")
	_expect(settings.load_settings(), "已保存的设置文件应可重新读取")
	_expect(is_equal_approx(settings.master_volume, 0.5), "重新读取的 Master 音量不一致")
	_expect(is_equal_approx(settings.music_volume, 0.25), "重新读取的 Music 音量不一致")
	_expect(is_equal_approx(settings.sfx_volume, 0.75), "重新读取的 SFX 音量不一致")
	_expect(not settings.muted and not settings.fullscreen, "重新读取的开关状态不一致")
	_expect(master_value.text == "50%", "重新读取后 UI 应同步更新")

	DirAccess.remove_absolute(settings.settings_path)
	_expect(not settings.load_settings(), "缺失设置文件应返回加载失败")
	_expect(is_equal_approx(settings.master_volume, 1.0), "缺失文件时音量应回退默认值")
	_expect(not settings.muted and not settings.fullscreen, "缺失文件时开关应回退默认值")

	var partial := ConfigFile.new()
	partial.set_value("audio", "master_volume", 0.4)
	partial.save(settings.settings_path)
	_expect(settings.load_settings(), "部分字段配置应可安全读取")
	_expect(is_equal_approx(settings.master_volume, 0.4), "有效字段应被读取")
	_expect(is_equal_approx(settings.music_volume, 1.0), "缺失字段应回退默认值")
	_expect(is_equal_approx(settings.sfx_volume, 1.0), "缺失字段应回退默认值")

	var invalid := ConfigFile.new()
	invalid.set_value("audio", "master_volume", 9.0)
	invalid.set_value("audio", "music_volume", "invalid")
	invalid.set_value("audio", "sfx_volume", -3.0)
	invalid.set_value("audio", "muted", "yes")
	invalid.set_value("display", "fullscreen", 1)
	invalid.save(settings.settings_path)
	_expect(settings.load_settings(), "越界/类型错误配置应可安全读取")
	_expect(is_equal_approx(settings.master_volume, 1.0), "越界 Master 音量应被限制到安全范围")
	_expect(is_equal_approx(settings.music_volume, 1.0), "类型错误 Music 音量应回退默认值")
	_expect(is_equal_approx(settings.sfx_volume, 0.0), "负 SFX 音量应被限制到 0")
	_expect(not settings.muted, "类型错误 Mute 应回退默认值")
	_expect(not settings.fullscreen, "类型错误 Fullscreen 应回退默认值")

	var corrupt_file := FileAccess.open(settings.settings_path, FileAccess.WRITE)
	_expect(corrupt_file != null, "无法创建损坏配置测试文件")
	if corrupt_file != null:
		corrupt_file.store_string("[[[broken config\n===")
		corrupt_file.close()
	_expect(not settings.load_settings(), "损坏配置应返回加载失败")
	_expect(is_equal_approx(settings.master_volume, 1.0), "损坏配置时 Master 应回退默认值")
	_expect(is_equal_approx(settings.music_volume, 1.0), "损坏配置时 Music 应回退默认值")
	_expect(is_equal_approx(settings.sfx_volume, 1.0), "损坏配置时 SFX 应回退默认值")
	_expect(not settings.muted and not settings.fullscreen, "损坏配置时开关应回退默认值")

	_expect(settings.high_score == 0, "首次运行最高分应为 0")
	_expect(not settings.update_high_score(0), "0 分不应更新最高分")
	_expect(settings.update_high_score(20), "20 分应更新最高分")
	_expect(settings.high_score == 20, "最高分应更新为 20")
	_expect(best_score_label.text == "BEST SCORE: 20", "标题界面最高分文本未更新")
	_expect(FileAccess.file_exists(settings.progress_path), "最高分没有写入进度文件")
	settings.set("high_score", 0)
	settings.load_high_score()
	_expect(settings.high_score == 20, "最高分应从进度文件重新读取为 20")
	_expect(not settings.update_high_score(10), "低于历史最高分时不应更新")
	_expect(settings.high_score == 20, "低于历史最高分时数值不应变化")

	main.upgrade_kill_threshold = 100
	title_start.emit_signal(&"pressed")
	await process_frame
	var setup_enemies := get_nodes_in_group(&"enemies")
	if setup_enemies.size() == 1:
		setup_enemies[0].set_physics_process(false)
		setup_enemies[0].global_position = Vector2(1000.0, 1000.0)
		await physics_frame
	player.reset_run()
	await process_frame

	_send_action(main, &"pause")
	_expect(main.is_pause_menu_open, "点击 Start 后应可进入暂停")
	pause_settings.emit_signal(&"pressed")
	_expect(settings_overlay.visible, "暂停菜单 Settings 应打开设置面板")
	_expect(main.is_pause_menu_open, "暂停中打开设置不应解除暂停")
	_expect(pause_overlay.visible, "设置面板下方应保留暂停菜单状态")
	settings_back.emit_signal(&"pressed")
	_expect(not settings_overlay.visible, "设置 Back 应关闭设置面板")
	_expect(pause_overlay.visible and main.is_pause_menu_open, "返回暂停菜单后状态应保持一致")
	main.call("_on_pause_resume_pressed")
	_expect(not main.is_pause_menu_open, "暂停菜单应可正常继续游戏")

	spawner.emit_signal(&"enemy_defeated", 10)
	spawner.emit_signal(&"enemy_defeated", 10)
	spawner.emit_signal(&"enemy_defeated", 10)
	_expect(main.score == 30, "测试用本局分数应累计到 30")
	player.set_physics_process(false)
	_expect(player.take_damage(1), "第一次致命流程受伤应生效")
	player.call("_physics_process", 1.0002)
	_expect(player.take_damage(1), "第二次致命流程受伤应生效")
	player.call("_physics_process", 1.0002)
	_expect(player.take_damage(1), "第三次致命流程受伤应生效")
	_expect(main.is_game_over, "生命归零后应进入失败状态")
	_expect(settings.high_score == 30, "失败时应把更高的 30 分写入最高分")
	_expect(best_score_label.text == "BEST SCORE: 30", "新最高分应同步到标题标签")
	_expect("FINAL SCORE: 30" in game_over_label.text, "失败界面应显示最终得分 30")
	_expect("BEST SCORE: 30" in game_over_label.text, "失败界面应显示最高分 30")
	main.call("_on_settings_pressed")
	_expect(not settings_overlay.visible, "失败状态不应打开设置面板")

	_send_action(main, &"restart")
	_expect(settings.high_score == 30, "Enter 重新开始不应清除最高分")
	_expect(main.score == 0, "重新开始应清零当前分数")
	spawner.emit_signal(&"enemy_defeated", 10)
	_expect(main.score == 10, "第二局低分测试应累计到 10")
	player.set_physics_process(false)
	_expect(player.take_damage(1), "低分局第一次受伤应生效")
	player.call("_physics_process", 1.0002)
	_expect(player.take_damage(1), "低分局第二次受伤应生效")
	player.call("_physics_process", 1.0002)
	_expect(player.take_damage(1), "低分局第三次受伤应生效")
	_expect(settings.high_score == 30, "低于最高分的结算不应覆盖 30 分记录")
	_expect("FINAL SCORE: 10" in game_over_label.text, "低分局最终得分应显示 10")
	_expect("BEST SCORE: 30" in game_over_label.text, "低分局仍应显示最高分 30")

	_send_action(main, &"restart")
	main.upgrade_kill_threshold = 3
	spawner.emit_signal(&"enemy_defeated", 10)
	spawner.emit_signal(&"enemy_defeated", 10)
	spawner.emit_signal(&"enemy_defeated", 10)
	_expect(main.upgrades_choice_open, "达到升级阈值应进入升级选择")
	main.call("_on_settings_pressed")
	_expect(not settings_overlay.visible, "升级选择期间不应打开设置面板")

	Input.action_release(&"shoot")
	root.remove_child(main)
	main.free()
	TEST_SUPPORT.cleanup_main(temp_context)


func _set_slider(slider: HSlider, value: float) -> void:
	slider.set_value_no_signal(value)
	slider.value_changed.emit(value)


func _set_check(check_button: CheckButton, pressed: bool) -> void:
	check_button.set_pressed_no_signal(pressed)
	check_button.toggled.emit(pressed)


func _send_action(main, action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	main.call("_unhandled_input", event)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
