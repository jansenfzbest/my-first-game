extends SceneTree

const MAIN_SCENE := preload("res://scenes/main.tscn")
const BULLET_SCENE := preload("res://scenes/bullet.tscn")
const TEST_SUPPORT := preload("res://tests/test_support.gd")

var _failures: PackedStringArray = []


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	await _test_bullet_hit_scores_and_respawns()

	if _failures.is_empty():
		print("M3b regression: PASS")
		quit(0)
		return

	for failure in _failures:
		push_error("M3b regression: " + failure)
	quit(1)


func _test_bullet_hit_scores_and_respawns() -> void:
	var main = MAIN_SCENE.instantiate()
	var temp_context := TEST_SUPPORT.prepare_main(main, "m3b")
	root.add_child(main)
	main.start_new_game()
	await process_frame
	await process_frame

	var score_label: Label = main.get_node("HUD/ScoreLabel")
	_expect(score_label.text == "SCORE: 0", "主场景初始得分文本应为 SCORE: 0")
	_expect(main.score == 0, "主场景初始分数应为 0")

	var enemies := get_nodes_in_group(&"enemies")
	_expect(enemies.size() == 1, "主场景启动后应存在 1 个敌人用于命中测试")
	if enemies.size() != 1:
		root.remove_child(main)
		main.free()
		TEST_SUPPORT.cleanup_main(temp_context)
		return

	var first_enemy = enemies[0]
	var first_enemy_id: int = first_enemy.get_instance_id()
	first_enemy.set_physics_process(false)
	_expect(first_enemy.collision_layer == 2, "敌人应位于碰撞层 2")

	var bullet = BULLET_SCENE.instantiate()
	_expect(bullet.collision_mask == 2, "子弹应只检测碰撞层 2 的敌人")
	bullet.speed = 0.0
	main.add_child(bullet)
	bullet.global_position = first_enemy.global_position

	await physics_frame
	await physics_frame
	await process_frame
	await process_frame

	_expect(not is_instance_valid(first_enemy), "子弹命中后敌人节点没有被销毁")
	_expect(not is_instance_valid(bullet), "子弹命中敌人后自身没有被销毁")
	_expect(main.score == 10, "击败一个基础敌人后分数应增加 10")
	_expect(score_label.text == "SCORE: 10", "得分文本没有在命中后更新为 SCORE: 10")

	var next_enemies := get_nodes_in_group(&"enemies")
	_expect(next_enemies.size() == 1, "敌人被击败后生成器没有继续生成 1 个敌人")
	if next_enemies.size() == 1:
		_expect(
			next_enemies[0].get_instance_id() != first_enemy_id,
			"击杀后仍保留原敌人实例，没有生成新敌人"
		)

	root.remove_child(main)
	main.free()
	TEST_SUPPORT.cleanup_main(temp_context)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
