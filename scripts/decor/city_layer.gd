class_name CityLayer
extends Node2D
## Capa de ciudad de fondo (2026-12-02, mundo 7). Dibuja una fila de edificios
## de `pattern_width` px (se repite con un `Parallax2D`): cada edificio tiene
## pisos (franjas con ventanas encendidas o apagadas), azotea con antena o
## depósito y ventanas por piso. Se dibuja una sola vez con `_draw()`.
## Varias capas con distinto color, altura y `scroll_scale` dan profundidad
## (rascacielos lejanos, edificios medios y bloques cercanos con ventanas).

@export var pattern_width: float = 1800.0
## Y de la base de los edificios (queda tapada por el suelo del nivel).
@export var base_y: float = 700.0
@export var min_height: float = 220.0
@export var max_height: float = 520.0
@export var min_width: float = 110.0
@export var max_width: float = 240.0
@export var wall_color: Color = Color("#17404a")
@export var floor_line_color: Color = Color("#0f2d36")
@export var window_lit: Color = Color("#ffe9a0")
@export var window_dark: Color = Color("#10303a")
@export_range(0.0, 1.0, 0.05) var lit_chance: float = 0.35
@export var floor_height: float = 34.0
@export var with_windows: bool = true
@export var seed_value: int = 1


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var x := 0.0
	while true:
		var width := rng.randf_range(min_width, max_width)
		if x + width > pattern_width:
			break
		var height := rng.randf_range(min_height, max_height)
		_building(rng, x, width, height)
		x += width + rng.randf_range(0.0, 26.0)


func _building(rng: RandomNumberGenerator, x: float, width: float, height: float) -> void:
	var top := base_y - height
	draw_rect(Rect2(x, top, width, height), wall_color, true)
	# Borde claro a la izquierda: da volumen.
	draw_rect(Rect2(x, top, 4.0, height), wall_color.lightened(0.12), true)
	# Azotea: antena, depósito o escalón.
	match rng.randi_range(0, 2):
		0:
			draw_rect(Rect2(x + width * 0.5 - 2.0, top - 46.0, 4.0, 46.0), floor_line_color, true)
			draw_circle(Vector2(x + width * 0.5, top - 48.0), 4.0, Color("#ff6a5a"))
		1:
			draw_rect(Rect2(x + width * 0.2, top - 22.0, width * 0.35, 22.0), wall_color.darkened(0.1), true)
		_:
			draw_rect(Rect2(x + 10.0, top - 12.0, width - 20.0, 12.0), wall_color.lightened(0.06), true)
	# Pisos: una línea por piso y ventanas.
	var row := 0
	var y := top + 14.0
	while y + floor_height < base_y - 10.0:
		draw_rect(Rect2(x, y + floor_height - 3.0, width, 3.0), floor_line_color, true)
		if with_windows:
			var column_x := x + 12.0
			while column_x + 16.0 < x + width - 8.0:
				var lit := rng.randf() < lit_chance
				draw_rect(Rect2(column_x, y + 6.0, 16.0, floor_height - 16.0), window_lit if lit else window_dark, true)
				column_x += 28.0
		row += 1
		y += floor_height
