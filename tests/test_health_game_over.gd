extends SceneTree

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SUPPORT := preload("res://tests/test_support.gd")

var _failures: PackedStringArray = []


func _initialize() -> void:
	root.size = Vector2i(1152, 648)
	call_deferred("_run_tests")


func _run_tests() -> void:
	_test_restart_input()
	await _test_contact_damage_and_invulnerability()
	await _test_game_over_final_score_and_restart()

	if _failures.is_empty():
		print("M3c regression: PASS")
		quit(0)
		return

	for failure in _failures:
		push_error("M3c regression: " + failure)
	quit(1)


func _test_restart_input() -> void:
	var action := &"restart"
	_expect(InputMap.has_action(action), "缺少输入动作：restart")
	if not InputMap.has_action(action):
		return

	var has_enter := false
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key_event := event as InputEventKey
			if key_event.physical_keycode == KEY_ENTER:
				has_enter = true
				break
	_expect(has_enter, "restart 动作没有绑定 Enter 键")


func _test_contact_damage_and_invulnerability() -> void:
	var player = PLAYER_SCENE.instantiate()
	root.add_child(player)
	_expect(player.health == 3, "玩家初始生命值应为 3")
	_expect(player.max_health == 3, "玩家最大生命值应为 3")
	_expect(
		is_equal_approx(player.invulnerability_duration, 1.0),
		"玩家无敌时间应为 1 秒"
	)
	_expect(player.get_node_or_null("Hurtbox") != null, "玩家缺少接触伤害 Hurtbox")

	var enemy = ENEMY_SCENE.instantiate()
	enemy.global_position = player.global_position
	root.add_child(enemy)
	enemy.set_physics_process(false)

	await physics_frame
	await physics_frame

	_expect(player.health == 2, "敌人接触玩家后生命值应从 3 降为 2")
	_expect(player.is_invulnerable(), "玩家受伤后应进入无敌状态")
	_expect(
		not player.take_damage(1),
		"无敌期间再次受到伤害时 take_damage() 应拒绝扣血"
	)
	_expect(player.health == 2, "无敌期间不应再次扣除生命值")

	player.set_physics_process(false)
	player.call("_physics_process", 0.5)
	_expect(player.health == 2, "受伤后 0.5 秒内不应再次扣血")
	player.call("_physics_process", 0.5002)
	_expect(player.health == 1, "持续接触满 1 秒后应再次扣除 1 点生命值")

	root.remove_child(enemy)
	enemy.free()
	root.remove_child(player)
	player.free()


func _test_game_over_final_score_and_restart() -> void:
	var main = MAIN_SCENE.instantiate()
	var temp_context := TEST_SUPPORT.prepare_main(main, "m3c")
	root.add_child(main)
	main.start_new_game()
	await process_frame
	await process_frame

	var player = main.get_node("Player")
	var spawner = main.get_node("EnemySpawner")
	var score_label: Label = main.get_node("HUD/ScoreLabel")
	var health_label: Label = main.get_node("HUD/HealthLabel")
	var game_over_label: Label = main.get_node("HUD/GameOverLabel")

	var setup_enemies := get_nodes_in_group(&"enemies")
	_expect(setup_enemies.size() == 1, "主场景启动后应有 1 个敌人")
	var initial_enemy
	if setup_enemies.size() == 1:
		initial_enemy = setup_enemies[0]
		initial_enemy.set_physics_process(false)
		initial_enemy.global_position = Vector2(1000.0, 1000.0)
		await physics_frame
	player.reset_run()
	player.set_physics_process(false)
	await process_frame

	_expect(score_label.text == "SCORE: 0", "主场景初始得分文本不正确")
	_expect(health_label.text == "HEALTH: 3 / 3", "主场景初始生命文本不正确")
	_expect(not game_over_label.visible, "新游戏开始时失败文本应隐藏")

	spawner.emit_signal(&"enemy_defeated", 10)
	_expect(main.score == 10, "主场景没有累计敌人击败得分")
	_expect(score_label.text == "SCORE: 10", "主场景得分文本没有更新")

	if initial_enemy != null:
		initial_enemy.set_physics_process(true)
	_expect(player.take_damage(1), "第一次受伤应生效")
	player.call("_physics_process", 1.0002)
	_expect(player.take_damage(1), "第二次受伤应生效")
	player.call("_physics_process", 1.0002)
	_expect(player.take_damage(1), "第三次受伤应生效")

	_expect(player.health == 0, "三次接触伤害后玩家生命值应为 0")
	_expect(main.is_game_over, "玩家生命归零后主场景应进入失败状态")
	_expect(health_label.text == "HEALTH: 0 / 3", "失败后生命文本应更新为 0")
	_expect(game_over_label.visible, "失败后应显示失败文本")
	_expect(
		"FINAL SCORE: 10" in game_over_label.text,
		"失败文本应显示最终得分 FINAL SCORE: 10"
	)
	_expect("PRESS ENTER TO RESTART" in game_over_label.text, "失败文本应提示按 Enter 重开")
	_expect(not spawner.is_active, "失败后生成器应停止继续生成敌人")

	for enemy in get_nodes_in_group(&"enemies"):
		_expect(not enemy.is_physics_processing(), "失败后现有敌人应停止运行")

	var old_enemy_ids: Array[int] = []
	for enemy in get_nodes_in_group(&"enemies"):
		old_enemy_ids.append(enemy.get_instance_id())

	var restart_event := InputEventAction.new()
	restart_event.action = &"restart"
	restart_event.pressed = true
	main.call("_unhandled_input", restart_event)

	_expect(not main.is_game_over, "按 Enter 后应退出失败状态")
	_expect(main.score == 0, "重新开始后分数应清零")
	_expect(player.health == 3, "重新开始后玩家生命值应恢复为 3")
	_expect(player.is_physics_processing(), "重新开始后玩家应恢复运行")
	_expect(spawner.is_active, "重新开始后生成器应恢复工作")
	_expect(score_label.text == "SCORE: 0", "重新开始后得分文本应恢复为 0")
	_expect(health_label.text == "HEALTH: 3 / 3", "重新开始后生命文本应恢复")
	_expect(not game_over_label.visible, "重新开始后失败文本应隐藏")

	await process_frame
	var next_enemies := get_nodes_in_group(&"enemies")
	_expect(next_enemies.size() == 1, "重新开始后应生成新的 1 个敌人")
	if next_enemies.size() == 1:
		_expect(
			not old_enemy_ids.has(next_enemies[0].get_instance_id()),
			"重新开始后应使用新敌人实例"
		)

	root.remove_child(main)
	main.free()
	TEST_SUPPORT.cleanup_main(temp_context)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
