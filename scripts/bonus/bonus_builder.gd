class_name BonusBuilder
extends RefCounted
## Construye una sección del nivel bonus 51 (2026-12-04) a partir de su plano.
## Cada sección empieza y termina con una franja de suelo firme; lo de en medio
## depende de su tipo. Todo queda dentro de un único nodo, que se libera cuando
## el jugador se aleja (proyectiles y objetos incluidos).

const GROUND := 640.0
const PAD := 230.0
const COLORS := [Color("#e8455f"), Color("#f6a623"), Color("#3fb8a6"), Color("#5a6fe0"), Color("#a557c9"), Color("#4fae52")]

var world: Node2D
var rng := RandomNumberGenerator.new()
var data: Dictionary
var x0: float
var x1: float
var inner0: float
var inner1: float
var _count: int = 0


static func build(parent: Node, segment: Dictionary, index: int) -> Node2D:
	var builder := BonusBuilder.new()
	builder.data = segment
	builder.rng.seed = int(segment["seed"])
	builder.x0 = float(segment["x0"])
	builder.x1 = builder.x0 + float(segment["width"])
	builder.inner0 = builder.x0 + PAD
	builder.inner1 = builder.x1 - PAD
	builder.world = Node2D.new()
	builder.world.name = "Segment%d" % index
	parent.add_child(builder.world)
	builder._build()
	return builder.world


