extends SceneTree
## Mundo 7 LABORATORIO (2026-12-01): mecánicas nuevas (láser con ciclo, portales
## enlazados, suelo eléctrico, torreta, dron, regla de un solo golpe) y los
## niveles 31-35 (calibrados con las métricas de los niveles 1-25).
## Ejecutar con:
## godot --headless --path . --script res://tests/lab_smoke_test.gd

var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _test_mechanics()
	await _test_enemies()
	await _test_levels()
	print("")
	print("Comprobaciones: %d | Fallos: %d" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _load(number: int) -> Node:
	var level := (load(LevelRegistry.scene_path_for(number)) as PackedScene).instantiate()
	root.add_child(level)
	await _wait(20)
	return level


func _unload(level: Node) -> void:
	for action in ["move_left", "move_right", "jump"]:
		Input.action_release(action)
	level.queue_free()
	await _wait(3)


func _test_mechanics() -> void:
	var level := await _load(2)
	var player := level.get_node("Player") as Player
	player.set_physics_process(false)

	# Láser: ciclo con aviso largo, daño solo activo, geometría del haz.
	var laser := LaserBeam.new()
	laser.position = Vector2(400.0, 100.0)
	laser.rotation = PI * 0.5
	laser.beam_length = 540.0
	laser.warning_time = 0.9
	laser.active_time = 1.0
	laser.cooldown_time = 1.5
	level.add_child(laser)
	laser.set_physics_process(false)
	_check(laser.warning_time >= 0.8, "láser: aviso largo (R8)")
	_check(laser.touches(Vector2(400.0, 400.0)) and not laser.touches(Vector2(520.0, 400.0)), "láser: el haz vertical solo toca a lo que está en su línea")
	player.global_position = Vector2(400.0, 400.0)
	var hearts := player.health.current_health
	laser.tick(0.01)
	_check(laser.state == Hazard.State.WARNING, "láser: pasa al aviso")
	laser.tick(0.3)
	_check(player.health.current_health == hearts, "láser: no daña durante el aviso")
	laser.tick(0.7)
	_check(laser.state == Hazard.State.ACTIVE, "láser: tras el aviso queda activo")
	laser.tick(0.05)
	_check(player.health.current_health == hearts - 1, "láser: activo quita un golpe")
	laser.tick(1.2)
	_check(laser.state == Hazard.State.COOLDOWN, "láser: tras el haz se enfría")
	laser.queue_free()

	# Portales enlazados.
	var pair := LabKit.portal_pair(level, Vector2(900.0, 560.0), Vector2(1500.0, 560.0), "T", "TestPortal", Vector2(-70.0, 0.0), Vector2(70.0, 0.0))
	player.set_physics_process(true)
	await _wait(5)
	player.global_position = Vector2(900.0, 580.0)
	player.velocity = Vector2.ZERO
	await _wait(15)
	_check(absf(player.global_position.x - 1570.0) < 60.0, "portales: entrar en uno saca por el otro (x=%d)" % int(player.global_position.x))
	await _wait(40)
	_check(player.global_position.x > 1200.0, "portales: el bloqueo evita rebotar a la pareja (x=%d)" % int(player.global_position.x))
	_check((pair[0] as LinkedPortal).partner() == pair[1] and (pair[1] as LinkedPortal).partner() == pair[0], "portales: cada uno encuentra a su pareja")

	# Suelo eléctrico: daña pisándolo activo y no saltando por encima.
	player.set_physics_process(false)
	var floor_trap := LabKit.electric(level, 2000.0, 640.0, 400.0, "TestShock")
	floor_trap.set_physics_process(false)
	hearts = player.health.current_health
	floor_trap.tick(floor_trap.initial_delay + 0.01)
	floor_trap.tick(floor_trap.warning_time + 0.01)
	_check(floor_trap.state == Hazard.State.ACTIVE, "suelo eléctrico: se activa tras el aviso (%.1f s)" % floor_trap.warning_time)
	player.global_position = Vector2(2000.0, 640.0 - 80.0)
	floor_trap.tick(0.05)
	_check(player.health.current_health == hearts, "suelo eléctrico: saltando por encima no daña")
	player.global_position = Vector2(2000.0, 640.0 - 24.0)
	player.health.reset()
	floor_trap.tick(0.05)
	_check(player.health.current_health < player.health.max_health, "suelo eléctrico: pisarlo activo quita un golpe")

	# Un solo golpe.
	LevelRules.one_hit(player)
	player.set_physics_process(true)
	await _wait(60)
	_check(player.health.max_health == 1 and player.health.current_health == 1, "un solo golpe: la vida máxima es 1")
	player.take_damage(20)
	_check(player.health.is_dead, "un solo golpe: un golpe derrota")
	await _unload(level)


func _test_enemies() -> void:
	var level := await _load(2)
	var player := level.get_node("Player") as Player
	player.set_physics_process(false)
	player.global_position = Vector2(2000.0, 600.0)
	for enemy in get_nodes_in_group("enemies"):
		if level.is_ancestor_of(enemy):
			(enemy as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var camera := level.get_node("Camera") as Camera2D
	camera.global_position = Vector2(2200.0, 400.0)
	camera.enabled = true

	var turret := LabKit.turret(level, "TestTurret", 2400.0, 640.0)
	await _wait(3)
	var seen := false
	var shot := false
	var aimed_ok := false
	for _frame in 260:
		await _wait(1)
		seen = seen or turret.is_telegraphing()
		for projectile in get_nodes_in_group("enemy_projectiles"):
			shot = true
			var to_player := (player.global_position - (projectile as Node2D).global_position).normalized()
			var heading := (projectile as EnemyProjectile).velocity.normalized()
			aimed_ok = aimed_ok or heading.dot(to_player) > 0.8
			projectile.queue_free()
		if shot:
			break
	_check(seen, "torreta: avisa antes de disparar")
	_check(shot and aimed_ok, "torreta: dispara hacia el jugador")
	turret.queue_free()

	var drone := LabKit.drone(level, "TestDrone", 2000.0, 420.0, 40.0)
	await _wait(3)
	var dropped := false
	var warned := false
	for _frame in 240:
		await _wait(1)
		warned = warned or drone.is_telegraphing()
		for projectile in get_nodes_in_group("enemy_projectiles"):
			dropped = dropped or (projectile as EnemyProjectile).velocity.y > 100.0
			projectile.queue_free()
		if dropped:
			break
	_check(warned, "dron: avisa (luz roja) antes de soltar la bomba")
	_check(dropped, "dron: suelta una bomba que cae en vertical")
	await _unload(level)


func _test_levels() -> void:
	var expected := {31: "LÁSERES", 32: "PORTALES", 33: "GRAVEDAD", 34: "CORTOCIRCUITO", 35: "NÚCLEO"}
	for number in expected:
		_check(LevelRegistry.get_level(number).display_name == expected[number], "%d: registrado como %s" % [number, expected[number]])
		var level := await _load(number)
		var camera := level.get_node("Camera") as Camera2D
		var width := float(camera.limit_right - camera.limit_left)
		# Calibrado con los niveles 9-19 (15-17 mil px, ~1,3 enemigos/1000 px).
		_check(width >= 15000.0 and width <= 18000.0, "%d: longitud de nivel típica (%d px)" % [number, int(width)])
		var enemies := 0
		for enemy in get_nodes_in_group("enemies"):
			if level.is_ancestor_of(enemy):
				enemies += 1
		var density := float(enemies) * 1000.0 / width
		_check(density >= 0.8 and density <= 2.6, "%d: densidad de enemigos %.2f por 1000 px (%d)" % [number, density, enemies])
		var traps := 0
		for group in ["hazards", "saws", "spikes"]:
			traps += LevelDesignRules.count_in_level(level, group)
		# Un tramo de fuego de 3200 px pesa como 16 trampas sueltas (cada 200 px).
		traps += 15 * LevelDesignRules.count_in_level(level, "electric_floors")
		_check(float(traps) * 1000.0 / width >= 3.2, "%d: densidad de trampas %.1f por 1000 px (%d)" % [number, float(traps) * 1000.0 / width, traps])
		match number:
			31:
				_check(LevelDesignRules.count_in_level(level, "lasers") >= 12, "31: muchos láseres")
				_check(_count(level, TurretEnemy) >= 1 and _count(level, PatrolDrone) >= 6, "31: torretas y muchos drones (%d)" % _count(level, PatrolDrone))
				_check(get_nodes_in_group("flying_spawners").size() >= 1, "31: murciélagos voladores")
				_check(level.find_children("City*", "CityLayer", true, false).size() == 2, "31: dos capas de ciudad de fondo")
			32:
				var links := {}
				for portal in get_nodes_in_group("linked_portals"):
					links[(portal as LinkedPortal).link_id] = int(links.get((portal as LinkedPortal).link_id, 0)) + 1
				var all_pairs := links.size() >= 4
				for id in links:
					all_pairs = all_pairs and links[id] == 2
				_check(all_pairs, "32: al menos 4 parejas de portales completas (%d)" % links.size())
			33:
				_check(LevelDesignRules.count_in_level(level, "gravity_zones") >= 3, "33: zonas de gravedad por tramos")
				_check(level.get_node_or_null("LevelThirtythreeGenerated/LabCeiling") != null, "33: techo continuo")
			34:
				_check(LevelDesignRules.count_in_level(level, "electric_floors") >= 2, "34: dos tramos de fuego")
				var belts := 0
				for node in level.find_children("*Belt", "Platform", true, false):
					if absf((node as Platform).conveyor_speed) > 100.0:
						belts += 1
				_check(belts >= 1, "34: cintas transportadoras (%d)" % belts)
			35:
				var player := level.get_node("Player") as Player
				_check(player.health.max_health == 1, "35: regla de un solo golpe")
				_check(LevelDesignRules.count_in_level(level, "healing_pickups") == 0, "35: sin hierbas (no sirven)")
		_check_fire(level, number)
		await _unload(level)


## Tramos de fuego (2026-12-02): 3 200 px, una sola plataforma segura en el
## centro, sin piedras de apoyo y tantas amenazas de tipos distintos como el
## número del nivel dentro de la zona (7-1: 1, 7-2: 2...).
func _check_fire(level: Node, number: int) -> void:
	var stones := level.find_children("*Stone*", "Platform", true, false)
	_check(stones.is_empty(), "%d: sin piedras de apoyo sobre el fuego" % number)
	var fires := level.find_children("*Fire", "ElectricFloor", true, false)
	_check(not fires.is_empty(), "%d: tiene tramos de fuego (%d)" % [number, fires.size()])
	for fire_node in fires:
		var fire := fire_node as ElectricFloor
		var tag := String(fire.name).trim_suffix("Fire")
		_check(is_equal_approx(fire.floor_width, 3200.0), "%s: el tramo de fuego mide 3200 px" % tag)
		var safe := level.find_children("%sSafe*" % tag, "Platform", true, false)
		_check(safe.size() == 1, "%s: una única plataforma segura (%d)" % [tag, safe.size()])
		if safe.size() == 1:
			var platform := safe[0] as Platform
			_check(absf(platform.global_position.x - fire.global_position.x) < 5.0 and platform.global_position.y < fire.global_position.y - 100.0, "%s: la plataforma segura está en el centro y elevada" % tag)
		var kinds := {}
		for node in level.find_children("%sThreat*" % tag, "", true, false):
			var node_name := String(node.name)
			for kind in ["Laser", "Drone", "Overhead", "Perch", "Bats"]:
				if node_name.begins_with("%sThreat%s" % [tag, kind]):
					kinds[kind] = true
		var expected := number - 30
		_check(kinds.size() == expected, "%s: %d tipos de amenaza sobre el fuego (%d)" % [tag, expected, kinds.size()])


func _count(level: Node, type: Variant) -> int:
	var total := 0
	for enemy in get_nodes_in_group("enemies"):
		if level.is_ancestor_of(enemy) and is_instance_of(enemy, type):
			total += 1
	return total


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
