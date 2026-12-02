class_name VolcanoKit
extends RefCounted
## Utilidades de los niveles del mundo 8 "VOLCÁN Y FINAL" (2026-12-02), con la
## misma filosofía que el mundo 7 (`LabKit`): niveles de segmentos de 1050 px
## calibrados con las métricas de los niveles 1-25, tramos de fuego (lava) de
## 3 200 px con UNA plataforma segura más alta en el centro y amenazas de tipos
## distintos encima (1 en el 8-1 y +1 por nivel), enemigos que no comparten
## espacio con trampas (R12) y fondo de montañas volcánicas en capas.
## Mecánicas nuevas: géiser, plataformas que se hunden, suelo de lava, muro de
## lava que persigue (8-5). Enemigo nuevo: elemental de fuego (rebota).

const GROUND := 640.0
const SLOT := LabKit.SLOT
const SKY := {"top": Color("#1b0a0c"), "mid": Color("#5a1d14"), "bottom": Color("#d0661f"), "cloud": Color("#4a2a22")}
const ROCK := Color("#4a3430")
const FLOOR := Color("#3a2622")
const FIRE_THREATS := ["geyser", "rocks", "bats", "turret", "drone"]


static func start(level: Node2D, node_name: String, width: float) -> Node2D:
	var world := LevelKit.begin(level, node_name)
	TowerKit.sky(world, Rect2(-300.0, -300.0, width + 600.0, 1400.0), SKY)
	backdrop(world)
	return world


## Cordillera de fondo en dos capas con parallax (volcán lejano y crestas con
## ríos de lava). Va detrás del nivel (z -16 y -13).
static func backdrop(world: Node2D) -> void:
	var layers := [
		["RidgeFar", 0.12, -16, Color("#2b1512"), 260.0, 480.0, true, 0.35, 5],
		["RidgeMid", 0.3, -13, Color("#3a1b15"), 170.0, 360.0, false, 0.3, 17],
	]
	for data in layers:
		var parallax := Parallax2D.new()
		parallax.name = "%sParallax" % data[0]
		parallax.scroll_scale = Vector2(float(data[1]), 1.0)
		parallax.repeat_size = Vector2(2400.0, 0.0)
		parallax.repeat_times = 4
		parallax.z_index = int(data[2])
		world.add_child(parallax)
		var ridge := RidgeLayer.new()
		ridge.name = String(data[0])
		ridge.pattern_width = 2400.0
		ridge.ridge_color = data[3]
		ridge.min_height = float(data[4])
		ridge.max_height = float(data[5])
		ridge.with_volcano = bool(data[6])
		ridge.glow_chance = float(data[7])
		ridge.seed_value = int(data[8])
		parallax.add_child(ridge)


static func geyser(world: Node2D, x: float, node_name: String, delay: float, tier: int) -> Geyser:
	var node := Geyser.new()
	node.name = node_name
	node.position = Vector2(x, GROUND)
	node.warning_time = 1.0
	node.active_time = 1.1
	node.cooldown_time = [2.4, 2.0, 1.7][clampi(tier - 1, 0, 2)]
	node.initial_delay = delay
	world.add_child(node)
	return node


static func elemental(world: Node2D, node_name: String, x: float, top: float, patrol: float = 90.0) -> FireElemental:
	var node := (load("res://scenes/enemies/fire_elemental.tscn") as PackedScene).instantiate() as FireElemental
	node.name = node_name
	node.position = Vector2(x, top - 20.0)
	node.patrol_distance = patrol
	world.add_child(node)
	return node


static func lava(world: Node2D, center_x: float, top: float, width: float, node_name: String, tier: int) -> LavaFloor:
	var node := LavaFloor.new()
	node.name = node_name
	node.floor_width = width
	node.position = Vector2(center_x, top)
	node.warning_time = 0.9
	node.active_time = 1.3
	node.cooldown_time = [4.4, 4.0, 3.6][clampi(tier - 1, 0, 2)]
	world.add_child(node)
	return node


static func sinking(world: Node2D, center: Vector2, width: float, node_name: String, tier: int) -> SinkingPlatform:
	var node := SinkingPlatform.new()
	node.name = node_name
	node.platform_size = Vector2(width, 24.0)
	node.sink_delay = [0.55, 0.45, 0.4][clampi(tier - 1, 0, 2)]
	node.position = center
	world.add_child(node)
	return node


# --- Segmentos (x0 = inicio de la ranura de SLOT px) --------------------------

## Tres géiseres desfasados: la columna (330 px) no se salta, se cruza apagada.
static func seg_geysers(world: Node2D, x0: float, tag: String, tier: int) -> void:
	LabKit.spikes(world, x0 + 110.0)
	for index in 3:
		geyser(world, x0 + 330.0 + 230.0 * float(index), "%sGeyser%d" % [tag, index], 1.1 * float(index), tier)


## Dos elementales que rebotan, con pinchos antes.
static func seg_elementals(world: Node2D, x0: float, tag: String, tier: int) -> void:
	LabKit.spikes(world, x0 + 110.0)
	elemental(world, "%sElemental0" % tag, x0 + 470.0, GROUND, 100.0)
	elemental(world, "%sElemental1" % tag, x0 + 800.0, GROUND, 90.0)
	if tier >= 3:
		LabKit.spikes(world, x0 + 640.0)


