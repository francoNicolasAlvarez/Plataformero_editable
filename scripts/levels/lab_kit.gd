class_name LabKit
extends RefCounted
## Utilidades de los niveles del mundo 7 "LABORATORIO Y TECNOLOGÍA" (2026-12-01):
## cielo de laboratorio, colocadores de las mecánicas nuevas (láser, portales
## enlazados, suelo eléctrico, torreta, dron) y SEGMENTOS reutilizables de
## ~1000 px calibrados con las métricas de los niveles 1-25 (~15 000 px de ruta,
## ~1,3 enemigos y ~8 trampas por 1000 px, ~2 plataformas por 1000 px).
## Cada generador de nivel (`level_thirtyone_layout.gd`...) describe su diseño
## como una secuencia de segmentos; las escenas horneadas son la fuente de verdad.

const GROUND := 640.0
const SKY := {"top": Color("#0d2630"), "mid": Color("#1b4752"), "bottom": Color("#4a8686"), "cloud": Color("#7fc2c0")}
const PANEL := Color("#8aa4b4")
const PANEL_DARK := Color("#566b7a")
const FLOOR := Color("#3b4a58")
const SLOT := 1050.0
## Altura de los emisores colgados (el haz vertical llega al suelo).
const EMITTER_Y := 100.0
## Techo de los niveles de gravedad (se camina por debajo, boca abajo).
const CEILING_Y := 90.0
const CEILING_THICKNESS := 30.0


## Paletas por nivel (2026-12-02): cada laboratorio tiene su hora y su ciudad.
## [cielo, edificios lejanos, edificios medios, semilla]
const PALETTES := [
	[{"top": Color("#0d2630"), "mid": Color("#1b4752"), "bottom": Color("#4a8686"), "cloud": Color("#7fc2c0")}, Color("#0f2f39"), Color("#14414c"), 0],
	[{"top": Color("#150f33"), "mid": Color("#32245a"), "bottom": Color("#7a5a9a"), "cloud": Color("#8a74b0")}, Color("#1e1842"), Color("#2c2358"), 30],
	[{"top": Color("#060d1f"), "mid": Color("#122447"), "bottom": Color("#33578c"), "cloud": Color("#4f6f9e")}, Color("#0b1730"), Color("#132647"), 60],
	[{"top": Color("#14241a"), "mid": Color("#2f4a2e"), "bottom": Color("#9a9a52"), "cloud": Color("#8aa070")}, Color("#182c1e"), Color("#223d28"), 90],
	[{"top": Color("#1a080c"), "mid": Color("#44141c"), "bottom": Color("#8c3a3a"), "cloud": Color("#7a3a44")}, Color("#240d12"), Color("#36141b"), 120],
]


static func start(level: Node2D, node_name: String, width: float, palette: int = 0) -> Node2D:
	var world := LevelKit.begin(level, node_name)
	var colors: Array = PALETTES[clampi(palette, 0, PALETTES.size() - 1)]
	TowerKit.sky(world, Rect2(-300.0, -300.0, width + 600.0, 1400.0), colors[0])
	backdrop(world, width, colors[1], colors[2], int(colors[3]))
	return world


