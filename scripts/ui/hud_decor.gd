class_name HudDecor
extends Control
## Adorno dibujado de una barra del HUD según su estilo (`HudTheme`). Es hijo
## de la barra y va detrás de todos los textos.

var style: int = 0
## Placas bajo los grupos de información (coordenadas locales de la barra).
var plates: Array[Rect2] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var data: Dictionary = HudTheme.DATA[style]
	var accent: Color = data["accent"]
	var plate: Color = data["plate"]
	match style:
		HudTheme.Style.STEEL:
			for x in range(0, int(size.x), 36):
				draw_line(Vector2(x, size.y), Vector2(x + 18, 0), Color(accent, 0.10), 6.0)
		HudTheme.Style.BRONZE:
			for row in range(7, int(size.y), 11):
				var grain := PackedVector2Array()
				for x in range(0, int(size.x) + 48, 48):
					grain.append(Vector2(x, row + sin(x * 0.05 + row) * 2.0))
				draw_polyline(grain, Color(0.0, 0.0, 0.0, 0.18), 1.5)
		_:
			for x in range(24, int(size.x), 64):
				var c := Vector2(x, size.y * 0.5)
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(9, 0), c + Vector2(0, 9), c + Vector2(-9, 0)]), Color(accent, 0.12))
	for rect in plates:
		var cut := 10.0 if style == HudTheme.Style.STEEL else (4.0 if style == HudTheme.Style.BRONZE else 16.0)
		var points := PackedVector2Array([
			rect.position + Vector2(cut, 0), Vector2(rect.end.x - cut, rect.position.y),
			Vector2(rect.end.x, rect.position.y + cut), rect.end - Vector2(0, cut),
			rect.end - Vector2(cut, 0), Vector2(rect.position.x + cut, rect.end.y),
			Vector2(rect.position.x, rect.end.y - cut), rect.position + Vector2(0, cut),
		])
		draw_colored_polygon(points, plate)
		points.append(points[0])
		draw_polyline(points, Color(accent, 0.8), 1.5)
		for dot in [rect.position + Vector2(7, 7), rect.end - Vector2(7, 7)]:
			draw_circle(dot, 2.2, accent)
