@tool
class_name ThemeDecor
extends Node2D
## Decorado temático de un nivel (2026-12-04). Un nodo por escena: se elige
## `theme` y el decorado se construye solo (también en el editor). No tiene
## colisión. Capas: lejana (paralaje, z -21), media (pegada al mundo, z -16) y
## de techo (z -8). `hidden_nodes` apaga el fondo antiguo al que sustituye.

@export_enum("temple", "oasis", "canyon", "storm", "grotto", "mine", "crystals",
	"gallery", "collapse", "maze", "belfry", "bridges", "clouds", "citadel", "moat",
	"ramparts", "dungeon", "catapults", "throne", "lasers", "portals", "gravity", "circuit", "core",
	"geysers", "sinking", "elementals", "rockfall", "heart") var theme: String = "temple":
	set(value):
		theme = value
		_rebuild_if_ready()
@export var level_width: float = 15000.0:
	set(value):
		level_width = value
		_rebuild_if_ready()
## Altura (y) del borde superior en niveles altos.
@export var level_top: float = 0.0

const GROUND := 640.0
const CHUNK := 900.0
const FAR_SCROLL := 0.4
const TORNADO_FRAME_TIME := 0.16

var _rng := RandomNumberGenerator.new()
var _tornado_frames: Array = []
## Trozos de nubes que derivan con el viento: [nodo, ancho del recorrido].
var _drifting: Array = []
const DRIFT_SPEED := 45.0
var _time: float = 0.0
var _frame: int = 0


func _ready() -> void:
	build.call_deferred()


func _rebuild_if_ready() -> void:
	if is_inside_tree():
		build.call_deferred()


func build() -> void:
	for child in get_children():
		child.free()
	_tornado_frames.clear()
	_drifting.clear()
	_rng.seed = hash(theme)
	if has_method("_build_" + theme):
		call("_build_" + theme)
	else:
		LateThemes.build(self)
	set_process((theme == "storm" or theme == "clouds") and not Engine.is_editor_hint())


func _process(delta: float) -> void:
	for entry in _drifting:
		var node := entry[0] as Node2D
		node.position.x = wrapf(node.position.x - DRIFT_SPEED * delta, -400.0, float(entry[1]))
	if _tornado_frames.is_empty():
		return
	_time += delta
	if _time < TORNADO_FRAME_TIME:
		return
	_time = 0.0
	_frame = (_frame + 1) % 3
	for frames in _tornado_frames:
		for index in 3:
			(frames[index] as CanvasItem).visible = index == _frame


# --- Capas ------------------------------------------------------------------

func _far_layer() -> Parallax2D:
	var layer := Parallax2D.new()
	layer.name = "Far"
	layer.scroll_scale = Vector2(FAR_SCROLL, 1.0)
	layer.z_index = -21
	add_child(layer)
	return layer


func _chunk(parent: Node, x: float, y: float, z: int = 0) -> DecorChunk:
	var chunk := DecorChunk.new()
	chunk.position = Vector2(x, y)
	chunk.z_index = z
	parent.add_child(chunk)
	return chunk


## Llama `painter(chunk, index)` repartiendo trozos cada `step` px en la capa media.
func _spread(step: float, painter: Callable, z: int = -16, y: float = GROUND, start: float = 250.0) -> void:
	var x := start
	var index := 0
	while x < level_width - 100.0:
		painter.call(_chunk(self, x, y, z), index)
		x += step * _rng.randf_range(0.85, 1.15)
		index += 1


## Igual en la capa lejana (que solo necesita cubrir lo que el paralaje enseña).
func _spread_far(step: float, painter: Callable, y: float = GROUND) -> void:
	var layer := _far_layer()
	var x := 150.0
	var index := 0
	while x < level_width * FAR_SCROLL + 1400.0:
		painter.call(_chunk(layer, x, y), index)
		x += step * _rng.randf_range(0.85, 1.15)
		index += 1


func _band(color: Color, top: float, height: float, z: int = -18) -> void:
	var x := -300.0
	while x < level_width + 300.0:
		_chunk(self, x, 0.0, z).rect(0.0, top, CHUNK + 1.0, height, color)
		x += CHUNK


## Techo rocoso irregular por tramos.
func _rock_ceiling(color: Color, depth: float, z: int = -8) -> void:
	var x := -200.0
	while x < level_width + 200.0:
		var points := PackedVector2Array([Vector2(0.0, -40.0)])
		var offset := 0.0
		while offset < CHUNK:
			points.append(Vector2(offset, depth * _rng.randf_range(0.45, 0.75)))
			points.append(Vector2(offset + 45.0, depth * _rng.randf_range(0.9, 1.5)))
			offset += 90.0
		points.append(Vector2(CHUNK, depth * 0.6))
		points.append(Vector2(CHUNK, -40.0))
		_chunk(self, x, level_top, z).poly(points, color)
		x += CHUNK


func _stalagmite(c: DecorChunk, x: float, height: float, width: float, color: Color) -> void:
	c.poly(PackedVector2Array([Vector2(x - width, 0), Vector2(x - width * 0.35, -height * 0.6), Vector2(x, -height), Vector2(x + width * 0.4, -height * 0.5), Vector2(x + width, 0)]), color)
	c.poly(PackedVector2Array([Vector2(x - width * 0.3, 0), Vector2(x, -height * 0.9), Vector2(x - width * 0.65, 0)]), color.lightened(0.07))


func _crystal(c: DecorChunk, base: Vector2, height: float, lean: float, color: Color) -> void:
	var tip := base + Vector2(lean, -height)
	var w := height * 0.16
	c.poly(PackedVector2Array([base + Vector2(-w, 0), tip + Vector2(-w, height * 0.22), tip, tip + Vector2(w, height * 0.22), base + Vector2(w, 0)]), color)
	c.poly(PackedVector2Array([base + Vector2(-w * 0.2, 0), tip, tip + Vector2(w, height * 0.22), base + Vector2(w, 0)]), color.darkened(0.3))
	c.line(PackedVector2Array([base + Vector2(-w, 0), tip + Vector2(-w, height * 0.22), tip]), color.lightened(0.5), 2.0)


