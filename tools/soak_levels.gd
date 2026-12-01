extends SceneTree
## Prueba de resistencia (2026-12-01): carga cada nivel, mantiene el jugador
## corriendo con saltos periódicos durante ~20 s simulados y avisa de errores
## de script (salen por la consola), jugador atascado o caído fuera del mapa.
## Uso: godot --headless --path . --script res://tools/soak_levels.gd [-- N]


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
		var level := (load(config.scene_path) as PackedScene).instantiate()
		root.add_child(level)
		var player := level.get_node("Player") as Player
		var start_x := player.global_position.x
		print("--- nivel %d" % config.number)
		Input.action_press("move_right")
		var deaths := [0]
		player.health.died.connect(func() -> void: deaths[0] += 1)
		var max_x := start_x
		for frame in 1200:
			await physics_frame
			if frame % 90 == 40:
				Input.action_press("jump")
			elif frame % 90 == 60:
				Input.action_release("jump")
			max_x = maxf(max_x, player.global_position.x)
		Input.action_release("move_right")
		Input.action_release("jump")
		print("nivel %d: avanzó %d px, muertes %d" % [config.number, int(max_x - start_x), deaths[0]])
		level.queue_free()
		await physics_frame
	quit(0)
