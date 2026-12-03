class_name LevelThirtyoneLayout
extends RefCounted
## 2026-12-03: 2100 px más (~15 %) con perseguidores y enemigos nuevos.
## Nivel 31 (2026-12-01): "LÁSERES" (7-1), primer nivel del LABORATORIO.
## Presenta el láser con ciclo (el aviso parpadea cada vez más rápido), las
## vallas bajas (se saltan) y los láseres de techo (no se salta), junto a la
## torreta que apunta (línea roja) y el dron bombardero. 14 500 px, 12 segmentos
## de `LabKit` con un descanso (control) a mitad. Calibrado con las métricas de
## los niveles 1-25 (ver DISENO_NIVELES.md).

const WIDTH := 16600.0
const G := LabKit.GROUND
const FIRST_X := 1250.0
const KINDS := ["gate", "fences", "fire", "fire_cont", "fire_cont", "fire_cont", "rest", "turret", "drone", "fences", "gate", "drone", "chase", "tesla"]
## Amenazas sobre cada tramo de fuego: 1 en el 7-1 y +1 en cada nivel siguiente.
const FIRE_THREATS := 1
const CHECKPOINT_SLOT := 6
const PORTAL_POSITION := Vector2(WIDTH - 250.0, G - 60.0)


static func route() -> PackedVector2Array:
	return PackedVector2Array([Vector2(150.0, G - 24.0), Vector2(PORTAL_POSITION.x, G - 24.0)])


static func build(level: Node2D) -> void:
	var world := LabKit.start(level, "LevelThirtyoneGenerated", WIDTH, 0)
	LevelKit.ground(world, 0.0, WIDTH, LabKit.FLOOR)
	LabKit.sequence(world, KINDS, FIRST_X, "Laser", 1, FIRE_THREATS, 0)
	LabKit.fillers(world, KINDS, FIRST_X, "Laser", CHECKPOINT_SLOT)
	LabKit.sky_drones(world, KINDS, FIRST_X, "Laser", CHECKPOINT_SLOT)
	# Murciélagos que cruzan la pantalla (voladores) después del descanso.
	var bats_a := LevelKit.bats(world, 4.0, 3.0)
	bats_a.zone_from = FIRST_X + LabKit.SLOT * 7.0
	bats_a.zone_to = WIDTH
	bats_a.name = "FlyingSpawner"
	LevelKit.checkpoint(world, FIRST_X + LabKit.SLOT * float(CHECKPOINT_SLOT) + 525.0, G)
	LevelKit.herb(world, FIRST_X + LabKit.SLOT * 1.0 + 525.0, G)
	LevelKit.herb(world, FIRST_X + LabKit.SLOT * 8.0 + 525.0, G)
	LabKit.finish(level, world, WIDTH, Vector2(150.0, G - 30.0), PORTAL_POSITION, route())
