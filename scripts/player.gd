extends CharacterBody2D

signal health_changed(current_health: int, max_health: int)
signal died
signal shot_fired
signal bullet_hit(hit_position: Vector2)

const BULLET_SCENE := preload("res://scenes/bullet.tscn")
const COOLDOWN_EPSILON := 0.0001
const DAMAGE_EPSILON := 0.0001
const RAPID_FIRE_FACTOR := 0.85
const MOVE_SPEED_FACTOR := 1.15
const PROJECTILE_SPEED_FACTOR := 1.15
const MIN_FIRE_INTERVAL := 0.08
const MAX_RAPID_FIRE_UPGRADES := 6
const MAX_MOVE_SPEED_UPGRADES := 2
const MAX_PROJECTILE_SPEED_UPGRADES := 2

@export var move_speed: float = 260.0
@export var boundary_radius: float = 18.0
@export var fire_interval: float = 0.2
@export var bullet_spawn_distance: float = 24.0
@export var max_health: int = 3
@export var invulnerability_duration: float = 1.0
@export var contact_damage: int = 1
@export var hurt_flash_duration: float = 0.12
@export var hurt_flash_color: Color = Color(1.0, 0.35, 0.35, 1.0)
@export var invulnerability_tint_color: Color = Color(0.55, 0.85, 1.0, 0.55)
@export var invulnerability_blink_interval: float = 0.1

@onready var _visual: Node2D = $Visual
@onready var _hurtbox: Area2D = $Hurtbox

var aim_direction: Vector2 = Vector2.RIGHT
var health: int = 0
var base_move_speed: float = 0.0
var base_fire_interval: float = 0.0
var bullet_speed_multiplier: float = 1.0
var rapid_fire_upgrade_count: int = 0
var move_speed_upgrade_count: int = 0
var projectile_speed_upgrade_count: int = 0
var _shot_cooldown: float = 0.0
var _invulnerability_remaining: float = 0.0
var _invulnerability_blink_elapsed: float = 0.0
var _hurt_flash_remaining: float = 0.0
var _touching_enemies: int = 0
var _is_dead: bool = false
var _pause_for_upgrade: bool = false
var _shoot_blocked_until_release: bool = false
var _inputs_blocked_until_release: bool = false


func _ready() -> void:
	base_move_speed = move_speed
	base_fire_interval = fire_interval
	health = max_health
	_hurtbox.body_entered.connect(_on_hurtbox_body_entered)
	_hurtbox.body_exited.connect(_on_hurtbox_body_exited)
	global_position = get_viewport_rect().size * 0.5
	_visual.modulate = Color.WHITE
	_update_aim()
	health_changed.emit(health, max_health)


func _physics_process(delta: float) -> void:
	_update_invulnerability(delta)
	_update_visual_feedback(delta)
	if _is_dead:
		velocity = Vector2.ZERO
		return

	var gameplay_input_pressed := (
		Input.is_action_pressed("shoot")
		or Input.is_action_pressed("move_left")
		or Input.is_action_pressed("move_right")
		or Input.is_action_pressed("move_up")
		or Input.is_action_pressed("move_down")
	)
	if not gameplay_input_pressed:
		_inputs_blocked_until_release = false
	if _inputs_blocked_until_release:
		velocity = Vector2.ZERO
		return

	_update_aim()
	_update_shooting(delta)
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = _limit_direction(direction) * move_speed
	move_and_slide()
	_clamp_to_viewport()


func take_damage(amount: int) -> bool:
	if (
		_is_dead
		or _pause_for_upgrade
		or amount <= 0
		or _invulnerability_remaining > DAMAGE_EPSILON
	):
		return false

	_apply_damage(amount)
	return true


func is_invulnerable() -> bool:
	return _invulnerability_remaining > DAMAGE_EPSILON


func set_paused_for_upgrade(paused: bool) -> void:
	_pause_for_upgrade = paused
	if paused:
		velocity = Vector2.ZERO
	set_physics_process(not paused)


func block_shooting_until_release() -> void:
	_shoot_blocked_until_release = true


func block_gameplay_inputs_until_release() -> void:
	_inputs_blocked_until_release = true


func is_upgrade_available(upgrade_id: StringName) -> bool:
	match upgrade_id:
		&"rapid_fire":
			return rapid_fire_upgrade_count < MAX_RAPID_FIRE_UPGRADES
		&"move_speed":
			return move_speed_upgrade_count < MAX_MOVE_SPEED_UPGRADES
		&"projectile_speed":
			return projectile_speed_upgrade_count < MAX_PROJECTILE_SPEED_UPGRADES
	return false


func has_any_upgrade_available() -> bool:
	return (
		is_upgrade_available(&"rapid_fire")
		or is_upgrade_available(&"move_speed")
		or is_upgrade_available(&"projectile_speed")
	)


func apply_rapid_fire_upgrade() -> bool:
	if not is_upgrade_available(&"rapid_fire"):
		return false
	rapid_fire_upgrade_count += 1
	fire_interval = maxf(MIN_FIRE_INTERVAL, fire_interval * RAPID_FIRE_FACTOR)
	return true


func apply_move_speed_upgrade() -> bool:
	if not is_upgrade_available(&"move_speed"):
		return false
	move_speed_upgrade_count += 1
	move_speed *= MOVE_SPEED_FACTOR
	return true


