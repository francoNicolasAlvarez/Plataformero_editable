class_name EagleSpawner
extends FlyingSpawner
## Águilas (2026-12-04, nivel de las nubes): cruzan muy rápido de derecha a
## izquierda o al revés, casi en línea recta, a la altura del jugador. Antes de
## entrar, un aviso en el borde de la pantalla indica el lado y la altura.

const EAGLE_SPEED := 640.0
const WARNING_TIME := 0.7

var _pending: bool = false


func _spawn() -> void:
	var player := EnemySenses.player(self) as Player
	if player == null or _pending:
		return
	_pending = true
	var side := 1 if randf() > 0.5 else -1
	var height := clampf(player.global_position.y + randf_range(-60.0, 20.0), min_height, max_height)
	var layer := CanvasLayer.new()
	layer.name = "EagleWarning"
	layer.layer = 9
	add_child(layer)
	var mark := Polygon2D.new()
	mark.polygon = PackedVector2Array([Vector2(0, -22), Vector2(20, 14), Vector2(-20, 14)])
	mark.color = Color(1.0, 0.8, 0.2)
	var view := get_viewport().get_visible_rect().size
	var screen_y := (get_viewport().get_canvas_transform() * Vector2(0.0, height)).y
	mark.position = Vector2(view.x - 30.0 if side > 0 else 30.0, clampf(screen_y, 80.0, view.y - 60.0))
	layer.add_child(mark)
	var tween := layer.create_tween().set_loops(3)
	tween.tween_property(mark, "modulate:a", 0.25, WARNING_TIME / 6.0)
	tween.tween_property(mark, "modulate:a", 1.0, WARNING_TIME / 6.0)
	await get_tree().create_timer(WARNING_TIME, false).timeout
	_pending = false
	if not is_instance_valid(layer):
		return
	layer.queue_free()
	spawn_eagle(side, height)


## Crea un águila que entra por `side` (1 derecha, -1 izquierda).
func spawn_eagle(side: int, height: float) -> FlyingEnemy:
	var camera := get_viewport().get_camera_2d()
	var parent := get_parent() as Node2D
	if camera == null or parent == null:
		return null
	var half := get_viewport().get_visible_rect().size.x / maxf(camera.zoom.x, 0.01) * 0.5
	var enemy := ENEMY_SCENE.instantiate() as FlyingEnemy
	enemy.horizontal_speed = EAGLE_SPEED
	enemy.wave_amplitude = 14.0
	enemy.wave_frequency = 3.0
	enemy.direction = -side
	_dress(enemy.get_node("Visual") as Node2D, -side)
	enemy.position = parent.to_local(Vector2(camera.get_screen_center_position().x + float(side) * (half + 30.0), height))
	parent.add_child(enemy)
	enemy.add_to_group("eagles")
	return enemy


func _dress(visual: Node2D, facing: int) -> void:
	for child in visual.get_children():
		child.free()
	var brown := Color("#6b4023")
	# Alas amplias (FlyingEnemy las hace batir por su nombre).
	for side in [-1.0, 1.0]:
		var wing := Node2D.new()
		wing.name = "WingLeft" if side < 0.0 else "WingRight"
		_shape(wing, PackedVector2Array([
			Vector2(0, -4), Vector2(side * 20, -18), Vector2(side * 46, -20), Vector2(side * 36, -10),
			Vector2(side * 42, -6), Vector2(side * 28, -2), Vector2(side * 30, 3), Vector2(0, 6),
		]), brown)
		visual.add_child(wing)
	var head := Node2D.new()
	head.name = "EagleBody"
	head.scale.x = float(facing)
	_shape(head, PackedVector2Array([Vector2(-22, -2), Vector2(-4, -9), Vector2(12, -6), Vector2(14, 6), Vector2(-4, 9), Vector2(-26, 8)]), brown.darkened(0.15))
	_shape(head, PackedVector2Array([Vector2(10, -10), Vector2(21, -8), Vector2(22, 3), Vector2(11, 4)]), Color("#f4efe2"))
	_shape(head, PackedVector2Array([Vector2(21, -6), Vector2(31, -2), Vector2(26, 4), Vector2(22, 0)]), Color("#ffb52e"))
	_shape(head, PackedVector2Array([Vector2(15, -6), Vector2(18, -6), Vector2(18, -3), Vector2(15, -3)]), Color("#201008"))
	visual.add_child(head)


func _shape(parent: Node2D, points: PackedVector2Array, color: Color) -> void:
	var polygon := Polygon2D.new()
	polygon.polygon = points
	polygon.color = color
	parent.add_child(polygon)
	var edge := Line2D.new()
	edge.points = points
	edge.closed = true
	edge.width = 2.0
	edge.default_color = Color.BLACK
	parent.add_child(edge)
