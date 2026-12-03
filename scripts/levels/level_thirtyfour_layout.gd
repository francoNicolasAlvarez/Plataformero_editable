class_name LevelThirtyfourLayout
extends RefCounted
## 2026-12-03: 2100 px más (~15 %) con perseguidores y enemigos nuevos.
## Nivel 34 (2026-12-01): "CORTOCIRCUITO" (7-4). Dos TRAMOS DE FUEGO de 3 200 px
## (suelo eléctrico, una sola plataforma segura en el centro, 4 amenazas
## encima), cintas con láser, drones bombarderos, torretas y láseres. El más largo
## del mundo: 15 500 px.

const WIDTH := 17600.0
const G := LabKit.GROUND
const FIRST_X := 1250.0
const KINDS := ["fire", "fire_cont", "fire_cont", "fire_cont", "belt", "drone", "rest", "turret", "fire", "fire_cont", "fire_cont", "fire_cont", "belt", "chase", "tesla"]
const FIRE_THREATS := 4
const CHECKPOINT_SLOT := 6
const PORTAL_POSITION := Vector2(WIDTH - 250.0, G - 60.0)


static func route() -> PackedVector2Array:
	return PackedVector2Array([Vector2(150.0, G - 24.0), Vector2(PORTAL_POSITION.x, G - 24.0)])


static func build(level: Node2D) -> void:
	var world := LabKit.start(level, "LevelThirtyfourGenerated", WIDTH, 3)
	var gaps := LabKit.sequence(world, KINDS, FIRST_X, "Short", 2, FIRE_THREATS, 3)
	LabKit.ground_with_gaps(world, WIDTH, gaps)
	LabKit.fillers(world, KINDS, FIRST_X, "Short", CHECKPOINT_SLOT)
	LevelKit.checkpoint(world, FIRST_X + LabKit.SLOT * float(CHECKPOINT_SLOT) + 525.0, G)
	LevelKit.herb(world, FIRST_X + LabKit.SLOT * 5.0 + 525.0, G)
	LevelKit.herb(world, FIRST_X + LabKit.SLOT * 7.0 + 330.0, G)
	# Camino secundario superior con plataformas móviles (2026-12-03).
	LabKit.skyway(world, FIRST_X + LabKit.SLOT * 4.0, 4, "Way", false)
	LabKit.finish(level, world, WIDTH, Vector2(150.0, G - 30.0), PORTAL_POSITION, route())
