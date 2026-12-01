extends SceneTree
## Mide cada nivel implementado (2026-12-01): ancho, longitud de ruta, enemigos,
## trampas, plataformas y densidades por 1000 px de ruta. Sirve para calibrar
## los niveles nuevos con los anteriores (ver DISENO_NIVELES.md, "Métricas").
## Uso: godot --headless --path . --script res://tools/level_metrics.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("nivel;ancho;alto;ruta;enemigos;disparan;trampas;plataformas;moviles;hierbas;enem_1000;trampas_1000;plat_1000")
	for config in LevelRegistry.implemented_levels():
		var level := (load(config.scene_path) as PackedScene).instantiate()
		root.add_child(level)
		for _frame in 8:
			await physics_frame
		var camera := level.get_node("Camera") as Camera2D
		var width := float(camera.limit_right - camera.limit_left)
		var height := float(camera.limit_bottom - camera.limit_top)
		var route_length: float = level._route_length
		if route_length <= 0.0:
			route_length = width
		var enemies := 0
		var shooters := 0
		for enemy in get_nodes_in_group("enemies"):
			if level.is_ancestor_of(enemy):
				enemies += 1
				if enemy is RangedEnemy:
					shooters += 1
		var traps := 0
		for group in ["hazards", "saws", "spikes", "traps"]:
			for node in get_nodes_in_group(group):
				if level.is_ancestor_of(node):
					traps += 1
		var platforms := 0
		var moving := 0
		for node in level.find_children("*", "Platform", true, false):
			platforms += 1
			if (node as Platform).kind != Platform.Kind.STATIC:
				moving += 1
		var herbs := LevelDesignRules.count_in_level(level, "healing_pickups")
		var per_k := 1000.0 / maxf(route_length, 1.0)
		print("%d;%d;%d;%d;%d;%d;%d;%d;%d;%d;%.2f;%.2f;%.2f" % [config.number, width, height, route_length, enemies, shooters, traps, platforms, moving, herbs, enemies * per_k, traps * per_k, platforms * per_k])
		level.queue_free()
		await physics_frame
	quit(0)
