class_name LevelThirtythreeLayout
extends RefCounted
## Nivel 33 (2026-12-01): "GRAVEDAD" (7-3). Zonas de gravedad invertida por
## tramos: cada una cubre un suelo eléctrico, se vuela al techo, se camina por
## él saltando las vallas láser y se cae al salir sobre suelo seguro. Entre
## zonas hay torretas, drones y láseres en suelo normal. 13 600 px, techo
## continuo desde x=1000.

const WIDTH := 13600.0
const G := LabKit.GROUND
const FIRST_X := 1250.0
const KINDS := ["gravity", "turret", "gravity", "drone", "fences", "rest", "gravity", "gate", "turret", "gravity", "drone", "fences"]
const CHECKPOINT_SLOT := 5
const PORTAL_POSITION := Vector2(WIDTH - 250.0, G - 60.0)


static func route() -> PackedVector2Array:
	return PackedVector2Array([Vector2(150.0, G - 24.0), Vector2(PORTAL_POSITION.x, G - 24.0)])


static func build(level: Node2D) -> void:
	var world := LabKit.start(level, "LevelThirtythreeGenerated", WIDTH)
	LevelKit.ground(world, 0.0, WIDTH, LabKit.FLOOR)
	TowerKit.block(world, Rect2(1000.0, LabKit.CEILING_Y, WIDTH - 1300.0, LabKit.CEILING_THICKNESS), "LabCeiling", LabKit.PANEL_DARK)
	LabKit.sequence(world, KINDS, FIRST_X, "Grav", 1)
	LabKit.fillers(world, KINDS, FIRST_X, "Grav", CHECKPOINT_SLOT)
	LevelKit.checkpoint(world, FIRST_X + LabKit.SLOT * float(CHECKPOINT_SLOT) + 525.0, G)
	LevelKit.herb(world, FIRST_X + LabKit.SLOT * 3.0 + 525.0, G)
	LevelKit.herb(world, FIRST_X + LabKit.SLOT * 8.0 + 100.0, G)
	LabKit.finish(level, world, WIDTH, Vector2(150.0, G - 30.0), PORTAL_POSITION, route())
