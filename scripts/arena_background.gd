extends Control

const GRADIENT_TOP := Color("#5A43BC")
const GRADIENT_MIDDLE := Color("#168C9B")
const GRADIENT_BOTTOM := Color("#EA578B")
const OUTLINE := Color("#2B1752")
const ACCENT_CYAN := Color("#67F5DF")
const ACCENT_PINK := Color("#FF6CA8")
const ACCENT_CORAL := Color("#FF8F6B")
const ACCENT_YELLOW := Color("#FFE36A")
const ACCENT_VIOLET := Color("#B58CFF")
const ACCENT_MINT := Color("#8CF5C8")

var _elapsed: float = 0.0
var _redraw_accumulator: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	_redraw_accumulator += delta
	if _redraw_accumulator >= 1.0 / 30.0:
		_redraw_accumulator = 0.0
		queue_redraw()


func get_palette() -> PackedColorArray:
	return PackedColorArray([
		GRADIENT_TOP,
		GRADIENT_MIDDLE,
		GRADIENT_BOTTOM,
		OUTLINE,
		ACCENT_CYAN,
		ACCENT_PINK,
		ACCENT_CORAL,
		ACCENT_YELLOW,
		ACCENT_VIOLET,
		ACCENT_MINT,
	])


func get_decoration_kinds() -> PackedStringArray:
	return PackedStringArray([
		"crystal_cluster",
		"ringed_planet",
		"mushroom_garden",
		"toy_stars",
		"orbit_rings",
		"sparkles",
	])


func get_visual_layer_count() -> int:
	return 6


func get_floor_cell_count() -> int:
	if size.x <= 1.0 or size.y <= 1.0:
		return 0
	var inset := _arena_inset()
	var step := _pattern_step()
	var usable_width := maxf(size.x - inset * 2.0 - step, 0.0)
	var usable_height := maxf(size.y - inset * 2.0 - step, 0.0)
	var columns := int(floor(usable_width / step)) + 1
	var rows := int(floor(usable_height / step)) + 1
	return columns * rows


func _draw() -> void:
	if size.x < 2.0 or size.y < 2.0:
		return

	_draw_gradient()
	_draw_center_glow()
	_draw_floor_pattern()
	_draw_orbit_rings()
	_draw_border()
	_draw_edge_decorations()
	_draw_sparkles()


func _draw_gradient() -> void:
	const BANDS := 56
	for index in range(BANDS):
		var t := float(index) / float(BANDS - 1)
		var color: Color
		if t < 0.56:
			color = GRADIENT_TOP.lerp(GRADIENT_MIDDLE, t / 0.56)
		else:
			color = GRADIENT_MIDDLE.lerp(GRADIENT_BOTTOM, (t - 0.56) / 0.44)
		var band_height: float = ceil(size.y / float(BANDS)) + 1.0
		draw_rect(
			Rect2(0.0, floor(size.y * float(index) / float(BANDS)), size.x, band_height),
			color
		)

	# Diagonal color wash adds depth while retaining a clean central play field.
	var wash := PackedVector2Array([
		Vector2(0.0, 0.0),
		Vector2(size.x * 0.42, 0.0),
		Vector2(0.0, size.y * 0.74),
	])
	draw_colored_polygon(wash, Color(ACCENT_VIOLET, 0.16))
	var warm_wash := PackedVector2Array([
		Vector2(size.x, size.y * 0.18),
		Vector2(size.x, size.y),
		Vector2(size.x * 0.56, size.y),
	])
	draw_colored_polygon(warm_wash, Color(ACCENT_CORAL, 0.12))


func _draw_center_glow() -> void:
	var center := size * 0.5
	var scale_factor := clampf(minf(size.x / 1152.0, size.y / 648.0), 0.55, 1.0)
	_draw_ellipse(
		center,
		Vector2(size.x * 0.34, size.y * 0.32),
		Color(ACCENT_CYAN, 0.13)
	)
	_draw_ellipse(
		center,
		Vector2(size.x * 0.23, size.y * 0.22),
		Color(ACCENT_YELLOW, 0.07)
	)
	draw_circle(center, 44.0 * scale_factor, Color(ACCENT_MINT, 0.055))


