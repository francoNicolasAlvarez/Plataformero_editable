extends SceneTree
## Nivel bonus 51 (2026-12-04): largo, plano sin patrón, todas las secciones y
## enemigos, construcción por tramos en todo el mapa, porcentaje y despedida.

var _failures: int = 0


func _init() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if condition:
		print("[OK] ", message)
	else:
		_failures += 1
		print("[FALLO] ", message)


func _wait_physics(frames: int) -> void:
	for frame in frames:
		await physics_frame


## Mayor hueco horizontal (x) y mayor subida (y) entre apoyos consecutivos.
func _widest_gap(node: Node2D, segment: Dictionary) -> Vector2:
	var x0 := float(segment["x0"])
	var x1 := x0 + float(segment["width"])
	# [izquierda, derecha, superficie]
	var supports: Array = [[x0, x0 + BonusBuilder.PAD, 640.0], [x1 - BonusBuilder.PAD, x1, 640.0]]
	for child in node.get_children():
		if not (child is CrumblingPlatform or child is TimedPlatform or child is SinkingPlatform or child is Platform or child is AnimatableBody2D):
			continue
		var body := child as Node2D
		if body.position.y >= 640.0:
			continue
		var size := Vector2(150.0, 24.0)
		var shape := body.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if shape != null and shape.shape is RectangleShape2D:
			size = (shape.shape as RectangleShape2D).size
		if "platform_size" in body:
			size = body.get("platform_size")
		supports.append([body.position.x - size.x * 0.5, body.position.x + size.x * 0.5, body.position.y - size.y * 0.5])
	supports.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var worst := Vector2.ZERO
	for index in range(1, supports.size()):
		worst.x = maxf(worst.x, supports[index][0] - supports[index - 1][1])
		worst.y = maxf(worst.y, supports[index - 1][2] - supports[index][2])
	return worst


func _run() -> void:
	var segments := BonusPlan.build()
	_check(BonusPlan.LENGTH >= 50.0 * 12000.0, "el mapa es 50 veces un nivel normal")
	var types := {}
	var kinds := {}
	var ambient := {}
	var layouts := {}
	var x := BonusPlan.START_PAD
	var contiguous := true
	for segment in segments:
		types[segment["type"]] = true
		ambient[segment["ambient"]] = true
		for kind in segment["enemies"]:
			kinds[kind] = true
		contiguous = contiguous and is_equal_approx(float(segment["x0"]), x)
		x += float(segment["width"])
	for portion in BonusPlan.PORTION_COUNT:
		var signature := ""
		for segment in segments:
			if segment["portion"] == portion:
				signature += "%s%d," % [segment["type"], int(segment["width"])]
		layouts[signature] = true
	_check(contiguous and is_equal_approx(x, BonusPlan.LENGTH - BonusPlan.END_PAD), "las secciones cubren el mapa sin huecos")
	_check(types.size() == BonusPlan.SECTIONS.size(), "aparecen todos los tipos de sección")
	_check(kinds.size() == BonusPlan.ENEMIES.size(), "aparecen todos los enemigos")
	_check(ambient.size() == BonusPlan.AMBIENT.size(), "aparecen murciélagos, águilas y centinelas")
	_check(layouts.size() == BonusPlan.PORTION_COUNT, "ninguna porción de 5 % repite su reparto")

	var level := (load("res://scenes/bonus/bonus_level.tscn") as PackedScene).instantiate() as BonusLevel
	root.add_child(level)
	current_scene = level
	await _wait_physics(10)
	_check(level.built.has("start") and level.built.has(0), "se construye el principio")
	_check(get_nodes_in_group("checkpoints").is_empty(), "sin puntos de control")
	_check(get_nodes_in_group("healing_pickups").is_empty() and get_nodes_in_group("healing_herbs").is_empty(), "sin curas")
	# Construye cada sección una vez (detecta errores en todos los tipos).
	var empty: Array = []
	var bad_gaps: Array = []
	var springs := 0
	for index in segments.size():
		var holder := Node2D.new()
		level.add_child(holder)
		var node := BonusBuilder.build(holder, segments[index], index)
		if node.get_child_count() < 4:
			empty.append(index)
		for child in node.get_children():
			if child is GrabItem and (child as GrabItem).respawn_time == 0.0:
				springs += 1
		if index % 20 == 19:
			await _wait_physics(1)
		if segments[index]["type"] in ["crumbling", "floating", "moving", "vanishing", "sinking"]:
			var gap := _widest_gap(node, segments[index])
			if gap.x > 260.0 or gap.y > 200.0:
				bad_gaps.append([index, gap])
		holder.free()
	_check(empty.is_empty(), "las %d secciones se construyen" % segments.size())
	_check(springs == segments.size(), "un resorte consumible por sección")
	_check(bad_gaps.is_empty(), "sin huecos imposibles en los tramos sin suelo %s" % [bad_gaps.slice(0, 3)])

	level.player.global_position = Vector2(BonusPlan.LENGTH * 0.5, 100.0)
	await process_frame
	await process_frame
	_check(level.built.size() <= 9, "solo se mantiene lo cercano al jugador")
	_check(absf(level.progress_percent() - 50.0) < 0.1, "porcentaje a mitad de mapa")
	_check(BonusLevel.format_percent(12.345678) == "12,35 %", "porcentaje con centésimas")
	level.player.health.take_damage(9999)
	await _wait_physics(3)
	_check(level.is_run_over() and level.has_node("DeathScreen/Box/Percent"), "al morir se muestra el porcentaje")
	level.free()

	var ending := (load("res://scenes/ui/bonus_ending.tscn") as PackedScene).instantiate()
	root.add_child(ending)
	await _wait_physics(3)
	_check((ending.get_node("Signature") as Label).text == "Franco Nicolas Alvarez San Emeterio", "firma del autor")
	_check((ending.get_node("Message") as Label).text.begins_with("Muchas gracias por llegar hasta aquí"), "mensaje corregido")
	ending.free()

	# Portal final: negro y despedida.
	var last := (load("res://scenes/bonus/bonus_level.tscn") as PackedScene).instantiate() as BonusLevel
	root.add_child(last)
	current_scene = last
	await _wait_physics(5)
	last.player.global_position = last.portal.position + Vector2(-60.0, 0.0)
	Input.action_press("move_right")
	for frame in 240:
		await physics_frame
		if current_scene != null and current_scene.name == "BonusEnding":
			break
	Input.action_release("move_right")
	_check(current_scene != null and current_scene.name == "BonusEnding", "el portal lleva a la despedida")

	# Desbloqueo: se abre al terminar el juego y sobrevive a una partida nueva.
	var save: GDScript = load("res://scripts/core/save_game.gd")
	save.set("bonus_unlocked", false)
	_check(not save.call("is_bonus_unlocked"), "bonus cerrado antes de terminar")
	save.call("finish_game")
	save.call("begin_new_run")
	_check(save.call("is_bonus_unlocked"), "bonus abierto tras terminar el juego")

	print("Fallos: %d" % _failures)
	quit(1 if _failures > 0 else 0)
