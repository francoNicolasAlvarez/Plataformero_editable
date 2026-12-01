extends SceneTree
## Convierte los niveles generados por código en escenas editables a mano.
## Lee `scenes/levels/generated/level_*.tscn` (los niveles originales, que
## ejecutan su generador) y escribe `scenes/levels/level_*.tscn` (escenas
## normales con todos los objetos colocados). Uso:
##
##   godot --headless --path . --import
##   godot --headless --path . --script res://tools/bake_levels.gd
##
## Con un argumento se hornea un solo nivel (número): `-- 12`.
##
## Protección (2026-11-27): las escenas horneadas son la fuente de verdad (se
## editan a mano y tienen ajustes que los generadores ya no reflejan). Si la
## escena de destino YA EXISTE no se sobrescribe y se avisa; para forzarlo hay
## que añadir `--force` (`-- 12 --force`). Úsalo solo con niveles nuevos o
## cuando quieras descartar a propósito las ediciones de esa escena.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only := -1
	var force := false
	for arg in OS.get_cmdline_user_args():
		if arg == "--force":
			force = true
		elif arg.is_valid_int():
			only = int(arg)
	var failures := 0
	var skipped := 0
	for config in LevelRegistry.implemented_levels():
		if only > 0 and config.number != only:
			continue
		if not force and FileAccess.file_exists(config.scene_path):
			skipped += 1
			print("[SALTADO] nivel %d: %s ya existe (usa --force para sobrescribirla)" % [config.number, config.scene_path])
			continue
		var source := config.scene_path.replace("res://scenes/levels/", "res://scenes/levels/generated/")
		var level := (load(source) as PackedScene).instantiate()
		root.add_child(level)
		var err := LevelBaker.bake(level, config.scene_path)
		if err == OK:
			print("[OK]    nivel %d horneado -> %s" % [config.number, config.scene_path])
		else:
			failures += 1
			print("[FALLO] nivel %d (error %d)" % [config.number, err])
		# Regla general de enemigos (R1/R2/R10): avisa si alguno queda junto al
		# inicio; la cámara necesita unos frames para colocarse.
		for _frame in 5:
			await physics_frame
		for problem in LevelDesignRules.enemy_spawn_violations(level):
			print("[AVISO] nivel %d: %s" % [config.number, problem])
		root.remove_child(level)
		level.free()
		await process_frame
	if skipped > 0:
		print("%d escenas no se tocaron: las escenas horneadas son la fuente de verdad." % skipped)
	quit(1 if failures > 0 else 0)
