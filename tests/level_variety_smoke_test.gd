extends SceneTree
## Variedad y rótulos (2026-12-02): todos los niveles muestran su nombre en el
## HUD (los 31-40 salían sin nombre) y los niveles de las zonas 7 y 8 no son
## copias unos de otros (cielo propio y disposición de objetos distinta).
## Ejecutar con:
## godot --headless --path . --script res://tests/level_variety_smoke_test.gd

var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var skies := {}
	var layouts := {}
	for config in LevelRegistry.implemented_levels():
		var level := (load(config.scene_path) as PackedScene).instantiate()
		root.add_child(level)
		for _frame in 3:
			await physics_frame
		var shown := false
		for label in level.get_node("HUD").find_children("*", "Label", true, false):
			if (label as Label).text.contains(config.display_name):
				shown = true
				break
		_check(shown, "Nivel %d: el HUD muestra su nombre (%s)" % [config.number, config.display_name])
		var music := Sfx._build_music(config.number)
		_check(music != null and music.data.size() > 0, "Nivel %d: tiene pista de música" % config.number)
		if config.number >= 31:
			var sky := level.find_child("SkyBackdrop", true, false) as TextureRect
			var texture := sky.texture as GradientTexture2D
			skies[config.number] = str(texture.gradient.colors)
			layouts[config.number] = _layout(level)
		level.queue_free()
		await physics_frame
	for world_first in [31, 36]:
		var numbers := range(world_first, world_first + 5)
		var unique_skies := {}
		for number in numbers:
			unique_skies[skies.get(number, "")] = true
		_check(unique_skies.size() == 5, "Zona %d: cinco cielos distintos (%d)" % [(world_first - 1) / 5 + 1, unique_skies.size()])
		for i in numbers.size():
			for j in range(i + 1, numbers.size()):
				var shared := _shared(layouts[numbers[i]], layouts[numbers[j]])
				_check(shared < 0.6, "Niveles %d y %d: disposiciones distintas (%d %% en común)" % [numbers[i], numbers[j], int(shared * 100.0)])
	print("")
	print("Comprobaciones: %d | Fallos: %d" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


## Trampas y enemigos como "tipo@x" (x en tramos de 50 px).
func _layout(level: Node) -> Dictionary:
	var result := {}
	for group in ["hazards", "enemies", "saws", "spikes"]:
		for node in get_nodes_in_group(group):
			if level.is_ancestor_of(node) and node is Node2D and (node as CanvasItem).is_visible_in_tree():
				var script := node.get_script() as Script
				var kind: String = script.resource_path.get_file() if script != null else String(group)
				result["%s@%d" % [kind, int((node as Node2D).global_position.x / 50.0)]] = true
	return result


## Fracción del nivel más pequeño que coincide con el otro.
func _shared(a: Dictionary, b: Dictionary) -> float:
	var common := 0
	for key in a:
		if b.has(key):
			common += 1
	return float(common) / float(maxi(1, mini(a.size(), b.size())))


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		print("[OK]    ", message)
	else:
		_failures += 1
		print("[FALLO] ", message)
