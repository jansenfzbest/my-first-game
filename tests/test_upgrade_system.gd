extends SceneTree

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SUPPORT := preload("res://tests/test_support.gd")

var _failures: PackedStringArray = []


func _initialize() -> void:
	root.size = Vector2i(1152, 648)
	call_deferred("_run_tests")


func _run_tests() -> void:
	_test_player_upgrade_math_and_shoot_latch()
	await _test_upgrade_flow_and_restart()

	if _failures.is_empty():
		print("M4c regression: PASS")
		quit(0)
		return

	for failure in _failures:
		push_error("M4c regression: " + failure)
	quit(1)


func _test_player_upgrade_math_and_shoot_latch() -> void:
	var player = PLAYER_SCENE.instantiate()
	root.add_child(player)
	player.set_physics_process(false)

	var base_move: float = player.base_move_speed
	var base_fire: float = player.base_fire_interval
	_expect(is_equal_approx(base_move, 260.0), "玩家基础移动速度应为 260")
	_expect(is_equal_approx(base_fire, 0.2), "玩家基础射击间隔应为 0.2 秒")

	var rapid_successes := 0
	for _index in range(30):
		if player.apply_rapid_fire_upgrade():
			rapid_successes += 1
	_expect(rapid_successes == 6, "快速射击最多应生效 6 次")
	_expect(player.rapid_fire_upgrade_count == 6, "快速射击升级次数应记录为 6")
	_expect(
		not player.is_upgrade_available(&"rapid_fire"),
		"快速射击达到上限后应不可继续升级"
	)
	_expect(
		is_equal_approx(player.fire_interval, 0.08),
		"快速射击应每次缩短 15% 射击间隔，并受 0.08 秒下限约束"
	)

	player.reset_run()
	player.set_physics_process(false)
	_expect(player.apply_move_speed_upgrade(), "第一次灵活移动应成功")
	_expect(player.apply_move_speed_upgrade(), "第二次灵活移动应成功")
	_expect(
		is_equal_approx(player.move_speed, base_move * 1.15 * 1.15),
		"两次灵活移动应把移动速度提高到约 343.85"
	)
	_expect(
		not player.apply_move_speed_upgrade(),
		"灵活移动达到上限后第三次升级应被拒绝"
	)
	_expect(
		player.move_speed <= 345.0,
		"灵活移动最终速度不应超过 345 上限"
	)

	player.reset_run()
	player.set_physics_process(false)
	_expect(player.apply_projectile_speed_upgrade(), "第一次高速弹丸应成功")
	_expect(player.apply_projectile_speed_upgrade(), "第二次高速弹丸应成功")
	_expect(
		is_equal_approx(player.bullet_speed_multiplier, 1.15 * 1.15),
		"两次高速弹丸应把倍率提高到 1.3225"
	)
	_expect(
		not player.apply_projectile_speed_upgrade(),
		"高速弹丸达到上限后第三次升级应被拒绝"
	)
	player.call("_fire_bullet")
	var upgraded_bullets := get_nodes_in_group(&"bullets")
	_expect(upgraded_bullets.size() == 1, "升级后应成功生成测试子弹")
	if upgraded_bullets.size() == 1:
		var speed: float = upgraded_bullets[0].speed
		_expect(
			is_equal_approx(speed, 900.0 * 1.15 * 1.15),
			"高速弹丸升级没有应用到新生成的子弹"
		)
		_expect(speed <= 1200.0, "子弹速度不应超过 1200 上限")
	_clear_bullets()

	player.reset_run()
	player.set_physics_process(false)
	_expect(is_equal_approx(player.move_speed, base_move), "重开应恢复基础移动速度")
	_expect(is_equal_approx(player.fire_interval, base_fire), "重开应恢复基础射击间隔")
	_expect(
		is_equal_approx(player.bullet_speed_multiplier, 1.0),
		"重开应恢复基础子弹速度倍率"
	)
	_expect(player.rapid_fire_upgrade_count == 0, "重开应清零快速射击升级次数")
	_expect(player.move_speed_upgrade_count == 0, "重开应清零移动升级次数")
	_expect(player.projectile_speed_upgrade_count == 0, "重开应清零弹丸升级次数")

	player.block_shooting_until_release()
	Input.action_press(&"shoot")
	player.call("_physics_process", 1.0 / 60.0)
	_expect(
		get_nodes_in_group(&"bullets").is_empty(),
		"选择升级后同一鼠标按压不应立即触发射击"
	)
	Input.action_release(&"shoot")
	player.call("_physics_process", 1.0 / 60.0)
	_expect(
		get_nodes_in_group(&"bullets").is_empty(),
		"松开旧按压本身不应生成子弹"
	)
	Input.action_press(&"shoot")
	player.call("_physics_process", 1.0 / 60.0)
	_expect(
		get_nodes_in_group(&"bullets").size() == 1,
		"松开后重新按下射击键应恢复正常射击"
	)
	Input.action_release(&"shoot")

	_clear_bullets()
	root.remove_child(player)
	player.free()