func _palm(c: DecorChunk, x: float, height: float) -> void:
	var trunk := Color("#6e5234")
	c.poly(PackedVector2Array([Vector2(x - 11, 0), Vector2(x - 2, -height * 0.55), Vector2(x + 12, -height), Vector2(x + 22, -height), Vector2(x + 8, -height * 0.55), Vector2(x + 7, 0)]), trunk)
	for ring in 7:
		var t := float(ring) / 7.0
		var at := Vector2(x - 6.0 + 18.0 * t * t, -height * t - 8.0)
		c.line(PackedVector2Array([at, at + Vector2(11, 3)]), trunk.darkened(0.35), 2.0)
	var top := Vector2(x + 17.0, -height)
	for leaf in 7:
		var angle := deg_to_rad(-185.0 + float(leaf) * 33.0)
		var reach := Vector2(cos(angle), sin(angle) * 0.7) * 92.0
		var green := Color("#2f7d46") if leaf % 2 == 0 else Color("#3f9a52")
		c.poly(PackedVector2Array([top, top + reach * 0.5 + Vector2(0, -22), top + reach + Vector2(0, 20), top + reach * 0.5 + Vector2(0, -4)]), green)
	for coconut in 3:
		c.ellipse(top + Vector2(-8.0 + 8.0 * float(coconut), 8.0), Vector2(6, 6), Color("#5a3b22"), 10)


# --- Temas ------------------------------------------------------------------

func _build_temple() -> void:
	_band(Color("#241838"), 646.0, 80.0, -18)
	# Pirámides escalonadas con escalinata central y santuario en la cima.
	_spread_far(640.0, func(c: DecorChunk, i: int) -> void:
		var stone := [Color("#4a3560"), Color("#563f6c"), Color("#41305a")][i % 3] as Color
		var tiers := 5 + i % 2
		for tier in tiers:
			var half := 250.0 - 38.0 * float(tier)
			var y := -44.0 * float(tier + 1)
			c.rect(-half, y, half * 2.0, 44.0, stone.lightened(0.03 * float(tier)))
			c.rect(-half, y, half * 2.0, 6.0, stone.lightened(0.22))
			var block := -half + 34.0
			while block < half - 10.0:
				c.line(PackedVector2Array([Vector2(block, y + 8.0), Vector2(block, y + 44.0)]), stone.darkened(0.25), 2.0)
				block += 52.0
		var top := -44.0 * float(tiers)
		c.poly(PackedVector2Array([Vector2(-46, 0), Vector2(-18, top), Vector2(18, top), Vector2(46, 0)]), stone.lightened(0.14))
		for step in range(1, int(-top / 16.0)):
			var y2 := -16.0 * float(step)
			var w := lerpf(46.0, 18.0, y2 / top)
			c.line(PackedVector2Array([Vector2(-w, y2), Vector2(w, y2)]), stone.darkened(0.3), 2.0)
		c.rect(-52.0, top - 52.0, 104.0, 52.0, stone.lightened(0.08))
		c.rect(-64.0, top - 66.0, 128.0, 16.0, stone.lightened(0.2))
		c.rect(-16.0, top - 38.0, 32.0, 38.0, Color("#150d22"))
		c.rect(-6.0, top - 28.0, 12.0, 8.0, Color("#ffb85a"))
	)
	# Columnas estriadas con capitel (algunas rotas), ídolos y braseros.
	_spread(520.0, func(c: DecorChunk, i: int) -> void:
		var stone := Color("#6a5482")
		if i % 3 == 2:
			# Cabeza de ídolo.
			c.rect(-52, -30, 104, 30, stone.darkened(0.2))
			c.poly(PackedVector2Array([Vector2(-44, -30), Vector2(-50, -110), Vector2(-30, -132), Vector2(30, -132), Vector2(50, -110), Vector2(44, -30)]), stone)
			c.rect(-30, -100, 18, 10, Color("#ffcf6a"))
			c.rect(12, -100, 18, 10, Color("#ffcf6a"))
			c.rect(-8, -92, 16, 34, stone.darkened(0.2))
			c.rect(-24, -50, 48, 8, Color("#150d22"))
			c.rect(-56, -146, 112, 14, stone.lightened(0.15))
			return
		var height := 300.0 if i % 3 == 0 else 190.0
		c.rect(-40, -20, 80, 20, stone.darkened(0.1))
		c.rect(-28, -height, 56, height - 20.0, stone.darkened(0.15))
		for flute in 3:
			c.rect(-22.0 + 18.0 * float(flute), -height, 6.0, height - 20.0, stone.darkened(0.35))
		if i % 3 == 0:
			c.rect(-36, -height - 14.0, 72, 14, stone)
			c.rect(-46, -height - 30.0, 92, 16, stone.lightened(0.18))
		else:
			c.poly(PackedVector2Array([Vector2(-28, -height), Vector2(-10, -height - 30), Vector2(4, -height - 8), Vector2(20, -height - 24), Vector2(28, -height)]), stone.darkened(0.15))
			c.rect(44, -22, 46, 22, stone.darkened(0.25))
		c.poly(PackedVector2Array([Vector2(76, -40), Vector2(108, -40), Vector2(100, -28), Vector2(84, -28)]), Color("#8a6a3a"))
		c.poly(PackedVector2Array([Vector2(80, -40), Vector2(92, -68), Vector2(104, -40)]), Color("#ff9a3a"))
	)


func _build_oasis() -> void:
	_spread_far(520.0, func(c: DecorChunk, i: int) -> void:
		var sand := [Color("#d9bd7e"), Color("#cdae6c"), Color("#e4cc92")][i % 3] as Color
		c.poly(PackedVector2Array([Vector2(-420, 10), Vector2(-220, -70), Vector2(-40, -130 - 20 * (i % 3)), Vector2(120, -90), Vector2(400, 10)]), sand)
		c.poly(PackedVector2Array([Vector2(-40, -130 - 20 * (i % 3)), Vector2(120, -90), Vector2(400, 10), Vector2(60, 10)]), sand.darkened(0.12))
	)
	_spread(640.0, func(c: DecorChunk, i: int) -> void:
		# Laguna con reflejos, juncos y palmeras.
		c.ellipse(Vector2(60, -2), Vector2(210, 24), Color("#2f8fa8"), 28)
		c.ellipse(Vector2(60, -6), Vector2(180, 15), Color("#57c4d4"), 28)
		for ripple in 4:
			var at := Vector2(-60.0 + 70.0 * float(ripple), -8.0 + float(ripple % 2) * 5.0)
			c.line(PackedVector2Array([at, at + Vector2(34, 0)]), Color(1, 1, 1, 0.7), 2.0)
		_palm(c, -130.0, 200.0 + 30.0 * float(i % 3))
		if i % 2 == 0:
			_palm(c, 250.0, 150.0)
		for reed in 9:
			var x := -90.0 + 13.0 * float(reed) + (200.0 if reed > 4 else 0.0)
			c.line(PackedVector2Array([Vector2(x, 0), Vector2(x + 5, -26 - 7 * (reed % 3))]), Color("#4d8a3a"), 3.0)
		c.ellipse(Vector2(-190, -8), Vector2(34, 18), Color("#4f9c4a"))
		c.ellipse(Vector2(-165, -5), Vector2(24, 13), Color("#3d823c"))
		for flower in 3:
			c.ellipse(Vector2(-200.0 + 18.0 * float(flower), -22.0), Vector2(4, 4), Color("#ff7aa0"), 8)
	)


