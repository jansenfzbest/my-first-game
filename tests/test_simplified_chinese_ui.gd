extends SceneTree

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SUPPORT := preload("res://tests/test_support.gd")

var _failures: PackedStringArray = []


func _initialize() -> void:
	root.size = Vector2i(1152, 648)
	call_deferred("_run_tests")


func _run_tests() -> void:
	await _test_simplified_chinese_ui()

	if _failures.is_empty():
		print("M5d-UI regression: PASS")
		quit(0)
		return

	for failure in _failures:
		push_error("M5d-UI regression: " + failure)
	quit(1)


func _test_simplified_chinese_ui() -> void:
	var main = MAIN_SCENE.instantiate()
	var temp_context := TEST_SUPPORT.prepare_main(main, "m5d-ui")
	var progress_path: String = temp_context.directory.path_join("progress.cfg")
	var progress := ConfigFile.new()
	progress.set_value("progress", "high_score", 720)
	_expect(progress.save(progress_path) == OK, "测试应成功写入含 720 分的临时进度文件")

	root.add_child(main)
	await process_frame
	await process_frame

	var hud: CanvasLayer = main.get_node("HUD")
	var legacy_title: Label = main.get_node("Title")
	var title_screen: Control = hud.get_node("TitleScreen")
	var title_menu: VBoxContainer = title_screen.get_node("Center/Menu")
	var title_heading: Label = title_menu.get_node("Heading")
	var best_score_label: Label = title_menu.get_node("BestScoreLabel")
	var title_start: Button = title_menu.get_node("StartButton")
	var title_settings: Button = title_menu.get_node("SettingsButton")
	var title_quit: Button = title_menu.get_node("QuitButton")
	var score_label: Label = hud.get_node("ScoreLabel")
	var health_label: Label = hud.get_node("HealthLabel")
	var game_over_label: Label = hud.get_node("GameOverLabel")

	_expect_text(legacy_title, "我的第一款游戏", "遗留标题文本应为中文")
	_expect_text(title_heading, "我的第一款游戏", "标题界面标题应为中文")
	_expect_text(best_score_label, "最高分：720", "既有最高分 720 应保留并显示为中文")
	_expect_text(title_start, "开始游戏", "标题界面开始按钮应为中文")
	_expect_text(title_settings, "设置", "标题界面设置按钮应为中文")
	_expect_text(title_quit, "退出", "标题界面退出按钮应为中文")
	_expect_text(score_label, "得分：0", "HUD 初始得分文本应为中文")
	_expect_text(health_label, "生命：3 / 3", "HUD 初始生命文本应为中文")
	_expect_text(
		game_over_label,
		"游戏结束\n最终得分：0\n最高分：0\n按 Enter 重新开始",
		"失败界面默认文本应为中文"
	)
	await _capture_if_requested("01_title.png")

	title_settings.emit_signal(&"pressed")
	await process_frame
	await _capture_if_requested("02_settings.png")
	var settings_back: Button = hud.get_node(
		"SettingsOverlay/Center/Panel/BackButton"
	)
	settings_back.emit_signal(&"pressed")
	await process_frame

	var pause_menu: VBoxContainer = hud.get_node("PauseOverlay/Center/Menu")
	_expect_text(pause_menu.get_node("Heading"), "游戏已暂停", "暂停标题应为中文")
	_expect_text(pause_menu.get_node("ResumeButton"), "继续游戏", "暂停继续按钮应为中文")
	_expect_text(pause_menu.get_node("RestartButton"), "重新开始", "暂停重开按钮应为中文")
	_expect_text(pause_menu.get_node("SettingsButton"), "设置", "暂停设置按钮应为中文")
	_expect_text(pause_menu.get_node("BackToTitleButton"), "返回标题", "暂停返回标题按钮应为中文")
	_expect_text(pause_menu.get_node("QuitButton"), "退出", "暂停退出按钮应为中文")

	var settings_panel: VBoxContainer = hud.get_node("SettingsOverlay/Center/Panel")
	_expect_text(settings_panel.get_node("Heading"), "设置", "设置面板标题应为中文")
	_expect_text(
		settings_panel.get_node("MasterRow/Label"),
		"主音量",
		"主音量标签应为中文"
	)
	_expect_text(
		settings_panel.get_node("MusicRow/Label"),
		"音乐音量",
		"音乐音量标签应为中文"
	)
	_expect_text(
		settings_panel.get_node("SfxRow/Label"),
		"音效音量",
		"音效音量标签应为中文"
	)
	_expect_text(settings_panel.get_node("MuteCheck"), "静音", "静音开关文本应为中文")
	_expect_text(settings_panel.get_node("FullscreenCheck"), "全屏", "全屏开关文本应为中文")
	_expect_text(settings_panel.get_node("BackButton"), "返回", "设置返回按钮应为中文")
	_expect_text(settings_panel.get_node("MasterRow/MasterValue"), "100%", "百分比文本应保持不变")

	var upgrade_box: VBoxContainer = hud.get_node("UpgradeOverlay/Center/UpgradeBox")
	var rapid_button: Button = upgrade_box.get_node("Options/RapidFireButton")
	var move_button: Button = upgrade_box.get_node("Options/MoveSpeedButton")
	var projectile_button: Button = upgrade_box.get_node("Options/ProjectileSpeedButton")
	_expect_text(upgrade_box.get_node("Heading"), "选择一项升级", "升级标题应为中文")
	_expect_text(rapid_button, "快速射击\n射速提高 15%", "快速射击文本应为中文")
	_expect_text(move_button, "灵活移动\n移动速度提高 15%", "灵活移动文本应为中文")
	_expect_text(
		projectile_button,
		"高速弹丸\n弹丸速度提高 15%",
		"高速弹丸文本应为中文"
	)

	main.upgrade_kill_threshold = 1
	main.start_new_game()
	await process_frame
	await process_frame
	var setup_enemies := get_nodes_in_group(&"enemies")
	if setup_enemies.size() == 1:
		setup_enemies[0].set_physics_process(false)
		setup_enemies[0].global_position = Vector2(1000.0, 1000.0)
		await physics_frame
	await _capture_if_requested("03_gameplay_hud.png")

	main.call("_open_pause_menu")
	await process_frame
	await _capture_if_requested("04_pause.png")
	main.call("_on_pause_resume_pressed")
	await process_frame

	var spawner = main.get_node("EnemySpawner")
	spawner.emit_signal(&"enemy_defeated", 10)
	_expect(main.upgrades_choice_open, "达到测试阈值应打开升级界面")
	_expect_text(score_label, "得分：10", "HUD 动态得分文本应为中文")
	_expect_visible_text_font(rapid_button, "快速射击\n射速提高 15%", "快速射击字体")
	_expect_visible_text_font(move_button, "灵活移动\n移动速度提高 15%", "灵活移动字体")
	_expect_visible_text_font(
		projectile_button,
		"高速弹丸\n弹丸速度提高 15%",
		"高速弹丸字体"
	)
	await _capture_if_requested("05_upgrade.png")

	rapid_button.emit_signal(&"pressed")
	var player = main.get_node("Player")
	_expect(player.take_damage(3), "测试中致命伤应生效")
	_expect(main.is_game_over, "玩家生命归零后应进入失败状态")
	_expect_text(
		game_over_label,
		"游戏结束\n最终得分：10\n最高分：720\n按 Enter 重新开始",
		"失败界面动态文本应为中文并保留历史最高分"
	)
	_expect_text(best_score_label, "最高分：720", "结算后标题最高分仍应保持 720")
	_expect(main.get_node("SettingsManager").high_score == 720, "历史最高分数值不应变化")
	await _capture_if_requested("06_game_over.png")

	root.remove_child(main)
	main.free()
	TEST_SUPPORT.cleanup_main(temp_context)


func _expect_text(control: Control, expected: String, message: String) -> void:
	var actual := str(control.get("text"))
	_expect(actual == expected, "%s：实际为 %s" % [message, actual.c_escape()])
	if actual != expected:
		return
	_expect_visible_text_font(control, expected, message + "（字体）")


func _expect_visible_text_font(
	control: Control, text_value: String, message: String
) -> void:
	var font: Font = control.get_theme_font(&"font")
	_expect(font != null, "%s：未解析到主题字体" % message)
	if font == null:
		return
	for index in range(text_value.length()):
		var codepoint := text_value.unicode_at(index)
		if codepoint <= 32:
			continue
		if not font.has_char(codepoint):
			_expect(false, "%s：字体缺少字符 U+%04X" % [message, codepoint])
			return


func _capture_if_requested(file_name: String) -> void:
	var capture_dir := OS.get_environment("M5D_UI_CAPTURE_DIR")
	if capture_dir.is_empty() or DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute(capture_dir)
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var error := image.save_png(capture_dir.path_join(file_name))
	_expect(error == OK, "无法保存界面截图：%s" % file_name)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
