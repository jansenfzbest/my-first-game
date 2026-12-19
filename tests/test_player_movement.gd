extends SceneTree

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SUPPORT := preload("res://tests/test_support.gd")

var _failures: PackedStringArray = []


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	_test_input_actions()
	await _test_player_scene()
	_test_main_scene()

	if _failures.is_empty():
		print("M1 smoke: PASS")
		quit(0)
		return

	for failure in _failures:
		push_error("M1 smoke: " + failure)
	quit(1)


func _test_input_actions() -> void:
	var expected_keys := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
	}

	for action_name in expected_keys:
		var action := StringName(action_name)
		_expect(InputMap.has_action(action), "缺少输入动作：%s" % action)
		if not InputMap.has_action(action):
			continue

		var physical_codes: Array[int] = []
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				physical_codes.append((event as InputEventKey).physical_keycode)

		for expected_key in expected_keys[action_name]:
			_expect(
				physical_codes.has(expected_key),
				"动作 %s 缺少按键编码 %d" % [action, expected_key]
			)


func _test_player_scene() -> void:
	var player = PLAYER_SCENE.instantiate()
	_expect(player is CharacterBody2D, "玩家根节点必须是 CharacterBody2D")
	if not player is CharacterBody2D:
		if player != null:
			player.free()
		return

	root.add_child(player)
	var viewport_size: Vector2 = player.get_viewport_rect().size
	_expect(
		player.global_position.is_equal_approx(viewport_size * 0.5),
		"玩家运行时出生点不在当前视口中心"
	)
	_expect(player.get_node_or_null("Visual") != null, "玩家缺少 Visual 占位显示节点")
	_expect(
		player.get_node_or_null("CollisionShape2D") != null,
		"玩家缺少 CollisionShape2D"
	)

	var diagonal: Vector2 = player.call("_limit_direction", Vector2(1.0, 1.0))
	_expect(
		is_equal_approx(diagonal.length(), 1.0),
		"对角输入没有被归一化为单位长度"
	)

	var straight: Vector2 = player.call("_limit_direction", Vector2(1.0, 0.0))
	_expect(
		straight.is_equal_approx(Vector2(1.0, 0.0)),
		"单向输入不应被改变"
	)

	await physics_frame
	player.set_physics_process(false)
	player.global_position = viewport_size * 0.5
	var straight_motion := _measure_motion(player, [&"move_right"], 1)
	_expect(
		straight_motion.x > 0.0 and is_zero_approx(straight_motion.y),
		"按住 move_right 后玩家没有向右移动"
	)

	player.global_position = viewport_size * 0.5
	var diagonal_motion := _measure_motion(
		player,
		[&"move_right", &"move_down"],
		1
	)
	_expect(
		diagonal_motion.x > 0.0 and diagonal_motion.y > 0.0,
		"同时按住 move_right 和 move_down 后玩家没有向右下移动"
	)
	_expect(
		is_equal_approx(straight_motion.length(), diagonal_motion.length()),
		"相同物理帧数下，对角移动距离与直线移动距离不一致：直线 %.4f，对角 %.4f"
		% [straight_motion.length(), diagonal_motion.length()]
	)

	var expected_tick_distance: float = (
		player.move_speed / float(Engine.physics_ticks_per_second)
	)
	_expect(
		absf(straight_motion.length() - expected_tick_distance) <= 0.01,
		"玩家移动速度与脚本配置明显不符"
	)

	var radius: float = player.boundary_radius
	var minimum := Vector2(radius, radius)
	var maximum := viewport_size - minimum

	player.global_position = Vector2(-1000.0, -1000.0)
	player.call("_clamp_to_viewport")
	_expect(
		player.global_position.is_equal_approx(minimum),
		"玩家越过左上边界时未限制到视口内"
	)

	player.global_position = Vector2(100000.0, 100000.0)
	player.call("_clamp_to_viewport")
	_expect(
		player.global_position.is_equal_approx(maximum),
		"玩家越过右下边界时未限制到视口内"
	)

	root.remove_child(player)
	player.free()


func _measure_motion(player, actions: Array[StringName], tick_count: int) -> Vector2:
	var start: Vector2 = player.global_position
	for action in actions:
		Input.action_press(action)
	for _tick in range(tick_count):
		player.call("_physics_process", 1.0 / float(Engine.physics_ticks_per_second))
	for action in actions:
		Input.action_release(action)
	return player.global_position - start


func _test_main_scene() -> void:
	var main = MAIN_SCENE.instantiate()
	var temp_context := TEST_SUPPORT.prepare_main(main, "m1")
	root.add_child(main)
	var player_in_main = main.get_node_or_null("Player")
	_expect(
		player_in_main is CharacterBody2D,
		"主场景没有实例化 CharacterBody2D 玩家"
	)
	if player_in_main is CharacterBody2D:
		var viewport_size: Vector2 = player_in_main.get_viewport_rect().size
		_expect(
			player_in_main.global_position.is_equal_approx(viewport_size * 0.5),
			"主场景中的玩家出生点不在当前视口中心"
		)
	root.remove_child(main)
	main.free()
	TEST_SUPPORT.cleanup_main(temp_context)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
