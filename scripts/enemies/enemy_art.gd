class_name EnemyArt
extends RefCounted
## Piezas de dibujo con contorno negro para los enemigos hechos por código
## (2026-12-03).


static func part(parent: Node, points: PackedVector2Array, color: Color) -> Polygon2D:
	var polygon := Polygon2D.new()
	polygon.polygon = points
	polygon.color = color
	parent.add_child(polygon)
	var edge := Line2D.new()
	edge.points = points
	edge.closed = true
	edge.width = 2.0
	edge.default_color = Color.BLACK
	polygon.add_child(edge)
	return polygon


static func circle(center: Vector2, radius: float, count: int = 14) -> PackedVector2Array:
	var points := PackedVector2Array()
	for step in count:
		points.append(center + Vector2.from_angle(TAU * float(step) / float(count)) * radius)
	return points