func _draw_floor_pattern() -> void:
	var inset := _arena_inset()
	var step := _pattern_step()
	var diamond_radius := step * 0.27
	var rows := int(floor((size.y - inset * 2.0) / step))
	var columns := int(floor((size.x - inset * 2.0) / step))
	for row in range(rows):
		for column in range(columns):
			var center := Vector2(
				inset + step * (float(column) + 0.5),
				inset + step * (float(row) + 0.5)
			)
			var color := (
				Color(ACCENT_CYAN, 0.075)
				if (row + column) % 2 == 0
				else Color(ACCENT_PINK, 0.065)
			)
			draw_colored_polygon(
				PackedVector2Array([
					center + Vector2(0.0, -diamond_radius),
					center + Vector2(diamond_radius, 0.0),
					center + Vector2(0.0, diamond_radius),
					center + Vector2(-diamond_radius, 0.0),
				]),
				color
			)


func _draw_orbit_rings() -> void:
	var center := size * 0.5
	var base_radius := minf(size.x, size.y)
	var radii := [base_radius * 0.16, base_radius * 0.27, base_radius * 0.38]
	var ring_colors := [
		Color(ACCENT_CYAN, 0.24),
		Color(ACCENT_PINK, 0.2),
		Color(ACCENT_YELLOW, 0.18),
	]
	for index in range(radii.size()):
		draw_arc(
			center,
			radii[index],
			0.0,
			TAU,
			96,
			ring_colors[index],
			1.7,
			true
		)

	# A few orbiting candy beads make the arena feel alive without filling the center.
	for index in range(6):
		var radius: float = radii[index % radii.size()]
		var angle := _elapsed * (0.16 if index % 2 == 0 else -0.12) + float(index) * 1.12
		var bead_position := center + Vector2(cos(angle), sin(angle)) * radius
		var bead_color: Color = ring_colors[index % ring_colors.size()]
		draw_circle(bead_position, 3.2 + float(index % 2), Color(bead_color, 0.58))


func _draw_border() -> void:
	var inset := 14.0
	var outer_rect := Rect2(
		Vector2(inset, inset),
		Vector2(maxf(size.x - inset * 2.0, 0.0), maxf(size.y - inset * 2.0, 0.0))
	)
	draw_rect(outer_rect, Color(ACCENT_YELLOW, 0.82), false, 3.0, true)
	draw_rect(outer_rect.grow(-5.0), Color(1.0, 1.0, 1.0, 0.2), false, 1.0, true)

	for corner in [
		outer_rect.position,
		Vector2(outer_rect.end.x, outer_rect.position.y),
		outer_rect.end,
		Vector2(outer_rect.position.x, outer_rect.end.y),
	]:
		draw_circle(corner, 5.0, Color(OUTLINE, 0.8))
		draw_circle(corner, 3.2, ACCENT_YELLOW)


func _draw_edge_decorations() -> void:
	var scale_factor := clampf(minf(size.x / 1152.0, size.y / 648.0), 0.55, 1.0)

	# Bottom-left crystal toys.
	var crystal_base := Vector2(38.0 * scale_factor + 8.0, size.y - 20.0 * scale_factor)
	_draw_crystal_cluster(crystal_base, scale_factor)

	# Top-right ringed planet.
	var planet_center := Vector2(size.x - 62.0 * scale_factor, 48.0 * scale_factor)
	_draw_ringed_planet(planet_center, 23.0 * scale_factor)

	# Bottom-right mushroom garden.
	var mushroom_base := Vector2(size.x - 54.0 * scale_factor, size.y - 18.0 * scale_factor)
	_draw_mushroom_garden(mushroom_base, scale_factor)

	# Toy stars tucked near the right and lower edges.
	_draw_star(
		Vector2(size.x - 125.0 * scale_factor, size.y - 42.0 * scale_factor),
		12.0 * scale_factor,
		ACCENT_YELLOW,
		-0.2
	)
	_draw_star(
		Vector2(size.x - 126.0 * scale_factor, 38.0 * scale_factor),
		8.0 * scale_factor,
		ACCENT_MINT,
		0.25
	)
	_draw_star(
		Vector2(32.0 * scale_factor, size.y * 0.72),
		7.0 * scale_factor,
		ACCENT_PINK,
		0.15
	)


