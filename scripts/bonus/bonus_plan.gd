class_name BonusPlan
extends RefCounted
## Plano del nivel bonus 51 (2026-12-04): 20 porciones de 5 % cada una. Cada
## porción sortea su propio reparto de secciones, enemigos y trampas, así que no
## hay un patrón que se repita. Todo sale de una semilla: el mapa es el mismo en
## cada intento (cambiar `SEED` genera un mapa distinto).

const SEED := 51_2026
const PORTION_COUNT := 20
const PORTION_LENGTH := 30000.0
## Un nivel normal ronda los 12 000 px: 600 000 px son 50 veces más.
const LENGTH := PORTION_LENGTH * PORTION_COUNT
const START_PAD := 900.0
const END_PAD := 900.0

const SECTIONS := [
	"gauntlet", "crumbling", "floating", "moving", "vanishing", "stalactites",
	"rockfall", "sinking", "laboratory", "volcano", "artillery", "blades",
	"storm", "two_floors",
]
const ENEMIES := [
	"walker", "ranged", "spread", "spearman", "slug", "slug_double", "jumper",
	"orb", "orb_vertical", "brute", "turret", "drone", "tesla", "magma",
	"elemental", "chaser_ground", "chaser_flying", "dummy",
]
## Enemigos que no se colocan en un punto: llegan solos o siguen a la pantalla.
const AMBIENT := ["bats", "eagles", "sky_sentry", "vacuum_sentry"]


## Lista de secciones: {type, x0, width, seed, portion, enemies}.
static func build(seed_value: int = SEED) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var segments: Array[Dictionary] = []
	var section_bag: Array = []
	var enemy_bag: Array = []
	var recent: Array = []
	for portion in PORTION_COUNT:
		# Reparto de enemigos de la porción: salen de una bolsa, así aparecen todos.
		var pool: Array = []
		while pool.size() < 7:
			if enemy_bag.is_empty():
				enemy_bag = _shuffled(ENEMIES, rng)
			var kind: String = enemy_bag.pop_back()
			if not pool.has(kind):
				pool.append(kind)
		var ambient: String = AMBIENT[portion % AMBIENT.size()] if portion > 0 else "bats"
		var x := PORTION_LENGTH * portion
		var end := x + PORTION_LENGTH
		if portion == 0:
			x += START_PAD
		if portion == PORTION_COUNT - 1:
			end -= END_PAD
		while end - x > 1.0:
			var width := float(rng.randi_range(16, 26) * 100)
			if end - x - width < 1600.0:
				width = end - x
			if section_bag.is_empty():
				section_bag = _shuffled(SECTIONS, rng)
			var index := section_bag.size() - 1
			while index > 0 and recent.has(section_bag[index]):
				index -= 1
			var type: String = section_bag.pop_at(index)
			recent.append(type)
			if recent.size() > 3:
				recent.pop_front()
			segments.append({
				"type": type, "x0": x, "width": width, "seed": rng.randi(),
				"portion": portion, "enemies": pool, "ambient": ambient,
			})
			x += width
	return segments


static func _shuffled(source: Array, rng: RandomNumberGenerator) -> Array:
	var result := source.duplicate()
	for index in range(result.size() - 1, 0, -1):
		var other := rng.randi_range(0, index)
		var held: Variant = result[index]
		result[index] = result[other]
		result[other] = held
	return result
