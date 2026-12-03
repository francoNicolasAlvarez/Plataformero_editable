extends SceneTree
## Mundo 8 VOLCÁN (2026-12-02): géiser, suelo de lava, plataforma que se hunde,
## muro de lava que persigue, elemental de fuego y los niveles 36-40 (misma
## filosofía que el mundo 7: calibrados con las métricas, tramos de fuego de
## 3200 px con una plataforma segura y amenazas crecientes).
## Ejecutar con:
## godot --headless --path . --script res://tests/volcano_smoke_test.gd

var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _test_mechanics()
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
	for enemy in get_nodes_in_group("enemies"):
		if level.is_ancestor_of(enemy):
			(enemy as Node).process_mode = Node.PROCESS_MODE_DISABLED

	# Géiser.
	var geyser := VolcanoKit.geyser(level, 600.0, "TestGeyser", 0.0, 1)
	geyser.set_physics_process(false)
	_check(geyser.warning_time >= 0.8 and geyser.column_height > 312.0, "géiser: aviso largo y columna mayor que el salto doble")
	_check(geyser.touches(Vector2(600.0, 500.0)) and not geyser.touches(Vector2(720.0, 500.0)), "géiser: la columna solo toca lo que está encima de la boca")
	player.global_position = Vector2(600.0, 560.0)
	var hearts := player.health.current_health
	geyser.tick(0.01)
	geyser.tick(0.5)
	_check(player.health.current_health == hearts, "géiser: no daña durante el aviso")
	geyser.tick(geyser.warning_time)
	geyser.tick(0.05)
	_check(geyser.state == Hazard.State.ACTIVE and player.health.current_health == hearts - 1, "géiser: activo quita un golpe")
	geyser.queue_free()
	player.set_physics_process(true)
	await _wait(45)
	player.set_physics_process(false)

	# Suelo de lava (hereda del suelo eléctrico).
	var lava := VolcanoKit.lava(level, 2000.0, 640.0, 3200.0, "TestLava", 1)
	lava.set_physics_process(false)
	_check(lava is ElectricFloor and lava.is_in_group("lava_floors") and lava.is_in_group("electric_floors"), "lava: es un suelo eléctrico con aspecto de lava")
	player.health.reset()
	lava.tick(0.01)
	lava.tick(lava.warning_time + 0.01)
	player.global_position = Vector2(2000.0, 640.0 - 80.0)
	lava.tick(0.05)
	_check(player.health.current_health == player.health.max_health, "lava: saltando por encima no daña")
	player.global_position = Vector2(2000.0, 640.0 - 24.0)
	lava.tick(0.05)
	_check(player.health.current_health < player.health.max_health, "lava: pisarla activa quita un golpe")
	lava.queue_free()

	# Plataforma que se hunde: tiembla, se hunde, desaparece, vuelve y se reinicia.
	player.health.reset()
	player.set_physics_process(true)
	var sinking := VolcanoKit.sinking(level, Vector2(900.0, 480.0), 160.0, "TestSink", 1)
	await _wait(5)
	player.global_position = Vector2(900.0, 480.0 - 12.0 - 26.0)
	player.velocity = Vector2.ZERO
	var shook := false
	var sank := false
	for _frame in 120:
		await _wait(1)
		shook = shook or sinking.phase == SinkingPlatform.Phase.SHAKE
		sank = sank or sinking.body.position.y > 40.0
		if sank:
			break
	_check(shook, "hundimiento: tiembla antes de hundirse (aviso)")
	_check(sank, "hundimiento: se hunde con el jugador encima")
	sinking.reset()
	_check(sinking.phase == SinkingPlatform.Phase.SOLID, "hundimiento: reset() vuelve al estado sólido")
	await _wait(3)
	_check(sinking.body.position.y < 5.0, "hundimiento: reset() la devuelve a su sitio (y=%.1f)" % sinking.body.position.y)
	sinking.queue_free()

	# Muro de lava que persigue: avanza y mata a quien queda detrás; reset lo aleja.
	player.set_physics_process(true)
	await _wait(45)  # que termine la invulnerabilidad tras el golpe anterior
	# El jugador empieza muy por delante: si muriera durante la medida del avance,
	# el reinicio movería el muro (la prueba era intermitente).
	player.global_position = Vector2(2600.0, 560.0)
	player.velocity = Vector2.ZERO
	var chase := ChaseLava.new()
	chase.position = Vector2(1400.0, 0.0)
	chase.speed = 300.0
	chase.start_delay = 0.0
	chase.lead = 1500.0
	level.add_child(chase)
	var died := [false]
	player.health.died.connect(func() -> void: died[0] = true)
	await _wait(2)
	var before := chase.front_x
	await _wait(40)
	_check(chase.front_x > before + 100.0, "persecución: el muro avanza (%d px)" % int(chase.front_x - before))
	player.global_position = Vector2(chase.front_x + 60.0, 560.0)
	player.velocity = Vector2.ZERO
	await _wait(60)
	_check(died[0], "persecución: quien queda detrás del frente muere")
	chase.reset()
	_check(chase.front_x <= chase._start_front, "persecución: al reaparecer el muro vuelve atrás")
	chase.queue_free()

	# Llamaradas del suelo de fuego (cada 2,5 s): aviso, columna y daño.
	var flames := VolcanoKit.lava(level, 2000.0, 640.0, 3200.0, "TestFlames", 1)
	_check(is_equal_approx(flames.flame_interval, 2.5), "llamaradas: una cada 2,5 s por defecto")
	var plain := LabKit.electric(level, 5000.0, 640.0, 3200.0, "TestPlainElectric")
	_check(is_equal_approx(plain.flame_interval, 2.5), "llamaradas: el suelo eléctrico del mundo 7 también las lanza")
	plain.queue_free()
	flames.flame_interval = 0.3
	flames.safe_half_width = 0.0
	player = level.get_node("Player") as Player
	player.set_physics_process(true)
	player.global_position = Vector2(1800.0, 616.0)
	await _wait(50)
	var seen_warning := false
	var seen_burst := false
	for _frame in 200:
		await _wait(1)
		for flame in flames._flames:
			seen_warning = seen_warning or float(flame["age"]) < 0.7
			seen_burst = seen_burst or float(flame["age"]) >= 0.7
	_check(seen_warning and seen_burst, "llamaradas: avisan 0,7 s y después suben la columna")
	_check(flames.flame_touches(Vector2(2000.0, 500.0), 0.0) and not flames.flame_touches(Vector2(2200.0, 500.0), 0.0), "llamaradas: la columna solo daña a quien está encima")
	flames.queue_free()
	await _unload(level)

	# Elemental de fuego: daño inmediato al contacto; se agacha (aviso) y salta en arco.
	level = await _load(2)
	player = level.get_node("Player") as Player
	player.set_physics_process(false)
	player.global_position = Vector2(300.0, 100.0)
	for enemy in get_nodes_in_group("enemies"):
		if level.is_ancestor_of(enemy):
			(enemy as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var camera := level.get_node("Camera") as Camera2D
	camera.global_position = player.global_position
	# Daño inmediato: al solaparse con el jugador le quita un golpe en el mismo fotograma.
	var contact := VolcanoKit.elemental(level, "TestContact", 700.0, 640.0, 20.0)
	await _wait(8)
	player.set_physics_process(true)
	await _wait(45)
	player.set_physics_process(false)
	player.global_position = contact.global_position + Vector2(10.0, 0.0)
	var hearts_before := player.health.current_health
	await _wait(1)
	_check(player.health.current_health == hearts_before - 1, "elemental: daño inmediato al contacto (en 1 fotograma)")
	contact.queue_free()
	player.global_position = Vector2(300.0, 100.0)
	var elemental := VolcanoKit.elemental(level, "TestElemental", 2000.0, 640.0, 120.0)
	await _wait(10)
	var floor_y := elemental.global_position.y
	var warned := false
	var peak := 0.0
	for _frame in 260:
		await _wait(1)
		warned = warned or elemental.is_telegraphing()
		peak = maxf(peak, floor_y - elemental.global_position.y)
	_check(warned, "elemental: se agacha y brilla antes de saltar")
	_check(peak > 60.0 and peak < 160.0, "elemental: salta en arco de ~100 px (%d px)" % int(peak))
	_check(absf(elemental.global_position.x - 2000.0) <= 200.0, "elemental: se mantiene en su patrulla")
	await _unload(level)


func _test_levels() -> void:
	var expected := {36: "GÉISERES", 37: "HUNDIMIENTO", 38: "ELEMENTALES", 39: "CASCADA DE ROCAS", 40: "CORAZÓN DEL VOLCÁN"}
	for number in expected:
		_check(LevelRegistry.get_level(number).display_name == expected[number], "%d: registrado como %s" % [number, expected[number]])
		var level := await _load(number)
		var camera := level.get_node("Camera") as Camera2D
		var width := float(camera.limit_right - camera.limit_left)
		_check(width >= 15000.0 and width <= 18000.0, "%d: longitud de nivel típica (%d px)" % [number, int(width)])
		var enemies := 0
		for enemy in get_nodes_in_group("enemies"):
			if level.is_ancestor_of(enemy):
				enemies += 1
		var density := float(enemies) * 1000.0 / width
		_check(density >= 0.7 and density <= 2.6, "%d: densidad de enemigos %.2f por 1000 px (%d)" % [number, density, enemies])
		var traps := 0
		for group in ["hazards", "saws", "spikes"]:
			traps += LevelDesignRules.count_in_level(level, group)
		# Un tramo de lava de 3200 px pesa como 20 trampas sueltas (cada 160 px).
		traps += 19 * LevelDesignRules.count_in_level(level, "electric_floors")
		_check(float(traps) * 1000.0 / width >= 3.0, "%d: densidad de trampas %.1f por 1000 px (%d)" % [number, float(traps) * 1000.0 / width, traps])
		_check(LevelDesignRules.count_in_level(level, "healing_pickups") >= 2, "%d: hierbas" % number)
		var lava_count := LevelDesignRules.count_in_level(level, "lava_floors")
		_check(lava_count == (2 if number == 39 else 1), "%d: tramos de lava (%d)" % [number, lava_count])
		_check_fire(level, number - 35)
		_check_vent_mages(level, number)
		# Muchas más rocas (2026-12-02): varias zonas de lluvia y ritmos de 1,5 s o menos.
		var spawners := get_nodes_in_group("rockfall_spawners")
		var fastest := 99.0
		for spawner in spawners:
			if level.is_ancestor_of(spawner):
				fastest = minf(fastest, (spawner as RockfallSpawner).interval)
		_check(spawners.size() >= 3 and fastest <= 1.5, "%d: lluvia densa de rocas (%d zonas, cada %.1f s)" % [number, spawners.size(), fastest])
		match number:
			36:
				_check(LevelDesignRules.count_in_level(level, "geysers") >= 9, "36: géiseres")
				# Sección larga de plataformas sobre lava: el 25 % del largo del nivel.
				var pit := level.find_children("*LavaWayPit", "Polygon2D", true, false)
				_check(pit.size() == 1, "36: una sección de plataformas sobre lava")
				if pit.size() == 1:
					var points := (pit[0] as Polygon2D).polygon
					var share := (points[1].x - points[0].x) / width
					_check(absf(share - 0.25) < 0.01, "36: la sección ocupa el 25 %% del nivel (%.1f %%)" % (share * 100.0))
					var way := level.find_children("*Way*", "Platform", true, false).size() + level.find_children("*WaySink*", "Hazard", true, false).size()
					_check(way >= 10, "36: muchas plataformas sobre la lava (%d)" % way)
					_check_crossable(level, points[0].x, points[1].x)
			37:
				_check(LevelDesignRules.count_in_level(level, "sinking_platforms") >= 9, "37: plataformas que se hunden")
				var extra := level.find_children("Extra*", "Platform", true, false).size()
				_check(extra == 0, "37: sin plataformas altas extra (%d)" % extra)
				_check(LevelDesignRules.count_in_level(level, "sky_sentries") == 1, "37: centinela del ojo en el rincón derecho")
			38:
				_check(_count(level, FireElemental) >= 6, "38: elementales de fuego (%d)" % _count(level, FireElemental))
			40:
				var chase := level.find_child("ChaseLava", true, false) as ChaseLava
				_check(chase != null and chase.speed <= 260.0, "40: muro de lava que persigue (%d px/s)" % int(chase.speed if chase != null else 0))
				var player := level.get_node("Player") as Player
				_check(player.global_position.x - chase.global_position.x >= 1000.0, "40: el muro arranca a 1000 px o más detrás del jugador")
		await _unload(level)


## La sección sobre lava se puede cruzar: huecos que caben en un salto simple
## (~250 px) y subidas por debajo de la altura de un salto (125 px).
func _check_crossable(level: Node, from_x: float, to_x: float) -> void:
	var pieces: Array = []
	for node in level.find_children("*Way*", "Node2D", true, false):
		if node is Platform:
			var platform := node as Platform
			pieces.append([platform.global_position.x - platform.platform_size.x * 0.5, platform.global_position.x + platform.platform_size.x * 0.5, platform.global_position.y - 12.0])
		elif node is SinkingPlatform:
			var sink := node as SinkingPlatform
			pieces.append([sink.global_position.x - sink.platform_size.x * 0.5, sink.global_position.x + sink.platform_size.x * 0.5, sink.global_position.y - 12.0])
	pieces.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	pieces.push_front([from_x, from_x, 640.0])
	pieces.append([to_x, to_x, 640.0])
	var widest := 0.0
	var highest := 0.0
	for index in range(1, pieces.size()):
		widest = maxf(widest, pieces[index][0] - pieces[index - 1][1])
		highest = maxf(highest, pieces[index - 1][2] - pieces[index][2])
	_check(widest <= 250.0 and highest <= 115.0, "36: la sección sobre lava se cruza (hueco máximo %d px, subida máxima %d px)" % [int(widest), int(highest)])


## Nunca dos magos junto a un mismo grupo de pilares de fuego (2026-12-02).
func _check_vent_mages(level: Node, number: int) -> void:
	var columns: Array[float] = []
	for node in get_nodes_in_group("geysers"):
		if level.is_ancestor_of(node):
			columns.append((node as Node2D).global_position.x)
	columns.sort()
	var worst := 0
	var first := 0
	for index in columns.size():
		if index + 1 < columns.size() and columns[index + 1] - columns[index] < VolcanoKit.VENT_CLUSTER_GAP:
			continue
		var count := 0
		for enemy in get_nodes_in_group("enemies"):
			if level.is_ancestor_of(enemy) and enemy is RangedEnemy and not (enemy is SpreadEnemy):
				var x := LevelDesignRules.spawn_position(enemy as Node2D).x
				if x >= columns[first] - VolcanoKit.VENT_MARGIN and x <= columns[index] + VolcanoKit.VENT_MARGIN:
					count += 1
		worst = maxi(worst, count)
		first = index + 1
	_check(worst <= 1, "%d: como mucho un mago junto a cada grupo de pilares de fuego (%d)" % [number, worst])


## Tramos de lava: 3200 px, una única plataforma segura central y elevada, sin
## piedras de apoyo y tantas amenazas de tipos distintos como `expected`.
func _check_fire(level: Node, expected: int) -> void:
	_check(level.find_children("*Stone*", "Platform", true, false).is_empty(), "%s: sin piedras de apoyo" % level.name)
	for fire_node in level.find_children("*Fire", "LavaFloor", true, false):
		var fire := fire_node as LavaFloor
		var tag := String(fire.name).trim_suffix("Fire")
		_check(is_equal_approx(fire.floor_width, 3200.0), "%s: tramo de 3200 px" % tag)
		var safe := level.find_children("%sSafe*" % tag, "Platform", true, false)
		_check(safe.size() == 1, "%s: una única plataforma segura (%d)" % [tag, safe.size()])
		if safe.size() == 1:
			var platform := safe[0] as Platform
			_check(absf(platform.global_position.x - fire.global_position.x) < 5.0 and platform.global_position.y < fire.global_position.y - 100.0, "%s: plataforma central y elevada" % tag)
		var kinds := {}
		for node in level.find_children("%sThreat*" % tag, "", true, false):
			for kind in ["Geyser", "Rocks", "Bats", "Perch", "Drone"]:
				if String(node.name).begins_with("%sThreat%s" % [tag, kind]):
					kinds[kind] = true
		_check(kinds.size() == expected, "%s: %d tipos de amenaza (%d)" % [tag, expected, kinds.size()])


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
