class_name TeslaEnemy
extends TrainingDummy
## Bobina Tesla (2026-12-03, mundo 7). Fija. Cuando el jugador está cerca carga
## `telegraph_time` s (el círculo de alcance se ilumina y parpadea) y suelta un
## anillo eléctrico de `blast_radius` px: hay que salir del círculo.

@export_range(60.0, 300.0, 5.0) var blast_radius: float = 140.0
@export_range(1.0, 8.0, 0.1) var blast_interval: float = 2.8
@export_range(0.4, 1.5, 0.05) var telegraph_time: float = 0.9
const BLAST_TIME := 0.3

var _cooldown: float = 1.4
var _blast_left: float = 0.0
var _time: float = 0.0
var _range_ring: Line2D
var _arc: Line2D


func _ready() -> void:
	super._ready()
	_build_visual()


func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	velocity = Vector2(0.0, 0.0 if is_on_floor() else velocity.y + 1500.0 * delta)
	move_and_slide()
	_check_contact_damage()
	if _blast_left <= 0.0:
		return
	_blast_left -= delta
	var target := EnemySenses.player(self) as Player
	if target != null and not target.health.is_dead and target.global_position.distance_to(core_position()) <= blast_radius:
		target.take_damage(_damage_against(target), self)


func core_position() -> Vector2:
	return global_position + Vector2(0.0, -24.0)


func _process(delta: float) -> void:
	super._process(delta)
	if _is_dead:
		_range_ring.visible = false
		_arc.visible = false
		return
	_time += delta
	var target := EnemySenses.player(self)
	var engaged := target != null and EnemySenses.can_engage(self, target.global_position - core_position(), blast_radius + 260.0, 360.0)
	_arc.visible = _blast_left > 0.0
	if _arc.visible:
		var points := PackedVector2Array()
		for step in 36:
			var radius := blast_radius * (1.0 if step % 2 == 0 else 0.82 + 0.1 * sin(_time * 60.0 + step))
			points.append(Vector2(0.0, -24.0) + Vector2.from_angle(TAU * float(step) / 36.0) * radius)
		_arc.points = points
	if not engaged:
		_cooldown = maxf(_cooldown, telegraph_time)
		_range_ring.visible = false
		return
	_cooldown -= delta
	_range_ring.visible = is_telegraphing()
	_range_ring.default_color = Color(0.5, 0.9, 1.0, 0.35 + 0.6 * absf(sin(_time * 18.0)))
	if _cooldown <= 0.0:
		_blast_left = BLAST_TIME
		_cooldown = blast_interval
		Sfx.play("sentry", -14.0)


func is_telegraphing() -> bool:
	return not _is_dead and _cooldown <= telegraph_time and _blast_left <= 0.0


func is_blasting() -> bool:
	return _blast_left > 0.0


func _reset_state() -> void:
	_cooldown = 1.4
	_blast_left = 0.0


func _build_visual() -> void:
	for child in visual.get_children():
		child.queue_free()
	EnemyArt.part(visual, PackedVector2Array([Vector2(-18, 20), Vector2(-10, 6), Vector2(10, 6), Vector2(18, 20)]), Color("#4a5568"))
	EnemyArt.part(visual, PackedVector2Array([Vector2(-5, 6), Vector2(-4, -18), Vector2(4, -18), Vector2(5, 6)]), Color("#8aa0c0"))
	for y in [-14.0, -7.0, 0.0]:
		EnemyArt.part(visual, PackedVector2Array([Vector2(-11, y), Vector2(11, y), Vector2(11, y + 3.5), Vector2(-11, y + 3.5)]), Color("#d98a3a"))
	EnemyArt.part(visual, EnemyArt.circle(Vector2(0, -24), 9.0), Color("#7ae0ff"))
	_range_ring = Line2D.new()
	_range_ring.closed = true
	_range_ring.width = 3.0
	_range_ring.points = EnemyArt.circle(Vector2(0, -24), blast_radius, 40)
	_range_ring.visible = false
	add_child(_range_ring)
	_arc = Line2D.new()
	_arc.closed = true
	_arc.width = 4.0
	_arc.default_color = Color(0.75, 0.97, 1.0)
	_arc.visible = false
	add_child(_arc)
