extends SceneTree
## Coloca las curas de cada nivel (2026-12-04): exactamente dos, hacia el 30 % y
## el 70 % de la ruta, sobre suelo fijo y lejos de trampas y enemigos. Elimina el
## resto. Edita solo los bloques de hierbas del .tscn (no regenera el nivel).
## El 7-5 (un solo golpe) se queda sin curas. Volver a ejecutarlo tras hornear:
##   godot --headless --path . --script res://tools/place_herbs.gd [-- N]

const FRACTIONS := [0.3, 0.7]
const HERB_PATH := "res://scenes/pickups/healing_herb.tscn"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only := -1
	for arg in OS.get_cmdline_user_args():
		if arg.is_valid_int():
			only = int(arg)
	for config in LevelRegistry.implemented_levels():
		if only > 0 and config.number != only:
			continue
		await _place(config)
	quit()


func _place(config: LevelConfig) -> void:
	var level := (load(config.scene_path) as PackedScene).instantiate() as Node2D
	root.add_child(level)
	for _i in 6:
		await physics_frame
	var herbs: Array = level.find_children("*", "Area2D", true, false).filter(func(n: Node) -> bool: return n is HealingHerb)
	var route: PackedVector2Array = level.get("_route")
	if route.size() < 2:
		# Sin ruta guardada: línea recta de la salida al portal.
		route = PackedVector2Array([(level.get_node("Player") as Node2D).global_position, (level.get_node("ExitPortal") as Node2D).global_position])
	var wanted: Array = FRACTIONS if LevelDesignRules.min_herbs(config.number) > 0 else []
	var player := level.get_node("Player") as Player
	var spots: Array[Vector2] = []
	for fraction in wanted:
		var spot := _find_spot(level, route, float(fraction), -1.0 if player.inverted_gravity else 1.0)
		if spot == Vector2.INF:
			print("[AVISO] nivel %d: sin hueco para la cura del %d %%" % [config.number, int(float(fraction) * 100.0)])
		else:
			spots.append(spot)
	# Datos de las hierbas actuales antes de liberar el nivel.
	var existing: Array = []
	for herb in herbs:
		existing.append([String(herb.name), String(level.get_path_to(herb.get_parent()))])
	var parent_path := "."
	if not existing.is_empty():
		parent_path = existing[0][1]
	else:
		for child in level.get_children():
			if String(child.name).ends_with("Generated"):
				parent_path = String(child.name)
	var origin := (level.get_node(parent_path) as Node2D).global_position
	level.free()
	await physics_frame
	if spots.size() < wanted.size():
		print("[AVISO] nivel %d: no se modifica" % config.number)
		return
	_rewrite(config.scene_path, existing, parent_path, origin, spots)
	print("nivel %d: %d curas (antes %d) %s" % [config.number, spots.size(), existing.size(), str(spots)])


## Punto de la ruta a la fracción dada (por longitud).
func _route_point(route: PackedVector2Array, fraction: float) -> Vector2:
	var total := 0.0
	for i in range(1, route.size()):
		total += route[i - 1].distance_to(route[i])
	var left := total * clampf(fraction, 0.0, 1.0)
	for i in range(1, route.size()):
		var length := route[i - 1].distance_to(route[i])
		if left <= length:
			return route[i - 1].lerp(route[i], left / maxf(length, 0.001))
		left -= length
	return route[route.size() - 1]


func _find_spot(level: Node2D, route: PackedVector2Array, fraction: float, gravity: float) -> Vector2:
	var space := level.get_world_2d().direct_space_state
	# Primero con margen amplio alrededor de los peligros; si no, más ajustado.
	for margin in [90.0, 45.0, 16.0]:
		for step in 70:
			var offset := 0.002 * float((step + 1) / 2) * (1.0 if step % 2 == 0 else -1.0) * 2.0
			var point := _route_point(route, fraction + offset)
			var from := point + Vector2(0.0, -20.0 * gravity)
			if route.size() == 2:
				# Ruta recta: el apoyo puede estar más alto o más bajo que la línea.
				from.y = point.y - 200.0 * gravity
			var query := PhysicsRayQueryParameters2D.create(from, point + Vector2(0.0, 600.0 * gravity), 1)
			var hit := space.intersect_ray(query)
			if hit.is_empty() or not _is_firm(hit["collider"]):
				continue
			var spot := Vector2(point.x, float(hit["position"].y) - 34.0 * gravity).round()
			if _is_free(level, space, spot, gravity, margin):
				return spot
	return Vector2.INF