func _mesa(c: DecorChunk, half: float, height: float, rock: Color) -> void:
	c.poly(PackedVector2Array([Vector2(-half - 50, 10), Vector2(-half, -height * 0.45), Vector2(-half + 18, -height), Vector2(half - 22, -height - 10), Vector2(half, -height * 0.55), Vector2(half + 60, 10)]), rock)
	for stripe in 4:
		var y := -height * (0.16 + 0.2 * float(stripe))
		c.rect(-half + 14.0, y, half * 2.0 - 34.0, 9.0, rock.darkened(0.16) if stripe % 2 == 0 else rock.lightened(0.16))
	c.poly(PackedVector2Array([Vector2(half * 0.25, -height - 6), Vector2(half - 22, -height - 10), Vector2(half, -height * 0.55), Vector2(half + 60, 10), Vector2(half * 0.45, 10)]), Color(rock.darkened(0.35), 0.55))


func _build_canyon() -> void:
	_spread_far(430.0, func(c: DecorChunk, i: int) -> void:
		_mesa(c, 90.0 + 30.0 * float(i % 3), 230.0 + 40.0 * float((i * 2) % 4), [Color("#a8553a"), Color("#bd6a45"), Color("#94462f")][i % 3])
	)
	_spread(560.0, func(c: DecorChunk, i: int) -> void:
		if i % 3 == 1:
			# Arco de piedra.
			var rock := Color("#8a432c")
			c.poly(PackedVector2Array([Vector2(-150, 0), Vector2(-130, -150), Vector2(-60, -205), Vector2(60, -200), Vector2(132, -140), Vector2(150, 0), Vector2(96, 0), Vector2(78, -110), Vector2(30, -150), Vector2(-40, -150), Vector2(-86, -100), Vector2(-96, 0)]), rock)
			c.line(PackedVector2Array([Vector2(-130, -150), Vector2(-60, -205), Vector2(60, -200), Vector2(132, -140)]), rock.lightened(0.3), 4.0)
		else:
			var green := Color("#3f6b3a")
			var height := 90.0 + 30.0 * float(i % 2)
			c.rect(-9, -height, 18, height, green)
			c.rect(-34, -height * 0.65, 26, 12, green)
			c.rect(-34, -height * 0.9, 12, height * 0.27, green)
			c.rect(9, -height * 0.48, 26, 12, green)
			c.rect(23, -height * 0.78, 12, height * 0.32, green)
			c.line(PackedVector2Array([Vector2(0, -height), Vector2(0, 0)]), green.lightened(0.25), 2.0)
		for rubble in 4:
			var at := Vector2(160.0 + 28.0 * float(rubble), 0.0)
			c.poly(PackedVector2Array([at + Vector2(-14, 0), at + Vector2(-4, -12 - 3 * rubble), at + Vector2(12, -8), at + Vector2(16, 0)]), Color("#7a3d2a"))
	)


func _tornado(c: DecorChunk, height: float, color: Color, frame: int) -> void:
	var rings := 9
	for ring in rings:
		var t := float(ring) / float(rings - 1)
		var radius := lerpf(14.0, height * 0.34, t)
		var sway := sin(t * 5.0 + TAU * float(frame) / 3.0) * (8.0 + 18.0 * t)
		var y := -height * t
		c.ellipse(Vector2(sway, y), Vector2(radius, height / float(rings) * 0.62), color.lightened(0.05 * float((ring + frame) % 3)), 20)
		var start := TAU * float((ring + frame) % 3) / 3.0
		var arc := PackedVector2Array()
		for step in 9:
			var angle := start + float(step) * 0.28
			arc.append(Vector2(sway + cos(angle) * radius * 0.9, y + sin(angle) * height / float(rings) * 0.45))
		c.line(arc, color.lightened(0.45), 3.0)
	for debris in 6:
		var angle := float(debris) * 1.9 + TAU * float(frame) / 3.0
		var at := Vector2(cos(angle) * height * (0.14 + 0.05 * float(debris)), -height * (0.1 + 0.14 * float(debris)))
		c.rect(at.x, at.y, 7.0, 4.0, color.darkened(0.35))


func _build_storm() -> void:
	var layer := _far_layer()
	var x := 250.0
	var index := 0
	while x < level_width * FAR_SCROLL + 1400.0:
		var height := 250.0 + 60.0 * float(index % 3)
		var color := Color(0.55, 0.47, 0.42, 0.78) if index % 2 == 0 else Color(0.45, 0.39, 0.40, 0.7)
		var frames: Array = []
		for frame in 3:
			var chunk := _chunk(layer, x, GROUND)
			_tornado(chunk, height, color, (frame + index) % 3)
			chunk.visible = frame == 0
			frames.append(chunk)
		_tornado_frames.append(frames)
		x += 520.0
		index += 1
	_spread(700.0, func(c: DecorChunk, i: int) -> void:
		c.poly(PackedVector2Array([Vector2(-220, 0), Vector2(-80, -44), Vector2(60, -30), Vector2(210, 0)]), Color(0.42, 0.33, 0.28, 0.85))
		var wood := Color("#4a3628")
		c.line(PackedVector2Array([Vector2(90, 0), Vector2(70 - 10 * (i % 2), -60), Vector2(30, -92)]), wood, 7.0)
		c.line(PackedVector2Array([Vector2(70, -60), Vector2(36, -58)]), wood, 4.0)
		c.line(PackedVector2Array([Vector2(46, -80), Vector2(10, -78)]), wood, 3.0)
	)


