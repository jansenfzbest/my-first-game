extends Node2D

const OUTLINE := Color("#2A1B4D")
const BODY := Color("#49E0C2")
const BODY_SHADE := Color("#1FB7B0")
const BODY_HIGHLIGHT := Color("#DFFFF2")
const EAR_INNER := Color("#FFCF7A")
const SCARF := Color("#FF6F9F")
const SCARF_SHADE := Color("#C93D7B")
const CHEEK := Color("#FF7FA8")
const EYE_WHITE := Color("#FFF9F2")
const PUPIL := Color("#302067")
const STAR_OUTER := Color("#FFE45C")
const STAR_CORE := Color("#FFF8B8")

var _elapsed: float = 0.0


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()


func get_palette() -> PackedColorArray:
	return PackedColorArray([
		OUTLINE,
		BODY,
		BODY_SHADE,
		BODY_HIGHLIGHT,
		EAR_INNER,
		SCARF,
		CHEEK,
		EYE_WHITE,
		PUPIL,
		STAR_OUTER,
	])


func get_layer_count() -> int:
	return 12


func _draw() -> void:
	var bob := Vector2(0.0, sin(_elapsed * 3.2) * 0.65)
	var scarf_wave := sin(_elapsed * 4.4) * 2.4
	var blink := _is_blinking()

	# Soft shadow keeps the character readable over busy floor patterns.
	_draw_ellipse(Vector2(0.0, 5.0), Vector2(14.5, 9.0), Color(0.08, 0.05, 0.22, 0.25))

	# Fluttering scarf tails sit behind the body and lead the eye toward the aim direction.
	var scarf_tail := PackedVector2Array([
		Vector2(-9.0, -5.0) + bob,
		Vector2(-20.0, -7.0 + scarf_wave) + bob,
		Vector2(-16.0, -1.0 + scarf_wave * 0.35) + bob,
		Vector2(-21.0, 4.0 + scarf_wave * 0.7) + bob,
		Vector2(-8.0, 5.0) + bob,
	])
	_draw_polygon_with_outline(scarf_tail, SCARF, OUTLINE, 3.6)
	_draw_line(Vector2(-11.0, -1.0) + bob, Vector2(-18.5, 1.0 + scarf_wave * 0.4) + bob, SCARF_SHADE, 1.5)

	# Rounded ears.
	_draw_outlined_ellipse(Vector2(-2.0, -11.5) + bob, Vector2(5.4, 4.4), BODY, OUTLINE, 1.8)
	_draw_outlined_ellipse(Vector2(-2.0, 11.5) + bob, Vector2(5.4, 4.4), BODY, OUTLINE, 1.8)
	_draw_ellipse(Vector2(-2.0, -11.5) + bob, Vector2(2.5, 1.8), EAR_INNER)
	_draw_ellipse(Vector2(-2.0, 11.5) + bob, Vector2(2.5, 1.8), EAR_INNER)

	# Round mint body with a warm highlight.
	_draw_ellipse(bob, Vector2(15.7, 15.7), OUTLINE)
	_draw_ellipse(bob, Vector2(13.8, 13.8), BODY)
	_draw_ellipse(Vector2(0.0, 4.0) + bob, Vector2(10.2, 8.4), BODY_SHADE)
	_draw_ellipse(Vector2(-4.2, -5.0) + bob, Vector2(4.8, 3.2), Color(BODY_HIGHLIGHT, 0.72))
	_draw_circle(Vector2(-7.0, -8.0) + bob, 1.35, Color(1.0, 1.0, 1.0, 0.72))

	# Belly patch.
	_draw_ellipse(Vector2(1.0, 7.5) + bob, Vector2(6.8, 4.3), Color("#FFF1C7"))

	# Rosy cheeks.
	_draw_circle(Vector2(3.8, -9.0) + bob, 2.5, Color(CHEEK, 0.9))
	_draw_circle(Vector2(3.8, 9.0) + bob, 2.5, Color(CHEEK, 0.9))

	# Large friendly eyes, with a periodic blink.
	var eye_centers := [Vector2(7.2, -5.2) + bob, Vector2(7.2, 5.2) + bob]
	for eye_center in eye_centers:
		if blink:
			_draw_line(
				eye_center + Vector2(-3.2, 0.0),
				eye_center + Vector2(3.2, 0.0),
				OUTLINE,
				2.0
			)
		else:
			_draw_outlined_ellipse(eye_center, Vector2(3.7, 4.6), EYE_WHITE, OUTLINE, 1.4)
			_draw_ellipse(eye_center + Vector2(1.3, 0.0), Vector2(2.0, 2.8), PUPIL)
			_draw_circle(eye_center + Vector2(1.8, -1.0), 0.85, Color.WHITE)

	# Small smile.
	var smile := PackedVector2Array([
		Vector2(8.6, -2.2) + bob,
		Vector2(10.7, 0.0) + bob,
		Vector2(8.6, 2.2) + bob,
	])
	draw_polyline(smile, OUTLINE, 1.55, true)

	# Scarf knot and bright star blaster reinforce the facing direction.
	_draw_outlined_ellipse(Vector2(-10.0, -4.0) + bob, Vector2(4.8, 4.0), SCARF, OUTLINE, 1.8)
	_draw_line(Vector2(8.0, -7.0) + bob, Vector2(13.8, -2.2) + bob, OUTLINE, 5.4)
	_draw_line(Vector2(8.0, -7.0) + bob, Vector2(13.8, -2.2) + bob, BODY, 3.1)
	_draw_line(Vector2(10.5, 0.0) + bob, Vector2(16.0, 0.0) + bob, OUTLINE, 5.8)
	_draw_line(Vector2(10.5, 0.0) + bob, Vector2(16.0, 0.0) + bob, BODY_HIGHLIGHT, 3.0)

	var star_center := Vector2(17.5, 0.0) + bob
	draw_colored_polygon(_star_points(star_center, 8.6, 4.4, 5, -PI * 0.5), OUTLINE)
	draw_colored_polygon(_star_points(star_center, 6.6, 3.4, 5, -PI * 0.5), STAR_OUTER)
	_draw_circle(star_center, 2.1, STAR_CORE)
	_draw_circle(star_center + Vector2(-0.5, -0.7), 0.8, Color.WHITE)


func _is_blinking() -> bool:
	var phase := fmod(_elapsed, 3.6)
	return phase > 3.43 and phase < 3.57


func _draw_outlined_ellipse(
	center: Vector2,
	radii: Vector2,
	fill: Color,
	outline: Color,
	outline_width: float
) -> void:
	_draw_ellipse(center, radii + Vector2.ONE * outline_width, outline)
	_draw_ellipse(center, radii, fill)


func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	draw_colored_polygon(_ellipse_points(center, radii), color)


func _draw_circle(center: Vector2, radius: float, color: Color) -> void:
	draw_circle(center, radius, color, true, -1.0, true)


func _draw_line(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	draw_line(from, to, color, width, true)


func _ellipse_points(center: Vector2, radii: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(28):
		var angle := TAU * float(index) / 28.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	return points


func _draw_polygon_with_outline(
	points: PackedVector2Array,
	fill: Color,
	outline: Color,
	width: float
) -> void:
	draw_colored_polygon(points, fill)
	var closed := PackedVector2Array(points)
	closed.append(points[0])
	draw_polyline(closed, outline, width, true)


func _star_points(
	center: Vector2,
	outer_radius: float,
	inner_radius: float,
	point_count: int,
	start_angle: float
) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(point_count * 2):
		var radius := outer_radius if index % 2 == 0 else inner_radius
		var angle := start_angle + PI * float(index) / float(point_count)
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points
