class_name LevelFortyLayout
extends RefCounted
## 2026-12-03: 2100 px más (~15 %) con perseguidores y enemigos nuevos.
## Nivel 40 (2026-12-02): "CORAZÓN DEL VOLCÁN" (8-5), mundo 8 VOLCÁN. Final: un muro de lava persigue al jugador (persecución) mientras cruza elementales, hundimientos y un tramo de lava con las 5 amenazas.
## Segmentos de 1050 px de `VolcanoKit` (ver `LabKit` para la filosofía): 13700 px,
## un control a mitad, enemigos de suelo entre ranuras, tramos de lava de 3 200 px
## con una plataforma segura central y 5 amenaza(s) encima (1 en el 8-1, +1 por nivel).

const WIDTH := 15800.0
const G := VolcanoKit.GROUND
const FIRST_X := 1250.0
const KINDS := ["geysers", "sink", "elementals", "rest", "rocks", "fire", "fire_cont", "fire_cont", "fire_cont", "sink", "elementals", "rocks", "chase", "magma"]
const FIRE_THREATS := 5
const CHECKPOINT_SLOT := 3
const PORTAL_POSITION := Vector2(WIDTH - 250.0, G - 60.0)


static func route() -> PackedVector2Array:
	return PackedVector2Array([Vector2(150.0, G - 24.0), Vector2(PORTAL_POSITION.x, G - 24.0)])


static func build(level: Node2D) -> void:
	var world := VolcanoKit.start(level, "LevelFortyGenerated", WIDTH, 4)
	var gaps := VolcanoKit.sequence(world, KINDS, FIRST_X, "Core", 1, FIRE_THREATS, 4, WIDTH)
	LabKit.ground_with_gaps(world, WIDTH, gaps, VolcanoKit.FLOOR)
	LabKit.fillers(world, KINDS, FIRST_X, "Core", CHECKPOINT_SLOT)
	VolcanoKit.limit_vent_mages(world)
	LevelKit.checkpoint(world, FIRST_X + LabKit.SLOT * float(CHECKPOINT_SLOT) + 525.0, G)
	LevelKit.herb(world, FIRST_X + LabKit.SLOT * 4.0 + 400.0, G)
	VolcanoKit.ambient_rocks(world, KINDS, FIRST_X)
	# Muro de lava que persigue (8-5): arranca 1500 px detrás del inicio y avanza a 200 px/s.
	var chase := ChaseLava.new()
	chase.name = "ChaseLava"
	chase.position = Vector2(150.0 - chase.lead, 0.0)
	chase.speed = 200.0
	chase.start_delay = 6.0
	chase.end_x = WIDTH
	world.add_child(chase)
	LabKit.finish(level, world, WIDTH, Vector2(150.0, G - 30.0), PORTAL_POSITION, route())
