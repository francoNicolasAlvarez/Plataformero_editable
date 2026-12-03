class_name MagmaSpitter
extends TrainingDummy
## Escupelava (2026-12-03, mundo 8). Fijo. Se hincha `telegraph_time` s y lanza
## una bola de magma en arco hacia donde está el jugador.

const PROJECTILE_SCENE := preload("res://scenes/enemies/enemy_projectile.tscn")
const FLIGHT_TIME := 0.95
const BALL_GRAVITY := 900.0

@export_range(200.0, 900.0, 10.0) var spit_range: float = 620.0
@export_range(1.0, 8.0, 0.1) var spit_interval: float = 2.6
@export_range(0.4, 1.5, 0.05) var telegraph_time: float = 0.8

var _cooldown: float = 1.3


func _ready() -> void:
	super._ready()
	_build_visual()


func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	velocity = Vector2(0.0, 0.0 if is_on_floor() else velocity.y + 1500.0 * delta)
	move_and_slide()
	_check_contact_damage()


func _process(delta: float) -> void:
	super._process(delta)
	if _is_dead:
		return
	var target := EnemySenses.player(self)
	if target == null or not EnemySenses.can_engage(self, target.global_position - global_position, spit_range, 420.0):
		_cooldown = maxf(_cooldown, telegraph_time)
		visual.scale = Vector2.ONE
		return
	_cooldown -= delta
	var swell := clampf(1.0 - _cooldown / telegraph_time, 0.0, 1.0)
	visual.scale = Vector2(1.0 + 0.35 * swell, 1.0 + 0.15 * swell)
	if _cooldown <= 0.0:
		spit(target.global_position)
		_cooldown = spit_interval


func is_telegraphing() -> bool:
	return not _is_dead and _cooldown <= telegraph_time


func spit(at: Vector2) -> EnemyProjectile:
	var ball := PROJECTILE_SCENE.instantiate() as EnemyProjectile
	ball.lifetime = 3.0
	get_parent().add_child(ball)
	ball.global_position = global_position + Vector2(0.0, -30.0)
	var offset := at - ball.global_position
	ball.direction = 1.0 if offset.x >= 0.0 else -1.0
	ball.fall_gravity = BALL_GRAVITY
	ball.velocity = Vector2(
		clampf(offset.x / FLIGHT_TIME, -520.0, 520.0),
		offset.y / FLIGHT_TIME - 0.5 * BALL_GRAVITY * FLIGHT_TIME)
	ball.use_sentry_style()
	if EnemySenses.on_screen(self):
		Sfx.play("bomb", -16.0)
	return ball


func _reset_state() -> void:
	_cooldown = 1.3
	visual.scale = Vector2.ONE


func _build_visual() -> void:
	for child in visual.get_children():
		child.queue_free()
	EnemyArt.part(visual, PackedVector2Array([Vector2(-22, 20), Vector2(-17, 0), Vector2(-8, -12), Vector2(8, -12), Vector2(17, 0), Vector2(22, 20)]), Color("#5e2a1e"))
	EnemyArt.part(visual, PackedVector2Array([Vector2(-9, -12), Vector2(-6, -22), Vector2(6, -22), Vector2(9, -12)]), Color("#3a1a14"))
	EnemyArt.part(visual, EnemyArt.circle(Vector2(0, -21), 5.0), Color("#ffb02a"))
	for sx in [-8.0, 8.0]:
		EnemyArt.part(visual, EnemyArt.circle(Vector2(sx, -2), 3.5), Color("#ffe27a"))
	EnemyArt.part(visual, PackedVector2Array([Vector2(-11, 8), Vector2(11, 8), Vector2(7, 13), Vector2(-7, 13)]), Color("#ff6a1a"))
