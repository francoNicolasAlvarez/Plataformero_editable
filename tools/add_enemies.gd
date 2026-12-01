extends SceneTree
## Refuerza un nivel horneado con pocos enemigos (2026-12-01, calibrado con las
## métricas de los niveles 1-25: ~1 enemigo por 1000 px de ruta). Busca suelos
## fijos anchos, evita el inicio, los controles (R1/R2/R10), los enemigos y
## objetos cercanos, añade enemigos de tipos alternos y vuelve a guardar la
## escena (un re-horneado de un nivel horneado conserva sus ediciones).
## Uso: godot --headless --path . --script res://tools/add_enemies.gd -- N [objetivo_por_1000] [ancho_minimo]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var number := int(args[0])
	var target := float(args[1]) if args.size() > 1 else 1.0
	var min_width := float(args[2]) if args.size() > 2 else 340.0
	var margin := minf(200.0, min_width * 0.5 - 30.0)
	var path := LevelRegistry.scene_path_for(number)
	var level := (load(path) as PackedScene).instantiate()
	root.add_child(level)
	for _frame in 8:
		await physics_frame
	var world: Node = null
	var enemies: Array[Node2D] = []
	for enemy in get_nodes_in_group("enemies"):
		if level.is_ancestor_of(enemy) and enemy is TrainingDummy:
			enemies.append(enemy)
			if world == null:
				world = enemy.get_parent()
	if world == null:
		world = level.get_node("Platforms")
	var camera := level.get_node("Camera") as Camera2D
	var width := float(camera.limit_right - camera.limit_left)
	var route_length: float = level._route_length if level._route_length > 0.0 else width
	var wanted := int(ceil(target * route_length / 1000.0)) - enemies.size()
	print("nivel %d: %d enemigos, ruta %d px, objetivo +%d" % [number, enemies.size(), int(route_length), wanted])
	var start: Vector2 = level.get_meta("start_point")
	var avoid: Array[Vector2] = []
	for group in ["hazards", "saws", "spikes", "healing_pickups", "grab_items", "levers", "exit_portals", "gimmick_zones"]:
		for node in get_nodes_in_group(group):
			if level.is_ancestor_of(node) and node is Node2D:
				avoid.append((node as Node2D).global_position)
	var anchors: Array[Vector2] = []
	for checkpoint in get_nodes_in_group("checkpoints"):
		if level.is_ancestor_of(checkpoint):
			anchors.append((checkpoint as Node2D).global_position)
	var candidates: Array[Vector2] = []
	for node in level.find_children("*", "Platform", true, false):
		var platform := node as Platform
		if platform.kind != Platform.Kind.STATIC or platform.platform_size.x < min_width or platform.platform_size.y > 120.0:
			continue
		var top := platform.global_position.y - platform.platform_size.y * 0.5
		var left := platform.global_position.x - platform.platform_size.x * 0.5
		var x := left + margin
		while x < left + platform.platform_size.x - margin:
			candidates.append(Vector2(x, top))
			x += 380.0
	candidates.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var added := 0
	var kinds := ["spearman", "mage", "archer", "slug"]
	var last_x := -99999.0
	for candidate in candidates:
		if added >= wanted:
			break
		if candidate.x - last_x < 620.0:
			continue
		if candidate.x < start.x + 1000.0 or candidate.distance_to(start) < 400.0:
			continue
		if _too_close(candidate, enemies.map(func(e: Node2D) -> Vector2: return e.global_position), 400.0):
			continue
		if _too_close(candidate, avoid, 170.0) or _too_close(candidate, anchors, 420.0):
			continue
		var node_name := "ReinforceGuard%d" % (added + 1)
		match kinds[added % kinds.size()]:
			"spearman":
				LevelKit.spearman(world, node_name, candidate.x, candidate.y)
			"mage":
				LevelKit.mage(world, node_name, candidate.x, candidate.y)
			"archer":
				LevelKit.archer(world, node_name, candidate.x, candidate.y)
			"slug":
				LevelKit.slug(world, node_name, candidate.x, candidate.y)
		last_x = candidate.x
		enemies.append(world.get_child(world.get_child_count() - 1))
		added += 1
	for _frame in 5:
		await physics_frame
	var problems := LevelDesignRules.enemy_spawn_violations(level)
	for problem in problems:
		print("[AVISO] %s" % problem)
	var err := LevelBaker.bake(level, path) if added > 0 else OK
	print("añadidos %d (guardado: %s)" % [added, "sí" if added > 0 and err == OK else "no"])
	quit(1 if err != OK else 0)


func _too_close(point: Vector2, others: Array, distance: float) -> bool:
	for other in others:
		if point.distance_to(other as Vector2) < distance:
			return true
	return false
