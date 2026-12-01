class_name ElectricFloor
extends Hazard
## Suelo eléctrico (2026-12-01, mundo 7). Una franja de `floor_width` px a ras
## de la superficie que se electrifica por ciclo: aviso (chispas que parpadean,
## `warning_time` >= 0,8 s), descarga (quita un golpe a quien la pise o roce) y
## enfriamiento. Saltando a más de 10 px de la superficie no se toca. El nodo
## está en el centro de la franja, a ras del suelo; el suelo sólido debajo lo
## pone el nivel. Se construye por código.

@export_range(80.0, 1200.0, 10.0) var floor_width: float = 360.0
@export_range(1, 99, 1) var damage: int = 20

var _time: float = 0.0


func _ready() -> void:
	super._ready()
	add_to_group("electric_floors")
	z_index = 1


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _on_state_entered(new_state: int) -> void:
	if new_state == State.ACTIVE:
		Sfx.play("sentry", -16.0)


func _on_active_tick(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player != null and not player.health.is_dead and touches(player.global_position):
		player.take_damage(damage, self)


## Los pies del jugador están ~24 px bajo su centro.
func touches(point: Vector2) -> bool:
	var local := to_local(point)
	return absf(local.x) < floor_width * 0.5 + 8.0 and local.y + 24.0 > -10.0 and local.y < 30.0


func _draw() -> void:
	var half := floor_width * 0.5
	var plate := Color("#2c3a4a")
	draw_rect(Rect2(-half, -6.0, floor_width, 10.0), plate, true)
	var count := int(floor_width / 40.0)
	for index in count:
		var x := -half + (float(index) + 0.5) * floor_width / float(count)
		var lit := false
		var color := Color(0.4, 0.9, 0.9, 0.5)
		if state == State.WARNING:
			lit = sin(_time * (12.0 + 24.0 * warning_progress()) + float(index) * 2.0) > 0.0
			color = Color(1.0, 0.8, 0.3, 0.9)
		elif state == State.ACTIVE:
			lit = true
			color = Color(0.7, 0.95, 1.0, 1.0)
		draw_rect(Rect2(x - 12.0, -5.0, 24.0, 5.0), color if lit else Color(0.4, 0.9, 0.9, 0.35), true)
		if state == State.ACTIVE:
			var jag := PackedVector2Array([Vector2(x - 8.0, -6.0), Vector2(x, -22.0 - 6.0 * sin(_time * 40.0 + float(index))), Vector2(x + 4.0, -12.0), Vector2(x + 10.0, -28.0), Vector2(x + 14.0, -6.0)])
			draw_polyline(jag, Color(0.85, 0.97, 1.0, 0.95), 2.5)
	draw_rect(Rect2(-half, -6.0, floor_width, 10.0), Color.BLACK, false, 2.0)
