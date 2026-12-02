class_name SinkingPlatform
extends Hazard
## Plataforma que se hunde (2026-12-02, mundo 8). Sólida hasta que el jugador se
## posa encima: tiembla `sink_delay` s (aviso), se hunde a `sink_speed` px/s
## hasta `max_depth`, desaparece y vuelve a subir `return_delay` s después. Se
## apoya sobre un foso (el fondo mata). Es un `Hazard` solo para reiniciarse al
## morir el jugador (`reset()`); no hace daño. El nodo está en el centro.

@export var platform_size: Vector2 = Vector2(150.0, 24.0)
@export_range(0.4, 2.0, 0.05) var sink_delay: float = 0.5
@export_range(60.0, 600.0, 10.0) var sink_speed: float = 220.0
@export_range(80.0, 600.0, 10.0) var max_depth: float = 300.0
@export_range(0.5, 8.0, 0.1) var return_delay: float = 2.5

enum Phase { SOLID, SHAKE, SINK, GONE, RISE }

var body: AnimatableBody2D
var phase: int = Phase.SOLID

var _shape: CollisionShape2D
var _sensor: Area2D
var _visual: Node2D
var _timer: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	super._ready()
	auto_cycle = false
	add_to_group("sinking_platforms")
	_build()


func _build() -> void:
	body = AnimatableBody2D.new()
	body.name = "Body"
	body.collision_layer = 1
	body.collision_mask = 0
	body.sync_to_physics = true
	add_child(body)
	_shape = CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = platform_size
	_shape.shape = rectangle
	body.add_child(_shape)
	_sensor = Area2D.new()
	_sensor.collision_layer = 0
	_sensor.collision_mask = 2
	var sensor_shape := CollisionShape2D.new()
	var sensor_rectangle := RectangleShape2D.new()
	sensor_rectangle.size = Vector2(platform_size.x, 14.0)
	sensor_shape.shape = sensor_rectangle
	sensor_shape.position = Vector2(0.0, -platform_size.y * 0.5 - 6.0)
	_sensor.add_child(sensor_shape)
	body.add_child(_sensor)
	_visual = Node2D.new()
	_visual.name = "Visual"
	body.add_child(_visual)
	var half := platform_size * 0.5
	var slab := Polygon2D.new()
	slab.color = Color("#4a3430")
	slab.polygon = PackedVector2Array([Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x - 8.0, half.y), Vector2(-half.x + 8.0, half.y)])
	_visual.add_child(slab)
	var crack := Line2D.new()
	crack.points = PackedVector2Array([Vector2(-half.x * 0.6, -half.y + 4.0), Vector2(-half.x * 0.1, 2.0), Vector2(half.x * 0.4, -3.0), Vector2(half.x * 0.7, half.y - 3.0)])
	crack.width = 2.5
	crack.default_color = Color(1.0, 0.5, 0.15, 0.9)
	_visual.add_child(crack)
	var outline := Line2D.new()
	outline.points = slab.polygon
	outline.closed = true
	outline.width = 3.0
	outline.default_color = Color.BLACK
	_visual.add_child(outline)


func _physics_process(delta: float) -> void:
	if body == null:
		return
	_time += delta
	match phase:
		Phase.SOLID:
			if _player_on_top():
				phase = Phase.SHAKE
				_timer = sink_delay
		Phase.SHAKE:
			_timer -= delta
			body.position.x = sin(_time * 70.0) * 2.5
			_visual.modulate = Color(1.0, 0.7 + 0.3 * absf(sin(_time * 25.0)), 0.6)
			if _timer <= 0.0:
				phase = Phase.SINK
				body.position.x = 0.0
		Phase.SINK:
			body.position.y += sink_speed * delta
			if body.position.y >= max_depth:
				phase = Phase.GONE
				_timer = return_delay
				_set_present(false)
		Phase.GONE:
			_timer -= delta
			if _timer <= 0.0:
				phase = Phase.RISE
				_set_present(true)
		Phase.RISE:
			body.position.y = maxf(0.0, body.position.y - 420.0 * delta)
			if body.position.y <= 0.0:
				phase = Phase.SOLID
				_visual.modulate = Color.WHITE


func _player_on_top() -> bool:
	for other in _sensor.get_overlapping_bodies():
		if other is Player and (other as Player).is_on_floor():
			return true
	return false


func _set_present(present: bool) -> void:
	_shape.set_deferred("disabled", not present)
	_visual.visible = present
	if present:
		_visual.modulate = Color.WHITE


func is_solid() -> bool:
	return phase == Phase.SOLID or phase == Phase.SHAKE


func _on_reset() -> void:
	if body == null:
		return
	phase = Phase.SOLID
	_timer = 0.0
	body.position = Vector2.ZERO
	_set_present(true)
