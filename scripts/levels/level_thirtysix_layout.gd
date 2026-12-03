class_name LevelThirtysixLayout
extends RefCounted
## 2026-12-03: 2100 px más (~15 %) con perseguidores y enemigos nuevos.
## Nivel 36 (2026-12-02): "GÉISERES" (8-1), mundo 8 VOLCÁN. Presenta el géiser (columna de 330 px con aviso de burbujas), la lluvia de rocas con marca y el primer tramo de lava con 1 amenaza.
## Segmentos de 1050 px de `VolcanoKit` (ver `LabKit` para la filosofía): 14500 px,
## un control a mitad, enemigos de suelo entre ranuras, tramos de lava de 3 200 px
## con una plataforma segura central y 1 amenaza(s) encima (1 en el 8-1, +1 por nivel).

const WIDTH := 16600.0
const G := VolcanoKit.GROUND
const FIRST_X := 1250.0
const KINDS := ["geysers", "lavaway", "lavaway_cont", "lavaway_cont", "lavaway_cont", "lavaway_cont", "rest", "fire", "fire_cont", "fire_cont", "fire_cont", "rocks", "elementals", "magma"]
const FIRE_THREATS := 1
const CHECKPOINT_SLOT := 6
const PORTAL_POSITION := Vector2(WIDTH - 250.0, G - 60.0)


static func route() -> PackedVector2Array:
	return PackedVector2Array([Vector2(150.0, G - 24.0), Vector2(PORTAL_POSITION.x, G - 24.0)])


static func build(level: Node2D) -> void:
	var world := VolcanoKit.start(level, "LevelThirtysixGenerated", WIDTH, 0)
	var gaps := VolcanoKit.sequence(world, KINDS, FIRST_X, "Geyser", 1, FIRE_THREATS, 0, WIDTH)
	LabKit.ground_with_gaps(world, WIDTH, gaps, VolcanoKit.FLOOR)
	LabKit.fillers(world, KINDS, FIRST_X, "Geyser", CHECKPOINT_SLOT)
	# Perseguidor en la orilla donde acaba la sección sobre lava.
	LabKit.chaser(world, "ShoreWraith", 7150.0, G - 250.0, 1, true)
	VolcanoKit.limit_vent_mages(world)
	LevelKit.checkpoint(world, FIRST_X + LabKit.SLOT * float(CHECKPOINT_SLOT) + 525.0, G)
	LevelKit.herb(world, FIRST_X + LabKit.SLOT * 11.0 + 400.0, G)
	VolcanoKit.ambient_rocks(world, KINDS, FIRST_X)
	LabKit.finish(level, world, WIDTH, Vector2(150.0, G - 30.0), PORTAL_POSITION, route())
