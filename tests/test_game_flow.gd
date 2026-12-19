extends SceneTree

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SUPPORT := preload("res://tests/test_support.gd")

var _failures: PackedStringArray = []


func _initialize() -> void:
	root.size = Vector2i(1152, 648)
	call_deferred("_run_tests")


func _run_tests() -> void:
	_test_pause_input_mapping()
	await _test_title_pause_and_flow()

	if _failures.is_empty():
		print("M5a regression: PASS")
		quit(0)
		return

	for failure in _failures:
		push_error("M5a regression: " + failure)
	quit(1)


func _test_pause_input_mapping() -> void:
	var action := &"pause"
	_expect(InputMap.has_action(action), "缺少输入动作：pause")
	if not InputMap.has_action(action):
		return

	var has_escape := false
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key_event := event as InputEventKey
			if key_event.physical_keycode == KEY_ESCAPE:
				has_escape = true
				break
	_expect(has_escape, "pause 动作没有绑定 Esc 键")


func _test_title_pause_and_flow() -> void:
	var main = MAIN_SCENE.instantiate()
	var temp_context := TEST_SUPPORT.prepare_main(main, "m5a")
	root.add_child(main)
	await process_frame
	await process_frame

	var hud: CanvasLayer = main.get_node("HUD")
	var title_screen: Control = hud.get_node("TitleScreen")
	var pause_overlay: Control = hud.get_node("PauseOverlay")
	var upgrade_overlay: Control = hud.get_node("UpgradeOverlay")
	var game_over_label: Label = hud.get_node("GameOverLabel")
	var score_label: Label = hud.get_node("ScoreLabel")
	var health_label: Label = hud.get_node("HealthLabel")
	var player = main.get_node("Player")
	var spawner = main.get_node("EnemySpawner")
	var title_start: Button = title_screen.get_node("Center/Menu/StartButton")
	var title_quit: Button = title_screen.get_node("Center/Menu/QuitButton")
	var pause_resume: Button = pause_overlay.get_node("Center/Menu/ResumeButton")
	var pause_restart: Button = pause_overlay.get_node("Center/Menu/RestartButton")
	var pause_back: Button = pause_overlay.get_node("Center/Menu/BackToTitleButton")
	var pause_quit: Button = pause_overlay.get_node("Center/Menu/QuitButton")
	var rapid_button: Button = upgrade_overlay.get_node(
		"Center/UpgradeBox/Options/RapidFireButton"
	)

	_expect(main.is_title_screen_open, "游戏启动后应处于标题状态")
	_expect(title_screen.visible, "标题界面应默认可见")
	_expect(not score_label.visible and not health_label.visible, "标题状态应隐藏 HUD")
	_expect(not pause_overlay.visible, "标题状态不应显示暂停菜单")
	_expect(not upgrade_overlay.visible, "标题状态不应显示升级选择")
	_expect(not game_over_label.visible, "标题状态不应显示失败文本")
	_expect(not player.is_physics_processing(), "标题状态玩家应停止运行")
	_expect(not spawner.is_active, "标题状态不应生成敌人")
	_expect(get_nodes_in_group(&"enemies").is_empty(), "标题状态不应存在敌人")

	for button in [
		title_start,
		title_quit,
		pause_resume,
		pause_restart,
		pause_back,
		pause_quit,
	]:
		_expect(button != null, "菜单按钮节点缺失")
		if button != null:
			_expect(
				button.get_signal_connection_list(&"pressed").size() > 0,
				"菜单按钮未连接可点击处理：%s" % button.name
			)

	_send_action(main, &"pause")
	_expect(main.is_title_screen_open, "标题状态按 Esc 不应进入暂停")
	_expect(not pause_overlay.visible, "标题状态按 Esc 不应显示暂停菜单")

	title_start.emit_signal(&"pressed")
	_expect(not main.is_title_screen_open, "点击 Start 后应进入游玩状态")
	_expect(not pause_overlay.visible and not upgrade_overlay.visible, "开始后应关闭菜单")
	_expect(score_label.visible and health_label.visible, "开始后应显示 HUD")
	_expect(player.is_physics_processing(), "开始后玩家应恢复运行")
	_expect(spawner.is_active and not spawner.is_paused, "开始后生成器应正常工作")
	_expect(get_nodes_in_group(&"enemies").size() == 1, "开始后应从边缘生成第一只敌人")

	player.call("_fire_bullet")
	var initial_bullets := get_nodes_in_group(&"bullets")
	_expect(initial_bullets.size() == 1, "应生成 1 发子弹用于暂停冻结验证")
	var active_bullet = initial_bullets[0] if initial_bullets.size() == 1 else null
	var enemies := get_nodes_in_group(&"enemies")
	var active_enemy = enemies[0] if enemies.size() == 1 else null

	_send_action(main, &"pause")
	_expect(main.is_pause_menu_open, "正常游玩时按 Esc 应进入暂停")
	_expect(pause_overlay.visible, "暂停时菜单应可见")
	_expect(not player.is_physics_processing(), "暂停时玩家应冻结")
	_expect(spawner.is_paused, "暂停时生成器应暂停")
	if active_enemy != null:
		_expect(not active_enemy.is_physics_processing(), "暂停时敌人应冻结")
	if active_bullet != null:
		_expect(not active_bullet.is_physics_processing(), "暂停时子弹应冻结")

	_expect(not player.take_damage(1), "暂停时玩家不应受伤")
	_expect(player.health == 3, "暂停时生命值不应改变")
	spawner.emit_signal(&"enemy_defeated", 10)
	_expect(main.score == 0, "暂停时不应计分")
	_expect(main.kills_since_last_upgrade == 0, "暂停时不应累计升级进度")
	_send_action(main, &"pause")
	_expect(main.is_pause_menu_open, "暂停中再次按 Esc 不应打开第二层暂停")

	Input.action_press(&"move_right")
	Input.action_press(&"shoot")
	var position_before_resume: Vector2 = player.global_position
	var bullet_count_before_resume := get_nodes_in_group(&"bullets").size()
	pause_resume.emit_signal(&"pressed")
	_expect(not main.is_pause_menu_open, "点击 Resume 后应退出暂停")
	_expect(not pause_overlay.visible, "Resume 后暂停菜单应隐藏")
	_expect(player.is_physics_processing(), "Resume 后玩家应恢复运行")
	_expect(not spawner.is_paused, "Resume 后生成器不应保持暂停")
	if active_enemy != null:
		_expect(active_enemy.is_physics_processing(), "Resume 后敌人应恢复移动")
	if active_bullet != null:
		_expect(active_bullet.is_physics_processing(), "Resume 后子弹应恢复移动")

	player.call("_physics_process", 1.0 / 60.0)
	_expect(
		player.global_position.is_equal_approx(position_before_resume),
		"Resume 后仍按住的移动输入不应立即移动玩家"
	)
	_expect(
		get_nodes_in_group(&"bullets").size() == bullet_count_before_resume,
		"Resume 后仍按住的射击输入不应误发射"
	)
	Input.action_release(&"move_right")
	Input.action_release(&"shoot")
	player.call("_physics_process", 1.0 / 60.0)
	Input.action_press(&"move_right")
	player.call("_physics_process", 1.0 / 60.0)
	_expect(
		player.global_position.x > position_before_resume.x,
		"松开后重新按下移动键应恢复正常移动"
	)
	Input.action_release(&"move_right")
	Input.action_press(&"shoot")
	player.call("_physics_process", 1.0 / 60.0)
	_expect(
		get_nodes_in_group(&"bullets").size() == bullet_count_before_resume + 1,
		"松开后重新按下射击键应恢复正常射击"
	)
	Input.action_release(&"shoot")

	player.apply_rapid_fire_upgrade()
	player.apply_move_speed_upgrade()
	player.apply_projectile_speed_upgrade()
	spawner.emit_signal(&"enemy_defeated", 10)
	_expect(main.score == 10, "暂停前击杀应正常计入分数")
	_send_action(main, &"pause")
	pause_restart.emit_signal(&"pressed")
	_expect(not main.is_pause_menu_open, "暂停菜单 Restart 后应进入游玩状态")
	_expect(not pause_overlay.visible, "暂停菜单 Restart 后菜单应隐藏")
	_expect(main.score == 0 and main.kills_since_last_upgrade == 0, "暂停重开应清零进度")
	_expect(player.health == 3, "暂停重开应恢复生命")
	_expect(is_equal_approx(player.move_speed, player.base_move_speed), "暂停重开应还原移动速度")
	_expect(is_equal_approx(player.fire_interval, player.base_fire_interval), "暂停重开应还原射速")
	_expect(
		is_equal_approx(player.bullet_speed_multiplier, 1.0),
		"暂停重开应还原子弹速度倍率"
	)
	_expect(player.is_physics_processing(), "暂停重开后玩家应正常运行")
	_expect(spawner.is_active and not spawner.is_paused, "暂停重开后生成器应正常运行")
	await process_frame
	_expect(get_nodes_in_group(&"bullets").is_empty(), "暂停重开应清除旧子弹")
	_expect(get_nodes_in_group(&"enemies").size() == 1, "暂停重开应生成新的 1 个敌人")

	_send_action(main, &"pause")
	pause_back.emit_signal(&"pressed")
	_expect(main.is_title_screen_open, "Back to Title 后应进入标题状态")
	_expect(title_screen.visible, "Back to Title 后标题界面应可见")
	_expect(not score_label.visible and not health_label.visible, "返回标题后 HUD 应隐藏")
	_expect(not pause_overlay.visible and not game_over_label.visible, "返回标题后菜单应隐藏")
	_expect(not player.is_physics_processing(), "返回标题后玩家应停止")
	_expect(not spawner.is_active, "返回标题后应停止生成敌人")
	_expect(main.score == 0 and main.kills_since_last_upgrade == 0, "返回标题应清零进度")
	await process_frame
	_expect(get_nodes_in_group(&"enemies").is_empty(), "返回标题后敌人应被清理")
	_expect(get_nodes_in_group(&"bullets").is_empty(), "返回标题后子弹应被清理")

	title_start.emit_signal(&"pressed")
	_expect(not main.is_title_screen_open, "再次点击 Start 应进入新一局")
	_expect(get_nodes_in_group(&"enemies").size() == 1, "再次开始应生成第一只敌人")

	spawner.emit_signal(&"enemy_defeated", 10)
	spawner.emit_signal(&"enemy_defeated", 10)
	spawner.emit_signal(&"enemy_defeated", 10)
	_expect(main.upgrades_choice_open, "达到阈值应显示升级选择")
	_expect(upgrade_overlay.visible, "升级界面应可见")
	_send_action(main, &"pause")
	_expect(main.upgrades_choice_open, "升级选择期间 Esc 不应覆盖升级状态")
	_expect(not pause_overlay.visible, "升级选择期间不应显示暂停菜单")
	rapid_button.emit_signal(&"pressed")
	_expect(not main.upgrades_choice_open, "选择升级后应恢复游玩状态")
	_expect(not upgrade_overlay.visible, "选择升级后升级界面应隐藏")

	player.set_physics_process(false)
	_expect(player.take_damage(1), "失败测试第一次受伤应生效")
	player.call("_physics_process", 1.0002)
	_expect(player.take_damage(1), "失败测试第二次受伤应生效")
	player.call("_physics_process", 1.0002)
	_expect(player.take_damage(1), "失败测试第三次受伤应生效")
	_expect(main.is_game_over, "生命归零应进入失败状态")
	_expect(game_over_label.visible, "失败文本应可见")
	_send_action(main, &"pause")
	_expect(main.is_game_over, "失败状态按 Esc 不应打开暂停")
	_expect(not pause_overlay.visible, "失败状态不应显示暂停菜单")
	_send_action(main, &"restart")
	_expect(not main.is_game_over, "失败状态按 Enter 应重新开始")
	_expect(not game_over_label.visible, "Enter 重开后失败文本应隐藏")
	_expect(player.health == 3 and main.score == 0, "Enter 重开应恢复生命并清零分数")

	_expect(
		hud.find_children("TitleScreen", "", true, false).size() == 1,
		"菜单切换后不应复制 TitleScreen"
	)
	_expect(
		hud.find_children("PauseOverlay", "", true, false).size() == 1,
		"暂停切换后不应复制 PauseOverlay"
	)

	Input.action_release(&"move_right")
	Input.action_release(&"shoot")
	root.remove_child(main)
	main.free()
	TEST_SUPPORT.cleanup_main(temp_context)


func _send_action(main, action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	main.call("_unhandled_input", event)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
