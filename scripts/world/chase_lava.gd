class_name ChaseLava
extends Hazard
## Muro de lava que persigue al jugador (2026-12-02, mundo 8, persecución). Un
## frente que avanza a la derecha a `speed` px/s tras `start_delay` s; quien
## quede detrás del frente muere. Al reaparecer arranca `lead` px detrás del
## último control activado (o del inicio). El nodo se coloca en el frente. Se
## dibuja como una pared de lava con llamas. Va muy por debajo del
## jugador (532 px/s): las esperas de las trampas son lo que lo acerca.

@export_range(80.0, 520.0, 10.0) var speed: float = 220.0
@export_range(0.0, 20.0, 0.5) var start_delay: float = 5.0
@export_range(300.0, 4000.0, 50.0) var lead: float = 1500.0
@export var end_x: float = 100000.0

var front_x: float = 0.0

var _wait: float = 0.0
var _time: float = 0.0
var _start_front: float = 0.0


func _ready() -> void:
	super._ready()
	auto_cycle = false
	add_to_group("chase_lavas")
	z_index = 3
	_start_front = global_position.x
	front_x = _start_front
	_wait = start_delay


func _physics_process(delta: float) -> void:
	_time += delta
	var player := EnemySenses.player(self) as Player  # caché común (2026-12-02)
	if _wait > 0.0:
		_wait -= delta
	else:
		front_x = minf(front_x + speed * delta, end_x)
	global_position.x = front_x
	if player != null and not player.health.is_dead and not player.goal_reached and player.global_position.x - 16.0 < front_x:
		player.take_damage(9999, self)
	queue_redraw()


func _on_reset() -> void:
	var anchor := _start_front + lead
	for checkpoint in get_tree().get_nodes_in_group("checkpoints"):
		if checkpoint is Checkpoint and (checkpoint as Checkpoint).is_active:
			anchor = maxf(anchor, (checkpoint as Node2D).global_position.x)
	front_x = anchor - lead
	global_position.x = front_x
	_wait = minf(start_delay, 3.0)


func _draw() -> void:
	var height := 1400.0
	var wall := PackedVector2Array([Vector2(-1500.0, -700.0), Vector2(0.0, -700.0), Vector2(0.0, 700.0), Vector2(-1500.0, 700.0)])
	draw_colored_polygon(wall, Color(0.55, 0.12, 0.05, 0.92))
	for band in 14:
		var y := -700.0 + float(band) * height / 14.0
		var wobble := sin(_time * 3.0 + float(band) * 1.3) * 18.0
		var tongue := PackedVector2Array([Vector2(-60.0, y), Vector2(40.0 + wobble, y + 50.0), Vector2(-60.0, y + 100.0)])
		draw_colored_polygon(tongue, Color(1.0, 0.5 + 0.2 * sin(_time * 4.0 + float(band)), 0.1, 0.95))
	draw_rect(Rect2(-14.0, -700.0, 14.0, height), Color(1.0, 0.85, 0.3, 0.95), true)