## Lluvia de rocas con aviso (RockfallSpawner) sobre toda la ranura.
static func seg_rocks(world: Node2D, x0: float, tag: String, tier: int) -> void:
	LabKit.spikes(world, x0 + 110.0)
	var spawner := LevelKit.rockfall(world, x0, x0 + SLOT - 40.0, [2.8, 2.4, 2.0][clampi(tier - 1, 0, 2)])
	spawner.name = "%sRocks" % tag
	LabKit.spikes(world, x0 + 700.0)


## Foso de 650 px cruzado por tres plataformas que se hunden al posarse.
static func seg_sink(world: Node2D, x0: float, tag: String, tier: int, ground_gap: Array) -> void:
	ground_gap.append([x0 + 300.0, x0 + 950.0])
	LabKit.spikes(world, x0 + 110.0)
	var pit := Polygon2D.new()
	pit.name = "%sPitLava" % tag
	pit.z_index = -2
	pit.color = Color(1.0, 0.4, 0.1, 0.85)
	pit.polygon = PackedVector2Array([Vector2(x0 + 300.0, 720.0), Vector2(x0 + 950.0, 720.0), Vector2(x0 + 950.0, 800.0), Vector2(x0 + 300.0, 800.0)])
	world.add_child(pit)
	var width: float = [150.0, 135.0, 120.0][clampi(tier - 1, 0, 2)]
	for index in 3:
		sinking(world, Vector2(x0 + 430.0 + 195.0 * float(index), GROUND + 12.0), width, "%sSink%d" % [tag, index], tier)


static func seg_rest(world: Node2D, x0: float, _tag: String, _tier: int) -> void:
	LevelKit.herb(world, x0 + 520.0, GROUND)


## TRAMO DE FUEGO del volcán: suelo de lava de 3 200 px, una única plataforma
## segura más alta (190 px) en el centro y `threats` amenazas de tipos distintos.
static func seg_fire(world: Node2D, x0: float, tag: String, tier: int, threats: int, rotation: int) -> void:
	var left := x0 + 500.0
	var right := left + LabKit.FIRE_LENGTH
	var center := (left + right) * 0.5
	lava(world, center, GROUND, LabKit.FIRE_LENGTH, "%sFire" % tag, tier)
	LabKit.panel(world, Vector2(center, GROUND - LabKit.FIRE_PLATFORM_HEIGHT + 12.0), Vector2(200.0, 24.0), "%sSafe" % tag)
	for index in clampi(threats, 0, FIRE_THREATS.size()):
		_fire_threat(world, FIRE_THREATS[(index + rotation) % FIRE_THREATS.size()], left, right, tag, tier, index)


static func _fire_threat(world: Node2D, kind: String, left: float, right: float, tag: String, tier: int, index: int) -> void:
	var length := right - left
	var center := (left + right) * 0.5
	match kind:
		"geyser":
			# Lejos de la plataforma central y de los drones (0,12/0,4/0,88).
			for n in 3:
				geyser(world, left + length * [0.2, 0.64, 0.8][n], "%sThreatGeyser%d" % [tag, n], 1.2 * float(n), tier)
		"rocks":
			# Dos zonas que dejan libre la plataforma central (las rocas caen 80-480 px por delante).
			var first := LevelKit.rockfall(world, left, center - 560.0, 2.4)
			first.name = "%sThreatRocksA" % tag
			var second := LevelKit.rockfall(world, center + 260.0, right, 2.4)
			second.name = "%sThreatRocksB" % tag
		"bats":
			var spawner := LevelKit.bats(world, 2.6, 1.0 + float(index))
			spawner.name = "%sThreatBats" % tag
			spawner.zone_from = left
			spawner.zone_to = right
		"turret":
			for n in 2:
				var x := left + length * (0.12 + 0.76 * float(n))
				LabKit.panel(world, Vector2(x, GROUND - 430.0 + 12.0), Vector2(120.0, 24.0), "%sThreatPerch%d" % [tag, n])
				LabKit.turret(world, "%sThreatTurret%d" % [tag, n], x, GROUND - 430.0)
		"drone":
			for n in 3:
				LabKit.drone(world, "%sThreatDrone%d" % [tag, n], left + length * [0.12, 0.4, 0.88][n], GROUND - 300.0 - float(n % 2) * 50.0, 160.0)


## Construye una secuencia de segmentos; devuelve los huecos de suelo.
static func sequence(world: Node2D, kinds: Array, first_x: float, tag_prefix: String, tier: int, fire_threats: int = 1, fire_rotation: int = 0) -> Array:
	var gaps: Array = []
	var fire_count := 0
	for index in kinds.size():
		var x0 := first_x + SLOT * float(index)
		var tag := "%s%d" % [tag_prefix, index]
		var level_tier := clampi(tier + (1 if index > kinds.size() * 2 / 3 else 0), 1, 3)
		match String(kinds[index]):
			"geysers":
				seg_geysers(world, x0, tag, level_tier)
			"elementals":
				seg_elementals(world, x0, tag, level_tier)
			"rocks":
				seg_rocks(world, x0, tag, level_tier)
			"sink":
				seg_sink(world, x0, tag, level_tier, gaps)
			"fire":
				seg_fire(world, x0, tag, level_tier, fire_threats, fire_rotation + fire_count)
				fire_count += 1
			"rest":
				seg_rest(world, x0, tag, level_tier)
	return gaps