func _build_grotto() -> void:
	var rock := Color("#2a2646")
	_spread_far(300.0, func(c: DecorChunk, i: int) -> void:
		# Pared de cueva: columnas que unen techo y suelo y estalagmitas.
		if i % 3 == 0:
			c.poly(PackedVector2Array([Vector2(-90, 10), Vector2(-34, -150), Vector2(-26, -400), Vector2(-100, -660), Vector2(110, -660), Vector2(30, -420), Vector2(44, -170), Vector2(100, 10)]), rock)
			c.line(PackedVector2Array([Vector2(-34, -150), Vector2(-26, -400), Vector2(-80, -600)]), rock.lightened(0.18), 4.0)
		else:
			_stalagmite(c, 0.0, 130.0 + 40.0 * float(i % 4), 90.0, rock.lightened(0.05 * float(i % 3)))
		for hole in 3:
			c.ellipse(Vector2(_rng.randf_range(-130, 130), _rng.randf_range(-480, -240)), Vector2(_rng.randf_range(18, 46), _rng.randf_range(10, 26)), Color("#191630"), 12)
	)
	_spread(380.0, func(c: DecorChunk, i: int) -> void:
		_stalagmite(c, 0.0, 55.0 + 22.0 * float(i % 3), 36.0, Color("#3a3560"))
		_stalagmite(c, 42.0, 34.0, 22.0, Color("#443e6c"))
		c.ellipse(Vector2(120, -6), Vector2(46, 12), Color("#33305a"))
		for spot in 5:
			c.ellipse(Vector2(96.0 + 12.0 * float(spot), -14.0 - float(spot % 2) * 5.0), Vector2(3, 3), Color("#7fe3ff"), 8)
	)
	_rock_ceiling(Color("#1b1832"), 66.0)


func _beam(c: DecorChunk, x: float, height: float) -> void:
	var wood := Color("#6b4a2c")
	for side in [-110.0, 110.0]:
		c.rect(x + side - 11.0, -height, 22.0, height, wood)
		c.line(PackedVector2Array([Vector2(x + side - 4, -height), Vector2(x + side - 4, 0)]), wood.darkened(0.3), 2.0)
	c.rect(x - 140.0, -height - 22.0, 280.0, 22.0, wood.lightened(0.08))
	c.line(PackedVector2Array([Vector2(x - 100, -height + 60), Vector2(x - 40, -height)]), wood, 12.0)
	c.line(PackedVector2Array([Vector2(x + 100, -height + 60), Vector2(x + 40, -height)]), wood, 12.0)
	for bolt in [-110.0, 110.0]:
		c.ellipse(Vector2(x + bolt, -height - 11.0), Vector2(5, 5), Color("#2a211a"), 8)


func _pickaxe(c: DecorChunk, at: Vector2, lean: float) -> void:
	var top := at + Vector2(lean, -72.0)
	c.line(PackedVector2Array([at, top]), Color("#9a6c3c"), 7.0)
	c.poly(PackedVector2Array([top + Vector2(-38, 18), top + Vector2(-16, -4), top + Vector2(0, -10), top + Vector2(18, -4), top + Vector2(40, 18), top + Vector2(14, 4), top + Vector2(0, 2), top + Vector2(-12, 4)]), Color("#aeb6c0"))


func _shovel(c: DecorChunk, at: Vector2, lean: float) -> void:
	var top := at + Vector2(lean, -80.0)
	c.line(PackedVector2Array([at + Vector2(0, -20), top]), Color("#9a6c3c"), 6.0)
	c.line(PackedVector2Array([top + Vector2(-12, 0), top + Vector2(12, 0)]), Color("#9a6c3c"), 5.0)
	c.poly(PackedVector2Array([at + Vector2(-13, -26), at + Vector2(13, -26), at + Vector2(10, -4), at, at + Vector2(-10, -4)]), Color("#aeb6c0"))


func _cart(c: DecorChunk, x: float) -> void:
	for ore in 6:
		c.ellipse(Vector2(x - 36.0 + 14.0 * float(ore), -50.0 - float(ore % 3) * 6.0), Vector2(13, 11), Color("#8a7a68") if ore % 3 != 1 else Color("#ffc24a"), 8)
	c.poly(PackedVector2Array([Vector2(x - 55, -50), Vector2(x + 55, -50), Vector2(x + 40, -14), Vector2(x - 40, -14)]), Color("#59504a"))
	c.line(PackedVector2Array([Vector2(x - 55, -50), Vector2(x + 55, -50)]), Color("#9a9088"), 5.0)
	for wheel in [-28.0, 28.0]:
		c.ellipse(Vector2(x + wheel, -11.0), Vector2(11, 11), Color("#211c19"), 12)
		c.ellipse(Vector2(x + wheel, -11.0), Vector2(4, 4), Color("#9a9088"), 8)


func _build_mine() -> void:
	var rock := Color("#3a2c22")
	_spread_far(330.0, func(c: DecorChunk, i: int) -> void:
		# Frente de excavación en bancales con vetas de mineral.
		for bench in 3:
			var half := 190.0 - 50.0 * float(bench)
			var y := -80.0 * float(bench + 1) - 12.0 * float(i % 3)
			c.poly(PackedVector2Array([Vector2(-half - 24, y + 90), Vector2(-half, y), Vector2(half, y + 6), Vector2(half + 30, y + 90)]), rock.lightened(0.05 * float(bench)))
		for vein in 5:
			var at := Vector2(_rng.randf_range(-120, 120), _rng.randf_range(-210, -40))
			c.line(PackedVector2Array([at, at + Vector2(16, -9), at + Vector2(30, -3)]), Color("#d89a3a"), 3.0)
		if i % 2 == 0:
			c.ellipse(Vector2(0, -34), Vector2(46, 52), Color("#120c09"))
			c.rect(-50, -34, 100, 34, Color("#120c09"))
			c.line(PackedVector2Array([Vector2(-52, 0), Vector2(-52, -80), Vector2(52, -80), Vector2(52, 0)]), Color("#7a5632"), 10.0)
	)
	# Rieles solo sobre el suelo firme (no deben tapar los pozos).
	var siblings: Array = get_parent().get_children() if get_parent() != null else []
	for node in siblings:
		var ground := node as Platform
		if ground == null or ground.platform_size.y < 80.0:
			continue
		var width := ground.platform_size.x
		var rails := _chunk(self, ground.position.x - width * 0.5, GROUND, -15)
		var along := 8.0
		while along < width - 24.0:
			rails.rect(along, -7.0, 22.0, 7.0, Color("#5a3d24"))
			along += 60.0
		rails.line(PackedVector2Array([Vector2(0, -10), Vector2(width, -10)]), Color("#9aa2ac"), 4.0)
	_spread(470.0, func(c: DecorChunk, i: int) -> void:
		_beam(c, 0.0, 250.0)
		# Farol colgado de la viga.
		c.line(PackedVector2Array([Vector2(0, -250), Vector2(0, -206)]), Color("#2a211a"), 3.0)
		c.ellipse(Vector2(0, -188), Vector2(46, 46), Color(1.0, 0.75, 0.3, 0.16), 24)
		c.rect(-9, -206, 18, 24, Color("#ffcf6a"))
		c.rect(-12, -210, 24, 6, Color("#2a211a"))
		match i % 3:
			0:
				_cart(c, 190.0)
			1:
				_pickaxe(c, Vector2(170, 0), 22.0)
				_shovel(c, Vector2(222, 0), -18.0)
				c.ellipse(Vector2(260, -8), Vector2(30, 14), Color("#6a5a4a"))
			2:
				for crate in 3:
					var at := Vector2(160.0 + float(crate % 2) * 52.0 + float(crate / 2) * 26.0, -48.0 - float(crate / 2) * 48.0)
					c.rect(at.x, at.y, 48.0, 48.0, Color("#8a5f34"))
					c.line(PackedVector2Array([at, at + Vector2(48, 48)]), Color("#5a3d22"), 5.0)
					c.line(PackedVector2Array([at, at + Vector2(48, 0), at + Vector2(48, 48), at + Vector2(0, 48), at]), Color("#3a2716"), 3.0)
				_pickaxe(c, Vector2(300, 0), -26.0)
	)
	_rock_ceiling(Color("#251a14"), 58.0)


