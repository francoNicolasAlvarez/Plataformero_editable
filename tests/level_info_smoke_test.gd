extends SceneTree
## Ficha "Info de nivel" y diseños del HUD (2026-12-03).

var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for config in LevelRegistry.implemented_levels():
		_check(LevelGuide.features_for(config.number).size() >= 2, "Nivel %d: la ficha tiene contenido" % config.number)
	_check(_has(LevelGuide.features_for(35), "Un solo golpe"), "35: la ficha avisa de la regla de un golpe")
	_check(_has(LevelGuide.features_for(11), "Viento"), "11: la ficha explica el viento")
	_check(_has(LevelGuide.features_for(28), "Sin punto de control"), "28: la ficha avisa de que no hay control")

	var menu := (load("res://scenes/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await process_frame
	var toggle := menu.find_child("InfoModeButton", true, false) as Button
	var level_button := menu.find_child("Level11Button", true, false) as Button
	_check(toggle != null and toggle.text == "INFO DE NIVEL", "Hay un botón INFO DE NIVEL")
	toggle.button_pressed = true
	level_button.pressed.emit()
	await process_frame
	var popup := menu.find_child("LevelInfoPopup", true, false) as LevelInfoPopup
	_check(popup != null and popup.visible and popup.feature_count() >= 2, "Pulsar un nivel abre su ficha")
	popup.close()
	_check(not popup.visible, "La ficha se cierra")

	var styles := {}
	for config in LevelRegistry.implemented_levels():
		var level := (load(config.scene_path) as PackedScene).instantiate()
		styles[HudTheme.for_level(level, config.number)] = true
		level.free()
	_check(styles.size() == 3, "Los niveles usan los tres diseños de HUD (%d)" % styles.size())
	_check(HudTheme.for_color(Color("#d0661f")) != HudTheme.for_color(Color("#4fa3d9")), "Cielo cálido y frío usan diseños distintos")
	print("")
	print("Comprobaciones: %d | Fallos: %d" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _has(features: Array, title: String) -> bool:
	return features.any(func(f: Dictionary) -> bool: return f["title"] == title)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		print("[OK]    ", message)
	else:
		_failures += 1
		print("[FALLO] ", message)
