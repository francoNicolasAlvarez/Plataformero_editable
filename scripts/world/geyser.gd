class_name Geyser
extends Hazard
## Géiser de lava (2026-12-02, mundo 8). Columna vertical cíclica en el suelo:
## aviso (burbujas y un chorro corto que crece, `warning_time` >= 0,8 s), columna
## de `column_height` px que quita un golpe a quien la toque y enfriamiento. El
## nodo está a ras de suelo, en el centro de la boca. La columna (330 px) supera
## el salto doble (~312 px): se cruza cuando está apagado. Se construye por código.

@export_range(120.0, 600.0, 10.0) var column_height: float = 330.0
@export_range(30.0, 120.0, 2.0) var column_width: float = 54.0
@export_range(1, 99, 1) var damage: int = 20

var _time: float = 0.0


func _ready() -> void:
	DrawLayers.behind_ground(self)
	super._ready()
	add_to_group("geysers")
	warning_time = maxf(warning_time, 0.9)


func _process(delta: float) -> void:
	_time += delta
	if EnemySenses.on_screen(self, column_height + 100.0):
		queue_redraw()


func _on_state_entered(new_state: int) -> void:
	if new_state == State.ACTIVE:
		Sfx.play("bomb", -16.0)


func _on_active_tick(_delta: float) -> void:
	var player := EnemySenses.player(self) as Player  # caché común (2026-12-02)
	if player != null and not player.health.is_dead and touches(player.global_position):
		player.take_damage(damage, self)


## Cuerpo del jugador (~20 px de radio) dentro de la columna.
func touches(point: Vector2) -> bool:
	var local := to_local(point)
	return absf(local.x) < column_width * 0.5 + 18.0 and local.y > -column_height - 20.0 and local.y < 30.0


func _draw() -> void:
	draw_rect(Rect2(-column_width * 0.5 - 8.0, -4.0, column_width + 16.0, 14.0), Color("#3a1d18"), true)
	draw_rect(Rect2(-column_width * 0.5, -6.0, column_width, 6.0), Color(1.0, 0.45, 0.1, 0.5), true)
	match state:
		State.WARNING:
			var progress := warning_progress()
			var spurt := 30.0 + 50.0 * progress
			for bubble in 4:
				var rise := fposmod(_time * 90.0 + float(bubble) * 23.0, spurt)
				draw_circle(Vector2(sin(_time * 5.0 + float(bubble) * 1.7) * column_width * 0.3, -8.0 - rise), 4.0 + 2.0 * progress, Color(1.0, 0.6, 0.15, 0.85))
			draw_rect(Rect2(-6.0, -spurt, 12.0, spurt), Color(1.0, 0.55, 0.1, 0.35 + 0.3 * absf(sin(_time * (12.0 + 20.0 * progress)))), true)
		State.ACTIVE:
			var sway := sin(_time * 14.0) * 4.0
			var column := PackedVector2Array([Vector2(-column_width * 0.5, 0.0), Vector2(-column_width * 0.4 + sway, -column_height * 0.6), Vector2(-column_width * 0.15, -column_height), Vector2(column_width * 0.15, -column_height), Vector2(column_width * 0.4 + sway, -column_height * 0.6), Vector2(column_width * 0.5, 0.0)])
			draw_colored_polygon(column, Color(1.0, 0.4, 0.08, 0.9))
			draw_colored_polygon(PackedVector2Array([Vector2(-column_width * 0.22, 0.0), Vector2(sway * 0.5, -column_height * 0.9), Vector2(column_width * 0.22, 0.0)]), Color(1.0, 0.85, 0.35, 0.95))
