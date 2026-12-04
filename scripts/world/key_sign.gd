@tool
class_name KeySign
extends Node2D
## Cartel con una flecha que apunta a una llave (2026-12-04, nivel 6-3). Cuando
## el jugador recoge esa llave, se tacha con una cruz roja. El nodo está en la
## base del poste; `key_path` señala la llave y la flecha se orienta sola.

@export var key_path: NodePath:
	set(value):
		key_path = value
		queue_redraw()

const BOARD := Rect2(-34.0, -98.0, 68.0, 48.0)

var crossed: bool = false


func _ready() -> void:
	DrawLayers.behind_ground(self)
	add_to_group("key_signs")


func target_key() -> Node2D:
	return get_node_or_null(key_path) as Node2D


## Dirección (unitaria) desde el tablero hasta la llave.
func arrow_direction() -> Vector2:
	var key := target_key()
	if key == null:
		return Vector2.RIGHT
	return (key.global_position - (global_position + BOARD.get_center())).normalized()


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		queue_redraw()
		return
	var key := target_key() as KeyPickup
	if key != null and key.is_collected != crossed:
		crossed = key.is_collected
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-4.0, -52.0, 8.0, 52.0), Color("#5b3a1e"))
	draw_rect(BOARD, Color("#8a6a45") if crossed else Color("#c9925a"))
	draw_rect(BOARD, Color("#2a1708"), false, 3.0)
	var center := BOARD.get_center()
	var direction := arrow_direction()
	var side := direction.orthogonal()
	var ink := Color("#3a2410")
	draw_line(center - direction * 20.0, center + direction * 8.0, ink, 8.0)
	draw_colored_polygon(PackedVector2Array([center + direction * 23.0, center + direction * 4.0 + side * 13.0, center + direction * 4.0 - side * 13.0]), ink)
	# Llavecita en la esquina.
	var corner := BOARD.position + Vector2(10.0, 9.0)
	draw_arc(corner, 4.0, 0.0, TAU, 12, Color("#ffe27a"), 2.5)
	draw_line(corner + Vector2(4.0, 0.0), corner + Vector2(13.0, 0.0), Color("#ffe27a"), 2.5)
	if crossed:
		for line in [[BOARD.position, BOARD.end], [Vector2(BOARD.end.x, BOARD.position.y), Vector2(BOARD.position.x, BOARD.end.y)]]:
			draw_line(line[0], line[1], Color("#2a0000"), 10.0)
			draw_line(line[0], line[1], Color("#ff2f3f"), 6.0)