func _build_crystals() -> void:
	var colors := [Color("#58c8e8"), Color("#8a7cf0"), Color("#9ff0ff")]
	_spread_far(280.0, func(c: DecorChunk, i: int) -> void:
		for k in 5:
			_crystal(c, Vector2(-80.0 + 40.0 * float(k), 0.0), 110.0 + float((i * 41 + k * 67) % 190), -40.0 + 20.0 * float(k), Color(colors[(i + k) % 3], 0.35))
	)
	_spread(420.0, func(c: DecorChunk, i: int) -> void:
		c.ellipse(Vector2(0, -34), Vector2(110, 70), Color(colors[i % 3], 0.12), 24)
		for k in 4:
			_crystal(c, Vector2(-36.0 + 24.0 * float(k), 0.0), 46.0 + float((i * 23 + k * 31) % 62), -24.0 + 16.0 * float(k), Color(colors[(i + k) % 3], 0.9))
	)
	_spread(360.0, func(c: DecorChunk, i: int) -> void:
		for k in 3:
			_crystal(c, Vector2(22.0 * float(k), 0.0), -(40.0 + float((i + k) * 19 % 50)), -10.0 + 10.0 * float(k), Color(colors[(i + k) % 3], 0.85))
	, -7, 34.0)
	_rock_ceiling(Color("#101c33"), 42.0)


func _build_gallery() -> void:
	var stone := Color("#3a3160")
	_spread_far(260.0, func(c: DecorChunk, i: int) -> void:
		# Arcos tallados en la roca, en dos niveles.
		for level_index in 2:
			var base := -250.0 * float(level_index)
			c.rect(-110, base - 170.0, 30, 170, stone)
			c.rect(80, base - 170.0, 30, 170, stone)
			c.poly(PackedVector2Array([Vector2(-110, base - 170), Vector2(-60, base - 232), Vector2(60, base - 232), Vector2(110, base - 170), Vector2(80, base - 170), Vector2(40, base - 205), Vector2(-40, base - 205), Vector2(-80, base - 170)]), stone.lightened(0.1))
			c.rect(-124, base - 14.0, 248, 14, stone.lightened(0.16))
			if (i + level_index) % 3 == 0:
				_crystal(c, Vector2(0, base - 14.0), 60.0, 6.0, Color("#d79bff", 0.6))
	)
	_spread(520.0, func(c: DecorChunk, i: int) -> void:
		var link_y := -560.0
		while link_y < -390.0 + float(i % 3) * 40.0:
			c.ellipse(Vector2(0, link_y), Vector2(4, 8), Color("#8d86a8"), 10)
			link_y += 14.0
		c.ellipse(Vector2(0, link_y + 12.0), Vector2(34, 34), Color(0.85, 0.6, 1.0, 0.18), 20)
		c.poly(PackedVector2Array([Vector2(-12, link_y), Vector2(12, link_y), Vector2(0, link_y + 28)]), Color("#d79bff"))
		_stalagmite(c, 150.0, 70.0, 34.0, Color("#4f4a63"))
	)
	_rock_ceiling(Color("#1c1633"), 56.0)


func _build_collapse() -> void:
	var rock := Color("#3d2029")
	_spread_far(300.0, func(c: DecorChunk, i: int) -> void:
		_stalagmite(c, 0.0, 150.0 + 50.0 * float(i % 3), 110.0, rock)
		var at := Vector2(_rng.randf_range(-80, 80), -430.0)
		c.line(PackedVector2Array([at, at + Vector2(22, 60), at + Vector2(-8, 110), at + Vector2(26, 190), at + Vector2(10, 240)]), Color("#ff8a6a", 0.55), 4.0)
		c.line(PackedVector2Array([at + Vector2(-8, 110), at + Vector2(-46, 150)]), Color("#ff8a6a", 0.4), 3.0)
	)
	_spread(430.0, func(c: DecorChunk, i: int) -> void:
		for k in 7:
			var at := Vector2(-90.0 + 30.0 * float(k), 0.0)
			var h := 18.0 + float((i * 13 + k * 29) % 40)
			c.poly(PackedVector2Array([at + Vector2(-26, 0), at + Vector2(-14, -h), at + Vector2(8, -h - 9), at + Vector2(26, -h * 0.4), at + Vector2(28, 0)]), Color("#51485f") if k % 2 == 0 else Color("#443a50"))
		var wood := Color("#5c3a28")
		c.line(PackedVector2Array([Vector2(-60, 0), Vector2(40 + 30 * (i % 2), -190)]), wood, 16.0)
		c.line(PackedVector2Array([Vector2(120, -10), Vector2(30, -80)]), wood.darkened(0.2), 13.0)
	)
	_solid_ceiling()


