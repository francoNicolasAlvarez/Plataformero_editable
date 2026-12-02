class_name LinkedPortal
extends Area2D
## Portal enlazado (2026-12-01, mundo 7). Dos portales con el mismo `link_id`
## forman una pareja: al entrar en uno el jugador sale por el otro (conserva
## su velocidad) y ambos se bloquean 0,6 s para no rebotar. `exit_offset` es
## dónde aparece respecto a la pareja. Se dibujan con un anillo giratorio.
## No son el portal de salida del nivel (ese es `ExitPortal`).

const COOLDOWN := 0.6

@export var link_id: String = "A"
@export var exit_offset: Vector2 = Vector2(0.0, 0.0)
@export var ring_color: Color = Color(0.35, 0.85, 1.0, 1.0)

var _cooldown: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	add_to_group("linked_portals")
	collision_layer = 0
	collision_mask = 2
	var shape := CollisionShape2D.new()
	shape.name = "PortalShape"
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(46.0, 84.0)
	shape.shape = rectangle
	add_child(shape)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	# Si el jugador sigue dentro cuando termina el bloqueo no se vuelve a usar
	# hasta que salga (evita rebotes entre la pareja).


func _process(delta: float) -> void:
	_time += delta
	if EnemySenses.on_screen(self, 100.0):
		queue_redraw()


func partner() -> LinkedPortal:
	for node in get_tree().get_nodes_in_group("linked_portals"):
		if node != self and node is LinkedPortal and (node as LinkedPortal).link_id == link_id and get_parent() == node.get_parent():
			return node as LinkedPortal
	return null


func _on_body_entered(body: Node2D) -> void:
	if not (body is Player) or _cooldown > 0.0:
		return
	var player := body as Player
	if player.health.is_dead:
		return
	var other := partner()
	if other == null:
		return
	_cooldown = COOLDOWN
	other._cooldown = COOLDOWN
	var from_position := global_position
	player.global_position = other.global_position + other.exit_offset
	var camera := get_tree().get_first_node_in_group("camera") as HorizontalCamera
	if camera != null:
		camera.snap_to_target()
	Fx.make_burst(get_parent(), from_position, ring_color)
	Fx.make_burst(get_parent(), player.global_position, ring_color)
	Sfx.play("portal", -8.0)


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_time * 5.0)
	draw_rect(Rect2(Vector2(-23.0, -42.0), Vector2(46.0, 84.0)), Color(ring_color.r, ring_color.g, ring_color.b, 0.16 + 0.1 * pulse), true)
	for index in 3:
		var radius := 36.0 - 8.0 * float(index)
		var start := _time * (2.0 + float(index)) * (1.0 if index % 2 == 0 else -1.0)
		draw_arc(Vector2.ZERO, radius, start, start + PI * 1.4, 18, Color(ring_color.r, ring_color.g, ring_color.b, 0.9 - 0.2 * float(index)), 3.0)
	draw_arc(Vector2.ZERO, 40.0, 0.0, TAU, 28, Color.BLACK, 2.0)
