class_name LevelThirtyLayout
extends RefCounted
## Nivel 30 (2026-11-24): "SALA DEL TRONO" (6-5), final del mundo 6.
## Rediseñado (2026-12-01): de una arena de una pantalla a una TORRE de 3 600 px
## de ancho y tres pisos sobre el suelo (1 200 px de subida, el triple que antes).
## El portal (en el suelo, a la derecha) está cerrado hasta pisar el BOTÓN FINAL,
## en lo alto de la torre; después se baja por un pozo a la derecha.
## Regla de uso de los interruptores: un BOTÓN produce un cambio inmediato
## (puerta que desaparece, resorte que aparece, puente que baja, gravedad
## invertida, portal que se abre) y varias PALANCAS producen un cambio mayor
## (grupo de plataformas, pared que desaparece). Todos usan canales (`channel`).
##
##  Suelo  (y=640): botón A (resorte aparece) -> resorte -> salto por el hueco 1.
##  Piso 1 (y=240): botón D (puerta) -> botón B (puente) -> palancas S x2
##                  (aparece la escalera de plataformas) -> sube al piso 2.
##  Piso 2 (y=-160): botón G (aparece la zona de gravedad invertida) -> flotar
##                  hasta el techo y salir andando hacia la derecha.
##  Piso 3 (y=-560): palancas W x2 (desaparece la pared y cae el élite) -> botón
##                  T final (abre el portal) -> pozo hasta el suelo.

const WIDTH := 3600.0
const G := FortressKit.GROUND
const SLAB := 40.0
const F1 := 240.0
const F2 := -160.0
const F3 := -560.0
const CAMERA_TOP := -1100.0
## Huecos de las losas [x0, x1].
const HOLE_SPRING := [1100.0, 1380.0]
const GAP_BRIDGE := [2000.0, 2320.0]
const HOLE_STAIRS := [2850.0, 3180.0]
const HOLE_GRAVITY := [2000.0, 2400.0]
const SHAFT := [3330.0, 3600.0]
const PORTAL_POSITION := Vector2(3450.0, G - 60.0)
const CEILING_TOP := -900.0


static func route() -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(150.0, G - 24.0), Vector2(620.0, G - 24.0), Vector2(1000.0, G - 24.0), Vector2(1240.0, G - 24.0),
		Vector2(1460.0, F1 - 24.0), Vector2(300.0, F1 - 24.0), Vector2(1560.0, F1 - 24.0), Vector2(1860.0, F1 - 24.0),
		Vector2(2380.0, F1 - 24.0), Vector2(2600.0, 86.0), Vector2(2800.0, -44.0), Vector2(3050.0, -174.0),
		Vector2(2840.0, F2 - 24.0), Vector2(1700.0, F2 - 24.0), Vector2(2200.0, F2 - 24.0), Vector2(2200.0, CEILING_TOP + 30.0),
		Vector2(2550.0, CEILING_TOP + 30.0), Vector2(2550.0, F3 - 24.0), Vector2(2800.0, -804.0), Vector2(3180.0, F3 - 24.0),
		Vector2(3460.0, F3 - 24.0), Vector2(3460.0, G - 24.0),
	])


static func build(level: Node2D) -> void:
	var world := LevelKit.begin(level, "LevelThirtyGenerated")
	TowerKit.sky(world, Rect2(-300.0, CAMERA_TOP - 300.0, WIDTH + 600.0, 2200.0), FortressKit.SKY)
	_structure(world)
	_ground_floor(world)
	_first_floor(world)
	_second_floor(world)
	_third_floor(world)
	LevelKit.checkpoint(world, 1000.0, F2)
	FortressKit.victory(world, VictoryCondition.Mode.CHANNEL, "Victory", "T")
	TowerKit.fall_zone(world, 780.0, WIDTH, "FallZone")
	LevelKit.place_player(level, Vector2(150.0, G - 30.0))
	TowerKit.portal(level, PORTAL_POSITION)
	TowerKit.camera(level, Rect2(0.0, CAMERA_TOP, WIDTH, 720.0 - CAMERA_TOP), true)
	level.call("set_route", route())


static func _structure(world: Node2D) -> void:
	LevelKit.ground(world, 0.0, WIDTH, TowerKit.STONE_DARK)
	TowerKit.slab(world, 0.0, WIDTH, F1, SLAB, [HOLE_SPRING, GAP_BRIDGE, SHAFT], "ThroneFloor1", TowerKit.STONE)
	TowerKit.slab(world, 0.0, WIDTH, F2, SLAB, [HOLE_STAIRS, SHAFT], "ThroneFloor2", TowerKit.STONE)
	TowerKit.slab(world, 0.0, WIDTH, F3, SLAB, [HOLE_GRAVITY, SHAFT], "ThroneFloor3", TowerKit.STONE)
	# Techo de la zona de gravedad (se camina por debajo, boca abajo).
	TowerKit.block(world, Rect2(1950.0, CEILING_TOP - 30.0, 780.0, 30.0), "ThroneCeiling", FortressKit.BRICK_DARK)
	TowerKit.block(world, Rect2(-40.0, CAMERA_TOP, 40.0, 720.0 - CAMERA_TOP + 80.0), "ThroneWallLeft")
	TowerKit.block(world, Rect2(WIDTH, CAMERA_TOP, 40.0, 720.0 - CAMERA_TOP + 80.0), "ThroneWallRight")


## Cuelga un `ChannelReveal` que hace aparecer (o desaparecer) los nodos dados.
static func _reveal(world: Node2D, channel: String, targets: Array, at: Vector2, word: String, node_name: String, disappear: bool = false) -> ChannelReveal:
	var node := ChannelReveal.new()
	node.name = node_name
	node.channel = channel
	node.counter_word = word
	node.disappear = disappear
	node.position = at
	world.add_child(node)
	for target in targets:
		node.targets.append(node.get_path_to(target as Node))
	return node


