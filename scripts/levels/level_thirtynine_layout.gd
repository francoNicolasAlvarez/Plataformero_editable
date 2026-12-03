class_name LevelThirtynineLayout
extends RefCounted
## 2026-12-03: 2100 px más (~15 %) con perseguidores y enemigos nuevos.
## Nivel 39 (2026-12-02): "CASCADA DE ROCAS" (8-4), mundo 8 VOLCÁN. Lluvia de rocas, hundimientos y DOS tramos de lava de 3 200 px con 4 amenazas cada uno.
## Segmentos de 1050 px de `VolcanoKit` (ver `LabKit` para la filosofía): 15500 px,
## un control a mitad, enemigos de suelo entre ranuras, tramos de lava de 3 200 px
## con una plataforma segura central y 4 amenaza(s) encima (1 en el 8-1, +1 por nivel).

const WIDTH := 17600.0
const G := VolcanoKit.GROUND
const FIRST_X := 1250.0
const KINDS := ["rocks", "fire", "fire_cont", "fire_cont", "fire_cont", "rest", "sink", "elementals", "fire", "fire_cont", "fire_cont", "fire_cont", "geysers", "chase", "magma"]
const FIRE_THREATS := 4
const CHECKPOINT_SLOT := 5
const PORTAL_POSITION := Vector2(WIDTH - 250.0, G - 60.0)


static func route() -> PackedVector2Array:
	return PackedVector2Array([Vector2(150.0, G - 24.0), Vector2(PORTAL_POSITION.x, G - 24.0)])


static func build(level: Node2D) -> void:
	var world := VolcanoKit.start(level, "LevelThirtynineGenerated", WIDTH, 3)
	var gaps := VolcanoKit.sequence(world, KINDS, FIRST_X, "Ash", 1, FIRE_THREATS, 3, WIDTH)
	LabKit.ground_with_gaps(world, WIDTH, gaps, VolcanoKit.FLOOR)
	LabKit.fillers(world, KINDS, FIRST_X, "Ash", CHECKPOINT_SLOT)
	VolcanoKit.limit_vent_mages(world)
	LevelKit.checkpoint(world, FIRST_X + LabKit.SLOT * float(CHECKPOINT_SLOT) + 525.0, G)
	LevelKit.herb(world, FIRST_X + LabKit.SLOT * 0.0 + 400.0, G)
	VolcanoKit.ambient_rocks(world, KINDS, FIRST_X)
	# Camino secundario superior con plataformas móviles (2026-12-03).
	LabKit.skyway(world, FIRST_X + LabKit.SLOT * 5.0, 3, "Way", true)
	LabKit.finish(level, world, WIDTH, Vector2(150.0, G - 30.0), PORTAL_POSITION, route())
