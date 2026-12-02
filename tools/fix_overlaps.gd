extends SceneTree
## Aplica la regla R12 a un nivel horneado (2026-12-02): mueve en horizontal los
## enemigos que comparten espacio con una trampa hasta el hueco libre más
## cercano sobre el mismo suelo; si no lo hay, acorta su patrulla y, como último
## recurso, lo quita. Respeta R1/R2/R10 y guarda la escena.
## Uso: godot --headless --path . --script res://tools/fix_overlaps.gd -- N


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var number := int(OS.get_cmdline_user_args()[0])
	var path := LevelRegistry.scene_path_for(number)
	var level := (load(path) as PackedScene).instantiate()
	root.add_child(level)
	for _frame in 8:
		await physics_frame
	var start: Vector2 = level.get_meta("start_point")
	var anchors: Array[Vector2] = []
	for checkpoint in get_nodes_in_group("checkpoints"):
		if level.is_ancestor_of(checkpoint):
			anchors.append((checkpoint as Node2D).global_position)
	var moved := 0
	var shortened := 0
	var removed := 0
	var removed_traps := 0
	var skipped: Array[String] = []
	for _pass in 3:
		var overlaps := LevelDesignRules.enemy_trap_overlaps(level)
		if overlaps.is_empty():
			break
		for text in overlaps:
			var enemy_name := text.split(" ")[1]
			var enemy := level.find_child(enemy_name, true, false) as TrainingDummy
			if enemy == null or not is_instance_valid(enemy):
				continue
			if _on_moving_platform(enemy) or not _has_floor(enemy, enemy.global_position):
				skipped.append(enemy_name)
				continue
			var result := _relocate(level, enemy, start, anchors)
			match result:
				"moved":
					moved += 1
				"shortened":
					shortened += 1
				_:
					if _remove_loose_traps(level, enemy):
						removed_traps += 1
					else:
						enemy.get_parent().remove_child(enemy)
						enemy.queue_free()
						removed += 1
	for _frame in 3:
		await physics_frame
	var left := LevelDesignRules.enemy_trap_overlaps(level)
	var rules := LevelDesignRules.enemy_spawn_violations(level)
	print("nivel %d: movidos %d, patrulla corta %d, trampas movidas %d, enemigos quitados %d, sin tocar %s" % [number, moved, shortened, removed_traps, removed, str(skipped)])
	for text in left:
		print("   quedan: ", text)
	for text in rules:
		print("   [AVISO] ", text)
	# Guardar cada enemigo en su posición inicial exacta (no la de patrulla).
	for enemy in get_nodes_in_group("enemies"):
		if level.is_ancestor_of(enemy) and enemy is TrainingDummy and (enemy as TrainingDummy)._start_recorded:
			(enemy as TrainingDummy).position = (enemy as TrainingDummy)._start_position
	var changed := moved + shortened + removed + removed_traps > 0
	var err := LevelBaker.bake(level, path) if changed else OK
	print("guardado: %s" % ("sí" if changed and err == OK else "no"))
	quit(0)


func _on_moving_platform(enemy: Node) -> bool:
	var node := enemy.get_parent()
	while node != null:
		if node.is_in_group("moving_platforms"):
			return true
		node = node.get_parent()
	return false


