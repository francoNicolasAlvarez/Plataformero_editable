extends SceneTree
## Cambios del 2026-12-04: decorado temático, estalactitas, suelo resbaladizo,
## rocas y orbes que atraviesan plataformas, águilas, nubes y minas.

var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for number in [10, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26]:
		var level := await _load(number)
		var decor := level.find_child("ThemeDecor", true, false) as ThemeDecor
		var shapes := 0
		if decor != null:
			for chunk in decor.find_children("*", "Node2D", true, false):
				if chunk is DecorChunk:
					shapes += (chunk as DecorChunk).shape_count()
		_check(shapes > 20, "Nivel %d: tiene decorado temático (%d formas)" % [number, shapes])
		match number:
			15:
				_check(decor._tornado_frames.size() > 3 and decor._tornado_frames[0].size() == 3, "15: tornados de 3 fotogramas")
			16:
				await _check_grotto(level)
			17:
				_check((level.find_child("RockfallSpawner", true, false) as RockfallSpawner).boulder_look, "17: caen peñascos")
				_check(level.find_children("MinePit*", "Platform", true, false).size() == 9, "17: nueve pozos más")
			20:
				_check(level.find_children("Stalactite*", "Node2D", true, false).size() >= 20, "20: muchas estalactitas")
			21:
				await _check_mine_pass(level)
			24:
				await _check_clouds(level)
		level.queue_free()
		await _wait(3)
	await _check_pierce()
	await _check_movers()
	print("")
	print("Comprobaciones: %d | Fallos: %d" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _load(number: int) -> Node2D:
	var level := (load(LevelRegistry.scene_path_for(number)) as PackedScene).instantiate() as Node2D
	root.add_child(level)
	await _wait(10)
	return level


func _check_grotto(level: Node2D) -> void:
	var player := level.get_node("Player") as Player
	await _wait(30)
	_check(player.on_slippery_floor(), "16: el suelo resbala")
	var step := level.find_child("GrottoStepLow0", true, false) as Platform
	_check(step != null and not step.slippery, "16: las plataformas no resbalan")
	for enemy in get_nodes_in_group("enemies"):
		enemy.queue_free()
	var spike := level.find_child("Stalactite0", true, false) as Stalactite
	_check(spike != null and spike.is_hanging(), "16: la estalactita cuelga a la vista")
	# Justo bajo la punta: solo hiere el golpe directo (las esquirlas no).
	player.set_physics_process(false)
	player.global_position = spike.global_position + Vector2(0.0, spike.length + 40.0)
	player.velocity = Vector2.ZERO
	var health := player.health.current_health
	await _wait(100)
	_check(not spike.is_hanging(), "16: cae al pasar por debajo")
	_check(player.health.current_health < health, "16: el golpe hace daño")
	spike.reset()
	_check(spike.is_hanging(), "16: reset() la repone")
	player.set_physics_process(true)


func _check_mine_pass(level: Node2D) -> void:
	var mine := level.find_child("MazeMine0", true, false) as ProximityMine
	var spear := level.find_child("MazeSpearman0A", true, false) as CharacterBody2D
	spear.set_physics_process(false)
	spear.global_position = mine.global_position + Vector2(-80.0, -30.0)
	await _wait(5)
	var blocked := spear.test_move(spear.global_transform, Vector2(160.0, -2.0))
	_check(not blocked and mine.state == Hazard.State.IDLE, "21: los enemigos atraviesan las minas sin activarlas")


func _check_clouds(level: Node2D) -> void:
	_check(level.find_child("FrontClouds", true, false) is FrontClouds, "24: nubes por delante de la cámara")
	var spawner := level.find_child("EagleSpawner", true, false) as EagleSpawner
	var eagle := spawner.spawn_eagle(1, 300.0)
	_check(eagle != null and eagle.horizontal_speed >= 500.0 and eagle.direction == -1, "24: águila muy rápida de derecha a izquierda")


func _check_pierce() -> void:
	var holder := Node2D.new()
	root.add_child(holder)
	var wall := (load("res://scenes/world/platform.tscn") as PackedScene).instantiate() as Platform
	wall.platform_size = Vector2(300.0, 40.0)
	wall.position = Vector2(500.0, 400.0)
	holder.add_child(wall)
	var boulder := ThrownBoulder.new()
	boulder.pierces_platforms = true
	boulder.fall_gravity = 0.0
	boulder.velocity = Vector2(0.0, 300.0)
	boulder.position = Vector2(500.0, 320.0)
	holder.add_child(boulder)
	var orb := (load("res://scenes/enemies/orb_enemy.tscn") as PackedScene).instantiate() as OrbEnemy
	orb.axis = OrbEnemy.Axis.VERTICAL
	orb.position = Vector2(600.0, 330.0)
	holder.add_child(orb)
	await _wait(45)
	_check(is_instance_valid(boulder) and boulder.global_position.y > 430.0, "Las rocas del bruto atraviesan plataformas")
	_check(orb.global_position.y > 380.0, "El orbe vertical atraviesa plataformas")
	holder.queue_free()


## Galería: ninguna plataforma móvil barre el espacio que barre otra.
func _check_movers() -> void:
	var level := (load(LevelRegistry.scene_path_for(19)) as PackedScene).instantiate()
	var movers: Array = []
	for node in level.find_children("*", "AnimatableBody2D", true, false):
		var platform := node as Platform
		if platform == null or not platform.is_moving():
			continue
		var area := Rect2(platform.position - platform.platform_size * 0.5, platform.platform_size)
		match platform.kind:
			Platform.Kind.HORIZONTAL:
				area = area.merge(Rect2(area.position + platform.travel, area.size))
			Platform.Kind.CIRCULAR:
				area = area.grow(platform.circle_radius)
			Platform.Kind.ROTATING:
				var half := platform.platform_size.x * 0.5
				area = area.grow_individual(0.0, half * 0.5, 0.0, half * 0.5)
		movers.append([platform.name, area])
	var crossed: Array[String] = []
	for i in movers.size():
		for j in range(i + 1, movers.size()):
			if (movers[i][1] as Rect2).intersects(movers[j][1]):
				crossed.append("%s/%s" % [movers[i][0], movers[j][0]])
	_check(movers.size() >= 10 and crossed.is_empty(), "19: las %d plataformas móviles no comparten recorrido %s" % [movers.size(), str(crossed)])
	level.free()


func _wait(frames: int) -> void:
	for _frame in frames:
		await physics_frame


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		print("[OK]    ", message)
	else:
		_failures += 1
		print("[FALLO] ", message)
