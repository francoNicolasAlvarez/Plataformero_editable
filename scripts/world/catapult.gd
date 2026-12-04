class_name Catapult
extends Hazard
## Catapulta (2026-11-24, mundo 6): marca en el suelo la zona de impacto (círculo
## rojo parpadeante) durante `warning_time` y lanza un peñasco en parábola que
## cae justo ahí. Apunta entre `min_ahead` y `max_ahead` px por delante del
## jugador, dentro de [`min_x`, `max_x`] (la franja donde puede caer). El
## peñasco quita un golpe al tocar al jugador y se rompe contra el suelo. El
## nodo está sobre la base de la catapulta; `ground_y` es la superficie.
## Rediseño (2026-12-01): la marca se rellena según se acerca el disparo, una
## línea de puntos dibuja la trayectoria del peñasco y la catapulta (ruedas,
## armazón, contrapeso y brazo con cuchara) se vuelve hacia su objetivo, se
## tensa durante el aviso y dispara con un latigazo del brazo.
## 2026-12-04: dispara 4 peñascos en abanico, separados `FAN_SPACING` px (el
## jugador cabe entre dos), que atraviesan plataformas y se rompen en `ground_y`.

const LAUNCH_ANGLE := deg_to_rad(55.0)
## Separación entre impactos: 170 - 72 de diámetro = hueco de 98 px.
const FAN_SPACING := 170.0
const FAN_COUNT := 4
const MARK_RADIUS := 42.0

@export var ground_y: float = 640.0
@export var min_x: float = 0.0
@export var max_x: float = 6000.0
@export var min_ahead: float = 140.0
@export var max_ahead: float = 440.0
@export var gravity: float = 1200.0

var target_x: float = 0.0
var _facing: float = 1.0
var _marker_visible: bool = false
var _time: float = 0.0


func _ready() -> void:
	super._ready()
	warning_time = 1.6
	active_time = 1.0
	cooldown_time = maxf(cooldown_time, 1.8)
	z_index = 2


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _on_state_entered(new_state: int) -> void:
	match new_state:
		State.WARNING:
			target_x = _pick_target()
			_facing = 1.0 if target_x >= global_position.x else -1.0
			_marker_visible = true
		State.ACTIVE:
			_launch()
		State.COOLDOWN, State.IDLE:
			_marker_visible = false


func _on_reset() -> void:
	_marker_visible = false
	for boulder in get_tree().get_nodes_in_group("thrown_boulders"):
		boulder.queue_free()


func _pick_target() -> float:
	var player := get_tree().get_first_node_in_group("player") as Player
	var base := global_position.x
	if player != null:
		var ahead := signf(player.velocity.x) if absf(player.velocity.x) > 20.0 else 1.0
		base = player.global_position.x + ahead * randf_range(min_ahead, max_ahead)
	# El abanico entero cae dentro de la franja: así no se mezcla con el de la
	# catapulta vecina (que cerraría los huecos).
	var half := float(FAN_COUNT - 1) * 0.5 * FAN_SPACING
	return clampf(base, min_x + half, maxf(min_x + half, max_x - half))


## Velocidad inicial para pasar por el objetivo con el ángulo fijo:
## v² = g·d² / (2·cos²θ·(d·tanθ + Δy)), con Δy positivo hacia abajo.
func launch_speed(origin: Vector2, target: Vector2) -> float:
	var distance := absf(target.x - origin.x)
	var drop := target.y - origin.y
	var denom := 2.0 * pow(cos(LAUNCH_ANGLE), 2.0) * (distance * tan(LAUNCH_ANGLE) + drop)
	if distance < 1.0 or denom <= 1.0:
		return 700.0
	return clampf(sqrt(gravity * distance * distance / denom), 200.0, 1400.0)


## Puntos de impacto del abanico, centrados en `target_x`.
func fan_targets() -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for index in FAN_COUNT:
		result.append(target_x + (float(index) - float(FAN_COUNT - 1) * 0.5) * FAN_SPACING)
	return result


func _launch() -> void:
	var origin := global_position + Vector2(0.0, -70.0)
	for x in fan_targets():
		var target := Vector2(x, ground_y - ThrownBoulder.DIAMETER * 0.5)
		var direction := 1.0 if target.x >= origin.x else -1.0
		var boulder := ThrownBoulder.new()
		boulder.name = "CatapultBoulder"
		boulder.fall_gravity = gravity
		boulder.pierces_platforms = true
		boulder.break_y = target.y
		boulder.velocity = Vector2(direction * cos(LAUNCH_ANGLE), -sin(LAUNCH_ANGLE)) * launch_speed(origin, target)
		get_parent().add_child(boulder, true)
		boulder.global_position = origin
	Sfx.play("cannon", -10.0)