func _build() -> void:
	_floor(x0, inner0)
	_floor(inner1, x1)
	LevelKit.fall_zone(world, 10.0, "FallZone")
	var zone := world.get_node("FallZone") as Node2D
	zone.position = Vector2((x0 + x1) * 0.5, 800.0)
	((zone.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D).size = Vector2(x1 - x0, 120.0)
	call("_" + str(data["type"]))
	# Un resorte de un solo uso en cada sección (no se repone).
	FortressKit.item(world, GrabItem.Kind.SPRING, Vector2(x0 + 170.0, GROUND - 14.0), _name("Spring"), 0.0)
	_ambient()


# --- Utilidades -------------------------------------------------------------

func _name(base: String) -> String:
	_count += 1
	return "%s%d" % [base, _count]


func _color() -> Color:
	return COLORS[rng.randi_range(0, COLORS.size() - 1)]


func _floor(from: float, to: float, slippery: bool = false) -> Platform:
	var ground := LevelKit.ground(world, from, to, Color("#7a2f6b") if int(from / 3000.0) % 2 == 0 else Color("#2f4f8a"), 200.0)
	if slippery:
		ground.slippery = true
	return ground


func _step(x: float, y: float, width: float) -> Platform:
	return LevelKit.platform(world, Vector2(x, y), Vector2(width, 24.0), _color())


func _pick_enemy() -> String:
	var pool: Array = data["enemies"]
	return pool[rng.randi_range(0, pool.size() - 1)]


## En plataformas pequeñas no caben el bruto (con su pila de rocas) ni el
## elemental (salta fuera): ahí los sustituye una torreta.
func _perched(x: float, top: float) -> void:
	var kind := _pick_enemy()
	_enemy(x, top, "turret" if kind == "brute" or kind == "elemental" else kind)


## Enemigo de la porción apoyado en la superficie `top` (centro en `x`).
func _enemy(x: float, top: float, forced: String = "") -> void:
	var kind := forced if not forced.is_empty() else _pick_enemy()
	var id := _name(kind.to_pascal_case())
	match kind:
		"walker":
			var walker := LabKit.enemy(world, "walker_enemy", id, x, top - 24.0)
			walker.set("patrol_distance", 80.0)
		"ranged":
			LevelKit.mage(world, id, x, top)
		"spread":
			LevelKit.archer(world, id, x, top)
		"spearman":
			LevelKit.spearman(world, id, x, top)
		"slug":
			LevelKit.slug(world, id, x, top)
		"slug_double":
			LevelKit.slug(world, id, x, top, true)
		"jumper":
			LevelKit.jumper(world, id, x, top, rng.randf() < 0.5)
		"orb":
			LevelKit.orb(world, id, Vector2(x, top - 190.0))
		"orb_vertical":
			LevelKit.orb(world, id, Vector2(x, top - 150.0), true)
		"brute":
			LevelKit.brute_post(world, id, x - 90.0, x + 40.0, top)
		"turret":
			LabKit.turret(world, id, x, top)
		"drone":
			LabKit.drone(world, id, x, top - 300.0, 140.0)
		"tesla":
			LabKit.enemy(world, "tesla_enemy", id, x, top - 20.0)
		"magma":
			LabKit.enemy(world, "magma_spitter", id, x, top - 20.0)
		"elemental":
			VolcanoKit.elemental(world, id, x, top, 70.0)
		"chaser_ground":
			LabKit.chaser(world, id, x, top - 24.0, rng.randi_range(0, 1), false)
		"chaser_flying":
			LabKit.chaser(world, id, x, top - 240.0, rng.randi_range(0, 1), true)
		"dummy":
			LabKit.enemy(world, "training_dummy", id, x, top - 24.0)


## Trampa de suelo al azar.
func _trap(x: float) -> void:
	match rng.randi_range(0, 7):
		0:
			LevelKit.spike(world, x, GROUND)
		1:
			LevelKit.saw(world, Vector2(x, GROUND - rng.randf_range(24.0, 130.0)), rng.randf_range(60.0, 120.0), rng.randf_range(90.0, 160.0))
		2:
			TowerKit.mine(world, Vector2(x, GROUND - rng.randf_range(10.0, 160.0)), _name("Mine"))
		3:
			TowerKit.crusher(world, Vector2(x, GROUND - 290.0), _name("Crusher"), 250.0, true, rng.randf_range(0.0, 2.0))
		4:
			CaveKit.vent(world, x, GROUND, _name("Vent"), rng.randf_range(0.0, 2.0))
		5:
			VolcanoKit.geyser(world, x, _name("Geyser"), rng.randf_range(0.0, 2.0), 2)
		6:
			LabKit.electric(world, x, GROUND, 160.0, _name("Electric"), rng.randf_range(0.0, 2.0), 2)
		7:
			_teleport(x)


## Portal trampa: devuelve al principio de la sección (sin quitar vida).
func _teleport(x: float) -> void:
	var trap := (load("res://scenes/world/teleport_trap.tscn") as PackedScene).instantiate() as TeleportTrap
	trap.name = _name("Teleport")
	trap.zone_size = Vector2(54.0, 54.0)
	trap.use_custom_target = true
	trap.custom_target = Vector2(x0 + 80.0, GROUND - 40.0)
	trap.position = Vector2(x, GROUND - 27.0)
	world.add_child(trap)


## Reparte enemigos y trampas por un suelo continuo.
func _populate(from: float, to: float, spacing: float, enemy_chance: float) -> void:
	var x := from + 120.0
	while x < to - 80.0:
		if rng.randf() < enemy_chance:
			_enemy(x, GROUND)
		else:
			_trap(x)
		x += spacing * rng.randf_range(0.85, 1.2)


## Posiciones de plataformas sobre el vacío: huecos de como mucho `max_gap`.
func _chain(width: float, max_gap: float) -> Array[Vector2]:
	var points: Array[Vector2] = []
	var count := maxi(1, int(ceil((inner1 - inner0 - max_gap) / (width + max_gap))))
	var gap := (inner1 - inner0 - width * count) / float(count + 1)
	var y := GROUND - 40.0
	for index in count:
		y = clampf(y + rng.randf_range(-90.0, 90.0), GROUND - 210.0, GROUND - 10.0)
		if index == count - 1:
			y = maxf(y, GROUND - 90.0)
		points.append(Vector2(inner0 + gap + width * 0.5 + float(index) * (width + gap), y))
	return points


## Amenazas sobre una cadena de plataformas.
func _harass(points: Array[Vector2]) -> void:
	for index in range(1, points.size(), 2):
		var point := points[index]
		var roll := rng.randf()
		if roll < 0.3:
			LevelKit.orb(world, _name("Orb"), point + Vector2(110.0, -170.0), rng.randf() < 0.5)
		elif roll < 0.5:
			LabKit.chaser(world, _name("Chaser"), point.x, point.y - 260.0, rng.randi_range(0, 1), true)
		elif roll < 0.65:
			LabKit.drone(world, _name("Drone"), point.x, point.y - 280.0, 120.0)
		elif roll < 0.85:
			LevelKit.saw(world, point + Vector2(130.0, -90.0), 80.0, 120.0)
		else:
			TowerKit.mine(world, point + Vector2(120.0, -120.0), _name("Mine"))


# --- Tipos de sección -------------------------------------------------------

func _gauntlet() -> void:
	_floor(inner0, inner1)
	_populate(inner0, inner1, 270.0, 0.62)


func _crumbling() -> void:
	var points := _chain(150.0, 160.0)
	for point in points:
		CaveKit.crumbling(world, point, _name("Crumbling"))
	_harass(points)


func _floating() -> void:
	var points := _chain(240.0, 180.0)
	for index in points.size():
		_step(points[index].x, points[index].y, 240.0)
		if index % 2 == 0:
			_perched(points[index].x + 40.0, points[index].y - 12.0)
		elif rng.randf() < 0.6:
			LevelKit.saw(world, points[index] + Vector2(150.0, -100.0), 70.0, 120.0)
	TowerKit.bounce_pad(world, Vector2(inner0 - 60.0, GROUND - 12.0), _name("Pad"), 760.0)


func _moving() -> void:
	var points := _chain(150.0, 210.0)
	for index in points.size():
		var travel := Vector2(0.0, -90.0) if rng.randf() < 0.5 else Vector2(70.0, 0.0)
		LevelKit.moving(world, points[index], Vector2(150.0, 24.0), travel, rng.randf_range(0.9, 1.6), _color(), _name("Moving"))
	_harass(points)


func _vanishing() -> void:
	var points := _chain(160.0, 150.0)
	for index in points.size():
		if index % 4 == 3:
			_step(points[index].x, points[index].y, 160.0)
		else:
			TowerKit.timed(world, points[index], 160.0, _name("Timed"), 2.6, 1.4, float(index % 4) * 0.7)
	_harass(points)


func _stalactites() -> void:
	_floor(inner0, inner1)
	var width := inner1 - inner0
	LevelKit.platform(world, Vector2((inner0 + inner1) * 0.5, 250.0), Vector2(width, 60.0), Color("#4a3466"))
	var x := inner0 + 150.0
	while x < inner1 - 100.0:
		var spike := Stalactite.new()
		spike.name = _name("Stalactite")
		spike.color = _color().darkened(0.35)
		spike.position = Vector2(x, 280.0)
		world.add_child(spike)
		x += rng.randf_range(170.0, 260.0)
	x = inner0 + 330.0
	while x < inner1 - 150.0:
		_enemy(x, GROUND)
		x += rng.randf_range(420.0, 560.0)


func _rockfall() -> void:
	_floor(inner0, inner1)
	var spawner := LevelKit.rockfall(world, inner0, inner1 - 300.0, 0.55)
	spawner.initial_delay = 0.3
	spawner.boulder_look = rng.randf() < 0.5
	_populate(inner0, inner1, 340.0, 0.55)


func _sinking() -> void:
	var lava := Polygon2D.new()
	lava.color = Color("#ff6a1f")
	lava.polygon = PackedVector2Array([Vector2(inner0, 690), Vector2(inner1, 690), Vector2(inner1, 730), Vector2(inner0, 730)])
	world.add_child(lava)
	var points := _chain(160.0, 150.0)
	for point in points:
		VolcanoKit.sinking(world, point, 160.0, _name("Sinking"), 1)
	_harass(points)


func _laboratory() -> void:
	_floor(inner0, inner1)
	var x := inner0 + 200.0
	var slot := 0
	while x < inner1 - 100.0:
		match slot % 3:
			0:
				LabKit.laser_v(world, x, 330.0, GROUND, _name("Laser"), rng.randf_range(0.0, 1.5), 2)
			1:
				_enemy(x, GROUND)
			2:
				LabKit.electric(world, x, GROUND, 180.0, _name("Electric"), rng.randf_range(0.0, 1.5), 2)
		slot += 1
		x += rng.randf_range(260.0, 330.0)


func _volcano() -> void:
	_floor(inner0, inner1)
	var x := inner0 + 200.0
	var slot := 0
	while x < inner1 - 130.0:
		match slot % 3:
			0:
				VolcanoKit.lava(world, x, GROUND, 170.0, _name("Lava"), 2)
			1:
				_enemy(x, GROUND)
			2:
				VolcanoKit.geyser(world, x, _name("Geyser"), rng.randf_range(0.0, 2.0), 3)
		slot += 1
		x += rng.randf_range(270.0, 340.0)


func _artillery() -> void:
	_floor(inner0, inner1)
	FortressKit.catapult(world, inner1 - 120.0, inner0, inner1, _name("Catapult"), rng.randf_range(0.0, 1.0))
	FortressKit.cannon(world, Vector2(inner1 - 40.0, GROUND - 130.0), -1.0, _name("Cannon"), 0.5, 2.8)
	_populate(inner0, inner1 - 260.0, 300.0, 0.75)


func _blades() -> void:
	_floor(inner0, inner1)
	var x := inner0 + 220.0
	var slot := 0
	while x < inner1 - 150.0:
		match slot % 4:
			0:
				TowerKit.wheel(world, Vector2(x, GROUND - 170.0), _name("Wheel"), rng.randf() < 0.5, 110.0, 0.25, rng.randf_range(0.0, 360.0))
			1:
				_enemy(x, GROUND)
			2:
				TowerKit.crusher(world, Vector2(x, GROUND - 290.0), _name("Crusher"), 250.0, true, rng.randf_range(0.0, 2.0))
			3:
				LevelKit.saw(world, Vector2(x, GROUND - 24.0), 110.0, 150.0)
		slot += 1
		x += rng.randf_range(260.0, 340.0)


## Hielo, viento y corrientes de aire.
func _storm() -> void:
	_floor(inner0, inner1, true)
	var push := rng.randf_range(70.0, 120.0) * (-1.0 if rng.randf() < 0.6 else 1.0)
	LevelKit.wind(world, [[inner0, inner1, push]])
	var draft := UpdraftZone.new()
	draft.name = _name("Updraft")
	draft.position = Vector2(lerpf(inner0, inner1, 0.5), GROUND - 150.0)
	world.add_child(draft)
	_populate(inner0, inner1, 330.0, 0.6)


## Cinta abajo y pasarela con enemigos arriba.
func _two_floors() -> void:
	var belt := _floor(inner0, inner1)
	belt.conveyor_speed = -150.0 if rng.randf() < 0.5 else 150.0
	var x := inner0 + 200.0
	var index := 0
	while x < inner1 - 140.0:
		var y := GROUND - (130.0 if index % 2 == 0 else 220.0)
		_step(x, y, 200.0)
		_perched(x, y - 12.0)
		# Bajo las pasarelas solo trampas bajas (las altas las atravesarían).
		if rng.randf() < 0.5:
			LevelKit.spike(world, x + 150.0, GROUND)
		else:
			CaveKit.vent(world, x + 150.0, GROUND, _name("Vent"), rng.randf_range(0.0, 2.0))
		index += 1
		x += rng.randf_range(300.0, 380.0)


## Amenazas que no dependen de un sitio fijo.
func _ambient() -> void:
	var kind: String = data["ambient"]
	if kind != "bats" and kind != "eagles":
		return  # los centinelas los gobierna el nivel
	var spawner: FlyingSpawner = EagleSpawner.new() if kind == "eagles" else FlyingSpawner.new()
	spawner.name = "Eagles" if kind == "eagles" else "Bats"
	spawner.spawn_interval = 3.0
	spawner.initial_delay = 1.5
	spawner.min_height = 140.0
	spawner.max_height = 560.0
	spawner.zone_from = inner0
	spawner.zone_to = inner1
	world.add_child(spawner)
