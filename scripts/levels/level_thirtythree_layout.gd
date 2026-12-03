class_name LevelThirtythreeLayout
extends RefCounted
## 2026-12-03: 2100 px más (~15 %) con perseguidores y enemigos nuevos.
## Nivel 33 (2026-12-01): "GRAVEDAD" (7-3). Zonas de gravedad invertida por
## tramos: cada una cubre un suelo de pinchos, se vuela al techo, se camina por
## él saltando las vallas láser y se cae al salir sobre suelo seguro. Entre
## zonas hay un tramo de fuego, torretas, drones y láseres en suelo normal.
## 14 500 px, techo continuo desde x=1000.

const WIDTH := 16600.0
const G := LabKit.GROUND
const FIRST_X := 1250.0
const KINDS := ["fire", "fire_cont", "fire_cont", "fire_cont", "rest", "gravity", "drone", "gravity", "turret", "gravity", "fences", "drone", "chase", "tesla"]
const FIRE_THREATS := 3
const CHECKPOINT_SLOT := 4
const PORTAL_POSITION := Vector2(WIDTH - 250.0, G - 60.0)


static func route() -> PackedVector2Array:
	return PackedVector2Array([Vector2(150.0, G - 24.0), Vector2(PORTAL_POSITION.x, G - 24.0)])


static func build(level: Node2D) -> void:
	var world := LabKit.start(level, "LevelThirtythreeGenerated", WIDTH, 2)
	LevelKit.ground(world, 0.0, WIDTH, LabKit.FLOOR)
	TowerKit.block(world, Rect2(1000.0, LabKit.CEILING_Y, WIDTH - 1300.0, LabKit.CEILING_THICKNESS), "LabCeiling", LabKit.PANEL_DARK)
	LabKit.sequence(world, KINDS, FIRST_X, "Grav", 1, FIRE_THREATS, 2)
	LabKit.fillers(world, KINDS, FIRST_X, "Grav", CHECKPOINT_SLOT)
	LevelKit.checkpoint(world, FIRST_X + LabKit.SLOT * float(CHECKPOINT_SLOT) + 525.0, G)
	LevelKit.herb(world, FIRST_X + LabKit.SLOT * 6.0 + 525.0, G)
	LevelKit.herb(world, FIRST_X + LabKit.SLOT * 10.0 + 100.0, G)
	LabKit.finish(level, world, WIDTH, Vector2(150.0, G - 30.0), PORTAL_POSITION, route())