## Ciudad de fondo (2026-12-02): dos capas (la cercana se quitó a petición) de edificios con parallax (rascacielos
## lejanos casi sin ventanas y edificios medios con pisos y ventanas) y una tubería. Todo va detrás del nivel (z -16 a -11;
## `DrawLayers`: decorado <= -6) y no colisiona.
static func backdrop(world: Node2D, _width: float, far_color: Color = Color("#0f2f39"), mid_color: Color = Color("#14414c"), seed_offset: int = 0) -> void:
	var layers := [
		# [nombre, scroll, z, color de pared, alto min, alto max, ventanas, lit, semilla, ancho min, ancho max]
		["CityFar", 0.12, -16, far_color, 380.0, 560.0, false, 0.0, 11 + seed_offset, 90.0, 170.0],
		["CityMid", 0.28, -14, mid_color, 260.0, 460.0, true, 0.18, 23 + seed_offset, 120.0, 220.0],
	]
	for data in layers:
		var parallax := Parallax2D.new()
		parallax.name = "%sParallax" % data[0]
		parallax.scroll_scale = Vector2(float(data[1]), 1.0)
		parallax.repeat_size = Vector2(2400.0, 0.0)
		parallax.repeat_times = 4
		parallax.z_index = int(data[2])
		world.add_child(parallax)
		var city := CityLayer.new()
		city.name = String(data[0])
		city.pattern_width = 2400.0
		city.wall_color = data[3]
		city.floor_line_color = (data[3] as Color).darkened(0.35)
		city.min_height = float(data[4])
		city.max_height = float(data[5])
		city.with_windows = bool(data[6])
		city.lit_chance = float(data[7])
		city.seed_value = int(data[8])
		city.min_width = float(data[9])
		city.max_width = float(data[10])
		parallax.add_child(city)
	var pipe := Line2D.new()
	pipe.name = "DecorPipe"
	pipe.z_index = -11
	pipe.width = 16.0
	pipe.default_color = Color(0.2, 0.38, 0.45, 0.8)
	pipe.points = PackedVector2Array([Vector2(-200.0, 90.0), Vector2(_width + 200.0, 90.0)])
	world.add_child(pipe)


static func finish(level: Node2D, world: Node2D, width: float, spawn: Vector2, portal: Vector2, route: PackedVector2Array) -> void:
	TowerKit.fall_zone(world, 780.0, width, "FallZone")
	LevelKit.place_player(level, spawn)
	TowerKit.portal(level, portal)
	TowerKit.camera(level, Rect2(0.0, 0.0, width, 720.0), false)
	level.call("set_route", route)


# --- Mecánicas --------------------------------------------------------------

## Láser vertical colgado de `top_y` que llega hasta `bottom_y`.
static func laser_v(world: Node2D, x: float, top_y: float, bottom_y: float, node_name: String, delay: float = 0.0, tier: int = 1) -> LaserBeam:
	var node := LaserBeam.new()
	node.name = node_name
	node.position = Vector2(x, top_y)
	node.rotation = PI * 0.5
	node.beam_length = bottom_y - top_y
	_cycle(node, delay, tier)
	world.add_child(node)
	return node


## Ciclo del láser según la dificultad (tier 1 = tranquilo, 3 = rápido).
static func _cycle(node: Hazard, delay: float, tier: int) -> void:
	node.warning_time = 0.9
	node.active_time = 1.0
	node.cooldown_time = [2.2, 1.9, 1.5][clampi(tier - 1, 0, 2)]
	node.initial_delay = delay


static func portal_pair(world: Node2D, a: Vector2, b: Vector2, link_id: String, node_name: String, exit_a: Vector2 = Vector2.ZERO, exit_b: Vector2 = Vector2.ZERO) -> Array:
	var first := LinkedPortal.new()
	first.name = "%sA" % node_name
	first.link_id = link_id
	first.position = a
	first.exit_offset = exit_a
	first.ring_color = Color(0.35, 0.85, 1.0)
	world.add_child(first)
	var second := LinkedPortal.new()
	second.name = "%sB" % node_name
	second.link_id = link_id
	second.position = b
	second.exit_offset = exit_b
	second.ring_color = Color(1.0, 0.65, 0.3)
	world.add_child(second)
	return [first, second]


static func electric(world: Node2D, center_x: float, top: float, width: float, node_name: String, delay: float = 0.0, tier: int = 1) -> ElectricFloor:
	var node := ElectricFloor.new()
	node.name = node_name
	node.floor_width = width
	node.position = Vector2(center_x, top)
	node.warning_time = 0.9
	node.active_time = 1.3
	node.cooldown_time = [2.4, 2.0, 1.6][clampi(tier - 1, 0, 2)]
	node.initial_delay = delay
	world.add_child(node)
	return node


static func turret(world: Node2D, node_name: String, x: float, top: float) -> TurretEnemy:
	var node := (load("res://scenes/enemies/turret_enemy.tscn") as PackedScene).instantiate() as TurretEnemy
	node.name = node_name
	node.position = Vector2(x, top - 24.0)
	world.add_child(node)
	return node


