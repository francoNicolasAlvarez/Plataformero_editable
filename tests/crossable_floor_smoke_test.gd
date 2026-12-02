extends SceneTree
## Ningún hueco imposible (2026-12-02): en los niveles lineales 31-40 se recorre
## el nivel de izquierda a derecha buscando apoyos al alcance (superficies entre
## y=400 e y=720) y se exige que ningún tramo sin apoyo supere un salto (250 px).
## Encontró un final de 460 px en la sección sobre lava del 8-1.
## Ejecutar con:
## godot --headless --path . --script res://tests/crossable_floor_smoke_test.gd

const STEP := 10.0
const MAX_GAP := 250.0

var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for number in range(31, 41):
		var level := (load(LevelRegistry.scene_path_for(number)) as PackedScene).instantiate() as Node2D
		root.add_child(level)
		for _frame in 6:
			await physics_frame
		var space := level.get_world_2d().direct_space_state
		var x := (level.get_node("Player") as Node2D).global_position.x
		var end := (level.get_node("ExitPortal") as Node2D).global_position.x
		var gap := 0.0
		var widest := 0.0
		var where := 0.0
		while x <= end:
			var query := PhysicsRayQueryParameters2D.create(Vector2(x, 400.0), Vector2(x, 720.0), 1)
			if space.intersect_ray(query).is_empty():
				gap += STEP
				if gap > widest:
					widest = gap
					where = x
			else:
				gap = 0.0
			x += STEP
		_check(widest <= MAX_GAP, "Nivel %d: el hueco más ancho mide %d px (en x=%d)" % [number, int(widest), int(where)])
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
