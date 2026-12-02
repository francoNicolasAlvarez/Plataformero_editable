class_name FireElemental
extends TrainingDummy
## Elemental de fuego (2026-12-02, mundo 8): rebota por el suelo. Se agacha
## (aviso: se aplasta y brilla `telegraph_time` s), salta en arco ~100 px hacia
## su lado de patrulla y vuelve a esperar. Patrulla `patrol_distance` px a cada
## lado de su sitio (R12: ahí no puede haber trampas). Daña por contacto. Se
## derriba con rocas lanzadas como el resto.

@export_range(10.0, 600.0, 5.0) var patrol_distance: float = 120.0
@export_range(60.0, 300.0, 5.0) var hop_speed: float = 130.0
@export_range(300.0, 900.0, 10.0) var hop_velocity: float = 560.0
@export_range(0.6, 3.0, 0.05) var rest_time: float = 1.1
@export_range(0.4, 1.0, 0.05) var telegraph_time: float = 0.5
@export_range(600.0, 2400.0, 50.0) var gravity: float = 1500.0

var _origin_x: float = 0.0
var _direction: int = 1
var _rest: float = 0.8
var _flame_time: float = 0.0
var _body_poly: Polygon2D
var _core_poly: Polygon2D


func _ready() -> void:
	super._ready()
	_origin_x = global_position.x
	_build_visual()


func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	_contact_now()
	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		velocity.x = 0.0
		velocity.y = 0.0
		_rest -= delta
		if _rest <= telegraph_time:
			_squash(1.0 - maxf(_rest, 0.0) / telegraph_time)
		if _rest <= 0.0:
			if absf(global_position.x - _origin_x) >= patrol_distance - hop_speed * 0.6:
				_direction = -1 if global_position.x > _origin_x else 1
			velocity = Vector2(float(_direction) * hop_speed, -hop_velocity)
			_rest = rest_time
			_squash(0.0)
	move_and_slide()
	_contact_now()
	_check_contact_damage()


## Daño INMEDIATO al contacto (2026-12-02): no espera a que el área de daño
## detecte el solape (tardaba un fotograma y el jugador, sólido, se paraba antes
## de entrar en ella). Se comparan las cajas del elemental y del jugador.
func _contact_now() -> void:
	if _is_dead:
		return
	var target := EnemySenses.player(self) as Player
	if target == null or target.health.is_dead:
		return
	# Solo el torso (2026-12-02): la parte de arriba se puede pisar.
	var mine := torso_rect()
	var theirs := Rect2(target.global_position + Vector2(-17.0, -24.0), Vector2(34.0, 48.0))
	if mine.intersects(theirs):
		target.take_damage(_damage_against(target), self)


func _process(delta: float) -> void:
	super._process(delta)
	_flame_time += delta
	if _core_poly != null:
		_core_poly.scale = Vector2.ONE * (1.0 + 0.12 * sin(_flame_time * 12.0))


func is_telegraphing() -> bool:
	return is_on_floor() and _rest <= telegraph_time and not _is_dead


func _squash(amount: float) -> void:
	visual.scale = Vector2(1.0 + 0.3 * amount, 1.0 - 0.35 * amount)
	if _body_poly != null:
		_body_poly.color = Color(1.0, 0.4 + 0.4 * amount, 0.1)


func _reset_state() -> void:
	_direction = 1
	_rest = 0.8
	_squash(0.0)


func _build_visual() -> void:
	for child in visual.get_children():
		child.queue_free()
	visual.scale = Vector2.ONE
	visual.position = Vector2(0.0, 4.0)
	_visual_base_y = 4.0
	_body_poly = Polygon2D.new()
	_body_poly.color = Color(1.0, 0.4, 0.1)
	var points := PackedVector2Array()
	for step in 14:
		var angle := TAU * float(step) / 14.0
		var spike := 1.0 + (0.28 if step % 2 == 0 else 0.0)
		points.append(Vector2(cos(angle) * 20.0, sin(angle) * 20.0 * spike - 2.0))
	_body_poly.polygon = points
	visual.add_child(_body_poly)
	var outline := Line2D.new()
	outline.points = points
	outline.closed = true
	outline.width = 2.5
	outline.default_color = Color.BLACK
	_body_poly.add_child(outline)
	_core_poly = Polygon2D.new()
	_core_poly.color = Color(1.0, 0.9, 0.4)
	var core := PackedVector2Array()
	for step in 10:
		core.append(Vector2.from_angle(TAU * float(step) / 10.0) * 9.0)
	_core_poly.polygon = core
	visual.add_child(_core_poly)
	for sx in [-6.0, 6.0]:
		var eye := Polygon2D.new()
		eye.color = Color.BLACK
		eye.polygon = PackedVector2Array([Vector2(sx - 2.0, -8.0), Vector2(sx + 2.0, -8.0), Vector2(sx + 2.0, -3.0), Vector2(sx - 2.0, -3.0)])
		visual.add_child(eye)