func _draw() -> void:
	var sx := _facing
	# Brazo: reposo atrás y abajo, se tensa durante el aviso, latigazo al disparar
	# y vuelve despacio al reposo.
	var rest := deg_to_rad(150.0)
	var cocked := deg_to_rad(176.0)
	var released := deg_to_rad(-52.0)
	var arm_angle := rest
	match state:
		State.WARNING:
			arm_angle = lerpf(rest, cocked, warning_progress())
		State.ACTIVE:
			arm_angle = lerpf(cocked, released, clampf(_state_time / 0.18, 0.0, 1.0))
		State.COOLDOWN:
			arm_angle = lerpf(released, rest, clampf(_state_time / maxf(cooldown_time, 0.01), 0.0, 1.0))
	var pivot := Vector2(0.0, -62.0)
	var long_end := pivot + Vector2(sx * cos(arm_angle), sin(arm_angle)) * 78.0
	var short_end := pivot - Vector2(sx * cos(arm_angle), sin(arm_angle)) * 26.0
	# Ruedas y viga base.
	for wheel_x in [-26.0, 26.0]:
		var center := Vector2(wheel_x, -13.0)
		draw_circle(center, 13.0, Color("#3b2a18"))
		draw_circle(center, 13.0, Color.BLACK, false, 2.5)
		for spoke in 4:
			var angle := PI * 0.25 * float(spoke) + float(wheel_x) * 0.01
			draw_line(center - Vector2.from_angle(angle) * 11.0, center + Vector2.from_angle(angle) * 11.0, Color("#8a6238"), 2.0)
		draw_circle(center, 3.5, Color("#c9a063"))
	draw_rect(Rect2(-42.0, -30.0, 84.0, 14.0), Color("#7a5230"), true)
	draw_rect(Rect2(-42.0, -30.0, 84.0, 14.0), Color.BLACK, false, 3.0)
	# Armazón en A.
	for foot in [-30.0, 30.0]:
		draw_line(Vector2(foot, -30.0), pivot, Color("#5a3b1f"), 7.0)
		draw_line(Vector2(foot, -30.0), pivot, Color("#8a6238"), 3.0)
	# Brazo, contrapeso y cuchara.
	draw_line(short_end, long_end, Color.BLACK, 11.0)
	draw_line(short_end, long_end, Color("#a77b45"), 7.0)
	draw_rect(Rect2(short_end - Vector2(13.0, 13.0), Vector2(26.0, 26.0)), Color("#4a4d57"), true)
	draw_rect(Rect2(short_end - Vector2(13.0, 13.0), Vector2(26.0, 26.0)), Color.BLACK, false, 3.0)
	draw_circle(long_end, 13.0, Color("#5c4630"))
	draw_circle(long_end, 13.0, Color.BLACK, false, 3.0)
	if state != State.ACTIVE and state != State.COOLDOWN or (state == State.ACTIVE and _state_time < 0.18):
		draw_circle(long_end + Vector2(0.0, -9.0), 11.0, Color("#8d8f99"))  # peñasco cargado
		draw_circle(long_end + Vector2(0.0, -9.0), 11.0, Color.BLACK, false, 2.0)
	draw_circle(pivot, 5.0, Color("#c9a063"))
	if not _marker_visible:
		return
	# Marcas de impacto y trayectorias de los cuatro peñascos.
	var fill := warning_progress() if state == State.WARNING else 1.0
	var blink := 0.35 + 0.35 * (0.5 + 0.5 * sin(_time * 14.0))
	for x in fan_targets():
		_draw_shot(x, fill, blink)


func _draw_shot(x: float, fill: float, blink: float) -> void:
	# El aro es fijo y el disco se llena hasta el disparo.
	var local := Vector2(x - global_position.x, ground_y - global_position.y)
	draw_circle(local + Vector2(0.0, -3.0), MARK_RADIUS * maxf(fill, 0.05), Color(1.0, 0.15, 0.1, 0.25 + 0.3 * fill))
	draw_arc(local + Vector2(0.0, -3.0), MARK_RADIUS, 0.0, TAU, 32, Color(1.0, 0.2, 0.15, 0.4 + blink), 3.0)
	draw_line(local + Vector2(-14.0, -3.0), local + Vector2(14.0, -3.0), Color(1.0, 0.85, 0.7, 0.7), 2.0)
	draw_line(local + Vector2(0.0, -17.0), local + Vector2(0.0, 11.0), Color(1.0, 0.85, 0.7, 0.7), 2.0)
	# Trayectoria en puntos (la misma parábola que seguirá el peñasco).
	var origin_local := Vector2(0.0, -70.0)
	var target_world := Vector2(x, ground_y - ThrownBoulder.DIAMETER * 0.5)
	var speed := launch_speed(global_position + origin_local, target_world)
	var direction := 1.0 if x >= global_position.x else -1.0
	var velocity := Vector2(direction * cos(LAUNCH_ANGLE), -sin(LAUNCH_ANGLE)) * speed
	var step := 0.09
	var t := step
	var count := 0
	while t < 4.0 and count < 40:
		var point := origin_local + velocity * t + Vector2(0.0, 0.5 * gravity * t * t)
		if point.y > local.y - ThrownBoulder.DIAMETER * 0.5:
			break
		draw_circle(point, 2.5, Color(1.0, 0.75, 0.55, 0.3 + 0.35 * fill))
		t += step
		count += 1
