extends Node2D

const OUTLINE := Color("#2B164D")
const BODY := Color("#A5328F")
const BODY_LIGHT := Color("#D94AB0")
const BODY_SHADE := Color("#6E2478")
const HORN := Color("#FFE06A")
const HORN_SHADE := Color("#F29A48")
const EYE_GLOW := Color("#FFE45E")
const EYE_CORE := Color("#FFF9C7")
const PUPIL := Color("#24143F")
const MOUTH := Color("#3A164F")
const TOOTH := Color("#FFF7EA")

var _elapsed: float = 0.0


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()


func get_palette() -> PackedColorArray:
	return PackedColorArray([
		OUTLINE,
		BODY,
		BODY_LIGHT,
		BODY_SHADE,
		HORN,
		HORN_SHADE,
		EYE_GLOW,
		PUPIL,
		MOUTH,
		TOOTH,
	])


func get_layer_count() -> int:
	return 11


func _draw() -> void:
	var pulse := sin(_elapsed * 4.0)
	var squash_x := 1.0 + pulse * 0.035
	var squash_y := 1.0 - pulse * 0.04

	# Ground shadow.
	_draw_ellipse(Vector2(0.0, 6.0), Vector2(15.0, 8.5), Color(0.07, 0.03, 0.20, 0.28))

	# Two bright horns make the monster silhouette distinct from the soft hero.
	var top_horn := PackedVector2Array([
		Vector2(2.5, -11.5),
		Vector2(5.0, -20.0),
		Vector2(-3.0, -14.0),
	])
	var bottom_horn := PackedVector2Array([
		Vector2(2.5, 11.5),
		Vector2(5.0, 20.0),
		Vector2(-3.0, 14.0),
	])
	_draw_horn(top_horn)
	_draw_horn(bottom_horn)

	# Jagged blob body.
	var outer := PackedVector2Array([
		Vector2(18.0, 0.0),
		Vector2(11.5, -11.5),
		Vector2(2.0, -16.5),
		Vector2(-9.0, -13.0),
		Vector2(-18.0, -6.0),
		Vector2(-13.5, 0.0),
		Vector2(-18.0, 6.0),
		Vector2(-9.0, 13.0),
		Vector2(2.0, 16.5),
		Vector2(11.5, 11.5),
	])
	var body_shape := _transform_points(outer, squash_x, squash_y)
	draw_colored_polygon(body_shape, OUTLINE)

	var inner := _transform_points(_scale_points(outer, 0.83), squash_x, squash_y)
	draw_colored_polygon(inner, BODY)

	# Violet back spines and glossy highlights.
	_draw_triangle(Vector2(-12.0, -7.0), Vector2(-17.5, -11.0), Vector2(-11.5, -2.0), BODY_SHADE)
	_draw_triangle(Vector2(-14.0, 1.0), Vector2(-20.0, 2.0), Vector2(-13.0, 6.0), BODY_LIGHT)
	_draw_triangle(Vector2(-11.0, 8.0), Vector2(-16.0, 12.0), Vector2(-8.0, 9.5), BODY_SHADE)
	_draw_ellipse(Vector2(-5.0, -5.5), Vector2(6.0, 4.2), Color(BODY_LIGHT, 0.65))
	_draw_circle(Vector2(-7.5, -7.0), 1.4, Color(1.0, 0.85, 0.98, 0.75))

	# Dark monster spots.
	_draw_circle(Vector2(-6.0, 4.5), 2.1, Color(BODY_SHADE, 0.9))
	_draw_circle(Vector2(-10.0, 0.0), 1.35, Color(BODY_SHADE, 0.75))

	# One large glowing cyclops eye.
	var glow_radius := 8.6 + pulse * 0.5
	_draw_circle(Vector2(6.5, 0.0), glow_radius, Color(EYE_GLOW, 0.2))
	_draw_outlined_ellipse(Vector2(6.5, 0.0), Vector2(5.6, 6.7), EYE_GLOW, OUTLINE, 1.8)
	_draw_ellipse(Vector2(7.3, 0.0), Vector2(2.0, 4.2), PUPIL)
	_draw_circle(Vector2(8.2, -1.5), 1.25, EYE_CORE)

	# Jagged grin and two tiny fangs.
	var mouth := PackedVector2Array([
		Vector2(10.2, -5.6),
		Vector2(16.4, -4.2),
		Vector2(12.6, -1.8),
		Vector2(16.8, 0.0),
		Vector2(12.6, 1.8),
		Vector2(16.4, 4.2),
		Vector2(10.2, 5.6),
	])
	draw_polyline(mouth, OUTLINE, 2.8, true)
	draw_polyline(mouth, MOUTH, 1.4, true)
	_draw_triangle(Vector2(13.2, -3.7), Vector2(15.2, -3.2), Vector2(13.7, -0.7), TOOTH)
	_draw_triangle(Vector2(13.2, 3.7), Vector2(15.2, 3.2), Vector2(13.7, 0.7), TOOTH)


func _draw_horn(points: PackedVector2Array) -> void:
	var outer_points := PackedVector2Array()
	for point in points:
		outer_points.append(point * 1.12)
	draw_colored_polygon(outer_points, OUTLINE)
	draw_colored_polygon(points, HORN)
	var inner_points := PackedVector2Array([
		points[0].lerp(points[1], 0.18),
		points[1].lerp(points[2], 0.35),
		points[0].lerp(points[2], 0.35),
	])
	draw_colored_polygon(inner_points, HORN_SHADE)


func _draw_triangle(a: Vector2, b: Vector2, c: Vector2, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([a, b, c]), color)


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


func _ellipse_points(center: Vector2, radii: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(28):
		var angle := TAU * float(index) / 28.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	return points


func _scale_points(points: PackedVector2Array, factor: float) -> PackedVector2Array:
	var scaled := PackedVector2Array()
	for point in points:
		scaled.append(point * factor)
	return scaled


func _transform_points(
	points: PackedVector2Array, scale_x: float, scale_y: float
) -> PackedVector2Array:
	var transformed := PackedVector2Array()
	for point in points:
		transformed.append(Vector2(point.x * scale_x, point.y * scale_y))
	return transformed
