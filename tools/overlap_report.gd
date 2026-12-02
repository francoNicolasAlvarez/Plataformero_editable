extends SceneTree
## Lista, por nivel, los enemigos que comparten espacio con una trampa (R12).
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	for config in LevelRegistry.implemented_levels():
		var level := (load(config.scene_path) as PackedScene).instantiate()
		root.add_child(level)
		for _frame in 6:
			await physics_frame
		var found := LevelDesignRules.enemy_trap_overlaps(level)
		print("nivel %d: %d" % [config.number, found.size()])
		for item in found:
			print("   ", item)
		level.queue_free()
		await physics_frame
	quit(0)