func _is_firm(body: Object) -> bool:
	# Suelo que no se mueve ni desaparece.
	if body is Platform:
		return (body as Platform).kind == Platform.Kind.STATIC and (body as Platform).conveyor_speed == 0.0
	return body is StaticBody2D and not (body is AnimatableBody2D) and not (body is SwitchGate)


func _is_free(level: Node2D, space: PhysicsDirectSpaceState2D, spot: Vector2, gravity: float, margin: float) -> bool:
	# Suelo a ambos lados (no al borde de un foso) y hueco libre encima.
	for dx in [-28.0, 28.0]:
		var below := PhysicsRayQueryParameters2D.create(spot + Vector2(dx, 0.0), spot + Vector2(dx, 48.0 * gravity), 1)
		if space.intersect_ray(below).is_empty():
			return false
	var shape := CircleShape2D.new()
	shape.radius = 18.0
	var box := PhysicsShapeQueryParameters2D.new()
	box.shape = shape
	box.transform = Transform2D(0.0, spot)
	box.collision_mask = 1
	if not space.intersect_shape(box, 1).is_empty():
		return false
	for node in level.find_children("*", "Node2D", true, false):
		var item := node as Node2D
		if not item.is_visible_in_tree():
			continue
		if item is Hazard or item.is_in_group("traps") or item.is_in_group("saws") or item.is_in_group("spikes"):
			if LevelDesignRules.trap_rect(item).grow(margin).has_point(spot):
				return false
		elif item is TrainingDummy and item.global_position.distance_to(spot) < margin + 60.0:
			return false
		elif (item is Checkpoint or item is LeverSwitch or item is GrabItem or item is ExitPortal) and item.global_position.distance_to(spot) < 90.0:
			return false
	return true


func _rewrite(path: String, existing: Array, parent_path: String, origin: Vector2, spots: Array[Vector2]) -> void:
	var text := FileAccess.get_file_as_string(path)
	var newline := "\r\n" if text.contains("\r\n") else "\n"
	text = text.replace("\r\n", "\n")
	var herb_id := ""
	var found := RegEx.create_from_string("path=\"" + HERB_PATH + "\" id=\"([^\"]+)\"").search(text)
	if found != null:
		herb_id = found.get_string(1)
	var blocks := text.split("\n\n")
	var kept: PackedStringArray = []
	var used := 0
	for block in blocks:
		var is_herb := false
		for entry in existing:
			if block.begins_with("[node name=\"%s\" " % entry[0]) and block.get_slice("\n", 0).contains("parent=\"%s\"" % entry[1]):
				is_herb = true
		if not is_herb:
			kept.append(block)
			continue
		if used < spots.size():
			var local := spots[used] - origin
			var position := "position = Vector2(%d, %d)" % [int(local.x), int(local.y)]
			var lines := block.strip_edges(false, true).split("\n")
			var replaced := false
			for i in lines.size():
				if lines[i].begins_with("position = "):
					lines[i] = position
					replaced = true
			if not replaced:
				lines.insert(1, position)
			kept.append("\n".join(lines))
			used += 1
	text = "\n\n".join(kept).strip_edges(false, true) + "\n"
	if used < spots.size():
		if herb_id.is_empty():
			herb_id = "90_herb"
			var at := text.find("[ext_resource")
			text = text.insert(at, "[ext_resource type=\"PackedScene\" path=\"%s\" id=\"%s\"]\n" % [HERB_PATH, herb_id])
		var extra := ""
		for index in range(used, spots.size()):
			var local := spots[index] - origin
			extra += "\n[node name=\"RouteHerb%d\" parent=\"%s\" instance=ExtResource(\"%s\")]\nposition = Vector2(%d, %d)\n" % [index, parent_path, herb_id, int(local.x), int(local.y)]
		var connections := text.find("\n[connection ")
		text = text + extra if connections < 0 else text.insert(connections, extra)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text.replace("\n", newline))