func _has_floor(enemy: Node2D, at: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(at + Vector2(0.0, -10.0), at + Vector2(0.0, 90.0), 1)
	var hit := enemy.get_world_2d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and absf(float(hit["position"].y) - (at.y + 24.0)) < 40.0


func _patrol(enemy: Node) -> float:
	if "patrol_distance" in enemy and not ("anchored" in enemy and bool(enemy.get("anchored"))):
		return float(enemy.get("patrol_distance"))
	return 0.0


func _free_at(level: Node, enemy: TrainingDummy, x: float, y: float, patrol: float, start: Vector2, anchors: Array[Vector2]) -> bool:
	var point := Vector2(x, y)
	# R1/R2: nada en la primera mitad de la pantalla inicial ni a menos de 200 px.
	if LevelDesignRules.start_half(level as Node2D).grow(80.0).has_point(point) or point.distance_to(start) < 200.0:
		return false
	for anchor in anchors:
		if point.distance_to(anchor) < 340.0:
			return false
	var body := Rect2(point + Vector2(-38.0 - patrol, -30.0), Vector2(76.0 + patrol * 2.0, 60.0))
	for other in level.get_tree().get_nodes_in_group("enemies"):
		if other != enemy and level.is_ancestor_of(other) and other is Node2D and (other as Node2D).global_position.distance_to(point) < 230.0:
			return false
	for group in ["saws", "spikes", "hazards"]:
		for trap in level.get_tree().get_nodes_in_group(group):
			if level.is_ancestor_of(trap) and trap is Node2D and (trap as CanvasItem).is_visible_in_tree() and body.intersects(LevelDesignRules.trap_rect(trap as Node2D)):
				return false
	for edge in [-patrol - 30.0, 0.0, patrol + 30.0]:
		if not _has_floor(enemy, point + Vector2(edge, 0.0)):
			return false
	return true


func _relocate(level: Node, enemy: TrainingDummy, start: Vector2, anchors: Array[Vector2]) -> String:
	var spawn := LevelDesignRules.spawn_position(enemy)
	var patrol := _patrol(enemy)
	for attempt in 2:
		var current_patrol := patrol if attempt == 0 else minf(patrol, 30.0)
		if attempt == 1 and patrol <= 30.0:
			break
		for step in range(1, 40):
			for sign_value in [1.0, -1.0]:
				var dx: float = float(step) * 20.0 * sign_value
				if _free_at(level, enemy, spawn.x + dx, spawn.y, current_patrol, start, anchors):
					enemy.position += Vector2(dx, 0.0)
					enemy._start_position += Vector2(dx, 0.0)
					if attempt == 1:
						enemy.set("patrol_distance", 30.0)
						return "shortened"
					return "moved"
		if attempt == 1 or patrol <= 30.0:
			break
	return "removed"


## Último recurso antes de quitar un enemigo: mover en horizontal las trampas
## SUELTAS (hijas directas del mundo, no los pinchos de una plataforma) que
## comparten su espacio, conservando su número (las pruebas cuentan pinchos y
## sierras). Los pinchos exigen suelo debajo; ninguna trampa nueva puede tocar a
## otro enemigo.
func _remove_loose_traps(level: Node, enemy: TrainingDummy) -> bool:
	var spawn := LevelDesignRules.spawn_position(enemy)
	var patrol := _patrol(enemy)
	var body := Rect2(spawn + Vector2(-38.0 - patrol, -30.0), Vector2(76.0 + patrol * 2.0, 60.0))
	var to_move: Array[Node2D] = []
	for group in ["saws", "spikes", "hazards"]:
		for trap in level.get_tree().get_nodes_in_group(group):
			if trap is TimedPlatform or trap is CrumblingPlatform or not (level.is_ancestor_of(trap) and trap is Node2D) or not (trap as CanvasItem).is_visible_in_tree():
				continue
			if body.intersects(LevelDesignRules.trap_rect(trap as Node2D)):
				if trap.get_parent() is Platform:
					return false
				if not to_move.has(trap):
					to_move.append(trap as Node2D)
	if to_move.is_empty():
		return false
	for trap in to_move:
		if not _move_trap(level, trap):
			return false
	return true


func _move_trap(level: Node, trap: Node2D) -> bool:
	var origin := trap.global_position
	for step in range(1, 60):
		for sign_value in [1.0, -1.0]:
			var dx: float = float(step) * 20.0 * sign_value
			trap.global_position = origin + Vector2(dx, 0.0)
			var rect := LevelDesignRules.trap_rect(trap).grow(8.0)
			var clear := true
			for other in level.get_tree().get_nodes_in_group("enemies"):
				if level.is_ancestor_of(other) and other is Node2D:
					var spawn := LevelDesignRules.spawn_position(other as Node2D)
					var reach := _patrol(other)
					if rect.intersects(Rect2(spawn + Vector2(-38.0 - reach, -30.0), Vector2(76.0 + reach * 2.0, 60.0))):
						clear = false
						break
			if clear and trap.is_in_group("spikes"):
				var query := PhysicsRayQueryParameters2D.create(trap.global_position + Vector2(0.0, -12.0), trap.global_position + Vector2(0.0, 40.0), 1)
				clear = not trap.get_world_2d().direct_space_state.intersect_ray(query).is_empty()
			if clear:
				return true
	trap.global_position = origin
	return false