static func drone(world: Node2D, node_name: String, x: float, y: float, patrol: float = 180.0) -> PatrolDrone:
	var node := (load("res://scenes/enemies/patrol_drone.tscn") as PackedScene).instantiate() as PatrolDrone
	node.name = node_name
	node.position = Vector2(x, y)
	node.patrol_distance = patrol
	world.add_child(node)
	return node


static func panel(world: Node2D, center: Vector2, size: Vector2, node_name: String) -> Platform:
	return LevelKit.platform(world, center, size, PANEL, Platform.Kind.STATIC, node_name)


# --- Segmentos (x0 = inicio de la ranura de SLOT px) --------------------------

## Dos láseres verticales desfasados con un descanso entre ellos.
## Un pincho suelto (140 px de ancho: se salta de una vez) centrado en `x`.
## `count` se conserva por compatibilidad pero solo se coloca uno: varios
## juntos formaban una franja casi imposible de saltar.
static func spikes(world: Node2D, x: float, _count: int = 1) -> void:
	LevelKit.spike(world, x, GROUND)


static func seg_gate(world: Node2D, x0: float, tag: String, tier: int) -> void:
	spikes(world, x0 + 110.0, 3)
	laser_v(world, x0 + 250.0, EMITTER_Y, GROUND, "%sGateA" % tag, 0.0, tier)
	laser_v(world, x0 + 700.0, EMITTER_Y, GROUND, "%sGateB" % tag, 1.9, tier)
	spikes(world, x0 + 475.0, 1)


## Alterna vallas bajas (hay que saltarlas) y láseres de techo (no hay que
## saltar): cuatro láseres con fases distintas.
static func seg_fences(world: Node2D, x0: float, tag: String, tier: int) -> void:
	laser_v(world, x0 + 180.0, GROUND - 100.0, GROUND, "%sFenceA" % tag, 0.0, tier)
	laser_v(world, x0 + 430.0, EMITTER_Y, GROUND - 100.0, "%sOverheadA" % tag, 1.2, tier)
	laser_v(world, x0 + 680.0, GROUND - 100.0, GROUND, "%sFenceB" % tag, 2.4, tier)
	laser_v(world, x0 + 930.0, EMITTER_Y, GROUND - 100.0, "%sOverheadB" % tag, 0.6, tier)


## Torreta sobre una plataforma elevada y suelo libre debajo.
static func seg_turret(world: Node2D, x0: float, tag: String, tier: int) -> void:
	spikes(world, x0 + 110.0, 3)
	panel(world, Vector2(x0 + 640.0, GROUND - 170.0 + 12.0), Vector2(240.0, 24.0), "%sTurretLedge" % tag)
	turret(world, "%sTurret" % tag, x0 + 700.0, GROUND - 170.0)
	spikes(world, x0 + 780.0, 3)
	LevelKit.saw(world, Vector2(x0 + 480.0, GROUND - 30.0), 40.0, 1.4).name = "%sSaw" % tag
	if tier >= 2:
		laser_v(world, x0 + 240.0, GROUND - 100.0, GROUND, "%sTurretFence" % tag, 0.8, tier)
	panel(world, Vector2(x0 + 330.0, GROUND - 130.0 + 12.0), Vector2(150.0, 24.0), "%sCover" % tag)


## Dron patrullando sobre un tramo con valla.
static func seg_drone(world: Node2D, x0: float, tag: String, tier: int) -> void:
	spikes(world, x0 + 110.0, 3)
	LevelKit.saw(world, Vector2(x0 + 300.0, GROUND - 30.0), 50.0, 1.4).name = "%sSaw" % tag
	spikes(world, x0 + 620.0, 3)
	drone(world, "%sDrone" % tag, x0 + 500.0, GROUND - 210.0, 200.0)
	laser_v(world, x0 + 880.0, GROUND - 100.0, GROUND, "%sDroneFence" % tag, 0.5, tier)
	if tier >= 3:
		drone(world, "%sDroneB" % tag, x0 + 760.0, GROUND - 250.0, 140.0)


