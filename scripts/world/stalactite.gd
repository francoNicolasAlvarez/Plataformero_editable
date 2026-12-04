@tool
class_name Stalactite
extends Hazard
## Estalactita (2026-12-04, gruta y derrumbe): cuelga del techo siempre a la
## vista. Cuando el jugador se acerca al espacio que tiene debajo tiembla
## `warning_time`, cae y se rompe en pedazos que golpean alrededor del punto de
## impacto. Vuelve a formarse tras `cooldown_time`. El nodo está en la base
## (donde se pega al techo); `reset()` la repone.

@export var color: Color = Color("#4a4470")
@export_range(20.0, 120.0, 1.0) var length: float = 62.0
## Distancia horizontal a la que se desprende.
@export_range(40.0, 600.0, 10.0) var trigger_half_width: float = 360.0
@export_range(30.0, 250.0, 5.0) var shard_radius: float = 90.0
@export var damage: int = 15

const FALL_ACCELERATION := 2600.0
const FALL_START_SPEED := 700.0
const SHARD_COUNT := 7

var _spike: Node2D
var _shards: Array[Node2D] = []
var _shard_velocities: Array[Vector2] = []
var _velocity: float = 0.0
var _floor_y: float = 900.0
var _fallen: bool = false
var _shard_time: float = 0.0
var _impact_point: Vector2 = Vector2.ZERO
var _time: float = 0.0


func _init() -> void:
	auto_cycle = false
	warning_time = 0.4
	active_time = 1.6
	cooldown_time = 4.0


func _ready() -> void:
	_build()
	if Engine.is_editor_hint():
		set_physics_process(false)
		return
	super._ready()
	add_to_group("stalactites")


func _build() -> void:
	_spike = Node2D.new()
	_spike.name = "Spike"
	add_child(_spike)
	var points := PackedVector2Array([
		Vector2(-17, 0), Vector2(17, 0), Vector2(8, length * 0.45), Vector2(2, length), Vector2(-7, length * 0.55),
	])
	var body := Polygon2D.new()
	body.polygon = points
	body.color = color
	_spike.add_child(body)
	var shine := Polygon2D.new()
	shine.polygon = PackedVector2Array([Vector2(-12, 2), Vector2(-3, 2), Vector2(0, length * 0.8), Vector2(-6, length * 0.5)])
	shine.color = color.lightened(0.28)
	_spike.add_child(shine)
	var edge := Line2D.new()
	edge.points = points
	edge.closed = true
	edge.width = 2.5
	edge.default_color = Color(0.02, 0.02, 0.05)
	_spike.add_child(edge)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if Engine.is_editor_hint():
		return
	if state == State.IDLE:
		var player := EnemySenses.player(self) as Player
		if player != null and not player.health.is_dead \
				and absf(player.global_position.x - global_position.x) <= trigger_half_width \
				and player.global_position.y > global_position.y:
			trigger()
	elif state == State.WARNING:
		_time += delta
		_spike.position.x = sin(_time * 70.0) * 2.5
	if not _shards.is_empty():
		_move_shards(delta)


func _on_active_tick(delta: float) -> void:
	if _fallen:
		return
	_velocity += FALL_ACCELERATION * delta
	_spike.position.y += _velocity * delta
	var tip := global_position + Vector2(0.0, _spike.position.y + length)
	var player := EnemySenses.player(self) as Player
	if player != null and not player.health.is_dead:
		var offset := player.global_position - tip
		if absf(offset.x) < 24.0 and offset.y > -length and offset.y < 24.0:
			player.take_damage(damage, self)
			_shatter(tip)
			return
	if tip.y >= _floor_y:
		_shatter(Vector2(tip.x, _floor_y))


func _shatter(at: Vector2) -> void:
	_fallen = true
	_impact_point = at
	_spike.visible = false
	var player := EnemySenses.player(self) as Player
	if player != null and not player.health.is_dead and player.global_position.distance_to(at) <= shard_radius:
		player.take_damage(damage, self)
	Sfx.play("bomb", -18.0)
	for index in SHARD_COUNT:
		var shard := Node2D.new()
		shard.name = "Shard%d" % index
		shard.top_level = true
		var piece := Polygon2D.new()
		piece.polygon = PackedVector2Array([Vector2(-8, 4), Vector2(0, -9), Vector2(7, 5)])
		piece.color = color.lightened(0.18)
		shard.add_child(piece)
		var edge := Line2D.new()
		edge.points = piece.polygon
		edge.closed = true
		edge.width = 2.0
		edge.default_color = Color(0.02, 0.02, 0.05)
		shard.add_child(edge)
		add_child(shard)
		shard.global_position = at + Vector2(0.0, -8.0)
		_shards.append(shard)
		var angle := lerpf(-PI * 0.95, -PI * 0.05, float(index) / float(SHARD_COUNT - 1))
		_shard_velocities.append(Vector2.from_angle(angle) * (260.0 + 40.0 * float(index % 3)))
	_shard_time = 0.0


func _move_shards(delta: float) -> void:
	_shard_time += delta
	var player := EnemySenses.player(self) as Player
	for index in _shards.size():
		_shard_velocities[index].y += 1200.0 * delta
		_shards[index].global_position += _shard_velocities[index] * delta
		_shards[index].rotation += delta * 9.0
		if _shard_time < 0.3 and player != null and not player.health.is_dead \
				and _shards[index].global_position.distance_to(player.global_position) < 22.0:
			player.take_damage(damage, self)
	if _shard_time >= 0.55:
		_clear_shards()


func _clear_shards() -> void:
	for shard in _shards:
		shard.queue_free()
	_shards.clear()
	_shard_velocities.clear()


func _on_state_entered(new_state: int) -> void:
	match new_state:
		State.ACTIVE:
			_spike.position = Vector2.ZERO
			_velocity = FALL_START_SPEED
			_fallen = false
			var from := global_position + Vector2(0.0, length + 4.0)
			var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, 900.0), 1)
			var hit := get_world_2d().direct_space_state.intersect_ray(query)
			_floor_y = float(hit["position"].y) if not hit.is_empty() else from.y + 900.0
		State.IDLE:
			_restore()


func _restore() -> void:
	_clear_shards()
	_spike.position = Vector2.ZERO
	_spike.visible = true
	_spike.modulate.a = 1.0
	_fallen = false


func _on_reset() -> void:
	_restore()


## Cierto mientras está colgada y entera.
func is_hanging() -> bool:
	return state == State.IDLE or state == State.WARNING
