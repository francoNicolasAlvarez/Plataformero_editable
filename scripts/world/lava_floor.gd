class_name LavaFloor
extends ElectricFloor
## Suelo de lava (2026-12-02, mundo 8 VOLCÁN): el "tramo de fuego" del volcán.
## Mismo ciclo y daño que `ElectricFloor` (aviso con brillo naranja que
## palpita, descarga de fuego, enfriamiento con costra oscura) pero dibujado
## como lava. Hereda `floor_width`, `touches()` y las reglas de diseño.

var _flame_time: float = 0.0


func _ready() -> void:
	super._ready()
	add_to_group("lava_floors")


func _draw() -> void:
	var half := floor_width * 0.5
	var crust := Color("#3a1d18")
	draw_rect(Rect2(-half, -6.0, floor_width, 10.0), crust, true)
	var count := int(floor_width / 40.0)
	for index in count:
		var x := -half + (float(index) + 0.5) * floor_width / float(count)
		var glow := Color(1.0, 0.45, 0.1, 0.35)
		var lit := false
		if state == State.WARNING:
			lit = sin(_time * (10.0 + 20.0 * warning_progress()) + float(index) * 1.7) > -0.2
			glow = Color(1.0, 0.55, 0.12, 0.85)
		elif state == State.ACTIVE:
			lit = true
			glow = Color(1.0, 0.8, 0.25, 1.0)
		draw_rect(Rect2(x - 14.0, -5.0, 28.0, 5.0), glow if lit else Color(0.75, 0.3, 0.1, 0.45), true)
		if state == State.ACTIVE:
			var sway := sin(_time * 7.0 + float(index) * 2.3) * 6.0
			var flame := PackedVector2Array([Vector2(x - 11.0, -6.0), Vector2(x - 5.0 + sway * 0.5, -26.0), Vector2(x + sway, -40.0 - 6.0 * sin(_time * 9.0 + float(index))), Vector2(x + 6.0 + sway * 0.5, -24.0), Vector2(x + 12.0, -6.0)])
			draw_colored_polygon(flame, Color(1.0, 0.5, 0.1, 0.9))
			draw_colored_polygon(PackedVector2Array([Vector2(x - 5.0, -6.0), Vector2(x + sway * 0.4, -22.0), Vector2(x + 6.0, -6.0)]), Color(1.0, 0.9, 0.4, 0.95))
	draw_rect(Rect2(-half, -6.0, floor_width, 10.0), Color.BLACK, false, 2.0)
	_draw_flames()