## TRAMO DE FUEGO (2026-12-02): suelo eléctrico de 3 200 px (5 veces el antiguo
## de 640) a lo largo de 4 ranuras, sin piedras de apoyo: una ÚNICA plataforma
## segura más alta (190 px) en el centro. Encima se colocan `threats` amenazas
## de tipos distintos (láser, dron, láser de techo, torreta alta, murciélagos),
## una por tipo; el nivel 7-1 usa 1 y cada nivel siguiente con tramos de fuego
## suma 1. `rotation` desplaza el orden de los tipos para variar las
## combinaciones entre tramos y niveles. Las 3 ranuras siguientes son `fire_cont`.
const FIRE_LENGTH := 3200.0
const FIRE_THREATS := ["laser", "drone", "overhead", "turret", "bats"]
const FIRE_PLATFORM_HEIGHT := 190.0


static func seg_fire(world: Node2D, x0: float, tag: String, tier: int, threats: int, rotation: int) -> void:
	var left := x0 + 500.0
	var right := left + FIRE_LENGTH
	var center := (left + right) * 0.5
	var fire := electric(world, center, GROUND, FIRE_LENGTH, "%sFire" % tag, 0.0, tier)
	fire.cooldown_time = [4.4, 4.0, 3.6][clampi(tier - 1, 0, 2)]
	panel(world, Vector2(center, GROUND - FIRE_PLATFORM_HEIGHT + 12.0), Vector2(200.0, 24.0), "%sSafe" % tag)
	for index in clampi(threats, 0, FIRE_THREATS.size()):
		var kind: String = FIRE_THREATS[(index + rotation) % FIRE_THREATS.size()]
		_fire_threat(world, kind, left, right, tag, tier, index)


static func _fire_threat(world: Node2D, kind: String, left: float, right: float, tag: String, tier: int, index: int) -> void:
	var length := right - left
	match kind:
		"laser":
			laser_v(world, left + length * 0.22, EMITTER_Y, GROUND, "%sThreatLaserA" % tag, 0.0, tier)
			laser_v(world, left + length * 0.78, EMITTER_Y, GROUND, "%sThreatLaserB" % tag, 1.7, tier)
		"drone":
			for n in 3:
				# Lejos de los láseres (0,22/0,32/0,68/0,78) y de la plataforma segura (0,5).
				drone(world, "%sThreatDrone%d" % [tag, n], left + length * [0.12, 0.4, 0.88][n], GROUND - 300.0 - float(n % 2) * 50.0, 160.0)
		"overhead":
			laser_v(world, left + length * 0.32, EMITTER_Y, GROUND - 100.0, "%sThreatOverheadA" % tag, 0.9, tier)
			laser_v(world, left + length * 0.68, EMITTER_Y, GROUND - 100.0, "%sThreatOverheadB" % tag, 2.4, tier)
		"turret":
			for n in 2:
				var x := left + length * (0.12 + 0.76 * float(n))
				panel(world, Vector2(x, GROUND - 430.0 + 12.0), Vector2(120.0, 24.0), "%sThreatPerch%d" % [tag, n])
				turret(world, "%sThreatTurret%d" % [tag, n], x, GROUND - 430.0)
		"bats":
			var spawner := LevelKit.bats(world, 2.6, 1.0 + float(index))
			spawner.name = "%sThreatBats" % tag
			spawner.zone_from = left
			spawner.zone_to = right


## Pared alta atravesada por un par de portales (dos lados del muro).
static func seg_wall_portal(world: Node2D, x0: float, tag: String, tier: int) -> void:
	TowerKit.block(world, Rect2(x0 + 470.0, GROUND - 460.0, 60.0, 460.0), "%sWall" % tag, PANEL_DARK)
	portal_pair(world, Vector2(x0 + 360.0, GROUND - 42.0), Vector2(x0 + 640.0, GROUND - 42.0), tag, "%sPortal" % tag, Vector2(-70.0, 0.0), Vector2(70.0, 0.0))
	laser_v(world, x0 + 930.0, EMITTER_Y, GROUND, "%sWallLaser" % tag, 0.4, tier)