func _draw_crystal_cluster(base: Vector2, scale_factor: float) -> void:
	var crystals := [
		{
			"points": PackedVector2Array([
				Vector2(-15.0, 0.0),
				Vector2(-10.0, -26.0),
				Vector2(-2.0, -40.0),
				Vector2(4.0, -22.0),
				Vector2(3.0, 0.0),
			]),
			"color": ACCENT_CYAN,
		},
		{
			"points": PackedVector2Array([
				Vector2(-7.0, 0.0),
				Vector2(-3.0, -35.0),
				Vector2(7.0, -47.0),
				Vector2(11.0, -19.0),
				Vector2(10.0, 0.0),
			]),
			"color": ACCENT_PINK,
		},
		{
			"points": PackedVector2Array([
				Vector2(4.0, 0.0),
				Vector2(11.0, -19.0),
				Vector2(19.0, -30.0),
				Vector2(23.0, -10.0),
				Vector2(20.0, 0.0),
			]),
			"color": ACCENT_YELLOW,
		},
	]
	for crystal in crystals:
		var scaled := _scale_points(crystal["points"], scale_factor)
		var translated := _translate_points(scaled, base)
		draw_colored_polygon(translated, crystal["color"])
		_draw_closed_outline(translated, OUTLINE, 2.3)
	var shine_a := base + Vector2(-3.0, -36.0) * scale_factor
	var shine_b := base + Vector2(0.0, -10.0) * scale_factor
	draw_line(shine_a, shine_b, Color(1.0, 1.0, 1.0, 0.72), 1.6, true)


func _draw_ringed_planet(center: Vector2, radius: float) -> void:
	draw_circle(center, radius * 1.42, Color(ACCENT_VIOLET, 0.20))
	_draw_outlined_circle(center, radius, ACCENT_CORAL, OUTLINE, 2.0)
	draw_circle(center + Vector2(-radius * 0.28, -radius * 0.28), radius * 0.48, ACCENT_YELLOW)
	draw_circle(center + Vector2(radius * 0.36, radius * 0.22), radius * 0.2, ACCENT_PINK)
	var ring_points := _ellipse_points(center, Vector2(radius * 1.6, radius * 0.56), 36)
	var rotated := _rotate_points(ring_points, -0.25)
	_draw_closed_outline(rotated, Color(1.0, 0.95, 0.55, 0.92), 2.4)


func _draw_mushroom_garden(base: Vector2, scale_factor: float) -> void:
	_draw_mushroom(base + Vector2(0.0, 0.0) * scale_factor, 1.0 * scale_factor, ACCENT_PINK, ACCENT_YELLOW)
	_draw_mushroom(base + Vector2(-20.0, 2.0) * scale_factor, 0.68 * scale_factor, ACCENT_CORAL, ACCENT_MINT)
	_draw_mushroom(base + Vector2(18.0, 1.0) * scale_factor, 0.58 * scale_factor, ACCENT_VIOLET, ACCENT_YELLOW)


func _draw_mushroom(
	base: Vector2, scale_factor: float, cap_color: Color, spot_color: Color
) -> void:
	var stem_rect := Rect2(
		base + Vector2(-3.2, -14.0) * scale_factor,
		Vector2(6.4, 14.0) * scale_factor
	)
	draw_rect(stem_rect, Color("#FFF2D0"))
	draw_rect(stem_rect, OUTLINE, false, 1.6)
	var cap_center := base + Vector2(0.0, -15.0) * scale_factor
	_draw_outlined_ellipse(
		cap_center,
		Vector2(14.5, 9.0) * scale_factor,
		cap_color,
		OUTLINE,
		1.8
	)
	draw_circle(cap_center + Vector2(-5.0, -1.5) * scale_factor, 2.2 * scale_factor, spot_color)
	draw_circle(cap_center + Vector2(4.0, -2.2) * scale_factor, 1.8 * scale_factor, spot_color)
	draw_circle(cap_center + Vector2(0.5, 3.0) * scale_factor, 1.5 * scale_factor, spot_color)


