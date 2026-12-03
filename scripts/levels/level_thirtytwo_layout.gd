class_name LevelThirtytwoLayout
extends RefCounted
## 2026-12-03: 2100 px más (~15 %) con perseguidores y enemigos nuevos.
## Nivel 32 (2026-12-01): "PORTALES" (7-2). Presenta los portales enlazados:
## muros de 460 px que solo se pasan por el par de portales y fosos de 470 px
## que también se cruzan con una isla intermedia (el portal es el atajo). Con
## torretas, drones, láseres y suelo eléctrico en los tramos intermedios.
## 14 500 px, 12 segmentos.

const WIDTH := 16600.0
const G := LabKit.GROUND
const FIRST_X := 1250.0
const KINDS := ["wall_portal", "turret", "pit_portal", "drone", "rest", "wall_portal", "fences", "fire", "fire_cont", "fire_cont", "fire_cont", "pit_portal", "chase", "tesla"]
const FIRE_THREATS := 2
const CHECKPOINT_SLOT := 4
const PORTAL_POSITION := Vector2(WIDTH - 250.0, G - 60.0)


static func route() -> PackedVector2Array:
	return PackedVector2Array([Vector2(150.0, G - 24.0), Vector2(PORTAL_POSITION.x, G - 24.0)])


static func build(level: Node2D) -> void:
	var world := LabKit.start(level, "LevelThirtytwoGenerated", WIDTH, 1)
	var gaps := LabKit.sequence(world, KINDS, FIRST_X, "Warp", 1, FIRE_THREATS, 1)
	LabKit.ground_with_gaps(world, WIDTH, gaps)
	LabKit.fillers(world, KINDS, FIRST_X, "Warp", CHECKPOINT_SLOT)
	LevelKit.checkpoint(world, FIRST_X + LabKit.SLOT * float(CHECKPOINT_SLOT) + 525.0, G)
	LevelKit.herb(world, FIRST_X + LabKit.SLOT * 1.0 + 150.0, G)
	LevelKit.herb(world, FIRST_X + LabKit.SLOT * 6.0 + 150.0, G)
	LabKit.finish(level, world, WIDTH, Vector2(150.0, G - 30.0), PORTAL_POSITION, route())
