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
## Paletas por nivel (2026-12-02): cada nivel tiene su cielo y cordillera para no
## parecer el mismo. [cielo, color cresta lejana, color cresta media, semilla]
const PALETTES := [
	[{"top": Color("#1b0a0c"), "mid": Color("#5a1d14"), "bottom": Color("#d0661f"), "cloud": Color("#4a2a22")}, Color("#2b1512"), Color("#3a1b15"), 0],
	[{"top": Color("#14060f"), "mid": Color("#4a1030"), "bottom": Color("#b8402a"), "cloud": Color("#3a1a2a")}, Color("#26101e"), Color("#3a1628"), 40],
	[{"top": Color("#1d1a1a"), "mid": Color("#4a3b36"), "bottom": Color("#a8773f"), "cloud": Color("#5a4a44")}, Color("#2e2926"), Color("#3f3631"), 80],
	[{"top": Color("#070405"), "mid": Color("#2a0f0f"), "bottom": Color("#e0551a"), "cloud": Color("#2a1818")}, Color("#160b0b"), Color("#241010"), 120],
	[{"top": Color("#2a0d08"), "mid": Color("#8a2a10"), "bottom": Color("#ffb347"), "cloud": Color("#7a3a22")}, Color("#4a1c10"), Color("#5e2814"), 160],
]
const SKY := {"top": Color("#1b0a0c"), "mid": Color("#5a1d14"), "bottom": Color("#d0661f"), "cloud": Color("#4a2a22")}
const ROCK := Color("#4a3430")
const FLOOR := Color("#3a2622")
## Géiseres a menos de esta distancia forman un mismo grupo de pilares, y los
## magos se cuentan hasta este margen a cada lado.
const VENT_CLUSTER_GAP := 600.0
const VENT_MARGIN := 450.0
const FIRE_THREATS := ["geyser", "rocks", "bats", "turret", "drone"]


static func start(level: Node2D, node_name: String, width: float, palette: int = 0) -> Node2D:
	var world := LevelKit.begin(level, node_name)
	var colors: Array = PALETTES[clampi(palette, 0, PALETTES.size() - 1)]
	TowerKit.sky(world, Rect2(-300.0, -300.0, width + 600.0, 1400.0), colors[0])
	backdrop(world, colors[1], colors[2], int(colors[3]))
	return world


