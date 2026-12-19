extends SceneTree

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BULLET_SCENE := preload("res://scenes/bullet.tscn")
const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SUPPORT := preload("res://tests/test_support.gd")

var _failures: PackedStringArray = []


func _initialize() -> void:
	root.size = Vector2i(1152, 648)
	call_deferred("_run_tests")


func _run_tests() -> void:
	await _test_character_and_bullet_art()
	await _test_vivid_responsive_background()

	if _failures.is_empty():
		print("M6a regression: PASS")
		quit(0)
		return

	for failure in _failures:
		push_error("M6a regression: " + failure)
	quit(1)


func _test_character_and_bullet_art() -> void:
	var player = PLAYER_SCENE.instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	await process_frame

	var player_visual: Polygon2D = player.get_node("Visual")
	var player_art: Node2D = player_visual.get_node_or_null("ArtRoot")
	var player_palette := PackedColorArray()
	_expect(player_art != null, "玩家 Visual 下缺少程序化美术节点 ArtRoot")
	if player_art != null:
		_expect(player_art.has_method("get_palette"), "玩家美术节点缺少调色板查询")
		_expect(int(player_art.call("get_layer_count")) >= 10, "玩家美术应有足够的多层细节")
		player_palette = player_art.call("get_palette")
		_expect(player_palette.size() >= 8, "玩家美术颜色层次不足")
		_expect(_unique_color_count(player_palette) >= 8, "玩家美术调色板颜色重复过多")
		_expect(player_art.position.length() <= 0.001, "玩家美术节点未以身体中心为原点")

	player.call("_aim_at", player.global_position + Vector2.DOWN)
	_expect(
		is_equal_approx(player_visual.rotation, PI * 0.5),
		"可爱玩家视觉没有继续随瞄准方向旋转"
	)
	_expect(is_zero_approx(player.rotation), "玩家 CharacterBody2D 根节点不应随瞄准旋转")
	_expect(player_visual.modulate.is_equal_approx(Color.WHITE), "玩家初始 modulate 应为白色")

	var player_shape: CircleShape2D = player.get_node("CollisionShape2D").shape as CircleShape2D
	var player_hurt_shape: CircleShape2D = player.get_node("Hurtbox/CollisionShape2D").shape as CircleShape2D
	_expect(is_equal_approx(player_shape.radius, 18.0), "玩家碰撞半径不应改变")
	_expect(is_equal_approx(player_hurt_shape.radius, 20.0), "玩家 Hurtbox 半径不应改变")
	_expect(player.collision_layer == 1 and player.collision_mask == 3, "玩家碰撞层/掩码不应改变")
	_expect(is_equal_approx(player.move_speed, 260.0), "玩家移动速度不应改变")
	_expect(is_equal_approx(player.fire_interval, 0.2), "玩家射击间隔不应改变")
	_expect(is_equal_approx(player.bullet_spawn_distance, 24.0), "子弹生成距离不应改变")
	_expect(player.max_health == 3 and player.contact_damage == 1, "玩家生命/接触伤害不应改变")
	_expect(is_equal_approx(player.invulnerability_duration, 1.0), "玩家无敌时间不应改变")

	var enemy = ENEMY_SCENE.instantiate()
	enemy.global_position = player.global_position + Vector2(120.0, 0.0)
	root.add_child(enemy)
	await process_frame
	enemy.set_physics_process(false)

	var enemy_visual: Polygon2D = enemy.get_node("Visual")
	var enemy_art: Node2D = enemy_visual.get_node_or_null("ArtRoot")
	_expect(enemy_art != null, "敌人 Visual 下缺少程序化怪物美术节点 ArtRoot")
	if enemy_art != null:
		_expect(enemy_art.has_method("get_palette"), "怪物美术节点缺少调色板查询")
		_expect(int(enemy_art.call("get_layer_count")) >= 9, "怪物美术应有清楚的多层轮廓")
		var enemy_palette: PackedColorArray = enemy_art.call("get_palette")
		_expect(enemy_palette.size() >= 8, "怪物美术颜色层次不足")
		_expect(_shared_color_count(player_palette, enemy_palette) == 0, "玩家与怪物应使用明显不同的配色")
		_expect(enemy_art.position.length() <= 0.001, "怪物美术节点未以碰撞中心为原点")

	var enemy_shape: CircleShape2D = enemy.get_node("CollisionShape2D").shape as CircleShape2D
	_expect(enemy_shape != null and is_equal_approx(enemy_shape.radius, 16.0), "敌人碰撞半径不应改变")
	_expect(enemy.collision_layer == 2 and enemy.collision_mask == 3, "敌人碰撞层/掩码不应改变")
	_expect(enemy.is_in_group(&"enemies"), "敌人不再位于 enemies 分组")
	_expect(is_equal_approx(enemy.move_speed, 120.0), "敌人速度不应改变")
	_expect(enemy.score_value == 10, "敌人基础分值不应改变")

	enemy.call("_physics_process", 1.0 / float(Engine.physics_ticks_per_second))
	_expect(
		absf(absf(enemy_visual.rotation) - PI) <= 0.01,
		"怪物视觉应朝向追击方向，但不旋转 CharacterBody2D"
	)
	_expect(is_zero_approx(enemy.rotation), "敌人 CharacterBody2D 根节点不应被旋转")

	var bullet = BULLET_SCENE.instantiate()
	root.add_child(bullet)
	await process_frame
	bullet.set_physics_process(false)
	_expect(bullet.get_node_or_null("Outline") is Polygon2D, "子弹缺少高对比深色描边层")
	_expect(bullet.get_node_or_null("Visual") is Polygon2D, "子弹缺少亮色主体层")
	_expect(bullet.get_node_or_null("Core") is Polygon2D, "子弹缺少高亮核心层")
	var bullet_shape: CircleShape2D = bullet.get_node("CollisionShape2D").shape as CircleShape2D
	_expect(bullet_shape != null and is_equal_approx(bullet_shape.radius, 4.0), "子弹碰撞半径不应改变")
	_expect(bullet.collision_layer == 4 and bullet.collision_mask == 2, "子弹碰撞层/掩码不应改变")
	_expect(is_equal_approx(bullet.speed, 900.0), "子弹速度不应改变")

	root.remove_child(bullet)
	bullet.free()
	root.remove_child(enemy)
	enemy.free()
	root.remove_child(player)
	player.free()