## Foso ancho que solo se cruza por el portal (el fondo mata).
static func seg_pit_portal(world: Node2D, x0: float, tag: String, tier: int, ground_gap: Array) -> void:
	ground_gap.append([x0 + 330.0, x0 + 800.0])
	portal_pair(world, Vector2(x0 + 270.0, GROUND - 42.0), Vector2(x0 + 880.0, GROUND - 42.0), tag, "%sPortal" % tag, Vector2(-70.0, 0.0), Vector2(70.0, 0.0))
	panel(world, Vector2(x0 + 565.0, GROUND - 40.0), Vector2(110.0, 24.0), "%sIsland" % tag)


## Cinta transportadora de 600 px que sustituye al suelo (alterna sentido por
## ranura: en contra frena, a favor acelera) con un láser encima y pinchos al
## final; el suelo fijo de antes y de después lo pone `ground_with_gaps`.
static func seg_belt(world: Node2D, x0: float, tag: String, tier: int, ground_gap: Array) -> void:
	ground_gap.append([x0 + 220.0, x0 + 820.0])
	var belt := LevelKit.platform(world, Vector2(x0 + 520.0, GROUND + 40.0), Vector2(600.0, 80.0), PANEL_DARK, Platform.Kind.STATIC, "%sBelt" % tag)
	belt.conveyor_speed = -260.0 if int(x0 / SLOT) % 2 == 0 else 260.0
	laser_v(world, x0 + 520.0, EMITTER_Y, GROUND, "%sBeltLaser" % tag, 0.4, tier)
	spikes(world, x0 + 870.0, 3)


## Tramo de descanso: hierba y una roca (sin trampas).
static func seg_rest(world: Node2D, x0: float, tag: String, _tier: int) -> void:
	LevelKit.herb(world, x0 + 520.0, GROUND)


## Un enemigo de suelo en la frontera de cada ranura (entre segmentos), salvo
## cerca del control: reparte ~1,3 enemigos por 1000 px junto a torretas y drones.
static func fillers(world: Node2D, kinds: Array, first_x: float, prefix: String, checkpoint_slot: int) -> void:
	for index in kinds.size():
		if index == checkpoint_slot or ["gravity", "rest", "calm", "fire", "fire_cont", "lavaway", "lavaway_cont", "chase", "tesla", "magma"].has(String(kinds[index])):
			continue
		var x := first_x + SLOT * float(index) + 1023.0
		var node_name := "%sFiller%d" % [prefix, index]
		# Junto a los portales no hay enemigos en suelo (R11): un dron alto.
		if kinds[index] == "wall_portal":
			drone(world, node_name, x - 470.0, GROUND - 540.0, 160.0)
			continue
		if kinds[index] == "pit_portal":
			drone(world, node_name, x - 470.0, GROUND - 320.0, 160.0)
			continue
		# R12: entre el último láser/pincho de una ranura y el primero de la
		# siguiente quedan ~130 px: la patrulla se acorta a 30 px.
		var filler: Node = null
		match index % 4:
			0:
				filler = LevelKit.spearman(world, node_name, x, GROUND, true)
			1:
				filler = LevelKit.mage(world, node_name, x, GROUND)
			2:
				filler = LevelKit.slug(world, node_name, x, GROUND)
			3:
				filler = LevelKit.archer(world, node_name, x, GROUND)
		if filler != null and "patrol_distance" in filler:
			filler.set("patrol_distance", 30.0)


## Drones extra a media altura en cada ranura (salvo la del control y las de
## descanso): refuerzo de enemigos voladores (nivel 31).
static func sky_drones(world: Node2D, kinds: Array, first_x: float, prefix: String, checkpoint_slot: int) -> void:
	for index in kinds.size():
		if absi(index - checkpoint_slot) <= 1 or ["rest", "calm", "gravity", "fire", "fire_cont", "chase", "tesla"].has(String(kinds[index])):
			continue
		var x0 := first_x + SLOT * float(index)
		# R12: x entre láseres de cada tipo de segmento y patrulla corta.
		var free_x := {"gate": 475.0, "fences": 555.0, "turret": 330.0, "drone": 330.0}.get(String(kinds[index]), 330.0) as float
		drone(world, "%sSky%d" % [prefix, index], x0 + free_x, GROUND - 330.0 - float(index % 3) * 40.0, 60.0)