## Techo macizo del que cuelgan las estalactitas (base en y = 40).
func _solid_ceiling() -> void:
	var rock := Color("#5a3440")
	var x := -300.0
	var index := 0
	while x < level_width + 300.0:
		var c := _chunk(self, x, level_top, -3)
		c.rect(0.0, -420.0, CHUNK + 1.0, 462.0, rock)
		var along := 0.0
		while along < CHUNK:
			var width := minf(_rng.randf_range(80.0, 150.0), CHUNK - along)
			var drop := _rng.randf_range(42.0, 58.0)
			c.poly(PackedVector2Array([Vector2(along, 8), Vector2(along + width, 8), Vector2(along + width - 10, drop), Vector2(along + 10, drop - 6)]), rock.darkened(0.08 + 0.1 * float(index % 3)))
			c.line(PackedVector2Array([Vector2(along + 10, drop - 6), Vector2(along + width - 10, drop)]), rock.lightened(0.35), 4.0)
			c.line(PackedVector2Array([Vector2(along, -70), Vector2(along + 18, -34), Vector2(along + 4, 8)]), rock.darkened(0.4), 3.0)
			along += width
			index += 1
		# Puntales de madera que lo sostienen.
		for beam in 2:
			var at := 200.0 + 450.0 * float(beam)
			c.rect(at, 36.0, 200.0, 16.0, Color("#6b4a2c"))
			c.line(PackedVector2Array([Vector2(at + 4, 44), Vector2(at + 196, 44)]), Color("#3a2716"), 3.0)
		c.line(PackedVector2Array([Vector2(0, -90), Vector2(CHUNK, -96)]), rock.darkened(0.3), 5.0)
		x += CHUNK


## Filas de ladrillos en todo el rectángulo del nivel (niveles altos).
func _bricks(mortar: Color, bottom: float, z: int) -> void:
	var y := level_top
	while y < bottom:
		var x := 0.0
		while x < level_width:
			var chunk := _chunk(self, x, y, z)
			for row in 8:
				var row_y := 40.0 * float(row)
				chunk.line(PackedVector2Array([Vector2(0, row_y), Vector2(CHUNK, row_y)]), mortar, 2.0)
				var joint := 40.0 * float(row % 2)
				while joint < CHUNK:
					chunk.line(PackedVector2Array([Vector2(joint, row_y), Vector2(joint, row_y + 40.0)]), mortar, 2.0)
					joint += 90.0
			x += CHUNK
		y += 320.0


func _torch(c: DecorChunk, at: Vector2) -> void:
	c.ellipse(at + Vector2(0, -12), Vector2(44, 44), Color(1.0, 0.65, 0.25, 0.14), 24)
	c.rect(at.x - 4.0, at.y, 8.0, 26.0, Color("#6b4a2c"))
	c.poly(PackedVector2Array([at + Vector2(-9, 2), at + Vector2(-3, -18), at + Vector2(0, -28), at + Vector2(5, -14), at + Vector2(9, 2)]), Color("#ff8a2a"))
	c.poly(PackedVector2Array([at + Vector2(-4, 2), at + Vector2(0, -14), at + Vector2(4, 2)]), Color("#ffe07a"))


func _banner(c: DecorChunk, at: Vector2, cloth: Color) -> void:
	c.rect(at.x - 30.0, at.y, 60.0, 6.0, Color("#c9a85a"))
	c.poly(PackedVector2Array([at + Vector2(-24, 6), at + Vector2(24, 6), at + Vector2(24, 96), at + Vector2(0, 76), at + Vector2(-24, 96)]), cloth)
	c.poly(PackedVector2Array([at + Vector2(0, 22), at + Vector2(12, 40), at + Vector2(0, 58), at + Vector2(-12, 40)]), Color("#e8c45a"))


func _build_maze() -> void:
	# Cinco pisos: antorchas, estandartes, grietas, cadenas y musgo en cada uno.
	for row in 5:
		var floor_y := 1700.0 - 336.0 * float(row)
		_spread(470.0, func(c: DecorChunk, i: int) -> void:
			match (i + row) % 4:
				0:
					_torch(c, Vector2(0, -190))
				1:
					_banner(c, Vector2(0, -250), Color("#7a2f4a") if row % 2 == 0 else Color("#2f4a7a"))
				2:
					c.ellipse(Vector2(0, -150), Vector2(36, 50), Color("#120f1e"))
					c.rect(-36, -150, 72, 56, Color("#120f1e"))
					for bar in 4:
						c.line(PackedVector2Array([Vector2(-24.0 + 16.0 * float(bar), -196), Vector2(-24.0 + 16.0 * float(bar), -94)]), Color("#6d6885"), 4.0)
				3:
					for link in 9:
						c.ellipse(Vector2(0, -280.0 + 15.0 * float(link)), Vector2(4, 8), Color("#6d6885"), 10)
					c.line(PackedVector2Array([Vector2(60, -220), Vector2(78, -196), Vector2(66, -170), Vector2(88, -146)]), Color("#0f0c18"), 3.0)
			for moss in 4:
				c.ellipse(Vector2(110.0 + 15.0 * float(moss), -3.0), Vector2(13, 7), Color("#3f6b52"), 10)
		, -16, floor_y)
	_bricks(Color(0.45, 0.42, 0.6, 0.18), 1760.0, -19)


func _bell(c: DecorChunk, at: Vector2, size: float) -> void:
	var bronze := Color("#c8962e")
	c.line(PackedVector2Array([at, at + Vector2(0, 16)]), Color("#4a3a28"), 5.0)
	c.rect(at.x - 14.0 * size, at.y + 14.0, 28.0 * size, 8.0, Color("#6b4a2c"))
	var top := at + Vector2(0, 22)
	c.poly(PackedVector2Array([top + Vector2(-13, 0) * size, top + Vector2(13, 0) * size, top + Vector2(19, 30) * size, top + Vector2(29, 46) * size, top + Vector2(-29, 46) * size, top + Vector2(-19, 30) * size]), bronze)
	c.rect(top.x - 31.0 * size, top.y + 46.0 * size, 62.0 * size, 7.0 * size, bronze.lightened(0.2))
	c.line(PackedVector2Array([top + Vector2(-7, 4) * size, top + Vector2(-17, 40) * size]), Color("#ffe39a"), 3.0)
	c.ellipse(top + Vector2(0, 58) * size, Vector2(6, 6) * size, Color("#6b4f1c"), 10)


