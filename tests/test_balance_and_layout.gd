extends SceneTree

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SUPPORT := preload("res://tests/test_support.gd")

var _failures: PackedStringArray = []


func _initialize() -> void:
	root.size = Vector2i(1152, 648)
	call_deferred("_run_tests")


func _run_tests() -> void:
	_test_player_upgrade_caps()
	await _test_main_threshold_buttons_and_layout()

	if _failures.is_empty():
		print("M5c regression: PASS")
		quit(0)
		return

	for failure in _failures:
		push_error("M5c regression: " + failure)
	quit(1)


func _test_player_upgrade_caps() -> void:
	var player = PLAYER_SCENE.instantiate()
	root.add_child(player)
	player.set_physics_process(false)

	_expect(player.apply_move_speed_upgrade(), "第一次灵活移动应成功")
	_expect(player.apply_move_speed_upgrade(), "第二次灵活移动应成功")
	_expect(not player.apply_move_speed_upgrade(), "第三次灵活移动应被拒绝")
	_expect(
		is_equal_approx(player.move_speed, 260.0 * 1.15 * 1.15),
		"两次灵活移动后速度应为约 343.85"
	)
	_expect(player.move_speed <= 345.0, "玩家移动速度不应超过 345")
	_expect(not player.is_upgrade_available(&"move_speed"), "移动升级达到上限后应不可用")

	_expect(player.apply_projectile_speed_upgrade(), "第一次高速弹丸应成功")
	_expect(player.apply_projectile_speed_upgrade(), "第二次高速弹丸应成功")
	_expect(not player.apply_projectile_speed_upgrade(), "第三次高速弹丸应被拒绝")
	_expect(
		is_equal_approx(player.bullet_speed_multiplier, 1.15 * 1.15),
		"两次高速弹丸后的倍率应为 1.3225"
	)
	_expect(
		not player.is_upgrade_available(&"projectile_speed"),
		"弹丸升级达到上限后应不可用"
	)
	player.call("_fire_bullet")
	var bullets := get_nodes_in_group(&"bullets")
	_expect(bullets.size() == 1, "达到弹速上限后应能生成测试子弹")
	if bullets.size() == 1:
		var bullet_speed: float = bullets[0].speed
		_expect(
			is_equal_approx(bullet_speed, 900.0 * 1.15 * 1.15),
			"两次高速弹丸后子弹速度应为约 1190.25"
		)
		_expect(bullet_speed <= 1200.0, "子弹速度不应超过 1200")
	_clear_bullets()

	var rapid_successes := 0
	for _index in range(10):
		if player.apply_rapid_fire_upgrade():
			rapid_successes += 1
	_expect(rapid_successes == 6, "快速射击只应成功生效 6 次")
	_expect(not player.apply_rapid_fire_upgrade(), "第七次快速射击应被拒绝")
	_expect(is_equal_approx(player.fire_interval, 0.08), "快速射击应停在下限 0.08 秒")
	_expect(not player.has_any_upgrade_available(), "三项满级后应没有任何可用升级")

	player.reset_run()
	player.set_physics_process(false)
	_expect(player.is_upgrade_available(&"rapid_fire"), "重开应恢复快速射击可用")
	_expect(player.is_upgrade_available(&"move_speed"), "重开应恢复移动升级可用")
	_expect(player.is_upgrade_available(&"projectile_speed"), "重开应恢复弹丸升级可用")

	root.remove_child(player)
	player.free()


