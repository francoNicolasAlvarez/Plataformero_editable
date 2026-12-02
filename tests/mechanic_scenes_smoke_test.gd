extends SceneTree
## Escenas de mecánicas (2026-11-27): todas las trampas, zonas, interruptores y
## generadores que antes solo se creaban por código tienen escena propia para
## arrastrarlas en el editor. Este test instancia cada una dentro de un nivel
## real, la deja funcionar y comprueba que sigue viva, que su script es el
## correcto y que se ha construido (tiene hijos o efecto).
## Ejecutar con:
## godot --headless --path . --script res://tests/mechanic_scenes_smoke_test.gd

const SCENES := {
	"res://scenes/world/steam_vent.tscn": "SteamVent",
	"res://scenes/world/crumbling_platform.tscn": "CrumblingPlatform",
	"res://scenes/world/dark_zone.tscn": "DarkZone",
	"res://scenes/world/updraft_zone.tscn": "UpdraftZone",
	"res://scenes/world/timed_platform.tscn": "TimedPlatform",
	"res://scenes/world/crusher_trap.tscn": "CrusherTrap",
	"res://scenes/world/lever_switch.tscn": "LeverSwitch",
	"res://scenes/world/switch_gate.tscn": "SwitchGate",
	"res://scenes/world/floor_button.tscn": "FloorButton",
	"res://scenes/world/drawbridge.tscn": "Drawbridge",
	"res://scenes/world/wall_cannon.tscn": "WallCannon",
	"res://scenes/world/catapult.tscn": "Catapult",
	"res://scenes/world/gravity_zone.tscn": "GravityZone",
	"res://scenes/world/key_pickup.tscn": "KeyPickup",
	"res://scenes/world/victory_condition.tscn": "VictoryCondition",
	"res://scenes/world/channel_lock.tscn": "ChannelLock",
	"res://scenes/world/geyser.tscn": "Geyser",
	"res://scenes/world/laser_beam.tscn": "LaserBeam",
	"res://scenes/world/linked_portal.tscn": "LinkedPortal",
	"res://scenes/world/electric_floor.tscn": "ElectricFloor",
	"res://scenes/world/lava_floor.tscn": "LavaFloor",
	"res://scenes/world/sinking_platform.tscn": "SinkingPlatform",
	"res://scenes/world/chase_lava.tscn": "ChaseLava",
	"res://scenes/world/channel_reveal.tscn": "ChannelReveal",
	"res://scenes/world/grab_item.tscn": "GrabItem",
	"res://scenes/world/rockfall_spawner.tscn": "RockfallSpawner",
	"res://scenes/world/wind_field.tscn": "WindField",
	"res://scenes/enemies/flying_spawner.tscn": "FlyingSpawner",
	"res://scenes/enemies/vacuum_sentry.tscn": "VacuumSentry",
}
## Sin hijos propios a propósito: solo vigilan o generan cuando toca, o se
## dibujan con `_draw()` (cañón y catapulta).
const MAY_BE_EMPTY := ["VictoryCondition", "RockfallSpawner", "FlyingSpawner", "WindField", "WallCannon", "Catapult", "Geyser", "LavaFloor", "ChaseLava", "LaserBeam", "LinkedPortal", "ElectricFloor"]

var _failures: int = 0
var _checks: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var level: Node2D = (load("res://scenes/levels/level_two.tscn") as PackedScene).instantiate()
	root.add_child(level)
	for _frame in 10:
		await physics_frame
	var nodes := {}
	var x := 3000.0
	for path in SCENES:
		var scene := load(path) as PackedScene
		_check(scene != null, "%s carga" % path.get_file())
		if scene == null:
			continue
		var node := scene.instantiate() as Node2D
		node.position = Vector2(x, 400.0)
		x += 260.0
		level.add_child(node)
		nodes[path] = node
	for _frame in 40:
		await physics_frame
	for path in nodes:
		var node: Node2D = nodes[path]
		var expected: String = SCENES[path]
		var alive := is_instance_valid(node) and node.is_inside_tree()
		_check(alive, "%s sigue viva tras 40 frames" % expected)
		if not alive:
			continue
		var script := node.get_script() as Script
		_check(script != null and script.get_global_name() == expected, "%s usa su script (%s)" % [expected, script.get_global_name() if script else "-"])
		if not MAY_BE_EMPTY.has(expected):
			_check(node.get_child_count() > 0, "%s se construye sola (%d hijos)" % [expected, node.get_child_count()])
	level.set_process(false)
	level.queue_free()
	await process_frame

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
