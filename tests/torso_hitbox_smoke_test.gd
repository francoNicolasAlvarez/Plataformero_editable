extends SceneTree
## Zona de daño con forma de torso (2026-12-02): a los enemigos no voladores se les
## puede pisar la cabeza sin daño y el contacto lateral sigue quitando un golpe.
## Los voladores no cambian.
## Ejecutar con:
## godot --headless --path . --script res://tests/torso_hitbox_smoke_test.gd

const GROUNDED := ["walker_enemy", "training_dummy", "ranged_enemy", "spread_enemy", "spearman_enemy", "slug_enemy", "brute_enemy", "blast_jumper_enemy", "turret_enemy", "fire_elemental"]
const FLYING := ["flying_enemy", "patrol_drone", "orb_enemy"]

var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for kind in GROUNDED:
		await _test_grounded(kind)
	for kind in FLYING:
		var world := _make_world()
		var enemy := _spawn(world, kind, Vector2(0.0, 300.0))
		await _wait(2)
		_check(enemy.is_flying() and not (enemy.damage_shape.shape is ConvexPolygonShape2D), "%s: volador, zona de daño sin cambios" % kind)
		world.queue_free()
		await _wait(2)
	print("")
	print("Comprobaciones: %d | Fallos: %d" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _make_world() -> Node2D:
	var world := Node2D.new()
	root.add_child(world)
	var floor_body := StaticBody2D.new()
	floor_body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(3000.0, 60.0)
	shape.shape = rectangle
	floor_body.position = Vector2(0.0, 670.0)
	floor_body.add_child(shape)
	world.add_child(floor_body)
	return world


func _spawn(world: Node2D, kind: String, at: Vector2) -> TrainingDummy:
	var enemy := (load("res://scenes/enemies/%s.tscn" % kind) as PackedScene).instantiate() as TrainingDummy
	enemy.position = at
	world.add_child(enemy)
	return enemy


## Deja al enemigo quieto y sin atacar: solo cuenta el contacto.
func _calm(enemy: TrainingDummy) -> void:
	for property in ["patrol_speed", "hop_speed", "hop_velocity", "shoot_range", "detect_range"]:
		if property in enemy:
			enemy.set(property, 0.0)
	if "rest_time" in enemy:
		enemy.set("_rest", 999.0)
	if enemy is SlugEnemy or enemy is BlastJumperEnemy or enemy is BruteEnemy:
		for property in ["jump_interval", "attack_interval", "throw_interval", "jump_cooldown"]:
			if property in enemy:
				enemy.set(property, 999.0)
		for property in ["_cooldown", "_timer", "_jump_timer", "_cooldown_left"]:
			if property in enemy:
				enemy.set(property, 999.0)


func _test_grounded(kind: String) -> void:
	var world := _make_world()
	var enemy := _spawn(world, kind, Vector2(0.0, 600.0))
	_calm(enemy)
	await _wait(40)
	var torso := enemy.torso_rect()
	var body_top := enemy.global_position.y + enemy._body_top()
	_check(not enemy.is_flying() and torso.size != Vector2.ZERO and torso.position.y >= body_top + 9.0, "%s: la zona de daño es un torso que no llega a la cabeza" % kind)

	var player := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	player.position = enemy.position + Vector2(0.0, enemy.head_top() - 24.0 - 4.0)
	world.add_child(player)
	await _wait(25)
	var standing := player.is_on_floor() and player.global_position.y < enemy.global_position.y - 20.0
	_check(standing and player.health.current_health == player.health.max_health, "%s: el jugador se para en la cabeza sin daño (golpes %d, apoyado %s)" % [kind, player.health.max_health - player.health.current_health, str(standing)])

	player.global_position = enemy.global_position + Vector2(-(torso.size.x * 0.5 + 12.0), -2.0)
	player.velocity = Vector2.ZERO
	await _wait(12)
	_check(player.health.current_health < player.health.max_health, "%s: el contacto lateral con el torso sigue dañando" % kind)
	world.queue_free()
	await _wait(3)


func _wait(frames: int) -> void:
	for _i in frames:
		await physics_frame


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		print("[OK]    ", message)
	else:
		_failures += 1
		print("[FALLO] ", message)
