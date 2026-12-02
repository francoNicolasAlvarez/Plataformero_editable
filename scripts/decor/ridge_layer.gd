class_name RidgeLayer
extends Node2D
## Capa de montañas volcánicas de fondo (2026-12-02, mundo 8). Dibuja una cordillera
## de `pattern_width` px (se repite con un `Parallax2D`): crestas dentadas,
## ríos de lava brillantes en las laderas y, con `with_volcano`, un cono con
## cráter y penacho. Se dibuja una sola vez con `_draw()`.

@export var pattern_width: float = 2400.0
@export var base_y: float = 700.0
@export var min_height: float = 200.0
@export var max_height: float = 420.0
@export var ridge_color: Color = Color("#2a1512")
@export var glow_color: Color = Color(1.0, 0.45, 0.1, 0.9)
@export_range(0.0, 1.0, 0.05) var glow_chance: float = 0.3
@export var with_volcano: bool = false
@export var seed_value: int = 1


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var points := PackedVector2Array([Vector2(0.0, base_y)])
	var tops: Array[Vector2] = []
	var x := 0.0
	while x < pattern_width:
		var height := rng.randf_range(min_height, max_height)
		var peak := Vector2(x + rng.randf_range(40.0, 120.0), base_y - height)
		points.append(Vector2(x, base_y - height * rng.randf_range(0.25, 0.5)))
		points.append(peak)
		tops.append(peak)
		x += rng.randf_range(160.0, 300.0)
	points.append(Vector2(pattern_width, base_y - min_height * 0.4))
	points.append(Vector2(pattern_width, base_y))
	draw_colored_polygon(points, ridge_color)
	for peak in tops:
		if rng.randf() < glow_chance:
			var run := rng.randf_range(60.0, 140.0)
			draw_line(peak + Vector2(2.0, 6.0), peak + Vector2(run * 0.4, 70.0), glow_color, 3.0)
			draw_line(peak + Vector2(run * 0.4, 70.0), peak + Vector2(run * 0.2, 150.0), glow_color.darkened(0.2), 2.5)
	if with_volcano:
		var cx := pattern_width * 0.55
		var top := base_y - max_height * 1.5
		var cone := PackedVector2Array([Vector2(cx - 420.0, base_y), Vector2(cx - 70.0, top), Vector2(cx + 70.0, top), Vector2(cx + 420.0, base_y)])
		draw_colored_polygon(cone, ridge_color.lightened(0.04))
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 70.0, top), Vector2(cx, top - 16.0), Vector2(cx + 70.0, top), Vector2(cx, top + 22.0)]), glow_color)
		draw_line(Vector2(cx, top + 10.0), Vector2(cx - 40.0, top + 190.0), glow_color, 4.0)
		draw_line(Vector2(cx + 20.0, top + 14.0), Vector2(cx + 80.0, top + 220.0), glow_color.darkened(0.15), 3.0)
		for puff in 5:
			draw_circle(Vector2(cx + float(puff) * 14.0 - 20.0, top - 50.0 - float(puff) * 46.0), 34.0 + float(puff) * 9.0, Color(0.2, 0.12, 0.1, 0.5))
