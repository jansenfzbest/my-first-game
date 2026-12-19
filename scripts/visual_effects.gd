extends Node2D

@export var hit_flash_duration: float = 0.12
@export var hit_flash_color: Color = Color(1.0, 0.925, 0.45, 1.0)
@export var defeat_particles_lifetime: float = 0.35
@export var defeat_particle_color: Color = Color(1.0, 0.4, 0.24, 1.0)


func spawn_hit_flash(world_position: Vector2) -> Polygon2D:
	var duration := maxf(hit_flash_duration, 0.01)
	var flash := Polygon2D.new()
	flash.name = "HitFlash"
	flash.polygon = PackedVector2Array([
		Vector2(0.0, -10.0),
		Vector2(3.0, -3.0),
		Vector2(10.0, 0.0),
		Vector2(3.0, 3.0),
		Vector2(0.0, 10.0),
		Vector2(-3.0, 3.0),
		Vector2(-10.0, 0.0),
		Vector2(-3.0, -3.0),
	])
	flash.color = hit_flash_color
	flash.z_index = 2
	flash.add_to_group(&"temporary_effects")
	flash.set_meta(&"effect_kind", &"hit_flash")
	add_child(flash)
	flash.global_position = world_position
	flash.scale = Vector2(0.7, 0.7)

	var tween := flash.create_tween()
	tween.tween_property(flash, "scale", Vector2(1.5, 1.5), duration).set_trans(
		Tween.TRANS_QUAD
	).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(
		flash,
		"modulate",
		Color(1.0, 1.0, 1.0, 0.0),
		duration
	)
	tween.tween_callback(flash.queue_free)
	return flash


func spawn_defeat_particles(world_position: Vector2) -> CPUParticles2D:
	var lifetime := maxf(defeat_particles_lifetime, 0.05)
	var particles := CPUParticles2D.new()
	particles.name = "DefeatParticles"
	particles.amount = 14
	particles.lifetime = lifetime
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.direction = Vector2.UP
	particles.spread = 180.0
	particles.initial_velocity_min = 55.0
	particles.initial_velocity_max = 125.0
	particles.gravity = Vector2.ZERO
	particles.scale_amount_min = 2.0
	particles.scale_amount_max = 4.0
	particles.color = defeat_particle_color
	particles.emitting = false
	particles.z_index = 2
	particles.add_to_group(&"temporary_effects")
	particles.set_meta(&"effect_kind", &"defeat_particles")
	add_child(particles)
	particles.global_position = world_position
	particles.emitting = true

	var tween := particles.create_tween()
	tween.tween_interval(lifetime + 0.1)
	tween.tween_callback(particles.queue_free)
	return particles


func clear_effects() -> void:
	for child in get_children():
		if child.is_in_group(&"temporary_effects") and not child.is_queued_for_deletion():
			child.queue_free()
