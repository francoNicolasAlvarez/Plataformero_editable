class_name PatrolDrone
extends TrainingDummy
## Dron bombardero (2026-12-01, mundo 7). Flota a altura fija patrullando
## `patrol_distance` px a cada lado. Si el jugador está debajo (a menos de
## `trigger_x` px en horizontal y a la vista) se detiene, su luz roja parpadea
## `telegraph_time` s y suelta una bomba que cae en vertical; la bomba estalla
## al tocar el suelo o al jugador. No cae ni choca con el mundo: solo daña por
## contacto o con la bomba. Se derriba con rocas lanzadas (zona 6).

const PROJECTILE_SCENE := preload("res://scenes/enemies/enemy_projectile.tscn")

@export_range(0.0, 600.0, 10.0) var patrol_distance: float = 180.0
@export_range(10.0, 300.0, 5.0) var patrol_speed: float = 80.0
@export_range(40.0, 300.0, 5.0) var trigger_x: float = 110.0
@export_range(1.0, 8.0, 0.1) var bomb_interval: float = 3.2
@export_range(0.4, 1.5, 0.05) var telegraph_time: float = 0.8

var _origin_x: float = 0.0
var _direction: int = 1
var _cooldown: float = 1.6
var _hold: bool = false
var _light: Polygon2D
var _rotor: Node2D
var _time: float = 0.0


func is_flying() -> bool:
	return true


func _ready() -> void:
	super._ready()
	_origin_x = position.x
	_build_visual()


func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	if not _hold:
		position.x += float(_direction) * patrol_speed * delta
		if absf(position.x - _origin_x) >= patrol_distance:
			_direction = -1 if position.x > _origin_x else 1
	_check_contact_damage()


func _process(delta: float) -> void:
	super._process(delta)
	if _is_dead:
		return
	_time += delta
	if _rotor != null:
		_rotor.scale.x = 0.4 + 0.6 * absf(sin(_time * 40.0))
	var target := EnemySenses.player(self)
	if target == null or not EnemySenses.on_screen(self):
		_release()
		return
	var offset := target.global_position - global_position
	if absf(offset.x) > trigger_x or offset.y < 40.0 or offset.y > 620.0:
		_release()
		_cooldown = maxf(_cooldown, telegraph_time + 0.1)
		return
	_cooldown -= delta
	if _cooldown <= telegraph_time:
		_hold = true
		if _light != null:
			_light.color = Color(1.0, 0.2, 0.2) if sin(_time * 30.0) > 0.0 else Color(0.35, 0.05, 0.05)
	if _cooldown <= 0.0:
		_drop_bomb()
		_cooldown = bomb_interval
		_release()


func _release() -> void:
	_hold = false
	if _light != null:
		_light.color = Color(0.35, 0.95, 0.8)


func is_telegraphing() -> bool:
	return _hold


func _reset_state() -> void:
	_release()
	_direction = 1
	_cooldown = 1.6


func _drop_bomb() -> void:
	var bomb := PROJECTILE_SCENE.instantiate()
	var parent := get_parent()
	while parent != null and parent.is_in_group("moving_platforms"):
		parent = parent.get_parent()
	(parent if parent != null else get_parent()).add_child(bomb)
	bomb.global_position = global_position + Vector2(0.0, 22.0)
	bomb.direction = 0.0
	bomb.speed = 0.0
	bomb.velocity = Vector2(0.0, 260.0)
	bomb.lifetime = 2.6
	bomb.use_sentry_style()
	Sfx.play("bomb", -14.0)


func _build_visual() -> void:
	for child in visual.get_children():
		child.queue_free()
	visual.scale = Vector2.ONE
	visual.position = Vector2.ZERO
	_visual_base_y = 0.0
	var body := Polygon2D.new()
	body.color = Color("#8da2c0")
	var points := PackedVector2Array()
	for step in 16:
		var angle := TAU * float(step) / 16.0
		points.append(Vector2(cos(angle) * 22.0, sin(angle) * 13.0))
	body.polygon = points
	visual.add_child(body)
	var outline := Line2D.new()
	outline.points = points
	outline.closed = true
	outline.width = 2.5
	outline.default_color = Color.BLACK
	body.add_child(outline)
	_light = Polygon2D.new()
	_light.color = Color(0.35, 0.95, 0.8)
	var lamp := PackedVector2Array()
	for step in 10:
		lamp.append(Vector2.from_angle(TAU * float(step) / 10.0) * 5.0)
	_light.polygon = lamp
	_light.position = Vector2(0.0, 6.0)
	visual.add_child(_light)
	_rotor = Node2D.new()
	_rotor.position = Vector2(0.0, -16.0)
	visual.add_child(_rotor)
	var blade := Polygon2D.new()
	blade.color = Color("#2b3140")
	blade.polygon = PackedVector2Array([Vector2(-26, -2), Vector2(26, -2), Vector2(26, 2), Vector2(-26, 2)])
	_rotor.add_child(blade)
	var mast := Polygon2D.new()
	mast.color = Color("#2b3140")
	mast.polygon = PackedVector2Array([Vector2(-2, -16), Vector2(2, -16), Vector2(2, 0), Vector2(-2, 0)])
	_rotor.add_child(mast)