func _test_vivid_responsive_background() -> void:
	var main = MAIN_SCENE.instantiate()
	var temp_context := TEST_SUPPORT.prepare_main(main, "m6a")
	root.add_child(main)
	await process_frame
	await process_frame

	var background = main.get_node_or_null("ArenaBackground") as Control
	var player = main.get_node("Player")
	var game_over_label: Label = main.get_node("HUD/GameOverLabel")
	var game_over_backplate = game_over_label.get_node_or_null("Backplate") as ColorRect
	_expect(background != null, "主场景缺少 ArenaBackground 彩色场景层")
	_expect(game_over_backplate != null, "失败提示缺少提高鲜艳场景可读性的背板")
	if game_over_backplate != null:
		_expect(
			game_over_backplate.mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"失败提示背板不能拦截鼠标输入"
		)
		_expect(game_over_backplate.color.a >= 0.3, "失败提示背板应具有足够遮罩对比度")
	_expect(main.upgrade_kill_threshold == 3, "升级阈值不应被视觉改造改变")
	if background == null:
		root.remove_child(main)
		main.free()
		TEST_SUPPORT.cleanup_main(temp_context)
		return

	_expect(background.visible, "ArenaBackground 应默认可见")
	_expect(background.mouse_filter == Control.MOUSE_FILTER_IGNORE, "背景不能拦截鼠标输入")
	_expect(
		background.get_index() > main.get_node("Background").get_index()
		and background.get_index() < player.get_index(),
		"ArenaBackground 应位于玩家与战斗对象之前绘制"
	)
	var palette: PackedColorArray = background.call("get_palette")
	_expect(palette.size() >= 10, "背景调色板应包含丰富的鲜艳颜色")
	_expect(_unique_color_count(palette) >= 10, "背景调色板应具有足够颜色层次")
	var decorations: PackedStringArray = background.call("get_decoration_kinds")
	_expect(decorations.size() >= 6, "背景应包含多类场景装饰而非单一色块")
	_expect(int(background.call("get_visual_layer_count")) >= 6, "背景应包含多级视觉绘制层")
	_expect(
		is_zero_approx(background.anchor_left)
		and is_zero_approx(background.anchor_top)
		and is_equal_approx(background.anchor_right, 1.0)
		and is_equal_approx(background.anchor_bottom, 1.0),
		"ArenaBackground 应使用全屏锚点契约"
	)
	background.position = Vector2.ZERO
	background.size = Vector2(1152.0, 648.0)
	_expect(
		int(background.call("get_floor_cell_count")) >= 20,
		"宽视口中央战斗区应绘制地面图案：cells=%d bg=%s viewport=%s"
		% [
			int(background.call("get_floor_cell_count")),
			background.size,
			root.get_visible_rect().size,
		]
	)

	main.start_new_game()
	await process_frame
	await process_frame
	var enemies := get_nodes_in_group(&"enemies")
	_expect(enemies.size() == 1, "测试应生成 1 个怪物用于视觉检查")
	var shown_enemy
	if enemies.size() == 1:
		shown_enemy = enemies[0]
		shown_enemy.set_physics_process(false)
		shown_enemy.global_position = Vector2(840.0, 220.0)
		shown_enemy.get_node("Visual").rotation = PI
	player.set_physics_process(false)
	player.global_position = Vector2(576.0, 324.0)
	player.call("_aim_at", player.global_position + Vector2(180.0, -60.0))
	player.call("_fire_bullet")
	await process_frame
	await _capture_if_requested("01_gameplay_1152x648.png")

	root.size = Vector2i(595, 334)
	await process_frame
	await process_frame
	background.position = Vector2.ZERO
	background.size = Vector2(595.0, 334.0)
	_expect(int(background.call("get_floor_cell_count")) >= 10, "窄视口下地面图案不应消失")
	player.global_position = Vector2(595.0, 334.0) * 0.5
	player.call("_aim_at", player.global_position + Vector2(140.0, -30.0))
	player.call("_fire_bullet")
	if shown_enemy != null and is_instance_valid(shown_enemy):
		shown_enemy.global_position = Vector2(445.0, 108.0)
		shown_enemy.get_node("Visual").rotation = PI
	await process_frame
	await process_frame
	await _capture_if_requested("02_gameplay_595x334.png")

	var effects = main.get_node("VisualEffects")
	effects.call("clear_effects")
	effects.call("spawn_hit_flash", Vector2(120.0, 120.0))
	_expect(
		get_nodes_in_group(&"temporary_effects").size() >= 1,
		"视觉改造后临时命中特效没有正常创建"
	)
	await create_timer(float(effects.hit_flash_duration) + 0.15).timeout
	await process_frame
	_expect(
		get_nodes_in_group(&"temporary_effects").is_empty(),
		"视觉改造后临时特效没有继续自动清理"
	)

	root.remove_child(main)
	main.free()
	TEST_SUPPORT.cleanup_main(temp_context)


func _capture_if_requested(file_name: String) -> void:
	var capture_dir := OS.get_environment("M6A_CAPTURE_DIR")
	if capture_dir.is_empty() or DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute(capture_dir)
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var error := image.save_png(capture_dir.path_join(file_name))
	_expect(error == OK, "无法保存 M6a 渲染截图：%s" % file_name)


func _unique_color_count(colors: PackedColorArray) -> int:
	var unique: Array[Color] = []
	for color in colors:
		if not unique.has(color):
			unique.append(color)
	return unique.size()


func _shared_color_count(first: PackedColorArray, second: PackedColorArray) -> int:
	var shared := 0
	for color in first:
		if second.has(color):
			shared += 1
	return shared


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