## Cordillera de fondo en dos capas con parallax (volcán lejano y crestas con
## ríos de lava). Va detrás del nivel (z -16 y -13).
static func backdrop(world: Node2D, far_color: Color = Color("#2b1512"), mid_color: Color = Color("#3a1b15"), seed_offset: int = 0) -> void:
	var layers := [
		["RidgeFar", 0.12, -16, far_color, 260.0, 480.0, true, 0.35, 5 + seed_offset],
		["RidgeMid", 0.3, -13, mid_color, 170.0, 360.0, false, 0.3, 17 + seed_offset],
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
	# Dos soldados entre las columnas, con patrulla corta (R12).
	LevelKit.spearman(world, "%sVentGuard" % tag, x0 + 445.0, GROUND, true).patrol_distance = 20.0
	LevelKit.mage(world, "%sVentMage" % tag, x0 + 675.0, GROUND).set("patrol_distance", 20.0)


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
	# Lluvia densa (2026-12-02): una roca cada 1,4-1,0 s y doble con frecuencia.
	var spawner := LevelKit.rockfall(world, x0, x0 + SLOT - 40.0, [1.4, 1.2, 1.0][clampi(tier - 1, 0, 2)])
	spawner.double_chance = 0.55
	spawner.name = "%sRocks" % tag
	LabKit.spikes(world, x0 + 700.0)
	elemental(world, "%sRockElemental0" % tag, x0 + 450.0, GROUND, 90.0)
	elemental(world, "%sRockElemental1" % tag, x0 + 890.0, GROUND, 50.0)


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
			var first := LevelKit.rockfall(world, left, center - 560.0, 1.2)
			first.double_chance = 0.5
			first.name = "%sThreatRocksA" % tag
			var second := LevelKit.rockfall(world, center + 260.0, right, 1.2)
			second.double_chance = 0.5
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


## SECCIÓN LARGA DE PLATAFORMAS SOBRE LAVA (2026-12-02): el suelo desaparece
## en `length` px (en el 8-1, el 25 % del nivel) y se cruza saltando de plataforma
## en plataforma (anchos 140-210 px, huecos 120-190 px, alturas hasta 110 px).
## Una de cada cuatro se hunde y tres géiseres salen de la lava entre ellas. El
## fondo mata (pozo de lava). Devuelve el número de plataformas.
static func seg_lavaway(world: Node2D, x_start: float, length: float, tag: String, tier: int, ground_gap: Array) -> int:
	var x_end := x_start + length
	ground_gap.append([x_start, x_end])
	var pit := Polygon2D.new()
	pit.name = "%sLavaWayPit" % tag
	pit.z_index = -2
	pit.color = Color(1.0, 0.4, 0.1, 0.85)
	pit.polygon = PackedVector2Array([Vector2(x_start, 720.0), Vector2(x_end, 720.0), Vector2(x_end, 800.0), Vector2(x_start, 800.0)])
	world.add_child(pit)
	var widths := [180.0, 150.0, 200.0, 140.0, 170.0, 190.0, 150.0, 210.0]
	var gaps := [130.0, 170.0, 120.0, 190.0, 150.0, 140.0, 180.0, 125.0]
	var heights := [0.0, -45.0, -90.0, -50.0, 0.0, -60.0, -100.0, -40.0]
	var x := x_start + 110.0
	var index := 0
	var count := 0
	var last_right := x_start
	while x + float(widths[index % 8]) < x_end - 110.0:
		var width: float = widths[index % 8]
		var top: float = GROUND + float(heights[index % 8])
		var center := Vector2(x + width * 0.5, top + 12.0)
		if index % 4 == 3:
			sinking(world, center, width, "%sWaySink%d" % [tag, index], tier)
		else:
			LevelKit.platform(world, center, Vector2(width, 24.0), ROCK, Platform.Kind.STATIC, "%sWayRock%d" % [tag, index])
			# Dos arqueros apostados en las rocas más anchas.
			if index == 2 or index == 8:
				LevelKit.archer(world, "%sWayArcher%d" % [tag, index], center.x, top).set("patrol_distance", 20.0)
		var gap: float = gaps[index % 8]
		if index % 3 == 1:
			geyser(world, x + width + gap * 0.5, "%sWayGeyser%d" % [tag, index], 0.9 * float(count % 3), tier).position.y = GROUND + 60.0
		last_right = x + width
		x += width + gap
		index += 1
		count += 1
	# Último apoyo antes de volver al suelo: sin él quedaba un salto de hasta
	# 460 px (lo encontró volcano_smoke_test el 2026-12-02).
	var leftover := x_end - last_right
	if leftover > 220.0:
		var final_width := maxf(90.0, leftover - 240.0)
		var center_x := last_right + leftover * 0.5
		LevelKit.platform(world, Vector2(center_x, GROUND + 12.0), Vector2(final_width, 24.0), ROCK, Platform.Kind.STATIC, "%sWayLanding" % tag)
		count += 1
	return count


## Lluvia de rocas de fondo en los tramos de suelo (no en el fuego ni el descanso).
static func ambient_rocks(world: Node2D, kinds: Array, first_x: float, interval: float = 1.5) -> void:
	var start := -1
	var made := 0
	for index in range(kinds.size() + 1):
		var rocky := index < kinds.size() and ["geysers", "elementals", "sink", "rocks"].has(String(kinds[index]))
		if rocky and start < 0:
			start = index
		elif not rocky and start >= 0:
			var spawner := LevelKit.rockfall(world, first_x + SLOT * float(start), first_x + SLOT * float(index) - 40.0, interval)
			spawner.double_chance = 0.45
			spawner.name = "AmbientRocks%d" % made
			made += 1
			start = -1


## Junto a los pilares de fuego nunca hay dos magos (2026-12-02): agrupa los
## géiseres cercanos y deja un solo mago en cada grupo (los demás se quitan).
## Llamar después de colocar segmentos y enemigos de relleno.
static func limit_vent_mages(world: Node2D) -> void:
	var columns: Array[float] = []
	var mages: Array[Node2D] = []
	for child in world.get_children():
		if child is Geyser:
			columns.append((child as Node2D).position.x)
		elif child is RangedEnemy and not (child is SpreadEnemy):
			mages.append(child as Node2D)
	columns.sort()
	mages.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.position.x < b.position.x)
	var first := 0
	for index in columns.size():
		if index + 1 < columns.size() and columns[index + 1] - columns[index] < VENT_CLUSTER_GAP:
			continue
		var kept := false
		for mage in mages:
			if is_instance_valid(mage) and mage.get_parent() == world and mage.position.x >= columns[first] - VENT_MARGIN and mage.position.x <= columns[index] + VENT_MARGIN:
				if kept:
					world.remove_child(mage)
					mage.queue_free()
				kept = true
		first = index + 1


## Plataformas extra a 170 px de altura en los tramos sin fuego (8-2).
static func extra_platforms(world: Node2D, kinds: Array, first_x: float) -> void:
	var spots := {"geysers": [445.0, 675.0], "elementals": [260.0, 640.0], "rocks": [260.0, 860.0], "sink": [525.0, 720.0], "rest": [200.0, 860.0]}
	for index in kinds.size():
		var kind := String(kinds[index])
		if not spots.has(kind):
			continue
		var x0 := first_x + SLOT * float(index)
		var number := 0
		for offset in spots[kind]:
			var width := 120.0 if kind == "geysers" or kind == "sink" else 150.0
			LevelKit.platform(world, Vector2(x0 + float(offset), GROUND - 170.0 + 12.0), Vector2(width, 24.0), ROCK, Platform.Kind.STATIC, "Extra%d_%d" % [index, number])
			number += 1


## Construye una secuencia de segmentos; devuelve los huecos de suelo.
static func sequence(world: Node2D, kinds: Array, first_x: float, tag_prefix: String, tier: int, fire_threats: int = 1, fire_rotation: int = 0, level_width: float = 0.0) -> Array:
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
			"lavaway":
				seg_lavaway(world, x0 + 300.0, roundf(level_width * 0.25), tag, level_tier, gaps)
			"rest":
				seg_rest(world, x0, tag, level_tier)
	return gaps
