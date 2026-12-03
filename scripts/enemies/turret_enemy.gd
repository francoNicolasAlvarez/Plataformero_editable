class_name TurretEnemy
extends TrainingDummy
## Torreta láser (2026-12-01, mundo 7). Fija en el suelo o en una plataforma.
## Cuando el jugador está a la vista y a tiro, el cañón lo sigue (aviso) y una
## línea roja muestra la dirección; en los últimos 0,3 s el cañón se BLOQUEA
## (la línea parpadea) y dispara hacia ese punto: se esquiva moviéndose. No se
## mueve; se derriba como el resto (rocas lanzadas, zona 6).
## 2026-12-03: dispara el doble de seguido (1,5 s) y sus disparos atraviesan la
## plataforma sobre la que está.

const PROJECTILE_SCENE := preload("res://scenes/enemies/enemy_projectile.tscn")
const LOCK_TIME := 0.3

@export_range(100.0, 1200.0, 10.0) var shoot_range: float = 760.0
@export_range(0.8, 8.0, 0.1) var shoot_interval: float = 1.5
@export_range(0.4, 2.0, 0.05) var telegraph_time: float = 0.9
@export_range(100.0, 700.0, 10.0) var projectile_speed: float = 300.0

var _cooldown: float = 1.2
var _aim: Vector2 = Vector2.RIGHT
var _barrel: Node2D
var _sight: Line2D
var _telegraphing: bool = false
var _time: float = 0.0


func _ready() -> void:
	super._ready()
	_build_visual()


func _physics_process(_delta: float) -> void:
	if _is_dead:
		return
	_check_contact_damage()


func _process(delta: float) -> void:
	super._process(delta)
	if _is_dead:
		return
	_time += delta
	var target := EnemySenses.player(self)
	if target == null:
		return
	var muzzle := global_position + Vector2(0.0, -24.0)
	var offset := target.global_position - muzzle
	if not EnemySenses.can_engage(self, offset, shoot_range, 520.0):
		_end_telegraph()
		_cooldown = maxf(_cooldown, telegraph_time + 0.2)
		return
	_cooldown -= delta
	if _cooldown > telegraph_time:
		_aim_at(offset.normalized(), 6.0 * delta)
		return
	if _cooldown > LOCK_TIME:
		_telegraphing = true
		_aim_at(offset.normalized(), 9.0 * delta)
		_show_sight(1.0)
		return
	if _cooldown > 0.0:
		# Bloqueado: el cañón no se mueve y la línea parpadea.
		_telegraphing = true
		_show_sight(0.4 + 0.6 * absf(sin(_time * 40.0)))
		return
	_end_telegraph()
	_fire()
	_cooldown = shoot_interval


func _aim_at(direction: Vector2, weight: float) -> void:
	if direction == Vector2.ZERO:
		return
	_aim = _aim.lerp(direction, clampf(weight, 0.0, 1.0)).normalized()
	if _barrel != null:
		_barrel.rotation = _aim.angle()


func _show_sight(alpha: float) -> void:
	if _sight == null:
		return
	_sight.visible = true
	_sight.default_color = Color(1.0, 0.25, 0.25, 0.75 * alpha)
	_sight.points = PackedVector2Array([Vector2(22.0, 0.0), Vector2(22.0 + 520.0, 0.0)])


func _end_telegraph() -> void:
	if _sight != null:
		_sight.visible = false
	_telegraphing = false


func is_telegraphing() -> bool:
	return _telegraphing


func _reset_state() -> void:
	_end_telegraph()
	_cooldown = 1.2


func _fire() -> void:
	var projectile := PROJECTILE_SCENE.instantiate()
	var parent := get_parent()
	while parent != null and parent.is_in_group("moving_platforms"):
		parent = parent.get_parent()
	(parent if parent != null else get_parent()).add_child(projectile)
	projectile.global_position = global_position + Vector2(0.0, -24.0) + _aim * 30.0
	projectile.direction = 1.0 if _aim.x >= 0.0 else -1.0
	projectile.speed = projectile_speed
	projectile.velocity = _aim * projectile_speed
	projectile.rotation = _aim.angle()
	projectile.use_sentry_style()
	projectile.ignored_body = support_body()
	Sfx.play("sentry", -12.0)


## Cuerpo sólido sobre el que se apoya la torreta (null si no hay).
func support_body() -> Node:
	var query := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0.0, 48.0 * _gravity_sign), 1)
	query.exclude = [get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	return null if hit.is_empty() else hit["collider"] as Node


func _build_visual() -> void:
	for child in visual.get_children():
		child.queue_free()
	var base := Polygon2D.new()
	base.color = Color("#4a5568")
	base.polygon = PackedVector2Array([Vector2(-22, 24), Vector2(-14, 4), Vector2(14, 4), Vector2(22, 24)])
	visual.add_child(base)
	var dome := Polygon2D.new()
	dome.color = Color("#7a8aa6")
	var points := PackedVector2Array()
	for step in 13:
		var angle := PI + PI * float(step) / 12.0
		points.append(Vector2(cos(angle), sin(angle)) * 17.0 + Vector2(0.0, 4.0))
	dome.polygon = points
	visual.add_child(dome)
	for shape in [base, dome]:
		var outline := Line2D.new()
		outline.points = (shape as Polygon2D).polygon
		outline.closed = true
		outline.width = 2.5
		outline.default_color = Color.BLACK
		shape.add_child(outline)
	_barrel = Node2D.new()
	_barrel.name = "Barrel"
	_barrel.position = Vector2(0.0, -6.0)
	visual.add_child(_barrel)
	var tube := Polygon2D.new()
	tube.color = Color("#2b3140")
	tube.polygon = PackedVector2Array([Vector2(0, -5), Vector2(26, -4), Vector2(26, 4), Vector2(0, 5)])
	_barrel.add_child(tube)
	var tip := Polygon2D.new()
	tip.color = Color("#ff5d4a")
	tip.polygon = PackedVector2Array([Vector2(22, -3), Vector2(27, -3), Vector2(27, 3), Vector2(22, 3)])
	_barrel.add_child(tip)
	_sight = Line2D.new()
	_sight.name = "Sight"
	_sight.width = 2.0
	_sight.visible = false
	_sight.z_index = 3
	_barrel.add_child(_sight)