func _draw_sparkles() -> void:
	var normalized_positions := [
		Vector2(0.07, 0.24),
		Vector2(0.18, 0.78),
		Vector2(0.34, 0.13),
		Vector2(0.45, 0.86),
		Vector2(0.58, 0.18),
		Vector2(0.72, 0.82),
		Vector2(0.88, 0.2),
		Vector2(0.93, 0.68),
		Vector2(0.08, 0.64),
		Vector2(0.28, 0.55),
		Vector2(0.76, 0.46),
		Vector2(0.55, 0.62),
	]
	var colors := [ACCENT_YELLOW, ACCENT_CYAN, ACCENT_PINK, ACCENT_MINT]
	var scale_factor := clampf(minf(size.x / 1152.0, size.y / 648.0), 0.55, 1.0)
	for index in range(normalized_positions.size()):
		var normalized: Vector2 = normalized_positions[index]
		# Keep the top-left HUD corner visually calm.
		if normalized.x < 0.3 and normalized.y < 0.33:
			continue
		var drift := Vector2(
			sin(_elapsed * 0.55 + float(index)) * 4.0,
			cos(_elapsed * 0.42 + float(index) * 0.7) * 3.2
		) * scale_factor
		var center := Vector2(size.x * normalized.x, size.y * normalized.y) + drift
		var pulse := 0.72 + sin(_elapsed * 1.8 + float(index) * 0.8) * 0.28
		var radius := (2.6 + float(index % 3) * 0.7) * scale_factor
		var color: Color = colors[index % colors.size()]
		_draw_star(center, radius * (0.85 + pulse * 0.35), Color(color, 0.38 + pulse * 0.34), float(index) * 0.2)


func _draw_star(center: Vector2, radius: float, color: Color, rotation: float) -> void:
	var points := _star_points(center, radius, radius * 0.44, 4, rotation)
	draw_colored_polygon(points, color)


func _draw_outlined_circle(
	center: Vector2, radius: float, fill: Color, outline: Color, width: float
) -> void:
	draw_circle(center, radius + width, outline)
	draw_circle(center, radius, fill)


func _draw_outlined_ellipse(
	center: Vector2, radii: Vector2, fill: Color, outline: Color, width: float
) -> void:
	_draw_ellipse(center, radii + Vector2.ONE * width, outline)
	_draw_ellipse(center, radii, fill)


func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	draw_colored_polygon(_ellipse_points(center, radii), color)


func _draw_closed_outline(points: PackedVector2Array, color: Color, width: float) -> void:
	if points.is_empty():
		return
	var closed := PackedVector2Array(points)
	closed.append(points[0])
	draw_polyline(closed, color, width, true)


func _ellipse_points(center: Vector2, radii: Vector2, point_count: int = 28) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(point_count):
		var angle := TAU * float(index) / float(point_count)
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	return points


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


func _scale_points(points: PackedVector2Array, factor: float) -> PackedVector2Array:
	var scaled := PackedVector2Array()
	for point in points:
		scaled.append(point * factor)
	return scaled


func _translate_points(points: PackedVector2Array, offset: Vector2) -> PackedVector2Array:
	var translated := PackedVector2Array()
	for point in points:
		translated.append(point + offset)
	return translated


func _rotate_points(points: PackedVector2Array, angle: float) -> PackedVector2Array:
	var center := Vector2.ZERO
	for point in points:
		center += point
	center /= float(maxi(points.size(), 1))
	var rotated := PackedVector2Array()
	for point in points:
		rotated.append(center + (point - center).rotated(angle))
	return rotated


func _arena_inset() -> float:
	return clampf(minf(size.x, size.y) * 0.045, 16.0, 30.0)


func _pattern_step() -> float:
	return clampf(minf(size.x, size.y) / 10.5, 34.0, 64.0)
