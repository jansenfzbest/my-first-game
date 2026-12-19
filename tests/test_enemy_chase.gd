extends SceneTree

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const MAIN_SCENE := preload("res://scenes/main.tscn")
const SPAWNER_SCRIPT := preload("res://scripts/enemy_spawner.gd")
const TEST_SUPPORT := preload("res://tests/test_support.gd")

var _failures: PackedStringArray = []


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	await _test_spawner_edges()
	await _test_enemy_chases_lower_speed()
	await _test_main_scene_spawns_enemy()

	if _failures.is_empty():
		print("M3a regression: PASS")
		quit(0)
		return

	for failure in _failures:
		push_error("M3a regression: " + failure)
	quit(1)


func _test_spawner_edges() -> void:
	var spawner := Node.new()
	spawner.set_script(SPAWNER_SCRIPT)
	root.add_child(spawner)
	await process_frame

	var viewport_size: Vector2 = spawner.get_viewport().get_visible_rect().size
	var inset: float = spawner.edge_inset
	var safe_inset := minf(inset, minf(viewport_size.x, viewport_size.y) * 0.5)
	var expected_positions := [
		Vector2(viewport_size.x * 0.5, safe_inset),
		Vector2(viewport_size.x - safe_inset, viewport_size.y * 0.5),
		Vector2(viewport_size.x * 0.5, viewport_size.y - safe_inset),
		Vector2(safe_inset, viewport_size.y * 0.5),
	]

	var enemies := get_nodes_in_group(&"enemies")
	_expect(enemies.size() == 1, "生成器进入场景树后应自动生成 1 个敌人")
	if enemies.size() == 1:
		_expect(
			enemies[0].global_position.is_equal_approx(expected_positions[0]),
			"启动生成的敌人不在当前视口顶部边缘"
		)

	for edge_index in range(1, 4):
		var enemy = spawner.call("spawn_enemy")
		_expect(enemy != null, "spawn_enemy() 未返回敌人节点")
		if enemy != null:
			_expect(
				enemy.global_position.is_equal_approx(expected_positions[edge_index]),
				"第 %d 个边缘生成位置不正确" % (edge_index + 1)
			)

	for enemy in get_nodes_in_group(&"enemies"):
		var position: Vector2 = enemy.global_position
		var on_edge := (
			is_equal_approx(position.x, safe_inset)
			or is_equal_approx(position.x, viewport_size.x - safe_inset)
			or is_equal_approx(position.y, safe_inset)
			or is_equal_approx(position.y, viewport_size.y - safe_inset)
		)
		_expect(on_edge, "生成的敌人没有位于当前视口边缘")

	_clear_enemies()
	root.remove_child(spawner)
	spawner.free()


func _test_enemy_chases_lower_speed() -> void:
	var player = PLAYER_SCENE.instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(player.boundary_radius, player.boundary_radius)

	var viewport_size: Vector2 = player.get_viewport_rect().size
	var enemy = ENEMY_SCENE.instantiate()
	enemy.global_position = viewport_size - Vector2(14.0, 14.0)
	root.add_child(enemy)
	enemy.set_physics_process(false)
	await physics_frame

	_expect(enemy.get_node_or_null("Visual") != null, "敌人缺少红色占位显示节点")
	_expect(
		enemy.get_node_or_null("CollisionShape2D") != null,
		"敌人缺少 CollisionShape2D"
	)
	_expect(enemy.target == player, "敌人没有解析到 ../Player 追击目标")
	_expect(
		enemy.move_speed < player.move_speed,
		"敌人移动速度必须低于玩家移动速度"
	)

	var step: float = 1.0 / float(Engine.physics_ticks_per_second)
	var expected_step_distance: float = enemy.move_speed * step
	var previous_distance: float = enemy.global_position.distance_to(player.global_position)

	for _tick in range(4):
		var before: Vector2 = enemy.global_position
		var player_position: Vector2 = player.global_position
		var expected_direction: Vector2 = (player_position - before).normalized()
		enemy.call("_physics_process", step)
		var motion: Vector2 = enemy.global_position - before
		_expect(
			absf(motion.length() - expected_step_distance) <= 0.05,
			"敌人单步移动距离与设定速度不一致：实际 %.4f，期望 %.4f，速度 %.1f"
			% [motion.length(), expected_step_distance, enemy.move_speed]
		)
		_expect(
			motion.length_squared() > 0.0
			and motion.normalized().dot(expected_direction) > 0.999,
			"敌人没有朝玩家方向移动"
		)

		var current_distance: float = enemy.global_position.distance_to(player.global_position)
		_expect(
			current_distance < previous_distance - 0.05,
			"敌人没有持续缩短与玩家的距离"
		)
		previous_distance = current_distance

	root.remove_child(enemy)
	enemy.free()
	root.remove_child(player)
	player.free()


func _test_main_scene_spawns_enemy() -> void:
	var main = MAIN_SCENE.instantiate()
	var temp_context := TEST_SUPPORT.prepare_main(main, "m3a")
	root.add_child(main)
	main.start_new_game()
	await process_frame
	var spawner = main.get_node_or_null("EnemySpawner")
	_expect(spawner != null, "主场景缺少 EnemySpawner 节点")
	_expect(
		get_nodes_in_group(&"enemies").size() == 1,
		"主场景启动后没有自动生成 1 个敌人"
	)
	root.remove_child(main)
	main.free()
	TEST_SUPPORT.cleanup_main(temp_context)


func _clear_enemies() -> void:
	for enemy in get_nodes_in_group(&"enemies"):
		if not is_instance_valid(enemy):
			continue
		var parent := enemy.get_parent()
		if parent != null:
			parent.remove_child(enemy)
		enemy.free()


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
