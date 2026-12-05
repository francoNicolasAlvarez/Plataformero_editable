class_name LevelGuide
extends RefCounted
## Datos de la ficha "Info de nivel" (2026-12-03). Las características NO se
## escriben a mano: se leen de la escena del nivel (sin ejecutarla), así la
## ficha sigue siendo cierta aunque el nivel se edite en Godot.

## [nombre del script, categoría, título, explicación, color]
const FEATURES := [
	["slippery", "MECÁNICA", "Suelo resbaladizo", "Cuesta frenar y girar en el suelo; las plataformas no resbalan.", "#bfe4ff"],
	["wind_field", "MECÁNICA", "Viento", "Ráfagas que te empujan; las líneas del aire marcan la dirección.", "#7ec8f2"],
	["gravity_zone", "MECÁNICA", "Gravedad invertida", "En las zonas violetas caes hacia arriba y caminas por el techo.", "#a583e8"],
	["updraft_zone", "MECÁNICA", "Corrientes de aire", "Te elevan mientras estés dentro.", "#9fe0d8"],
	["dark_zone", "MECÁNICA", "Oscuridad", "Solo ves a tu alrededor: avanza atento a los avisos.", "#5a5f8a"],
	["linked_portal", "MECÁNICA", "Portales enlazados", "Entra por uno y sales por su pareja.", "#5ad9ff"],
	["moving_platform", "MECÁNICA", "Plataformas móviles", "Súbete y deja que te lleven.", "#d8a45a"],
	["crumbling_platform", "MECÁNICA", "Plataformas frágiles", "Se rompen poco después de pisarlas.", "#c08a60"],
	["sinking_platform", "MECÁNICA", "Plataformas que se hunden", "Tiemblan y bajan: no te quedes parado.", "#c0604a"],
	["timed_platform", "MECÁNICA", "Plataformas intermitentes", "Aparecen y desaparecen a ritmo fijo.", "#b9a0d8"],
	["launch_pad", "MECÁNICA", "Impulsores", "Te lanzan muy alto o muy lejos.", "#7be08a"],
	["lever_switch", "PUZLE", "Palancas", "Hacen falta para los cambios grandes; a veces varias.", "#e8c45a"],
	["floor_button", "PUZLE", "Botones de suelo", "Se activan cayendo sobre ellos.", "#e89a5a"],
	["grab_item", "PUZLE", "Resorte", "Tócalo: saltas un 55 % más. Aguanta tres dobles saltos.", "#b8865a"],
	["key_pickup", "PUZLE", "Llaves", "La salida se abre cuando las tienes todas.", "#ffd84a"],
	["key_sign", "PUZLE", "Carteles de llaves", "Apuntan a cada llave y se tachan al recogerla.", "#c9925a"],
	["stalactite", "PELIGRO", "Estalactitas", "Caen cuando te acercas y se rompen en pedazos.", "#9a90c8"],
	["front_clouds", "MECÁNICA", "Nubes bajas", "Pasan por delante y tapan la vista.", "#e8f0ff"],
	["eagle_spawner", "ENEMIGO", "Águilas", "Cruzan muy rápido; un aviso marca el lado y la altura.", "#c08040"],
	["rockfall_spawner", "PELIGRO", "Lluvia de rocas", "Una marca en el suelo avisa dónde caerá cada una.", "#b0705a"],
	["laser_beam", "PELIGRO", "Láseres", "Parpadean antes de encenderse.", "#ff6a6a"],
	["electric_floor", "PELIGRO", "Suelo electrificado", "Salta o refúgiate antes de la descarga.", "#7aa8ff"],
	["lava_floor", "PELIGRO", "Suelo de lava", "Arde por ciclos; hay un refugio en medio.", "#ff8a3a"],
	["geyser", "PELIGRO", "Géiseres", "Las burbujas avisan; la columna no se puede saltar.", "#ff9d4a"],
	["chase_lava", "PELIGRO", "Muro de lava", "Te persigue: no te detengas.", "#ff5a2a"],
	["saw_trap", "PELIGRO", "Sierras", "Giran en su sitio: salta por encima.", "#c9ced8"],
	["spike_trap", "PELIGRO", "Pinchos", "Se saltan de una vez.", "#d0d0d0"],
	["blade_wheel", "PELIGRO", "Hélices de cuchillas", "Pasa por el hueco entre dos aspas.", "#b9bdc6"],
	["crusher_trap", "PELIGRO", "Prensas", "Cruza justo después del golpe.", "#a0a8b8"],
	["steam_vent", "PELIGRO", "Chorros de vapor", "Espera a que se apaguen.", "#d8e4ee"],
	["proximity_mine", "PELIGRO", "Minas", "Se activan al acercarte: no te quedes cerca.", "#e07070"],
	["teleport_trap", "PELIGRO", "Trampa de teletransporte", "Te devuelve atrás si la tocas.", "#c070e0"],
	["wall_cannon", "PELIGRO", "Cañones", "Avisan antes de disparar.", "#8a8f99"],
	["catapult", "PELIGRO", "Catapultas", "Una marca indica dónde caerá la roca.", "#a8743d"],
	["walker_enemy", "ENEMIGO", "Patrulleros", "Van y vienen; su cabeza se puede pisar.", "#8fbf6a"],
	["slug_enemy", "ENEMIGO", "Babosas", "Lentas: sáltalas.", "#9ad07a"],
	["spearman_enemy", "ENEMIGO", "Lanceros", "Estiran la lanza tras un aviso.", "#c8a060"],
	["ranged_enemy", "ENEMIGO", "Magos", "Lanzan orbes en grupos de tres.", "#6aa8ff"],
	["spread_enemy", "ENEMIGO", "Arqueros", "Disparan flechas en abanico.", "#d0905a"],
	["brute_enemy", "ENEMIGO", "Hombre fuerte", "Lanza rocas cada 2 s hacia tu lado.", "#d04a4a"],
	["orb_enemy", "ENEMIGO", "Orbes", "Flotan y dañan con todo su cuerpo.", "#9a7ae0"],
	["blast_jumper_enemy", "ENEMIGO", "Saltadores explosivos", "Saltan hacia ti y sueltan una onda.", "#e0864a"],
	["flying_spawner", "ENEMIGO", "Murciélagos", "Cruzan la pantalla volando.", "#7a6a9a"],
	["turret_enemy", "ENEMIGO", "Torretas", "La línea roja avisa: muévete cuando parpadee.", "#8aa0c0"],
	["patrol_drone", "ENEMIGO", "Drones", "Sueltan bombas si pasas por debajo.", "#8da2c0"],
	["fire_elemental", "ENEMIGO", "Elementales de fuego", "Rebotan; queman al instante.", "#ff7a2a"],
	["chaser_enemy", "ENEMIGO", "Perseguidores", "Te siguen despacio: no te quedes quieto.", "#b0e0c0"],
	["tesla_enemy", "ENEMIGO", "Bobinas Tesla", "Cargan y sueltan un anillo eléctrico: aléjate.", "#7ae0ff"],
	["magma_spitter", "ENEMIGO", "Escupelavas", "Lanzan magma en arco hacia ti.", "#ff6a3a"],
	["sky_sentry", "ENEMIGO", "Centinela del cielo", "Desde la esquina superior dispara en cono.", "#e05050"],
	["vacuum_sentry", "ENEMIGO", "Centinela aspirador", "Dispara y absorbe objetos que cruzan la pantalla.", "#4a90e0"],
]
const CATEGORY_ORDER := ["REGLA", "MECÁNICA", "PUZLE", "PELIGRO", "ENEMIGO"]