func _test_main_threshold_buttons_and_layout() -> void:
	var main = MAIN_SCENE.instantiate()
	var temp_context := TEST_SUPPORT.prepare_main(main, "m5c")
	root.add_child(main)
	await process_frame
	await process_frame

	var hud: CanvasLayer = main.get_node("HUD")
	var title_menu: VBoxContainer = hud.get_node("TitleScreen/Center/Menu")
	var pause_menu: VBoxContainer = hud.get_node("PauseOverlay/Center/Menu")
	var settings_panel: VBoxContainer = hud.get_node("SettingsOverlay/Center/Panel")
	var upgrade_overlay: Control = hud.get_node("UpgradeOverlay")
	var upgrade_center: CenterContainer = upgrade_overlay.get_node("Center")
	var upgrade_box: VBoxContainer = upgrade_overlay.get_node("Center/UpgradeBox")
	var upgrade_heading: Label = upgrade_box.get_node("Heading")
	var options: Control = upgrade_box.get_node("Options")
	var rapid_button: Button = options.get_node("RapidFireButton")
	var move_button: Button = options.get_node("MoveSpeedButton")
	var projectile_button: Button = options.get_node("ProjectileSpeedButton")
	var title_heading: Label = title_menu.get_node("Heading")
	var pause_heading: Label = pause_menu.get_node("Heading")
	var settings_heading: Label = settings_panel.get_node("Heading")
	var settings_back: Button = settings_panel.get_node("BackButton")

	_expect(main.upgrade_kill_threshold == 3, "M5c 默认升级阈值应为累计击败 3 个敌人")
	_expect(options is HFlowContainer, "升级选项应使用 HFlowContainer 自适应换行")
	_expect(options.get_child_count() == 3, "升级选项应保持 3 个按钮")
	_expect(is_equal_approx(upgrade_center.offset_top, 88.0), "升级内容顶部应为 HUD 留出 88px")
	_expect(upgrade_box.get_theme_constant(&"separation") == 12, "升级内容纵向间距应压缩为 12")
	_expect(
		upgrade_heading.get_theme_font_size(&"font_size") == 28,
		"升级标题字号应压缩为 28"
	)
	for upgrade_button in [rapid_button, move_button, projectile_button]:
		_expect(
			is_equal_approx(upgrade_button.custom_minimum_size.y, 84.0),
			"升级按钮高度应压缩为 84"
		)
	main.call("_layout_upgrade_options_for_width", 595.0)
	_expect(
		is_equal_approx(options.custom_minimum_size.x, 563.0),
		"595 宽视口下升级选项目标宽度应为 563"
	)
	_expect(options.custom_minimum_size.x <= 595.0, "升级选项宽度不应超出 595 视口")
	main.call("_layout_upgrade_options_for_width", 1152.0)
	_expect(
		is_equal_approx(options.custom_minimum_size.x, 752.0),
		"宽视口下升级选项目标宽度应保持三按钮单行 752"
	)

	_expect(
		title_menu.get_theme_constant(&"separation") == 10,
		"标题菜单纵向间距应收紧为 10"
	)
	_expect(
		title_heading.get_theme_font_size(&"font_size") == 44,
		"标题字号应为 44"
	)
	for button_name in ["StartButton", "SettingsButton", "QuitButton"]:
		var title_button: Button = title_menu.get_node(button_name)
		_expect(
			is_equal_approx(title_button.custom_minimum_size.y, 48.0),
			"标题按钮高度应为 48：%s" % button_name
		)

	_expect(pause_menu.get_theme_constant(&"separation") == 8, "暂停菜单间距应收紧为 8")
	_expect(
		pause_heading.get_theme_font_size(&"font_size") == 30,
		"暂停标题字号应为 30"
	)
	for button_name in [
		"ResumeButton",
		"RestartButton",
		"SettingsButton",
		"BackToTitleButton",
		"QuitButton",
	]:
		var pause_button: Button = pause_menu.get_node(button_name)
		_expect(
			is_equal_approx(pause_button.custom_minimum_size.y, 42.0),
			"暂停按钮高度应为 42：%s" % button_name
		)

	_expect(
		settings_panel.get_theme_constant(&"separation") == 8,
		"设置面板纵向间距应收紧为 8"
	)
	_expect(
		settings_heading.get_theme_font_size(&"font_size") == 30,
		"设置标题字号应为 30"
	)
	_expect(
		is_equal_approx(settings_back.custom_minimum_size.y, 42.0),
		"设置 Back 按钮高度应为 42"
	)

	main.start_new_game()
	await process_frame
	var player = main.get_node("Player")
	var spawner = main.get_node("EnemySpawner")
	var setup_enemies := get_nodes_in_group(&"enemies")
	if setup_enemies.size() == 1:
		setup_enemies[0].set_physics_process(false)
		setup_enemies[0].global_position = Vector2(1000.0, 1000.0)
		await physics_frame
	player.reset_run()
	await process_frame

	_expect(player.apply_move_speed_upgrade(), "测试中第一次移动升级应成功")
	_expect(player.apply_move_speed_upgrade(), "测试中第二次移动升级应成功")
	_expect(player.apply_projectile_speed_upgrade(), "测试中第一次弹丸升级应成功")
	_expect(player.apply_projectile_speed_upgrade(), "测试中第二次弹丸升级应成功")
	_expect(player.apply_rapid_fire_upgrade(), "测试中第一次快速射击应成功")

	spawner.emit_signal(&"enemy_defeated", 10)
	spawner.emit_signal(&"enemy_defeated", 10)
	_expect(not main.upgrades_choice_open, "累计击败 2 个敌人时仍不应触发升级")
	spawner.emit_signal(&"enemy_defeated", 10)
	_expect(main.upgrades_choice_open, "累计击败 3 个敌人应触发升级")
	_expect(move_button.disabled, "移动升级满级后按钮应禁用")
	_expect(projectile_button.disabled, "弹丸升级满级后按钮应禁用")
	_expect(not rapid_button.disabled, "快速射击未满级时按钮应可用")

	rapid_button.emit_signal(&"pressed")
	_expect(not main.upgrades_choice_open, "选择未满级快速射击后应恢复游戏")
	for _index in range(4):
		_expect(player.apply_rapid_fire_upgrade(), "快速射击应可继续升级至第 6 次")
	_expect(not player.has_any_upgrade_available(), "三项升级此时应全部满级")

	spawner.emit_signal(&"enemy_defeated", 10)
	spawner.emit_signal(&"enemy_defeated", 10)
	spawner.emit_signal(&"enemy_defeated", 10)
	_expect(
		not main.upgrades_choice_open,
		"三项全部满级后达到击杀阈值应跳过升级界面"
	)
	_expect(not upgrade_overlay.visible, "全部满级时升级遮罩不应显示")
	_expect(main.kills_since_last_upgrade == 0, "全部满级跳过升级后击杀进度应清零")

	root.remove_child(main)
	main.free()
	TEST_SUPPORT.cleanup_main(temp_context)


func _clear_bullets() -> void:
	for bullet in get_nodes_in_group(&"bullets"):
		if not is_instance_valid(bullet) or bullet.is_queued_for_deletion():
			continue
		var parent = bullet.get_parent()
		if parent != null:
			parent.remove_child(bullet)
		bullet.free()


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
