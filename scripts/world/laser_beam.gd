class_name LaserBeam
extends Hazard
## Láser con ciclo (2026-12-01, mundo 7 LABORATORIO). Un emisor en el nodo y un
## receptor a `beam_length` px en la dirección de su rotación (0 = a la
## derecha, 90° = hacia abajo). Ciclo: aviso (línea tenue que parpadea cada vez
## más rápido, `warning_time` >= 0,8 s), haz activo (quita un golpe a quien lo
## toque) y enfriamiento con la guía apenas visible. El impulso NO lo atraviesa.
## Se construye por código; el daño se calcula por distancia al segmento.

@export_range(40.0, 1200.0, 10.0) var beam_length: float = 400.0
@export_range(6.0, 40.0, 1.0) var beam_width: float = 14.0
@export_range(1, 99, 1) var damage: int = 20

var _time: float = 0.0


func _ready() -> void:
	super._ready()
	add_to_group("lasers")
	z_index = 2


func _process(delta: float) -> void:
	_time += delta
	# Optimización (2026-12-02): solo se redibuja si puede verse.
	if EnemySenses.on_screen(self, beam_length + 100.0):
		queue_redraw()


func _on_state_entered(new_state: int) -> void:
	if new_state == State.ACTIVE:
		Sfx.play("magic", -14.0)


func _on_active_tick(_delta: float) -> void:
	var player := EnemySenses.player(self) as Player  # caché común (2026-12-02)
	if player == null or player.health.is_dead:
		return
	if touches(player.global_position):
		player.take_damage(damage, self)


## Verdadero si un cuerpo de ~20 px de radio centrado en `point` toca el haz.
func touches(point: Vector2) -> bool:
	var start := global_position
	var end := start + Vector2.from_angle(global_rotation) * beam_length
	var closest := Geometry2D.get_closest_point_to_segment(point, start, end)
	return closest.distance_to(point) < beam_width * 0.5 + 20.0


func _draw() -> void:
	var tip := Vector2(beam_length, 0.0)
	# Guía tenue siempre visible: se ve por dónde pasará el haz.
	draw_line(Vector2.ZERO, tip, Color(0.4, 1.0, 0.9, 0.12), 2.0)
	match state:
		State.WARNING:
			var rate := 10.0 + 26.0 * warning_progress()
			var blink := 0.5 + 0.5 * sin(_time * rate)
			draw_line(Vector2.ZERO, tip, Color(1.0, 0.35, 0.3, 0.25 + 0.5 * blink), 3.0)
		State.ACTIVE:
			draw_line(Vector2.ZERO, tip, Color(1.0, 0.2, 0.25, 0.28), beam_width * 2.2)
			draw_line(Vector2.ZERO, tip, Color(1.0, 0.35, 0.35, 0.95), beam_width)
			draw_line(Vector2.ZERO, tip, Color(1.0, 0.95, 0.9, 1.0), beam_width * 0.4)
	# Emisor y receptor.
	var lit := state == State.WARNING or state == State.ACTIVE
	var lamp := Color(1.0, 0.3, 0.3) if lit else Color(0.3, 0.8, 0.75)
	for end_point in [Vector2.ZERO, tip]:
		draw_rect(Rect2(end_point - Vector2(12.0, 16.0), Vector2(24.0, 32.0)), Color("#3a4252"), true)
		draw_rect(Rect2(end_point - Vector2(12.0, 16.0), Vector2(24.0, 32.0)), Color.BLACK, false, 3.0)
		draw_circle(end_point, 5.0, lamp)