## Zona de gravedad invertida de ~650 px con suelo eléctrico debajo y vallas en
## el techo: se vuela al techo, se camina por él saltando las vallas y se cae al
## salir por el otro lado sobre suelo seguro. Necesita el techo (`ceiling`).
static func seg_gravity(world: Node2D, x0: float, tag: String, tier: int) -> void:
	var left := x0 + 200.0
	LevelKit.spearman(world, "%sGuard" % tag, x0 + 70.0, GROUND, true)
	var zone := FortressKit.gravity_zone(world, Rect2(left, CEILING_Y + CEILING_THICKNESS, 650.0, GROUND - CEILING_Y - CEILING_THICKNESS), "%sGravity" % tag)
	zone.set("zone_size", Vector2(650.0, GROUND - CEILING_Y - CEILING_THICKNESS))
	# Suelo de pinchos continuo bajo la zona (se evita volando al techo).
	for index in 5:
		LevelKit.spike(world, left + 70.0 + 130.0 * float(index), GROUND)
	laser_v(world, left + 230.0, CEILING_Y + CEILING_THICKNESS, CEILING_Y + CEILING_THICKNESS + 100.0, "%sCeilingFenceA" % tag, 0.5, tier)
	laser_v(world, left + 470.0, CEILING_Y + CEILING_THICKNESS, CEILING_Y + CEILING_THICKNESS + 100.0, "%sCeilingFenceB" % tag, 1.7, tier)


static func enemy(world: Node2D, scene: String, node_name: String, x: float, y: float) -> Node2D:
	var node := (load("res://scenes/enemies/%s.tscn" % scene) as PackedScene).instantiate() as Node2D
	node.name = node_name
	node.position = Vector2(x, y)
	world.add_child(node)
	return node


static func chaser(world: Node2D, node_name: String, x: float, y: float, skin: int, flying: bool) -> ChaserEnemy:
	var node := enemy(world, "chaser_enemy", node_name, x, y) as ChaserEnemy
	node.look = skin as ChaserEnemy.Look
	node.flying = flying
	return node


## Perseguidores lentos (2026-12-03): uno flotante y otro a pie.
static func seg_chase(world: Node2D, x0: float, tag: String, skin: int) -> void:
	spikes(world, x0 + 110.0)
	chaser(world, "%sChaserAir" % tag, x0 + 520.0, GROUND - 230.0, skin, true)
	spikes(world, x0 + 620.0)
	chaser(world, "%sChaserFoot" % tag, x0 + 860.0, GROUND - 20.0, skin, false)


## Dos bobinas Tesla (2026-12-03): cruzar entre descarga y descarga.
static func seg_tesla(world: Node2D, x0: float, tag: String) -> void:
	spikes(world, x0 + 110.0)
	enemy(world, "tesla_enemy", "%sTeslaA" % tag, x0 + 390.0, GROUND - 20.0)
	spikes(world, x0 + 620.0)
	enemy(world, "tesla_enemy", "%sTeslaB" % tag, x0 + 850.0, GROUND - 20.0)