## Lista de {category, title, text, color} del nivel, ordenada por categoría.
static func features_for(number: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var config := LevelRegistry.get_level(number)
	if config == null or not config.is_implemented():
		return result
	var scene := load(config.scene_path) as PackedScene
	var level := scene.instantiate()
	var found := {}
	var checkpoints := 0
	var one_hit := false
	var inverted := false
	for node in [level] + level.find_children("*", "", true, false):
		var script := (node as Node).get_script() as Script
		if script == null:
			continue
		var id := script.resource_path.get_file().get_basename()
		found[id] = true
		if node is Platform and (node as Platform).slippery:
			found["slippery"] = true
		if id == "checkpoint":
			checkpoints += 1
		if node is Player:
			one_hit = (node as Player).one_hit
			inverted = (node as Player).inverted_controls
	level.free()
	if one_hit:
		result.append(_rule("Un solo golpe", "Cualquier golpe te derrota.", "#ff4a4a"))
	if inverted:
		result.append(_rule("Controles invertidos", "Izquierda y derecha están cambiadas.", "#e08ae0"))
	if checkpoints == 0:
		result.append(_rule("Sin punto de control", "Al morir vuelves al inicio.", "#e0a04a"))
	for category in CATEGORY_ORDER:
		for entry in FEATURES:
			if entry[1] == category and found.has(entry[0]):
				result.append({"category": category, "title": entry[2], "text": entry[3], "color": Color(String(entry[4]))})
	return result


static func _rule(title: String, text: String, color: String) -> Dictionary:
	return {"category": "REGLA", "title": title, "text": text, "color": Color(color)}