func apply_projectile_speed_upgrade() -> bool:
	if not is_upgrade_available(&"projectile_speed"):
		return false
	projectile_speed_upgrade_count += 1
	bullet_speed_multiplier *= PROJECTILE_SPEED_FACTOR
	return true


func reset_run() -> void:
	health = max_health
	move_speed = base_move_speed
	fire_interval = base_fire_interval
	bullet_speed_multiplier = 1.0
	rapid_fire_upgrade_count = 0
	move_speed_upgrade_count = 0
	projectile_speed_upgrade_count = 0
	_invulnerability_remaining = 0.0
	_invulnerability_blink_elapsed = 0.0
	_hurt_flash_remaining = 0.0
	_touching_enemies = 0
	_is_dead = false
	velocity = Vector2.ZERO
	_shot_cooldown = 0.0
	_pause_for_upgrade = false
	_shoot_blocked_until_release = false
	_inputs_blocked_until_release = false
	global_position = get_viewport_rect().size * 0.5
	_visual.modulate = Color.WHITE
	_update_aim()
	set_physics_process(true)
	health_changed.emit(health, max_health)


func _apply_damage(amount: int) -> void:
	health = maxi(health - amount, 0)
	_invulnerability_remaining = invulnerability_duration
	_invulnerability_blink_elapsed = 0.0
	_hurt_flash_remaining = maxf(hurt_flash_duration, 0.0)
	_visual.modulate = hurt_flash_color if _hurt_flash_remaining > 0.0 else Color.WHITE
	health_changed.emit(health, max_health)

	if health == 0:
		_is_dead = true
		velocity = Vector2.ZERO
		died.emit()


func _update_invulnerability(delta: float) -> void:
	if _invulnerability_remaining > 0.0:
		_invulnerability_remaining = maxf(_invulnerability_remaining - delta, 0.0)

	if (
		_touching_enemies > 0
		and not _is_dead
		and _invulnerability_remaining <= DAMAGE_EPSILON
	):
		_apply_damage(contact_damage)


func _update_visual_feedback(delta: float) -> void:
	if _hurt_flash_remaining > 0.0:
		_hurt_flash_remaining = maxf(_hurt_flash_remaining - delta, 0.0)
		if _hurt_flash_remaining > 0.0:
			_visual.modulate = hurt_flash_color
			return

	if _invulnerability_remaining > DAMAGE_EPSILON:
		_invulnerability_blink_elapsed += delta
		var interval := maxf(invulnerability_blink_interval, 0.01)
		var blink_phase := int(floor(_invulnerability_blink_elapsed / interval))
		_visual.modulate = (
			invulnerability_tint_color if blink_phase % 2 == 0 else Color.WHITE
		)
		return

	_invulnerability_blink_elapsed = 0.0
	_visual.modulate = Color.WHITE


func _on_hurtbox_body_entered(body: Node2D) -> void:
	if _is_dead or not body.is_in_group(&"enemies"):
		return

	_touching_enemies += 1
	take_damage(contact_damage)


func _on_hurtbox_body_exited(body: Node2D) -> void:
	if body.is_in_group(&"enemies"):
		_touching_enemies = maxi(_touching_enemies - 1, 0)


func _update_aim() -> void:
	_aim_at(get_global_mouse_position())


func _aim_at(target_position: Vector2) -> void:
	var offset := target_position - global_position
	if offset.length_squared() > 0.000001:
		aim_direction = offset.normalized()
	_visual.rotation = aim_direction.angle()


func _update_shooting(delta: float) -> void:
	_shot_cooldown = maxf(_shot_cooldown - delta, 0.0)
	var shoot_pressed := Input.is_action_pressed("shoot")
	if not shoot_pressed:
		_shoot_blocked_until_release = false
	if _shoot_blocked_until_release:
		return
	if shoot_pressed and _shot_cooldown <= COOLDOWN_EPSILON:
		_fire_bullet()
		_shot_cooldown = fire_interval


func _fire_bullet() -> void:
	var bullet = BULLET_SCENE.instantiate()
	var bullet_parent := get_parent()
	if bullet_parent == null:
		bullet.free()
		return

	bullet_parent.add_child(bullet)
	bullet.global_position = global_position + aim_direction * bullet_spawn_distance
	bullet.speed *= bullet_speed_multiplier
	bullet.launch(aim_direction)
	if bullet.has_signal(&"enemy_hit"):
		bullet.enemy_hit.connect(_on_bullet_enemy_hit)
	shot_fired.emit()


func _on_bullet_enemy_hit(hit_position: Vector2) -> void:
	bullet_hit.emit(hit_position)


func _limit_direction(direction: Vector2) -> Vector2:
	if direction.length_squared() > 1.0:
		return direction.normalized()
	return direction


func _clamp_to_viewport() -> void:
	var viewport_size := get_viewport_rect().size
	var minimum := Vector2(boundary_radius, boundary_radius)
	var maximum := viewport_size - minimum

	if maximum.x < minimum.x:
		minimum.x = viewport_size.x * 0.5
		maximum.x = minimum.x
	if maximum.y < minimum.y:
		minimum.y = viewport_size.y * 0.5
		maximum.y = minimum.y

	global_position = global_position.clamp(minimum, maximum)