func _stained_window(c: DecorChunk, at: Vector2) -> void:
	var frame := Color("#d9d2c0")
	c.ellipse(at + Vector2(0, -80), Vector2(44, 52), frame, 24)
	c.rect(at.x - 44.0, at.y - 80.0, 88.0, 110.0, frame)
	var panes := [Color("#c4455a"), Color("#3f78c4"), Color("#e8b83f"), Color("#4a9a64")]
	for row in 4:
		for column in 2:
			c.rect(at.x - 35.0 + 37.0 * float(column), at.y - 78.0 + 26.0 * float(row), 33.0, 23.0, panes[(row + column) % 4])
	c.poly(PackedVector2Array([at + Vector2(-35, -82), at + Vector2(-20, -112), at + Vector2(0, -124), at + Vector2(20, -112), at + Vector2(35, -82)]), Color("#3f78c4"))
	c.rect(at.x - 3.0, at.y - 124.0, 6.0, 154.0, frame)


## Muro de piedra clara-cálida apagada que sustituye al cielo: más oscuro que
## plataformas y enemigos para que destaquen.
func _belfry_wall() -> void:
	var stone := Color("#3a2b33")
	var x := -300.0
	while x < level_width + 300.0:
		var y := level_top - 400.0
		while y < 2500.0:
			var c := _chunk(self, x, y, -19)
			c.rect(0.0, 0.0, CHUNK + 1.0, 421.0, stone)
			for row in 10:
				var row_y := 42.0 * float(row)
				c.line(PackedVector2Array([Vector2(0, row_y), Vector2(CHUNK, row_y)]), stone.darkened(0.3), 2.0)
				var joint := 45.0 * float(row % 2)
				while joint < CHUNK:
					c.line(PackedVector2Array([Vector2(joint, row_y), Vector2(joint, row_y + 42.0)]), stone.darkened(0.3), 2.0)
					joint += 90.0
			# Arco ciego con columnillas.
			for arch in 2:
				var at := 220.0 + 450.0 * float(arch)
				c.ellipse(Vector2(at, 150), Vector2(70, 90), stone.darkened(0.22), 24)
				c.rect(at - 70.0, 150.0, 140.0, 200.0, stone.darkened(0.22))
				c.rect(at - 84.0, 150.0, 14.0, 200.0, stone.lightened(0.1))
				c.rect(at + 70.0, 150.0, 14.0, 200.0, stone.lightened(0.1))
			y += 420.0
		x += CHUNK


## Campanas colgando de los techos y adorno de iglesia sobre pisos y muros.
func _build_belfry() -> void:
	_belfry_wall()
	var parent := get_parent()
	if parent == null:
		return
	for node in parent.get_children():
		var platform := node as Platform
		if platform == null:
			continue
		var size := platform.platform_size
		var left := platform.position.x - size.x * 0.5
		var bottom := platform.position.y + size.y * 0.5
		var top := platform.position.y - size.y * 0.5
		var node_name := String(platform.name)
		if node_name.begins_with("BellCeiling") or node_name.begins_with("BellFloor"):
			var bells := _chunk(self, left, bottom, -6)
			var x := 130.0
			while x < size.x - 60.0:
				_bell(bells, Vector2(x, 0), 0.85)
				x += 360.0
			var floor_deco := _chunk(self, left, top, -14)
			var along := 90.0
			var index := 0
			while along < size.x - 80.0:
				match index % 3:
					0:
						_stained_window(floor_deco, Vector2(along, -76))
					1:
						# Banco de iglesia.
						floor_deco.rect(along - 40.0, -34.0, 80.0, 9.0, Color("#7a5230"))
						floor_deco.rect(along - 40.0, -62.0, 9.0, 62.0, Color("#5f3f24"))
						floor_deco.rect(along - 40.0, -62.0, 80.0, 9.0, Color("#7a5230"))
						floor_deco.rect(along + 28.0, -34.0, 9.0, 34.0, Color("#5f3f24"))
					2:
						# Candelabro y cruz.
						floor_deco.rect(along - 3.0, -52.0, 6.0, 52.0, Color("#c9a85a"))
						floor_deco.rect(along - 22.0, -52.0, 44.0, 5.0, Color("#c9a85a"))
						for candle in 3:
							var cx := along - 20.0 + 20.0 * float(candle)
							floor_deco.rect(cx - 3.0, -68.0, 6.0, 16.0, Color("#f4efe2"))
							floor_deco.ellipse(Vector2(cx, -74.0), Vector2(3, 6), Color("#ffb52e"), 8)
						floor_deco.rect(along + 70.0, -150.0, 10.0, 66.0, Color("#d9d2c0"))
						floor_deco.rect(along + 53.0, -134.0, 44.0, 10.0, Color("#d9d2c0"))
				along += 240.0
				index += 1
		elif node_name.begins_with("BellWall"):
			var wall := _chunk(self, platform.position.x, top, -6)
			var y := 90.0
			while y < size.y - 60.0:
				wall.ellipse(Vector2(0, y), Vector2(13, 18), Color("#e8b83f"), 14)
				wall.rect(-13.0, y, 26.0, 40.0, Color("#e8b83f"))
				wall.line(PackedVector2Array([Vector2(0, y - 18), Vector2(0, y + 40)]), Color("#4a3a28"), 3.0)
				wall.line(PackedVector2Array([Vector2(-13, y + 8), Vector2(13, y + 8)]), Color("#4a3a28"), 3.0)
				y += 260.0


func _tower(c: DecorChunk, x: float, half: float, height: float, stone: Color, roof: Color) -> void:
	c.rect(x - half, -height, half * 2.0, height + 20.0, stone)
	for merlon in 4:
		c.rect(x - half + float(merlon) * half * 0.56, -height - 14.0, half * 0.32, 14.0, stone)
	c.poly(PackedVector2Array([Vector2(x - half - 12, -height - 14), Vector2(x, -height - 90), Vector2(x + half + 12, -height - 14)]), roof)
	c.line(PackedVector2Array([Vector2(x, -height - 90), Vector2(x, -height - 124)]), stone.darkened(0.3), 3.0)
	c.poly(PackedVector2Array([Vector2(x, -height - 124), Vector2(x + 30, -height - 115), Vector2(x, -height - 106)]), Color("#d84a4a"))
	var y := -height + 34.0
	while y < -40.0:
		c.ellipse(Vector2(x, y), Vector2(8, 9), stone.darkened(0.4), 12)
		c.rect(x - 8.0, y, 16.0, 18.0, stone.darkened(0.4))
		y += 66.0