func _test_upgrade_flow_and_restart() -> void:
	var main = MAIN_SCENE.instantiate()
	var temp_context := TEST_SUPPORT.prepare_main(main, "m4c")
	root.add_child(main)
	main.start_new_game()
	await process_frame
	await process_frame

	var player = main.get_node("Player")
	var spawner = main.get_node("EnemySpawner")
	var overlay: Control = main.get_node("HUD/UpgradeOverlay")
	var rapid_button: Button = overlay.get_node(
		"Center/UpgradeBox/Options/RapidFireButton"
	)
	var move_button: Button = overlay.get_node(
		"Center/UpgradeBox/Options/MoveSpeedButton"
	)
	var projectile_button: Button = overlay.get_node(
		"Center/UpgradeBox/Options/ProjectileSpeedButton"
	)

	var setup_enemies := get_nodes_in_group(&"enemies")
	var setup_enemy
	if setup_enemies.size() == 1:
		setup_enemy = setup_enemies[0]
		setup_enemy.set_physics_process(false)
		setup_enemy.global_position = Vector2(1000.0, 1000.0)
		await physics_frame
	player.reset_run()
	await process_frame

	_expect(not overlay.visible, "新一局不应显示升级界面")
	_expect(main.upgrade_kill_threshold == 3, "默认升级阈值应为累计击败 3 个敌人")

	spawner.emit_signal(&"enemy_defeated", 10)
	_expect(main.score == 10, "第一个敌人击败后应正常计分")
	_expect(main.kills_since_last_upgrade == 1, "第一次击败后击杀进度应为 1")
	_expect(not main.upgrades_choice_open, "未达到阈值时不应打开升级界面")

	player.call("_fire_bullet")
	var active_bullets := get_nodes_in_group(&"bullets")
	_expect(active_bullets.size() == 1, "应生成 1 发子弹用于暂停验证")
	var active_bullet = active_bullets[0] if active_bullets.size() == 1 else null
	if setup_enemy != null:
		setup_enemy.set_physics_process(true)

	spawner.emit_signal(&"enemy_defeated", 10)
	_expect(main.score == 20, "第二个敌人击败后应累计到 20 分")
	_expect(main.kills_since_last_upgrade == 2, "第二次击败后击杀进度应为 2")
	_expect(not main.upgrades_choice_open, "累计击败 2 个敌人时不应打开升级选择")

	spawner.emit_signal(&"enemy_defeated", 10)
	_expect(main.score == 30, "第三个敌人击败后应累计到 30 分")
	_expect(main.upgrades_choice_open, "累计击败 3 个敌人后应打开升级选择")
	_expect(overlay.visible, "升级选择打开后三选一界面应可见")
	_expect(not player.is_physics_processing(), "升级选择期间玩家应暂停")
	_expect(spawner.is_paused, "升级选择期间生成器应暂停")
	if active_bullet != null:
		_expect(not active_bullet.is_physics_processing(), "升级选择期间子弹应停止")
	if setup_enemy != null:
		_expect(not setup_enemy.is_physics_processing(), "升级选择期间敌人应停止")
	_expect(not player.take_damage(1), "升级选择期间玩家不应受伤")
	_expect(player.health == 3, "升级选择期间生命值不应变化")

	spawner.emit_signal(&"enemy_defeated", 10)
	_expect(main.score == 30, "升级选择期间不应继续计分")
	_expect(main.kills_since_last_upgrade == 3, "升级选择期间不应累计新的击杀进度")
	_expect(main.upgrades_chosen == 0, "升级选择期间不应自动选择升级")

	Input.action_press(&"shoot")
	var bullet_count_before_choice := get_nodes_in_group(&"bullets").size()
	rapid_button.emit_signal(&"pressed")
	_expect(not overlay.visible, "选择升级后界面应隐藏")
	_expect(not main.upgrades_choice_open, "选择升级后应退出升级状态")
	_expect(main.kills_since_last_upgrade == 0, "选择升级后击杀进度应清零")
	_expect(main.upgrades_chosen == 1, "完成一次选择后升级计数应为 1")
	_expect(is_equal_approx(player.fire_interval, 0.17), "快速射击应把间隔降为 0.17 秒")
	_expect(player.is_physics_processing(), "选择升级后玩家应恢复运行")
	_expect(not spawner.is_paused, "选择升级后生成器应恢复")
	if active_bullet != null:
		_expect(active_bullet.is_physics_processing(), "选择升级后子弹应恢复移动")
	if setup_enemy != null:
		_expect(setup_enemy.is_physics_processing(), "选择升级后敌人应恢复移动")

	player.call("_physics_process", 1.0 / 60.0)
	_expect(
		get_nodes_in_group(&"bullets").size() == bullet_count_before_choice,
		"恢复瞬间仍按住的同一射击按压不应误触发射击"
	)
	Input.action_release(&"shoot")
	player.call("_physics_process", 1.0 / 60.0)
	Input.action_press(&"shoot")
	player.call("_physics_process", 1.0 / 60.0)
	_expect(
		get_nodes_in_group(&"bullets").size() == bullet_count_before_choice + 1,
		"松开后再次按下射击键应恢复射击"
	)
	Input.action_release(&"shoot")

	spawner.emit_signal(&"enemy_defeated", 10)
	spawner.emit_signal(&"enemy_defeated", 10)
	_expect(not main.upgrades_choice_open, "再次累计击败 2 个敌人时不应触发升级")
	spawner.emit_signal(&"enemy_defeated", 10)
	_expect(main.upgrades_choice_open, "再累计击败 3 个敌人应再次触发升级")
	move_button.emit_signal(&"pressed")
	_expect(
		is_equal_approx(player.move_speed, 260.0 * 1.15),
		"选择灵活移动应把玩家速度提高 15%"
	)
	_expect(main.upgrades_chosen == 2, "完成两次选择后升级计数应为 2")

	spawner.emit_signal(&"enemy_defeated", 10)
	spawner.emit_signal(&"enemy_defeated", 10)
	_expect(not main.upgrades_choice_open, "第三次累计 2 杀时不应触发升级")
	spawner.emit_signal(&"enemy_defeated", 10)
	_expect(main.upgrades_choice_open, "第三次累计 3 杀时应再次触发升级")
	projectile_button.emit_signal(&"pressed")
	_expect(
		is_equal_approx(player.bullet_speed_multiplier, 1.15),
		"选择高速弹丸应把子弹速度倍率提高 15%"
	)
	player.call("_fire_bullet")
	var max_bullet_speed := 0.0
	for bullet in get_nodes_in_group(&"bullets"):
		max_bullet_speed = maxf(max_bullet_speed, float(bullet.speed))
	_expect(
		is_equal_approx(max_bullet_speed, 900.0 * 1.15),
		"高速弹丸升级没有应用到后续生成的子弹"
	)

	player.set_physics_process(false)
	_expect(player.take_damage(1), "升级后第一次受伤应生效")
	player.call("_physics_process", 1.0002)
	_expect(player.take_damage(1), "升级后第二次受伤应生效")
	player.call("_physics_process", 1.0002)
	_expect(player.take_damage(1), "升级后第三次受伤应生效")
	_expect(main.is_game_over, "升级后生命归零仍应正常进入失败状态")

	var restart_event := InputEventAction.new()
	restart_event.action = &"restart"
	restart_event.pressed = true
	main.call("_unhandled_input", restart_event)

	_expect(not overlay.visible, "重新开始后升级界面应隐藏")
	_expect(not main.upgrades_choice_open, "重新开始后不应保留升级暂停状态")
	_expect(main.kills_since_last_upgrade == 0, "重新开始后击杀进度应清零")
	_expect(main.upgrades_chosen == 0, "重新开始后升级计数应清零")
	_expect(main.score == 0, "重新开始后分数应清零")
	_expect(player.health == 3, "重新开始后生命值应恢复为 3")
	_expect(is_equal_approx(player.move_speed, player.base_move_speed), "重开应还原移动速度")
	_expect(is_equal_approx(player.fire_interval, player.base_fire_interval), "重开应还原射速")
	_expect(
		is_equal_approx(player.bullet_speed_multiplier, 1.0),
		"重开应还原子弹速度倍率"
	)
	_expect(player.is_physics_processing(), "重开后玩家应恢复运行")
	_expect(not spawner.is_paused, "重开后生成器不应停留在暂停状态")
	_expect(overlay.get_node_or_null("Center/UpgradeBox/Options") != null, "升级界面节点缺失")
	_expect(
		overlay.get_node("Center/UpgradeBox/Options").get_child_count() == 3,
		"升级界面应保持 3 个可点击选项且不在重开时重复创建"
	)

	Input.action_release(&"shoot")
	_clear_bullets()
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
