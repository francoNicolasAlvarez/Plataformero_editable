extends SceneTree
## Enemigos y comportamientos del 2026-12-03: perseguidores, bobina Tesla,
## escupelava, torreta que atraviesa su plataforma, bruto constante y caminos
## superiores de los niveles 34, 38 y 39.

var _checks: int = 0
var _failures: int = 0
var _player: Player
var _world: Node2D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_world = Node2D.new()
	root.add_child(_world)
	LevelKit.ground(_world, -2000.0, 3000.0, Color.GRAY)
	_player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	_world.add_child(_player)
	await _place(Vector2(0.0, 610.0))

	for flying in [true, false]:
		var chaser := LabKit.chaser(_world, "Chaser%s" % flying, 400.0, 620.0 if not flying else 450.0, 0, flying)
		var start := chaser.global_position
		await _wait(60)
		var moved := start.x - chaser.global_position.x
		_check(chaser.chasing and moved > (120.0 if flying else 80.0) and moved < (170.0 if flying else 135.0), "perseguidor (%s): sigue despacio (%d px/s)" % ["aire" if flying else "suelo", int(moved)])
		chaser.reset_to_start()
		_check(not chaser.chasing, "perseguidor: al reiniciar vuelve a dormir")
		chaser.free()

	var tesla := LabKit.enemy(_world, "tesla_enemy", "Tesla", 100.0, 620.0) as TeslaEnemy
	await _place(Vector2(30.0, 610.0))
	var warned := false
	var hearts := _player.health.current_health
	for _i in 150:
		await physics_frame
		warned = warned or tesla.is_telegraphing()
	_check(warned and _player.health.current_health < hearts, "Tesla: avisa y la descarga daña dentro del círculo")
	tesla.free()

	_player.health.heal(99)
	await _place(Vector2(-300.0, 610.0))
	var spitter := LabKit.enemy(_world, "magma_spitter", "Spitter", 60.0, 620.0) as MagmaSpitter
	await _wait(10)
	var ball := spitter.spit(_player.global_position)
	var from_y := ball.velocity.y
	await _wait(20)
	_check(from_y < 0.0 and is_instance_valid(ball) and ball.velocity.y > from_y, "escupelava: la bola sale hacia arriba y cae en arco")
	spitter.free()

	var ledge := LevelKit.platform(_world, Vector2(600.0, 482.0), Vector2(240.0, 24.0), Color.GRAY)
	var turret := LabKit.turret(_world, "Turret", 600.0, 470.0)
	await _wait(5)
	_check(turret.support_body() == ledge and is_equal_approx(turret.shoot_interval, 1.5), "torreta: reconoce su plataforma y dispara cada 1,5 s")
	turret.free()

	for node in get_nodes_in_group("thrown_boulders"):
		node.free()
	var brute := (load("res://scenes/enemies/brute_enemy.tscn") as PackedScene).instantiate() as BruteEnemy
	brute.position = Vector2(2000.0, 600.0)
	_world.add_child(brute)
	await _place(Vector2(-900.0, 610.0))
	var directions: Array[float] = []
	for _i in 250:
		await physics_frame
		for node in get_nodes_in_group("thrown_boulders"):
			if not node.has_meta("seen"):
				node.set_meta("seen", true)
				directions.append((node as ThrownBoulder).velocity.x)
	_check(directions.size() >= 2 and directions[0] < 0.0, "bruto: lanza sin verte, hacia tu lado (%d en 4 s)" % directions.size())

	_world.queue_free()
	await _wait(2)
	for number in [34, 38, 39]:
		var level := (load(LevelRegistry.scene_path_for(number)) as PackedScene).instantiate()
		var moving := level.find_children("WaySky*Slide", "AnimatableBody2D", true, false).size() + level.find_children("WaySky*Lift", "AnimatableBody2D", true, false).size()
		_check(moving >= 6, "%d: camino superior con plataformas móviles (%d)" % [number, moving])
		level.free()
	for number in range(31, 41):
		var level := (load(LevelRegistry.scene_path_for(number)) as PackedScene).instantiate()
		_check(level.find_children("*", "CharacterBody2D", true, false).filter(func(n: Node) -> bool: return n is ChaserEnemy).size() >= 2, "%d: tiene perseguidores" % number)
		level.free()
	print("")
	print("Comprobaciones: %d | Fallos: %d" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _place(position: Vector2) -> void:
	_player.global_position = position
	_player.velocity = Vector2.ZERO
	await _wait(30)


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
