extends SceneTree

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SUPPORT := preload("res://tests/test_support.gd")

var _failures: PackedStringArray = []


func _initialize() -> void:
	root.size = Vector2i(1152, 648)
	call_deferred("_run_tests")


func _run_tests() -> void:
	_test_player_visual_feedback()
	await _test_main_visual_feedback()

	if _failures.is_empty():
		print("M4a regression: PASS")
		quit(0)
		return

	for failure in _failures:
		push_error("M4a regression: " + failure)
	quit(1)


func _test_player_visual_feedback() -> void:
	var player = PLAYER_SCENE.instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	var visual: Polygon2D = player.get_node("Visual")

	_expect(visual.modulate.is_equal_approx(Color.WHITE), "玩家初始颜色应恢复正常")
	_expect(player.take_damage(1), "玩家第一次受伤应生效")
	_expect(
		visual.modulate.is_equal_approx(player.hurt_flash_color),
		"玩家实际扣血后应立即显示受伤闪烁颜色"
	)

	player.call("_physics_process", 0.05)
	_expect(
		visual.modulate.is_equal_approx(player.hurt_flash_color),
		"短促受伤闪烁在持续时间内不应提前消失"
	)
	player.call("_physics_process", 0.08)
	_expect(
		visual.modulate.is_equal_approx(player.invulnerability_tint_color),
		"受伤闪烁结束后无敌期间应显示保护状态颜色"
	)
	_expect(player.is_invulnerable(), "视觉反馈不应缩短 1 秒无敌时间")

	player.call("_physics_process", 0.9)
	_expect(not player.is_invulnerable(), "无敌时间结束后应退出保护状态")
	_expect(visual.modulate.is_equal_approx(Color.WHITE), "无敌结束后玩家颜色应恢复正常")

	_expect(player.take_damage(1), "无敌结束后的伤害应生效")
	player.reset_run()
	_expect(visual.modulate.is_equal_approx(Color.WHITE), "重新开始时玩家颜色应恢复正常")
	_expect(player.health == 3, "重新开始应恢复 3 点生命")

	root.remove_child(player)
	player.free()


func _test_main_visual_feedback() -> void:
	var main = MAIN_SCENE.instantiate()
	var temp_context := TEST_SUPPORT.prepare_main(main, "m4a")
	root.add_child(main)
	main.start_new_game()
	await process_frame
	await process_frame

	var title: Label = main.get_node("Title")
	var hud: CanvasLayer = main.get_node("HUD")
	var score_label: Label = hud.get_node("ScoreLabel")
	var health_label: Label = hud.get_node("HealthLabel")
	var game_over_label: Label = hud.get_node("GameOverLabel")
	var player = main.get_node("Player")
	var spawner = main.get_node("EnemySpawner")
	var effects = main.get_node("VisualEffects")
	var camera = main.get_node("ScreenShake")

	_expect(not title.visible, "M0 居中标题在正常游玩时应隐藏")
	_expect(hud != null, "HUD 应位于 CanvasLayer 中以避免跟随屏幕震动")
	_expect(score_label != null and health_label != null, "HUD 得分或生命文本缺失")
	_expect(game_over_label != null, "失败文本缺失")
	_expect(camera is Camera2D, "缺少用于屏幕震动的 Camera2D")

	var setup_enemies := get_nodes_in_group(&"enemies")
	var setup_enemy
	if setup_enemies.size() == 1:
		setup_enemy = setup_enemies[0]
		setup_enemy.set_physics_process(false)
		setup_enemy.global_position = Vector2(1000.0, 1000.0)
		await physics_frame
	player.reset_run()
	player.set_physics_process(false)
	await process_frame

	var hud_position_before: Vector2 = score_label.global_position
	camera.call("trigger_shake", 1.0, 0.12)
	_expect(camera.call("is_shaking"), "触发后屏幕震动应处于激活状态")
	var offset_during_shake: Vector2 = camera.offset
	_expect(offset_during_shake.length() > 0.0, "屏幕震动激活时相机偏移应非零")
	var hud_position_during_shake: Vector2 = score_label.global_position
	_expect(
		hud_position_before.is_equal_approx(hud_position_during_shake),
		"屏幕震动不应移动 HUD"
	)
	camera.call("_process", 0.2)
	_expect(not camera.call("is_shaking"), "震动持续时间结束后应停止")
	_expect(camera.offset.length() <= 0.0001, "屏幕震动结束后相机偏移应恢复为零")

	player.call("_fire_bullet")
	var bullets := get_nodes_in_group(&"bullets")
	_expect(bullets.size() == 1, "测试中应生成 1 发子弹以触发命中反馈")
	if bullets.size() == 1 and setup_enemy != null:
		bullets[0].call("_on_body_entered", setup_enemy)
	spawner.stop_spawning()

	var effect_kinds: Array[StringName] = []
	for effect in get_nodes_in_group(&"temporary_effects"):
		if is_instance_valid(effect):
			effect_kinds.append(effect.get_meta(&"effect_kind"))
	_expect(effect_kinds.has(&"hit_flash"), "子弹命中敌人时没有创建命中闪光")
	_expect(effect_kinds.has(&"defeat_particles"), "敌人被击败时没有创建粒子效果")
	_expect(camera.call("is_shaking"), "敌人被击败时应触发轻微屏幕震动")

	var effect_wait: float = maxf(
		float(effects.get("hit_flash_duration")),
		float(effects.get("defeat_particles_lifetime"))
	) + 0.3
	await create_timer(effect_wait).timeout
	await process_frame
	_expect(
		get_nodes_in_group(&"temporary_effects").is_empty(),
		"命中闪光和击败粒子没有自动清理"
	)
	_expect(not camera.call("is_shaking"), "击败震动结束后应停止")
	_expect(camera.offset.length() <= 0.0001, "击败震动结束后相机偏移应恢复为零")

	var player_visual: Polygon2D = player.get_node("Visual")
	_expect(player.take_damage(1), "主场景中玩家受伤应生效")
	_expect(
		player_visual.modulate.is_equal_approx(player.hurt_flash_color),
		"主场景中玩家受伤后没有显示闪烁反馈"
	)
	_expect(camera.call("is_shaking"), "玩家受伤时应触发轻微屏幕震动")

	var shake_wait: float = float(camera.get("default_duration")) + 0.1
	await create_timer(shake_wait).timeout
	_expect(not camera.call("is_shaking"), "受伤震动结束后应停止")
	_expect(camera.offset.length() <= 0.0001, "受伤震动结束后相机偏移应恢复为零")

	root.remove_child(main)
	main.free()
	TEST_SUPPORT.cleanup_main(temp_context)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
