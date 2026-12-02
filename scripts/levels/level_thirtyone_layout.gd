class_name LevelThirtyoneLayout
extends RefCounted
## Nivel 31 (2026-12-01): "LÁSERES" (7-1), primer nivel del LABORATORIO.
## Presenta el láser con ciclo (el aviso parpadea cada vez más rápido), las
## vallas bajas (se saltan) y los láseres de techo (no se salta), junto a la
## torreta que apunta (línea roja) y el dron bombardero. 14 500 px, 12 segmentos
## de `LabKit` con un descanso (control) a mitad. Calibrado con las métricas de
## los niveles 1-25 (ver DISENO_NIVELES.md).

const WIDTH := 14500.0
const G := LabKit.GROUND
const FIRST_X := 1250.0
const KINDS := ["gate", "fences", "turret", "gate", "drone", "fences", "rest", "gate", "turret", "fences", "drone", "gate"]
const CHECKPOINT_SLOT := 6
const PORTAL_POSITION := Vector2(WIDTH - 250.0, G - 60.0)


static func route() -> PackedVector2Array:
	return PackedVector2Array([Vector2(150.0, G - 24.0), Vector2(PORTAL_POSITION.x, G - 24.0)])


static func build(level: Node2D) -> void:
	var world := LabKit.start(level, "LevelThirtyoneGenerated", WIDTH)
	LevelKit.ground(world, 0.0, WIDTH, LabKit.FLOOR)
	LabKit.sequence(world, KINDS, FIRST_X, "Laser", 1)
	LabKit.fillers(world, KINDS, FIRST_X, "Laser", CHECKPOINT_SLOT)
	LabKit.sky_drones(world, KINDS, FIRST_X, "Laser", CHECKPOINT_SLOT)
	# Murciélagos que cruzan la pantalla (voladores) antes y después del descanso.
	var bats_a := LevelKit.bats(world, 4.0, 3.0)
	bats_a.zone_from = FIRST_X
	bats_a.zone_to = FIRST_X + LabKit.SLOT * 5.0
	bats_a.name = "FlyingSpawnerA"
	var bats_b := LevelKit.bats(world, 4.0, 3.0)
	bats_b.zone_from = FIRST_X + LabKit.SLOT * 7.5
	bats_b.zone_to = WIDTH
	bats_b.name = "FlyingSpawnerB"
	LevelKit.checkpoint(world, FIRST_X + LabKit.SLOT * float(CHECKPOINT_SLOT) + 525.0, G)
	LevelKit.herb(world, FIRST_X + LabKit.SLOT * 3.0 + 525.0, G)
	LevelKit.herb(world, FIRST_X + LabKit.SLOT * 9.0 + 525.0, G)
	LabKit.finish(level, world, WIDTH, Vector2(150.0, G - 30.0), PORTAL_POSITION, route())
