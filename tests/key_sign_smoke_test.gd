extends SceneTree
## Carteles de llaves del nivel 6-3 (2026-12-04): apuntan a su llave y se tachan.

var _failures: int = 0


func _init() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if condition:
		print("[OK] ", message)
	else:
		_failures += 1
		print("[FALLO] ", message)


func _run() -> void:
	var level := (load("res://scenes/levels/level_twentyeight.tscn") as PackedScene).instantiate()
	root.add_child(level)
	current_scene = level
	for frame in 5:
		await physics_frame
	var signs := get_nodes_in_group("key_signs")
	_check(signs.size() == get_nodes_in_group("keys").size(), "un cartel por llave")
	var start: Vector2 = level.get_meta("start_point")
	for node in signs:
		var sign_node := node as KeySign
		var key := sign_node.target_key() as KeyPickup
		_check(key != null, "%s señala una llave" % sign_node.name)
		_check(absf(sign_node.global_position.x - start.x) < 500.0, "%s está al principio" % sign_node.name)
		_check(sign_node.arrow_direction().dot((key.global_position - sign_node.global_position).normalized()) > 0.9, "%s apunta hacia ella" % sign_node.name)
		_check(not sign_node.crossed, "%s sin tachar" % sign_node.name)
	var first := signs[0] as KeySign
	(first.target_key() as KeyPickup)._on_body_entered(level.get_node("Player") as Node2D)
	await process_frame
	await process_frame
	_check(first.crossed and not (signs[1] as KeySign).crossed, "solo se tacha el de la llave recogida")
	print("Fallos: %d" % _failures)
	quit(1 if _failures > 0 else 0)
