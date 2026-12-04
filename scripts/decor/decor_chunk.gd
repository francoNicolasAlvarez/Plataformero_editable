@tool
class_name DecorChunk
extends Node2D
## Trozo de decorado estático (2026-12-04): guarda formas y las dibuja una sola
## vez. El decorado se reparte en trozos para que Godot descarte los que no se
## ven.

var _shapes: Array = []


func poly(points: PackedVector2Array, color: Color) -> void:
	_shapes.append([0, points, color])


func line(points: PackedVector2Array, color: Color, width: float = 3.0) -> void:
	_shapes.append([1, points, color, width])


func rect(x: float, y: float, width: float, height: float, color: Color) -> void:
	poly(PackedVector2Array([Vector2(x, y), Vector2(x + width, y), Vector2(x + width, y + height), Vector2(x, y + height)]), color)


func ellipse(center: Vector2, radius: Vector2, color: Color, steps: int = 18) -> void:
	var points := PackedVector2Array()
	for index in steps:
		var angle := TAU * float(index) / float(steps)
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	poly(points, color)


func shape_count() -> int:
	return _shapes.size()


func _draw() -> void:
	for shape in _shapes:
		if shape[0] == 0:
			draw_colored_polygon(shape[1], shape[2])
		else:
			draw_polyline(shape[1], shape[2], shape[3])
