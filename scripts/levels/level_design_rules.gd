class_name LevelDesignRules
extends RefCounted
## Reglas generales de diseño de niveles (2026-11-27). Fuente única para tests
## y herramientas; el texto completo de cada regla está en DISENO_NIVELES.md
## (sección "Reglas generales") y en `.opencode/agent/levels-world.md`.
##
## R1 Salida a la vista: ningún enemigo en la PRIMERA MITAD de la pantalla
##    inicial (la mitad del lado por el que se empieza: la izquierda si el
##    portal está a la derecha, la derecha si el nivel va hacia la izquierda).
##    Así el jugador ve el nivel antes de que nada pueda atacarle.
##    -> `enemies_in_start_half()`, comprobada en critical_path_smoke_test.
##    Es la regla general al crear enemigos (junto con R2): `enemy_spawn_violations()`
##    avisa al hornear un nivel y al ejecutarlo desde el editor.
## R2 Salida segura: el jugador nace apoyado y sin enemigos a < 160 px
##    (critical_path_smoke_test).
## R3 Espaciado: huecos entre plataformas >= 1,5x el jugador (PlatformSpacing).
## R4 Portal y controles apoyados en suelo y dentro de la cámara
##    (critical_path_smoke_test).
## R5 Los clavos sobre plataformas usan `Platform.Kind.SPIKED` (clavos en los
##    bordes, centro libre), nunca un pincho suelto encima.
## R6 Al menos una hierba curativa por nivel (salvo el nivel 35, de un solo
##    golpe, donde no sirven). -> `count_in_level()`, `min_herbs()`
## R7 Exactamente un control (bandera) por nivel, salvo los niveles de
##    `NO_CHECKPOINT_LEVELS` (6-3 y 6-4, sin control desde 2026-12-01).
##    -> `count_in_level()`, `expected_checkpoints()`
## R8 Toda trampa con ciclo avisa >= 0,4 s antes de dañar (>= 0,8 s si el golpe
##    es pesado: prensas y catapultas). -> `short_warnings()`
## R10 Ningún enemigo nace a menos de 320 px de un control (2026-12-01): al
##     reaparecer allí los enemigos vuelven a su posición inicial, así que esa
##     posición no puede estar junto al control (la babosa del nivel 22 golpeaba
##     nada más reaparecer). -> `enemy_spawn_violations()`
## R11 Ningún enemigo ni trampa junto al punto donde un portal enlazado deja al
##     jugador (2026-12-02): a menos de 220 px un enemigo o 170 px una trampa
##     (el haz del láser cuenta con 150 px). -> `portal_exit_violations()`
## R12 Ningún enemigo ocupa el mismo espacio que una trampa (2026-12-02): ni en
##     su posición inicial ni en su recorrido de patrulla. Pinchos y trampas
##     sueltas ocupan ~70 px a cada lado; las sierras, su recorrido; el láser y
##     el suelo eléctrico, su haz o franja. -> `enemy_trap_overlaps()`
## R9 Hueco libre (1,5 J) sobre el portal y sobre el control; las plataformas
##    móviles que pasan por encima no cuentan. -> `blocked_goals()`

const START_SAFE_RADIUS := 160.0
const MIN_WARNING := 0.4
const MIN_HEAVY_WARNING := 0.8
## Hueco libre sobre portal y control: 1,5 J.
const GOAL_CLEARANCE := 72.0
## R10: radio sin enemigos alrededor de cada control (6,7 J).
const CHECKPOINT_SAFE_RADIUS := 320.0


static func start_view(level: Node2D) -> Rect2:
	## Pantalla inicial: lo que muestra la cámara del nivel ahora mismo (llamar
	## justo tras cargarlo, con la cámara ya colocada sobre el jugador).
	return EnemySenses.visible_rect(level)


static func travel_direction(level: Node2D) -> float:
	var player := level.get_node_or_null("Player") as Node2D
	var portal := level.get_node_or_null("ExitPortal") as Node2D
	if player == null or portal == null:
		return 1.0
	var start: Vector2 = level.get_meta("start_point", player.global_position)
	return -1.0 if portal.global_position.x < start.x else 1.0


static func start_half(level: Node2D) -> Rect2:
	## Primera mitad de la pantalla inicial según el sentido del recorrido.
	var view := start_view(level)
	var half := Rect2(view.position, Vector2(view.size.x * 0.5, view.size.y))
	if travel_direction(level) < 0.0:
		half.position.x += view.size.x * 0.5
	return half


static func enemies_in_start_half(level: Node2D) -> Array[Node2D]:
	## R1: enemigos (grupo "enemies") dentro de la primera mitad de la pantalla
	## inicial. Debe devolver una lista vacía.
	var half := start_half(level)
	var found: Array[Node2D] = []
	if half.size == Vector2.ZERO:
		return found
	for enemy in level.get_tree().get_nodes_in_group("enemies"):
		var node := enemy as Node2D
		if node != null and level.is_ancestor_of(node) and half.has_point(node.global_position):
			found.append(node)
	return found


