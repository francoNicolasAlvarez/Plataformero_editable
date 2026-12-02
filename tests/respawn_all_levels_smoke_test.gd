extends SceneTree
## Muerte y reaparición en TODOS los niveles (2026-12-02): al morir se reinician
## trampas, enemigos y objetos (`_reset_hazards`) y el jugador vuelve vivo. Detecta
## fallos de reinicio como el de la mina de proximidad.
## Ejecutar con:
## godot --headless --path . --script res://tests/respawn_all_levels_smoke_test.gd

var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for config in LevelRegistry.implemented_levels():
		var level := (load(config.scene_path) as PackedScene).instantiate()
		root.add_child(level)
		var player := level.get_node("Player") as Player
		for _frame in 20:
			await physics_frame
		var spawn := player.global_position
		player.take_damage(9999)
		var died := player.health.is_dead
		for _frame in 110:
			await physics_frame
		_check(died and not player.health.is_dead and player.health.current_health == player.health.max_health and player.global_position.distance_to(spawn) < 200.0,
			"Nivel %d: muere y reaparece sano en el inicio (a %d px)" % [config.number, int(player.global_position.distance_to(spawn))])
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
