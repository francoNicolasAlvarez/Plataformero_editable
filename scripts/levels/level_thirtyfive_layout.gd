class_name LevelThirtyfiveLayout
extends RefCounted
## 2026-12-03: 2100 px más (~15 %) con perseguidores y enemigos nuevos.
## Nivel 35 (2026-12-01): "NÚCLEO" (7-5), final del laboratorio con la REGLA DE
## UN SOLO GOLPE: cualquier golpe derrota al jugador (`LevelRules.one_hit`) y las
## hierbas no sirven (no hay ninguna). Mezcla láseres, portales, suelo eléctrico,
## torretas y drones en 11 segmentos de 14 000 px; el control del centro y el
## aviso de cada trampa hacen que sea justo.

const WIDTH := 15800.0
const G := LabKit.GROUND
const FIRST_X := 1250.0
const KINDS := ["wall_portal", "gate", "belt", "fences", "calm", "fire", "fire_cont", "fire_cont", "fire_cont", "pit_portal", "turret", "chase", "tesla"]
const FIRE_THREATS := 5
const CHECKPOINT_SLOT := 4
const PORTAL_POSITION := Vector2(WIDTH - 250.0, G - 60.0)


static func route() -> PackedVector2Array:
	return PackedVector2Array([Vector2(150.0, G - 24.0), Vector2(PORTAL_POSITION.x, G - 24.0)])


static func build(level: Node2D) -> void:
	var world := LabKit.start(level, "LevelThirtyfiveGenerated", WIDTH, 4)
	var gaps := LabKit.sequence(world, KINDS, FIRST_X, "Core", 1, FIRE_THREATS, 4)
	LabKit.ground_with_gaps(world, WIDTH, gaps)
	LabKit.fillers(world, KINDS, FIRST_X, "Core", CHECKPOINT_SLOT)
	LevelKit.checkpoint(world, FIRST_X + LabKit.SLOT * float(CHECKPOINT_SLOT) + 525.0, G)
	LevelRules.one_hit(level.get_node_or_null("Player") as Player)
	LabKit.finish(level, world, WIDTH, Vector2(150.0, G - 30.0), PORTAL_POSITION, route())