## CAMINO SUPERIOR (2026-12-03) sobre `slots` ranuras desde `first_slot_x`:
## plataformas fijas y móviles a ~290 px del suelo (se sube con doble salto
## desde el escalón de entrada), con sierras, enemigos y láser propios y
## una hierba de premio al final. Nunca pasa por encima de un tramo de fuego.
static func skyway(world: Node2D, first_slot_x: float, slots: int, tag: String, volcano: bool) -> void:
	var color: Color = VolcanoKit.ROCK if volcano else PANEL
	var top := GROUND - 290.0
	var y := top + 12.0
	LevelKit.platform(world, Vector2(first_slot_x - 120.0, GROUND - 140.0 + 12.0), Vector2(120.0, 24.0), color, Platform.Kind.STATIC, "%sSkyStep" % tag)
	for index in slots:
		var x0 := first_slot_x + SLOT * float(index)
		var name_base := "%sSky%d" % [tag, index]
		LevelKit.platform(world, Vector2(x0 + 110.0, y), Vector2(170.0, 24.0), color, Platform.Kind.STATIC, "%sIn" % name_base)
		LevelKit.moving(world, Vector2(x0 + 270.0, y), Vector2(110.0, 22.0), Vector2(170.0, 0.0), 1.5, color, "%sSlide" % name_base)
		LevelKit.platform(world, Vector2(x0 + 640.0, y), Vector2(200.0, 24.0), color, Platform.Kind.STATIC, "%sMid" % name_base)
		LevelKit.moving(world, Vector2(x0 + 870.0, y), Vector2(110.0, 22.0), Vector2(0.0, -90.0), 1.7, color, "%sLift" % name_base)
		match index % 4:
			0:
				LevelKit.saw(world, Vector2(x0 + 640.0, top - 24.0), 70.0, 1.3).name = "%sSill" % name_base
			1:
				if volcano:
					chaser(world, "%sEnemy" % name_base, x0 + 700.0, top - 120.0, 1, true)
				else:
					turret(world, "%sEnemy" % name_base, x0 + 700.0, top)
			2:
				LevelKit.saw(world, Vector2(x0 + 640.0, top - 90.0), 60.0, 1.6).name = "%sSaw" % name_base
				chaser(world, "%sGhost" % name_base, x0 + 960.0, top - 110.0, 1 if volcano else 0, true)
			3:
				laser_v(world, x0 + 640.0, 60.0, top, "%sLaser" % name_base, 0.7, 2)
	LevelKit.herb(world, first_slot_x + SLOT * float(slots - 1) + 640.0 + 60.0, top)


## Construye una secuencia de segmentos. `kinds` = nombres; devuelve los huecos
## de suelo (para fosos) como [[x0, x1], ...].
static func sequence(world: Node2D, kinds: Array, first_x: float, tag_prefix: String, tier: int, fire_threats: int = 1, fire_rotation: int = 0) -> Array:
	var gaps: Array = []
	var fire_count := 0
	for index in kinds.size():
		var x0 := first_x + SLOT * float(index)
		var tag := "%s%d" % [tag_prefix, index]
		var level_tier := clampi(tier + (1 if index > kinds.size() * 2 / 3 else 0), 1, 3)
		match String(kinds[index]):
			"gate":
				seg_gate(world, x0, tag, level_tier)
			"fences":
				seg_fences(world, x0, tag, level_tier)
			"turret":
				seg_turret(world, x0, tag, level_tier)
			"drone":
				seg_drone(world, x0, tag, level_tier)
			"fire":
				seg_fire(world, x0, tag, level_tier, fire_threats, fire_rotation + fire_count)
				fire_count += 1
			"fire_cont":
				pass
			"wall_portal":
				seg_wall_portal(world, x0, tag, level_tier)
			"pit_portal":
				seg_pit_portal(world, x0, tag, level_tier, gaps)
			"gravity":
				seg_gravity(world, x0, tag, level_tier)
			"belt":
				seg_belt(world, x0, tag, level_tier, gaps)
			"rest":
				seg_rest(world, x0, tag, level_tier)
			"chase":
				seg_chase(world, x0, tag, 0)
			"tesla":
				seg_tesla(world, x0, tag)
			"calm":
				pass
	return gaps


## Suelo continuo salvo en los huecos dados ([[x0, x1], ...] ordenados).
static func ground_with_gaps(world: Node2D, width: float, gaps: Array, color: Color = FLOOR) -> void:
	var cursor := 0.0
	var piece := 0
	for gap in gaps:
		if float(gap[0]) - cursor > 1.0:
			var node := LevelKit.ground(world, cursor, float(gap[0]), color)
			node.name = "LabGround%d" % piece
			piece += 1
		cursor = float(gap[1])
	var last := LevelKit.ground(world, cursor, width, color)
	last.name = "LabGround%d" % piece