static func _ground_floor(world: Node2D) -> void:
	FortressKit.item(world, GrabItem.Kind.ROCK, Vector2(400.0, G - 14.0), "ThroneRock0")
	# Botón A: hace aparecer el resorte que permite subir por el hueco del piso 1.
	FortressKit.button(world, Vector2(620.0, G), "A", "ThroneButtonSpring")
	var spring := FortressKit.item(world, GrabItem.Kind.SPRING, Vector2(1000.0, G - 14.0), "ThroneSpring", 10.0)
	_reveal(world, "A", [spring], Vector2(1000.0, G - 90.0), "RESORTE", "ThroneRevealSpring")
	LevelKit.spearman(world, "ThroneSpearman0", 1650.0, G)
	LevelKit.saw(world, Vector2(2050.0, G - 30.0), 60.0, 1.5).name = "ThroneSaw0"
	LevelKit.archer(world, "ThroneArcher0", 2450.0, G)
	LevelKit.slug(world, "ThroneSlug0", 2950.0, G)


static func _first_floor(world: Node2D) -> void:
	LevelKit.herb(world, 800.0, F1)
	LevelKit.archer(world, "ThroneArcher1", 950.0, F1)
	TowerKit.lever(world, Vector2(300.0, F1), "S", "ThroneLeverStairsA")
	FortressKit.item(world, GrabItem.Kind.ROCK, Vector2(700.0, F1 - 14.0), "ThroneRock1")
	# Botón D: la puerta desaparece al instante.
	FortressKit.button(world, Vector2(1520.0, F1), "D", "ThroneButtonDoor")
	var door := TowerKit.gate(world, Vector2(1700.0, F1 - 180.0), Vector2(48.0, 360.0), "D", "ThroneDoor")
	door.counter_word = "BOTÓN"
	# Botón B: el puente levadizo baja y se queda abajo.
	FortressKit.button(world, Vector2(1860.0, F1), "B", "ThroneButtonBridge")
	FortressKit.bridge(world, Vector2(GAP_BRIDGE[0], F1 + 12.0), "B", "ThroneBridge", GAP_BRIDGE[1] - GAP_BRIDGE[0], 0.0, 1.0)
	TowerKit.lever(world, Vector2(2380.0, F1), "S", "ThroneLeverStairsB")
	LevelKit.mage(world, "ThroneMage1", 3150.0, F1)
	# Las dos palancas S hacen aparecer la escalera hacia el piso 2.
	var steps := [
		LevelKit.platform(world, Vector2(2600.0, 122.0), Vector2(140.0, 24.0), FortressKit.BRICK, Platform.Kind.STATIC, "ThroneStairs0"),
		LevelKit.platform(world, Vector2(2800.0, -8.0), Vector2(140.0, 24.0), FortressKit.BRICK, Platform.Kind.STATIC, "ThroneStairs1"),
		LevelKit.platform(world, Vector2(3050.0, -138.0), Vector2(160.0, 24.0), FortressKit.BRICK, Platform.Kind.STATIC, "ThroneStairs2"),
	]
	_reveal(world, "S", steps, Vector2(2700.0, 180.0), "PALANCAS", "ThroneRevealStairs")


static func _second_floor(world: Node2D) -> void:
	LevelKit.spearman(world, "ThroneSpearman2", 1450.0, F2)
	LevelKit.mage(world, "ThroneMage2", 2650.0, F2)
	FortressKit.item(world, GrabItem.Kind.ROCK, Vector2(350.0, F2 - 14.0), "ThroneRock2")
	LevelKit.herb(world, 1250.0, F2)
	TowerKit.crusher(world, Vector2(1350.0, F2 - 340.0), "ThroneCrusher0", 276.0)
	LevelKit.archer(world, "ThroneArcher2", 1850.0, F2)
	# Botón G: aparece la zona de gravedad invertida que sube al piso 3.
	FortressKit.button(world, Vector2(1750.0, F2), "G", "ThroneButtonGravity")
	var zone := FortressKit.gravity_zone(world, Rect2(HOLE_GRAVITY[0], CEILING_TOP, HOLE_GRAVITY[1] - HOLE_GRAVITY[0], F2 - CEILING_TOP), "ThroneGravity")
	_reveal(world, "G", [zone], Vector2(2200.0, F2 - 80.0), "BOTÓN", "ThroneRevealGravity")


static func _third_floor(world: Node2D) -> void:
	# Palancas W: una en el suelo y otra en una repisa alta.
	TowerKit.lever(world, Vector2(2520.0, F3), "W", "ThroneLeverWallA")
	LevelKit.platform(world, Vector2(2820.0, -768.0), Vector2(160.0, 24.0), FortressKit.BRICK, Platform.Kind.STATIC, "ThroneLedge")
	TowerKit.lever(world, Vector2(2820.0, -780.0), "W", "ThroneLeverWallB")
	TowerKit.gate(world, Vector2(3000.0, F3 - 210.0), Vector2(48.0, 420.0), "W", "ThroneWall")
	# Élite con escudo tras la pared: cae cuando las palancas la abren.
	var elite := LevelKit.spearman(world, "ThroneEliteA", 3090.0, F3)
	FortressKit.lock(world, elite, "W", "ThroneLockA")
	# Botón final: abre el portal (en el suelo). Después se baja por el pozo.
	FortressKit.button(world, Vector2(3220.0, F3), "T", "ThroneButtonFinal")
