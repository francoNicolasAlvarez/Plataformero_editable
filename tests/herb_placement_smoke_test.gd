extends SceneTree
## Curas (2026-12-04): dos por nivel, hacia el 30 % y el 70 % del recorrido
## (ninguna en el 7-5, de un solo golpe).

var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for config in LevelRegistry.implemented_levels():
		var level := (load(config.scene_path) as PackedScene).instantiate() as Node2D
		root.add_child(level)
		for _i in 3:
			await physics_frame
		var herbs: Array = level.find_children("*", "Area2D", true, false).filter(func(n: Node) -> bool: return n is HealingHerb)
		if LevelDesignRules.min_herbs(config.number) == 0:
			_check(herbs.is_empty(), "Nivel %d: sin curas" % config.number)
		else:
			var route: PackedVector2Array = level.get("_route")
			if route.size() < 2:
				route = PackedVector2Array([(level.get_node("Player") as Node2D).global_position, (level.get_node("ExitPortal") as Node2D).global_position])
				level.call("set_route", route)
			var fractions: Array = []
			for herb in herbs:
				fractions.append(level.call("route_progress", (herb as Node2D).global_position))
			fractions.sort()
			var ok := fractions.size() == 2 and absf(float(fractions[0]) - 0.3) <= 0.15 and absf(float(fractions[1]) - 0.7) <= 0.15
			_check(ok, "Nivel %d: curas al 30 y 70 %% %s" % [config.number, str(fractions.map(func(f: float) -> int: return roundi(f * 100.0)))])
		level.queue_free()
		await physics_frame
	print("")
	print("Comprobaciones: %d | Fallos: %d" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		print("[OK]    ", message)
	else:
		_failures += 1
		print("[FALLO] ", message)