static func spawn_position(enemy: Node2D) -> Vector2:
	## Posición donde nace el enemigo (y a la que vuelve al reaparecer el
	## jugador), no la actual: los que patrullan ya se han movido.
	if enemy is TrainingDummy and bool(enemy.get("_start_recorded")) and enemy.get_parent() is Node2D:
		return (enemy.get_parent() as Node2D).to_global(enemy.get("_start_position"))
	return enemy.global_position


static func enemy_spawn_violations(level: Node2D) -> Array[String]:
	## Regla general al CREAR enemigos (2026-12-01): R1 + R2 + R10. Devuelve un
	## texto por enemigo demasiado cerca del inicio o de un control (vacía = bien).
	## La usan critical_path_smoke_test, tools/bake_levels.gd (aviso al hornear)
	## y TestLevel al ejecutar desde el editor (aviso en la consola).
	var problems: Array[String] = []
	var player := level.get_node_or_null("Player") as Node2D
	if player == null:
		return problems
	var start: Vector2 = level.get_meta("start_point", player.global_position)
	for enemy in level.get_tree().get_nodes_in_group("enemies"):
		var node := enemy as Node2D
		if node != null and level.is_ancestor_of(node) and spawn_position(node).distance_to(start) < START_SAFE_RADIUS:
			problems.append("R2 %s a %d px del inicio" % [node.name, int(spawn_position(node).distance_to(start))])
	for node in enemies_in_start_half(level):
		problems.append("R1 %s en la primera mitad de la pantalla inicial (x=%d)" % [node.name, int(node.global_position.x)])
	for checkpoint in level.get_tree().get_nodes_in_group("checkpoints"):
		if not level.is_ancestor_of(checkpoint):
			continue
		var at: Vector2 = (checkpoint as Node2D).global_position
		for enemy in level.get_tree().get_nodes_in_group("enemies"):
			var node := enemy as Node2D
			if node != null and level.is_ancestor_of(node) and spawn_position(node).distance_to(at) < CHECKPOINT_SAFE_RADIUS:
				problems.append("R10 %s a %d px del control" % [node.name, int(spawn_position(node).distance_to(at))])
	return problems


## Niveles sin punto de control por diseño (2026-12-01): 28 (6-3) y 29 (6-4).
const NO_CHECKPOINT_LEVELS := [28, 29]


## Hierbas mínimas del nivel `number` (R6): 0 en el nivel de un solo golpe.
static func min_herbs(number: int) -> int:
	return 0 if number == 35 else 1


## Controles que debe tener el nivel `number` (R7).
static func expected_checkpoints(number: int) -> int:
	if number in NO_CHECKPOINT_LEVELS:
		return 0
	# 5-5 (2026-12-04): una bandera en cada extremo y otra en el piso superior.
	return 3 if number == 25 else 1


## R11: elementos peligrosos junto a la salida de un portal enlazado.
static func portal_exit_violations(level: Node) -> Array[String]:
	var found: Array[String] = []
	for node in level.get_tree().get_nodes_in_group("linked_portals"):
		if not level.is_ancestor_of(node):
			continue
		var portal := node as LinkedPortal
		var exit_point := portal.global_position + portal.exit_offset
		for enemy in level.get_tree().get_nodes_in_group("enemies"):
			if level.is_ancestor_of(enemy) and enemy is Node2D and spawn_position(enemy as Node2D).distance_to(exit_point) < 220.0:
				found.append("R11 %s a menos de 220 px de la salida de %s" % [enemy.name, portal.name])
		for group in ["saws", "spikes", "hazards"]:
			for trap in level.get_tree().get_nodes_in_group(group):
				if not level.is_ancestor_of(trap) or not (trap is Node2D) or not (trap as CanvasItem).is_visible_in_tree():
					continue
				var distance := (trap as Node2D).global_position.distance_to(exit_point)
				if trap is LaserBeam:
					var beam := trap as LaserBeam
					var end := beam.global_position + Vector2.from_angle(beam.global_rotation) * beam.beam_length
					distance = Geometry2D.get_closest_point_to_segment(exit_point, beam.global_position, end).distance_to(exit_point) + 20.0
					if distance < 150.0:
						found.append("R11 %s a menos de 150 px de la salida de %s" % [trap.name, portal.name])
					continue
				if trap is ElectricFloor:
					var strip := trap as ElectricFloor
					if absf(strip.to_local(exit_point).x) < strip.floor_width * 0.5 + 100.0:
						found.append("R11 %s junto a la salida de %s" % [trap.name, portal.name])
					continue
				if distance < 170.0 and not found.has("R11 %s a menos de 170 px de la salida de %s" % [trap.name, portal.name]):
					found.append("R11 %s a menos de 170 px de la salida de %s" % [trap.name, portal.name])
	return found