func _build_bridges() -> void:
	_spread_far(560.0, func(c: DecorChunk, i: int) -> void:
		# Puente colgante lejano: pilares, cable principal y tirantes.
		var stone := Color("#8d9cb8")
		for pylon in [-270.0, 270.0]:
			c.rect(pylon - 22.0, -280.0, 44.0, 300.0, stone)
			c.rect(pylon - 30.0, -296.0, 60.0, 18.0, stone.lightened(0.15))
			c.rect(pylon - 8.0, -240.0, 16.0, 60.0, stone.darkened(0.25))
		var cable := PackedVector2Array()
		for step in 13:
			var t := float(step) / 12.0
			cable.append(Vector2(lerpf(-270.0, 270.0, t), -280.0 + 190.0 * (1.0 - pow(2.0 * t - 1.0, 2.0))))
		c.line(cable, stone.darkened(0.2), 5.0)
		for step in range(1, 12):
			c.line(PackedVector2Array([cable[step], Vector2(cable[step].x, -60)]), stone.darkened(0.1), 2.0)
		c.rect(-290.0, -64.0, 580.0, 16.0, stone.darkened(0.15))
		if i % 2 == 0:
			_tower(c, 0.0, 28.0, 150.0, Color("#a9b6cc"), Color("#7a6aa0"))
	)
	_spread(620.0, func(c: DecorChunk, _i: int) -> void:
		var rope := Color("#7a5f40")
		c.rect(-6, -90, 12, 90, Color("#6b4a2c"))
		c.rect(234, -90, 12, 90, Color("#6b4a2c"))
		var sag := PackedVector2Array()
		for step in 9:
			var t := float(step) / 8.0
			sag.append(Vector2(240.0 * t, -84.0 + 40.0 * (1.0 - pow(2.0 * t - 1.0, 2.0))))
		c.line(sag, rope, 4.0)
		for step in range(1, 8):
			c.line(PackedVector2Array([sag[step], Vector2(sag[step].x, 0)]), rope, 2.0)
	)


func _puffs(c: DecorChunk, at: Vector2, size: float, color: Color) -> void:
	for puff in [[-70.0, 12.0, 34.0], [-26.0, -10.0, 48.0], [30.0, -4.0, 42.0], [76.0, 14.0, 30.0], [0.0, 18.0, 50.0]]:
		c.ellipse(at + Vector2(puff[0], puff[1]) * size, Vector2(puff[2], puff[2] * 0.72) * size, color, 18)


func _build_clouds() -> void:
	_spread_far(260.0, func(c: DecorChunk, i: int) -> void:
		_puffs(c, Vector2(0, -90.0 - float((i * 131) % 420)), 0.9 + 0.35 * float(i % 3), Color(1, 1, 1, 0.55))
		_puffs(c, Vector2(120, 6), 1.8, Color(0.93, 0.95, 1.0, 0.9))
	)
	_spread(700.0, func(c: DecorChunk, i: int) -> void:
		_puffs(c, Vector2(0, -150.0 - float((i * 197) % 330)), 0.7, Color(1, 1, 1, 0.8))
	, -19)
	var far := get_node("Far")
	for chunk in far.get_children():
		_drifting.append([chunk, level_width * FAR_SCROLL + 1400.0])
	for chunk in get_children():
		if chunk is DecorChunk:
			_drifting.append([chunk, level_width + 400.0])


func _build_citadel() -> void:
	_spread_far(380.0, func(c: DecorChunk, i: int) -> void:
		var stone := Color("#8f97b4") if i % 2 == 0 else Color("#a4abc6")
		# Muralla con almenas y torres rematadas.
		c.rect(-200, -150, 400, 170, stone.darkened(0.06))
		for merlon in 10:
			c.rect(-196.0 + 40.0 * float(merlon), -168.0, 22.0, 18.0, stone.darkened(0.06))
		c.ellipse(Vector2(60, -62), Vector2(30, 34), stone.darkened(0.45), 18)
		c.rect(30, -62, 60, 80, stone.darkened(0.45))
		_tower(c, -130.0, 36.0, 250.0 + 40.0 * float(i % 3), stone, Color("#5d6fa6"))
		if i % 3 == 0:
			_tower(c, 150.0, 28.0, 330.0, stone.lightened(0.08), Color("#8a5a8a"))
	)
	_spread(900.0, func(c: DecorChunk, i: int) -> void:
		_banner(c, Vector2(0, -150), Color("#a83a4a") if i % 2 == 0 else Color("#3a58a8"))
		c.rect(-4, -156, 8, 156, Color("#6b7390"))
		_torch(c, Vector2(170, -60))
		c.rect(164, -34, 12, 34, Color("#6b7390"))
	)


func _build_moat() -> void:
	_spread_far(360.0, func(c: DecorChunk, i: int) -> void:
		var stone := Color("#6d6a78") if i % 2 == 0 else Color("#7b7786")
		c.rect(-190, -230, 380, 250, stone)
		for merlon in 8:
			c.rect(-186.0 + 50.0 * float(merlon), -254.0, 28.0, 24.0, stone)
		for row in 5:
			c.line(PackedVector2Array([Vector2(-190, -44.0 * float(row + 1)), Vector2(190, -44.0 * float(row + 1))]), stone.darkened(0.2), 2.0)
		for window in [-90.0, 80.0]:
			c.ellipse(Vector2(window, -150), Vector2(14, 18), Color("#2a2634"), 14)
			c.rect(window - 14.0, -150.0, 28.0, 34.0, Color("#2a2634"))
			c.rect(window - 4.0, -146.0, 8.0, 14.0, Color("#ffc45a"))
		if i % 3 == 0:
			_tower(c, 0.0, 50.0, 320.0, stone.lightened(0.1), Color("#8a3a3a"))
		else:
			_banner(c, Vector2(0, -216), Color("#8a2f3a"))
	)
	# Agua del foso al fondo.
	_band(Color("#2d5a6e"), 652.0, 80.0, -15)
	_spread(150.0, func(c: DecorChunk, i: int) -> void:
		var y := 14.0 + float(i % 4) * 12.0
		c.line(PackedVector2Array([Vector2(-22, y), Vector2(-6, y - 4), Vector2(10, y), Vector2(26, y - 4)]), Color(0.7, 0.9, 1.0, 0.55), 2.0)
	, -14)
	_spread(780.0, func(c: DecorChunk, _i: int) -> void:
		for link in 11:
			c.ellipse(Vector2(float(link) * 9.0, -190.0 + float(link) * 16.0), Vector2(5, 8), Color("#4a4854"), 10)
		_torch(c, Vector2(-40, -110))
		c.rect(-46, -84, 12, 84, Color("#55515f"))
	)
