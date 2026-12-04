class_name ChaserEnemy
extends TrainingDummy
## Perseguidor lento (2026-12-03, mundos 7 y 8). Duerme hasta que el jugador se
## acerca a `wake_range`; desde entonces lo sigue despacio (`chase_speed`) y se
## rinde si queda a más de `give_up_range`. Dos formas: flotante (`flying`,
## atraviesa el decorado) o a pie (no salta ni se tira por los bordes).
## Dos aspectos: rastreador del laboratorio y ánima de ceniza del volcán.

enum Look { LAB, ASH }

## Los flotantes van un 30 % más rápido que los de a pie (2026-12-04).
const FLYING_SPEED_FACTOR := 1.3

@export var flying: bool = true
@export var look: Look = Look.LAB
## 117 px/s (2026-12-04: 30 % más rápido que los 90 originales).
@export_range(30.0, 250.0, 1.0) var chase_speed: float = 117.0
@export_range(150.0, 900.0, 10.0) var wake_range: float = 520.0
@export_range(300.0, 2000.0, 50.0) var give_up_range: float = 1100.0

var chasing: bool = false

var _time: float = 0.0
var _eye: Polygon2D


func is_flying() -> bool:
	return flying


func _ready() -> void:
	super._ready()
	_build_visual()


func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	var target := EnemySenses.player(self) as Player
	var offset := Vector2.ZERO
	if target != null and not target.health.is_dead:
		offset = target.global_position - global_position
		if not chasing:
			chasing = absf(offset.x) <= wake_range and EnemySenses.on_screen(self)
		elif offset.length() > give_up_range:
			chasing = false
	else:
		chasing = false
	if flying:
		if chasing:
			global_position += offset.limit_length(chase_speed * FLYING_SPEED_FACTOR * delta)
	else:
		if not is_on_floor():
			velocity.y += 1500.0 * delta
		else:
			velocity.y = 0.0
		velocity.x = 0.0
		if chasing and absf(offset.x) > 4.0 and _floor_ahead(signf(offset.x)):
			velocity.x = signf(offset.x) * chase_speed
		move_and_slide()
	_check_contact_damage()


func _floor_ahead(direction: float) -> bool:
	var from := global_position + Vector2(direction * 24.0, 0.0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, 52.0), 1)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _process(delta: float) -> void:
	super._process(delta)
	_time += delta
	if _eye != null:
		_eye.color = Color(1.0, 0.25, 0.2) if chasing else Color(0.5, 0.9, 1.0)
		_eye.scale = Vector2.ONE * (1.0 + (0.2 if chasing else 0.05) * sin(_time * 8.0))


func _reset_state() -> void:
	chasing = false


func _build_visual() -> void:
	for child in visual.get_children():
		child.queue_free()
	var color := Color("#6f8a99") if look == Look.LAB else Color("#5a4a52")
	var points := PackedVector2Array()
	for step in 9:
		var angle := PI + PI * float(step) / 8.0
		points.append(Vector2(cos(angle) * 19.0, sin(angle) * 19.0 - 2.0))
	# Faldón irregular: patas del rastreador o jirones de ceniza.
	for step in 7:
		points.append(Vector2(19.0 - 38.0 * float(step) / 6.0, 20.0 if step % 2 == 0 else 8.0))
	EnemyArt.part(visual, points, color)
	if look == Look.LAB:
		EnemyArt.part(visual, PackedVector2Array([Vector2(-2, -30), Vector2(2, -30), Vector2(2, -20), Vector2(-2, -20)]), Color("#2b3140"))
		EnemyArt.part(visual, EnemyArt.circle(Vector2(0, -32), 4.0), Color("#ff5d4a"))
	else:
		for side in [-1.0, 1.0]:
			EnemyArt.part(visual, PackedVector2Array([Vector2(6.0 * side, -18), Vector2(17.0 * side, -32), Vector2(16.0 * side, -12)]), Color("#ff7a2a"))
	EnemyArt.part(visual, EnemyArt.circle(Vector2(0, -6), 10.0), Color("#14181f"))
	_eye = EnemyArt.part(visual, EnemyArt.circle(Vector2.ZERO, 5.0), Color(0.5, 0.9, 1.0))
	_eye.position = Vector2(0, -6)