## Rectángulo (en el mundo) que ocupa una trampa; vacío si no aplica.
static func trap_rect(trap: Node2D) -> Rect2:
	var at := trap.global_position
	if trap is LaserBeam:
		var beam := trap as LaserBeam
		var end := at + Vector2.from_angle(beam.global_rotation) * beam.beam_length
		return Rect2(Vector2(minf(at.x, end.x), minf(at.y, end.y)), Vector2(absf(end.x - at.x), absf(end.y - at.y))).grow(beam.beam_width * 0.5 + 20.0)
	if trap is Geyser:
		var vent := trap as Geyser
		return Rect2(at + Vector2(-vent.column_width * 0.5 - 18.0, -vent.column_height - 20.0), Vector2(vent.column_width + 36.0, vent.column_height + 50.0))
	if trap is ElectricFloor:
		var strip := trap as ElectricFloor
		return Rect2(at + Vector2(-strip.floor_width * 0.5, -60.0), Vector2(strip.floor_width, 90.0))
	if trap.is_in_group("saws") and "move_range" in trap:
		var travel := float(trap.get("move_range"))
		return Rect2(at + Vector2(-travel - 30.0, -40.0), Vector2(travel * 2.0 + 60.0, 80.0))
	return Rect2(at + Vector2(-70.0, -50.0), Vector2(140.0, 80.0))


## R12: enemigos que comparten espacio con una trampa.
static func enemy_trap_overlaps(level: Node) -> Array[String]:
	var found: Array[String] = []
	var traps: Array[Node2D] = []
	for group in ["saws", "spikes", "hazards"]:
		for trap in level.get_tree().get_nodes_in_group(group):
			# Las plataformas con ciclo (temporizadas, que se derrumban) no son trampas.
			if trap is TimedPlatform or trap is CrumblingPlatform:
				continue
			if level.is_ancestor_of(trap) and trap is Node2D and (trap as CanvasItem).is_visible_in_tree() and not traps.has(trap):
				traps.append(trap as Node2D)
	for enemy in level.get_tree().get_nodes_in_group("enemies"):
		if not level.is_ancestor_of(enemy) or not (enemy is Node2D):
			continue
		var spawn := spawn_position(enemy as Node2D)
		var patrol := 0.0
		var is_anchored: bool = "anchored" in enemy and bool(enemy.get("anchored"))
		if "patrol_distance" in enemy and not is_anchored:
			patrol = float(enemy.get("patrol_distance"))
		var body := Rect2(spawn + Vector2(-30.0 - patrol, -30.0), Vector2(60.0 + patrol * 2.0, 60.0))
		for trap in traps:
			if body.intersects(trap_rect(trap)):
				found.append("R12 %s comparte espacio con %s" % [enemy.name, trap.name])
				break
	return found


static func count_in_level(level: Node, group: String) -> int:
	var total := 0
	for node in level.get_tree().get_nodes_in_group(group):
		if level.is_ancestor_of(node):
			total += 1
	return total


static func is_heavy_hazard(hazard: Hazard) -> bool:
	return hazard is CrusherTrap or hazard is Catapult


static func short_warnings(level: Node) -> Array[String]:
	## R8: trampas con ciclo cuyo aviso es demasiado corto.
	var found: Array[String] = []
	for node in level.get_tree().get_nodes_in_group("hazards"):
		var hazard := node as Hazard
		if hazard == null or not level.is_ancestor_of(hazard):
			continue
		var minimum := MIN_HEAVY_WARNING if is_heavy_hazard(hazard) else MIN_WARNING
		if hazard.warning_time < minimum - 0.001:
			found.append("%s %.2f s" % [hazard.name, hazard.warning_time])
	return found


static func blocked_goals(level: Node2D) -> Array[String]:
	## R9: portal y controles con geometría fija a menos de GOAL_CLEARANCE por
	## encima (en gravedad invertida, por debajo). Se ignoran cuerpos móviles.
	var found: Array[String] = []
	var player := level.get_node_or_null("Player") as Player
	var up := 1.0 if player != null and player.inverted_gravity else -1.0
	var goals: Array[Node2D] = []
	var portal := level.get_node_or_null("ExitPortal") as Node2D
	if portal != null:
		goals.append(portal)
	for node in level.get_tree().get_nodes_in_group("checkpoints"):
		if level.is_ancestor_of(node):
			goals.append(node as Node2D)
	var space := level.get_world_2d().direct_space_state
	for goal in goals:
		var from := goal.global_position
		var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, GOAL_CLEARANCE * up), 1)
		var excluded: Array[RID] = []
		for _attempt in 8:
			query.exclude = excluded
			var hit := space.intersect_ray(query)
			if hit.is_empty():
				break
			var collider := hit["collider"] as Node
			if _is_moving_body(collider):
				excluded.append(hit["rid"])
				continue
			found.append("%s (%s a %d px)" % [goal.name, collider.name, int(absf(float(hit["position"].y) - from.y))])
			break
	return found


static func _is_moving_body(node: Node) -> bool:
	var script := node.get_script() as Script
	if script != null and script.resource_path.ends_with("moving_platform.gd"):
		return true
	if node is Platform:
		return (node as Platform).is_moving()
	return node is AnimatableBody2D and not node is Platform and not node is Drawbridge
