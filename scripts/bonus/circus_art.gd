class_name CircusArt
extends RefCounted
## Dibujos de feria (2026-12-04): carpa, payaso, globo, banderines y estallido
## de fuegos artificiales. Los usan el fondo del nivel 51 y la pantalla final.

const COLORS := [Color("#ff4d6d"), Color("#ffd23f"), Color("#43d9c5"), Color("#6c8cff"), Color("#d56cf0"), Color("#6ee06a")]


static func color(index: int) -> Color:
	return COLORS[posmod(index, COLORS.size())]


static func circle(canvas: CanvasItem, center: Vector2, radius: float, fill: Color) -> void:
	canvas.draw_circle(center, radius, fill)


## Carpa de rayas con la base centrada en `base`.
static func tent(canvas: CanvasItem, base: Vector2, size: float, a: Color, b: Color) -> void:
	var half := size * 0.5
	var wall := size * 0.38
	var peak := base + Vector2(0.0, -size * 0.92)
	var stripes := 6
	for index in stripes:
		var left := -half + size * float(index) / stripes
		var right := -half + size * float(index + 1) / stripes
		var fill := a if index % 2 == 0 else b
		canvas.draw_colored_polygon(PackedVector2Array([base + Vector2(left, -wall), base + Vector2(right, -wall), base + Vector2(right, 0), base + Vector2(left, 0)]), fill)
		canvas.draw_colored_polygon(PackedVector2Array([peak, base + Vector2(right * 1.14, -wall), base + Vector2(left * 1.14, -wall)]), fill.lightened(0.12))
	canvas.draw_colored_polygon(PackedVector2Array([base + Vector2(-size * 0.1, 0), base + Vector2(0, -wall * 0.95), base + Vector2(size * 0.1, 0)]), Color(0.12, 0.05, 0.2))
	canvas.draw_line(peak, peak + Vector2(0, -size * 0.16), Color("#f4e9d0"), 3.0)
	canvas.draw_colored_polygon(PackedVector2Array([peak + Vector2(0, -size * 0.16), peak + Vector2(size * 0.14, -size * 0.12), peak + Vector2(0, -size * 0.08)]), b)


static func balloon(canvas: CanvasItem, center: Vector2, radius: float, fill: Color) -> void:
	var points := PackedVector2Array()
	for index in 20:
		var angle := TAU * float(index) / 20.0
		points.append(center + Vector2(cos(angle) * radius, sin(angle) * radius * 1.2))
	canvas.draw_polyline(PackedVector2Array([center + Vector2(0, radius * 1.2), center + Vector2(radius * 0.25, radius * 2.0), center + Vector2(-radius * 0.15, radius * 2.8)]), Color(1, 1, 1, 0.55), 1.5)
	canvas.draw_colored_polygon(points, fill)
	canvas.draw_circle(center + Vector2(-radius * 0.35, -radius * 0.45), radius * 0.22, Color(1, 1, 1, 0.6))
	canvas.draw_colored_polygon(PackedVector2Array([center + Vector2(-4, radius * 1.2 + 5), center + Vector2(0, radius * 1.15), center + Vector2(4, radius * 1.2 + 5)]), fill)


## Payaso de cuerpo entero con los pies en `feet`.
static func clown(canvas: CanvasItem, feet: Vector2, size: float, suit: Color, hair: Color, wave: float = 0.0) -> void:
	var s := size / 100.0
	var at := func(x: float, y: float) -> Vector2: return feet + Vector2(x, y) * s
	for side in [-1.0, 1.0]:
		canvas.draw_colored_polygon(PackedVector2Array([at.call(side * 4, -8), at.call(side * 30, -6), at.call(side * 30, 0), at.call(side * 4, 0)]), Color("#c22f3f"))
		canvas.draw_line(at.call(side * 14, -40), at.call(side * 10, -6), suit.darkened(0.2), 11.0 * s)
		canvas.draw_line(at.call(side * 18, -66), at.call(side * 40, -62 - side * 18 * sin(wave) - 8), suit, 8.0 * s)
		canvas.draw_circle(at.call(side * 41, -62 - side * 18 * sin(wave) - 9), 5.0 * s, Color.WHITE)
		canvas.draw_circle(at.call(side * 18, -86), 10.0 * s, hair)
		canvas.draw_circle(at.call(side * 15, -96), 8.0 * s, hair)
	canvas.draw_colored_polygon(PackedVector2Array([at.call(-20, -70), at.call(20, -70), at.call(26, -34), at.call(-26, -34)]), suit)
	for y in [-62.0, -52.0, -42.0]:
		canvas.draw_circle(at.call(0, y), 3.5 * s, Color("#ffd23f"))
	canvas.draw_circle(at.call(0, -86), 17.0 * s, Color("#ffe8d6"))
	canvas.draw_circle(at.call(-6, -90), 2.6 * s, Color("#1d2340"))
	canvas.draw_circle(at.call(6, -90), 2.6 * s, Color("#1d2340"))
	canvas.draw_circle(at.call(0, -84), 4.5 * s, Color("#ff2f45"))
	canvas.draw_arc(at.call(0, -82), 9.0 * s, 0.25, PI - 0.25, 10, Color("#b3202f"), 2.5 * s)
	canvas.draw_colored_polygon(PackedVector2Array([at.call(-13, -99), at.call(13, -99), at.call(0, -128)]), suit.lightened(0.2))
	canvas.draw_circle(at.call(0, -128), 4.0 * s, Color("#ffd23f"))


## Guirnalda de banderines entre dos puntos.
static func bunting(canvas: CanvasItem, from: Vector2, to: Vector2, sag: float, flags: int = 12) -> void:
	var points := PackedVector2Array()
	for index in flags + 1:
		var t := float(index) / flags
		points.append(from.lerp(to, t) + Vector2(0.0, sin(t * PI) * sag))
	canvas.draw_polyline(points, Color(1, 1, 1, 0.7), 2.0)
	for index in flags:
		var middle := (points[index] + points[index + 1]) * 0.5
		canvas.draw_colored_polygon(PackedVector2Array([points[index].lerp(middle, 0.2), points[index + 1].lerp(middle, 0.2), middle + Vector2(0, 22)]), color(index))


## Fuego artificial: `age` de 0 a 1.
static func firework(canvas: CanvasItem, center: Vector2, radius: float, age: float, fill: Color) -> void:
	var alpha := clampf(1.0 - age, 0.0, 1.0)
	var spread := radius * (1.0 - pow(1.0 - age, 3.0))
	for index in 18:
		var direction := Vector2.from_angle(TAU * float(index) / 18.0)
		var drop := Vector2(0.0, age * age * 30.0)
		canvas.draw_line(center + direction * spread * 0.65 + drop, center + direction * spread + drop, Color(fill, alpha), 2.5)
		canvas.draw_circle(center + direction * spread * 1.12 + drop, 2.0, Color(1, 1, 1, alpha))
