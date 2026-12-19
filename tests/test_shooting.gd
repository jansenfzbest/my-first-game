extends SceneTree

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const BULLET_SCENE := preload("res://scenes/bullet.tscn")

var _failures: PackedStringArray = []


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	_test_shoot_input()
	_test_aim_rotation()
	_test_shooting_and_cooldown()
	_test_bullet_motion_and_cleanup()

	if _failures.is_empty():
		print("M2 regression: PASS")
		quit(0)
		return

	for failure in _failures:
		push_error("M2 regression: " + failure)
	quit(1)


func _test_shoot_input() -> void:
	var action := &"shoot"
	_expect(InputMap.has_action(action), "缺少输入动作：shoot")
	if not InputMap.has_action(action):
		return

	var has_left_mouse := false
	for event in InputMap.action_get_events(action):
		if event is InputEventMouseButton:
			var mouse_event := event as InputEventMouseButton
			if mouse_event.button_index == MOUSE_BUTTON_LEFT:
				has_left_mouse = true
				break
	_expect(has_left_mouse, "shoot 动作没有绑定鼠标左键")


func _test_aim_rotation() -> void:
	var player = PLAYER_SCENE.instantiate()
	root.add_child(player)

	var visual: Node2D = player.get_node("Visual")
	player.call("_aim_at", player.global_position + Vector2(0.0, 100.0))
	var aim_direction: Vector2 = player.aim_direction
	_expect(aim_direction.is_equal_approx(Vector2.DOWN), "鼠标在正下方时瞄准方向不正确")
	_expect(
		is_equal_approx(visual.rotation, PI * 0.5),
		"瞄准正下方时玩家占位图形没有旋转 90 度"
	)
	_expect(is_zero_approx(player.rotation), "瞄准时不应旋转 CharacterBody2D 根节点")

	player.call("_aim_at", player.global_position + Vector2(-100.0, 0.0))
	aim_direction = player.aim_direction
	_expect(aim_direction.is_equal_approx(Vector2.LEFT), "鼠标在正左方时瞄准方向不正确")
	_expect(
		is_equal_approx(absf(visual.rotation), PI),
		"瞄准正左方时玩家占位图形没有朝向左侧"
	)

	root.remove_child(player)
	player.free()


func _test_shooting_and_cooldown() -> void:
	var player = PLAYER_SCENE.instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	var step: float = 1.0 / float(Engine.physics_ticks_per_second)

	Input.action_press(&"shoot")
	player.call("_physics_process", step)
	var bullets := get_nodes_in_group(&"bullets")
	_expect(bullets.size() == 1, "按住左键后的第一个物理帧应生成 1 发子弹")
	if bullets.size() == 1:
		var bullet = bullets[0]
		var aim_direction: Vector2 = player.aim_direction
		_expect(
			bullet.direction.is_equal_approx(aim_direction),
			"子弹方向与玩家当前瞄准方向不一致"
		)
		_expect(
			bullet.global_position.is_equal_approx(
				player.global_position + aim_direction * player.bullet_spawn_distance
			),
			"子弹生成位置不在玩家瞄准方向的前方"
		)

	for _tick in range(11):
		player.call("_physics_process", step)
	_expect(
		get_nodes_in_group(&"bullets").size() == 1,
		"射速冷却尚未结束时不应提前生成第二发子弹"
	)

	player.call("_physics_process", step)
	_expect(
		get_nodes_in_group(&"bullets").size() == 2,
		"按住左键并经过一个完整冷却后应生成第二发子弹"
	)

	Input.action_release(&"shoot")
	player.call("_physics_process", step)
	_expect(
		get_nodes_in_group(&"bullets").size() == 2,
		"松开左键后不应继续生成子弹"
	)

	Input.action_release(&"shoot")
	_clear_bullets()
	root.remove_child(player)
	player.free()


func _test_bullet_motion_and_cleanup() -> void:
	var bullet = BULLET_SCENE.instantiate()
	root.add_child(bullet)
	bullet.launch(Vector2(10.0, 0.0))

	_expect(
		bullet.direction.is_equal_approx(Vector2.RIGHT),
		"子弹方向没有归一化为单位向量"
	)
	_expect(
		is_zero_approx(bullet.rotation),
		"向右发射时子弹朝向不正确"
	)

	var viewport_size: Vector2 = bullet.get_viewport_rect().size
	bullet.global_position = Vector2(8.0, viewport_size.y * 0.5)
	var step: float = 1.0 / float(Engine.physics_ticks_per_second)
	var start: Vector2 = bullet.global_position
	bullet.call("_physics_process", step)
	var expected_motion := Vector2(bullet.speed * step, 0.0)
	_expect(
		(bullet.global_position - start).is_equal_approx(expected_motion),
		"子弹没有沿瞄准方向按设定速度移动"
	)

	_expect(
		bullet.call("_is_outside_viewport", Vector2(-1.0, viewport_size.y * 0.5)),
		"位于视口左侧之外的子弹未被判定为离屏"
	)
	_expect(
		bullet.call("_is_outside_viewport", Vector2(viewport_size.x, viewport_size.y * 0.5)),
		"位于视口右侧之外的子弹未被判定为离屏"
	)
	_expect(
		not bullet.call("_is_outside_viewport", viewport_size * 0.5),
		"视口内部的子弹被误判为离屏"
	)

	bullet.global_position = Vector2(viewport_size.x + 100.0, viewport_size.y * 0.5)
	bullet.call("_physics_process", 0.0)
	_expect(bullet.is_queued_for_deletion(), "子弹离开当前视口后没有进入销毁队列")


func _clear_bullets() -> void:
	for bullet in get_nodes_in_group(&"bullets"):
		if not is_instance_valid(bullet) or bullet.is_queued_for_deletion():
			continue
		root.remove_child(bullet)
		bullet.free()


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
