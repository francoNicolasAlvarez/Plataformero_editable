class_name CircusBackdrop
extends CanvasLayer
## Fondo de feria del nivel 51 (2026-12-04): cielo nocturno, fuegos
## artificiales, globos que suben, carpas, payasos y banderines. Vive en una
## capa de pantalla y se desplaza con paralaje, así sirve para cualquier largo.

var _canvas: Node2D
var _time: float = 0.0


func _ready() -> void:
	layer = -10
	_canvas = Node2D.new()
	_canvas.name = "Canvas"
	_canvas.draw.connect(_draw_scene)
	add_child(_canvas)


func _process(delta: float) -> void:
	_time += delta
	_canvas.queue_redraw()


func _draw_scene() -> void:
	var size := get_viewport().get_visible_rect().size
	var camera := get_viewport().get_camera_2d()
	var scroll := camera.get_screen_center_position().x if camera != null else 0.0
	for band in 8:
		var fill := Color("#140a33").lerp(Color("#6a1f6e"), band / 7.0)
		_canvas.draw_rect(Rect2(0.0, size.y * band / 8.0, size.x, size.y / 8.0 + 1.0), fill)
	for index in 60:
		var star := Vector2(fposmod(index * 197.0 - scroll * 0.02, size.x), 20.0 + fposmod(index * 89.0, size.y * 0.5))
		_canvas.draw_circle(star, 1.4, Color(1, 1, 1, 0.35 + 0.35 * sin(_time * 2.0 + index)))
	# Fuegos artificiales.
	for index in 5:
		var clock := _time / 1.9 + index * 0.37
		var round_number := int(floor(clock))
		var center := Vector2(
			fposmod(index * 271.0 + round_number * 163.0 - scroll * 0.06, size.x),
			70.0 + fposmod(index * 97.0 + round_number * 71.0, 200.0))
		CircusArt.firework(_canvas, center, 55.0 + 12.0 * (index % 3), fposmod(clock, 1.0), CircusArt.color(index + round_number))
	# Carpas lejanas y cercanas.
	for index in range(-1, int(size.x / 330.0) + 3):
		var cell := index + int(floor(scroll * 0.12 / 330.0))
		var x := cell * 330.0 - scroll * 0.12
		CircusArt.tent(_canvas, Vector2(x, size.y - 130.0), 190.0 + 40.0 * posmod(cell, 3), CircusArt.color(cell).darkened(0.55), Color("#cbb8d8").darkened(0.5))
	for index in range(-1, int(size.x / 520.0) + 3):
		var cell := index + int(floor(scroll * 0.28 / 520.0))
		var x := cell * 520.0 - scroll * 0.28
		CircusArt.tent(_canvas, Vector2(x, size.y - 105.0), 250.0, CircusArt.color(cell + 2).darkened(0.3), Color("#f4e9d0").darkened(0.3))
		CircusArt.clown(_canvas, Vector2(x + 230.0, size.y - 107.0), 96.0, CircusArt.color(cell + 4).darkened(0.15), CircusArt.color(cell + 1), _time * 3.0 + cell)
	_canvas.draw_rect(Rect2(0.0, size.y - 108.0, size.x, 108.0), Color("#2a0f45"))
	# Velo: el decorado queda atrás y no se confunde con los enemigos.
	_canvas.draw_rect(Rect2(0.0, 0.0, size.x, size.y), Color(0.07, 0.02, 0.16, 0.42))
	# Globos.
	for index in 14:
		var x := fposmod(index * 233.0 - scroll * 0.18, size.x + 120.0) - 60.0
		var y := size.y + 80.0 - fposmod(_time * (18.0 + index % 5 * 6.0) + index * 131.0, size.y + 200.0)
		CircusArt.balloon(_canvas, Vector2(x + sin(_time + index) * 8.0, y), 13.0 + index % 3 * 3.0, Color(CircusArt.color(index), 0.8))
	# Banderines.
	var offset := -fposmod(scroll * 0.4, 360.0)
	for index in int(size.x / 360.0) + 3:
		CircusArt.bunting(_canvas, Vector2(offset + index * 360.0, 52.0), Vector2(offset + (index + 1) * 360.0, 52.0), 34.0)
