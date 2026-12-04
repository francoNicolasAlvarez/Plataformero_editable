class_name LateThemes
extends RefCounted
## Fondos de los niveles 27 a 40 (2026-12-05): fortaleza, laboratorio y volcán.
## Los llama `ThemeDecor` cuando el tema no es uno de los suyos. Cada tema pinta
## un fondo opaco (z -24 a -22, tras la capa lejana), detalles de pared (z -18) y objetos de suelo (z -16).
## Los colores de fondo son apagados para que plataformas y enemigos destaquen.

const GROUND := ThemeDecor.GROUND
const CHUNK := ThemeDecor.CHUNK
const ROW := 420.0


static func build(d: ThemeDecor) -> void:
	match d.theme:
		"ramparts":
			_ramparts(d)
		"dungeon":
			_dungeon(d)
		"catapults":
			_catapults(d)
		"throne":
			_throne(d)
		"lasers":
			_lasers(d)
		"portals":
			_portals(d)
		"gravity":
			_gravity(d)
		"circuit":
			_circuit(d)
		"core":
			_core(d)
		"geysers":
			_geysers(d)
		"sinking":
			_sinking(d)
		"elementals":
			_elementals(d)
		"rockfall":
			_rockfall(d)
		"heart":
			_heart(d)


# --- Piezas comunes ----------------------------------------------------------

## Fondo opaco de todo el nivel, en dos tonos.
static func _backdrop(d: ThemeDecor, upper: Color, lower: Color) -> void:
	var x := -400.0
	while x < d.level_width + 400.0:
		var c := d._chunk(d, x, 0.0, -24)
		var top := d.level_top - 400.0
		var middle := lerpf(top, GROUND, 0.55)
		c.rect(0.0, top, CHUNK + 1.0, middle - top, upper)
		c.rect(0.0, middle, CHUNK + 1.0, GROUND - middle, upper.lerp(lower, 0.5))
		c.rect(0.0, GROUND, CHUNK + 1.0, 340.0, lower)
		x += CHUNK


## Sillería (o paneles, si `block` es grande) sobre el fondo.
static func _masonry(d: ThemeDecor, mortar: Color, block: Vector2) -> void:
	var y := d.level_top - 120.0
	while y < GROUND:
		var x := -200.0
		while x < d.level_width + 200.0:
			var c := d._chunk(d, x, y, -23)
			var row := 0
			while float(row) * block.y < ROW:
				var row_y := float(row) * block.y
				if y + row_y < GROUND:
					c.line(PackedVector2Array([Vector2(0, row_y), Vector2(CHUNK, row_y)]), mortar, 2.0)
					var joint := block.x * 0.5 * float(row % 2)
					while joint < CHUNK:
						c.line(PackedVector2Array([Vector2(joint, row_y), Vector2(joint, minf(row_y + block.y, GROUND - y))]), mortar, 2.0)
						joint += block.x
				row += 1
			x += CHUNK
		y += ROW


## Reparte `painter(chunk, índice)` por la pared en todas las alturas.
static func _wall_items(d: ThemeDecor, step: float, painter: Callable) -> void:
	var base := GROUND
	var row := 0
	while base > d.level_top + 200.0:
		var x := 220.0 + 160.0 * float(row % 3)
		var index := row
		while x < d.level_width - 100.0:
			painter.call(d._chunk(d, x, base, -18), index)
			x += step
			index += 1
		base -= ROW
		row += 1


static func _glow(c: DecorChunk, at: Vector2, radius: float, color: Color) -> void:
	c.ellipse(at, Vector2(radius, radius), Color(color, 0.10), 24)
	c.ellipse(at, Vector2(radius, radius) * 0.62, Color(color, 0.16), 24)


static func _ring(c: DecorChunk, center: Vector2, radius: Vector2, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	for step in 29:
		var angle := TAU * float(step) / 28.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	c.line(points, color, width)


static func _arch(c: DecorChunk, x: float, base: float, half: float, height: float, color: Color) -> void:
	c.ellipse(Vector2(x, base - height), Vector2(half, half), color, 24)
	c.rect(x - half, base - height, half * 2.0, height, color)


static func _chain(c: DecorChunk, from: Vector2, links: int, color: Color) -> void:
	for link in links:
		var at := from + Vector2(0.0, 13.0 * float(link))
		_ring(c, at, Vector2(4.0 if link % 2 == 0 else 2.0, 8.0), color, 2.5)


static func _barrel(c: DecorChunk, x: float) -> void:
	c.poly(PackedVector2Array([Vector2(x - 20, 0), Vector2(x - 27, -28), Vector2(x - 20, -56), Vector2(x + 20, -56), Vector2(x + 27, -28), Vector2(x + 20, 0)]), Color("#6e4a2a"))
	for band in [-46.0, -12.0]:
		c.line(PackedVector2Array([Vector2(x - 24, band), Vector2(x + 24, band)]), Color("#33302e"), 5.0)
	for plank in [-9.0, 7.0]:
		c.line(PackedVector2Array([Vector2(x + plank, -55), Vector2(x + plank, -1)]), Color("#4d331d"), 2.0)


static func _boulder(c: DecorChunk, at: Vector2, radius: float, color: Color) -> void:
	c.ellipse(at, Vector2(radius, radius * 0.92), color, 10)
	c.ellipse(at + Vector2(-radius * 0.3, -radius * 0.3), Vector2(radius * 0.35, radius * 0.25), color.lightened(0.2), 8)
	c.line(PackedVector2Array([at + Vector2(0, -radius * 0.5), at + Vector2(radius * 0.2, 0), at + Vector2(-radius * 0.1, radius * 0.5)]), color.darkened(0.35), 2.0)


static func _pipe(c: DecorChunk, from: Vector2, to: Vector2, width: float, color: Color) -> void:
	c.line(PackedVector2Array([from, to]), color.darkened(0.35), width)
	c.line(PackedVector2Array([from, to]), color, width * 0.6)
	var side := (to - from).normalized().orthogonal() * width * 0.7
	for t in [0.1, 0.5, 0.9]:
		var at: Vector2 = from.lerp(to, t)
		c.line(PackedVector2Array([at - side, at + side]), color.lightened(0.15), 6.0)


static func _hazard_stripes(c: DecorChunk, at: Vector2, width: float) -> void:
	c.rect(at.x, at.y, width, 16.0, Color("#b99a2c"))
	var x := 6.0
	while x < width - 18.0:
		c.poly(PackedVector2Array([at + Vector2(x, 0), at + Vector2(x + 10, 0), at + Vector2(x + 18, 16), at + Vector2(x + 8, 16)]), Color("#1d1b18"))
		x += 28.0


static func _screen(c: DecorChunk, at: Vector2, color: Color) -> void:
	c.rect(at.x - 56.0, at.y - 40.0, 112.0, 80.0, Color("#39465a"))
	c.rect(at.x - 48.0, at.y - 32.0, 96.0, 64.0, Color("#0b141f"))
	var wave := PackedVector2Array()
	for step in 13:
		wave.append(at + Vector2(-44.0 + 7.3 * float(step), sin(float(step) * 1.3) * 14.0 * (1.0 if step % 3 else 0.3)))
	c.line(wave, color, 2.5)
	for led in 4:
		c.ellipse(at + Vector2(-40.0 + 14.0 * float(led), 48.0), Vector2(4, 4), color if led % 2 == 0 else Color("#c9583f"), 8)


# --- Fortaleza ---------------------------------------------------------------

static func _ramparts(d: ThemeDecor) -> void:
	_backdrop(d, Color("#4a4a6e"), Color("#2c2a38"))
	# Lienzo de muralla con almenas, torres, saeteras y estandartes.
	var x := -200.0
	var index := 0
	while x < d.level_width + 200.0:
		var c := d._chunk(d, x, GROUND, -18)
		var stone := Color("#605c68")
		c.rect(0.0, -330.0, CHUNK + 1.0, 330.0, stone)
		for merlon in 9:
			c.rect(100.0 * float(merlon), -372.0, 58.0, 44.0, stone)
			c.rect(100.0 * float(merlon), -372.0, 58.0, 7.0, stone.lightened(0.2))
		for row in 8:
			var y := -40.0 * float(row + 1)
			c.line(PackedVector2Array([Vector2(0, y), Vector2(CHUNK, y)]), stone.darkened(0.25), 2.0)
			var joint := 40.0 * float(row % 2)
			while joint < CHUNK:
				c.line(PackedVector2Array([Vector2(joint, y), Vector2(joint, y + 40.0)]), stone.darkened(0.25), 2.0)
				joint += 90.0
		for slit in 3:
			var sx := 150.0 + 300.0 * float(slit)
			c.rect(sx - 6.0, -240.0, 12.0, 66.0, Color("#1c1a24"))
			c.rect(sx - 18.0, -214.0, 36.0, 10.0, Color("#1c1a24"))
		if index % 2 == 0:
			d._tower(c, 460.0, 70.0, 440.0, Color("#6c6874"), Color("#6a3440"))
			d._banner(c, Vector2(460, -330), Color("#8a2f3a"))
		else:
			d._banner(c, Vector2(300, -310), Color("#2f4a7a"))
			d._banner(c, Vector2(600, -310), Color("#8a2f3a"))
		d._torch(c, Vector2(300, -130))
		d._torch(c, Vector2(760, -130))
		x += CHUNK
		index += 1
	d._spread(640.0, func(c: DecorChunk, i: int) -> void:
		if i % 2 == 0:
			_barrel(c, 0.0)
			_barrel(c, 52.0)
		else:
			for lance in 4:
				var lx := 18.0 * float(lance)
				c.line(PackedVector2Array([Vector2(lx, 0), Vector2(lx + 10, -110)]), Color("#7a5a36"), 4.0)
				c.poly(PackedVector2Array([Vector2(lx + 5, -110), Vector2(lx + 12, -130), Vector2(lx + 15, -110)]), Color("#aeb6c0"))
			c.line(PackedVector2Array([Vector2(-8, -46), Vector2(76, -46)]), Color("#5a3d24"), 7.0)
	)


static func _dungeon(d: ThemeDecor) -> void:
	_backdrop(d, Color("#25222e"), Color("#16141c"))
	_masonry(d, Color("#38333f"), Vector2(80, 40))
	_wall_items(d, 430.0, func(c: DecorChunk, i: int) -> void:
		match i % 3:
			0:
				# Celda con barrotes y esqueleto.
				_arch(c, 0.0, 0.0, 78.0, 150.0, Color("#0d0b12"))
				var bone := Color("#b9b3a0")
				c.ellipse(Vector2(-14, -86), Vector2(16, 17), bone, 14)
				c.rect(-20.0, -92.0, 5.0, 6.0, Color("#0d0b12"))
				c.rect(-12.0, -92.0, 5.0, 6.0, Color("#0d0b12"))
				for rib in 4:
					c.line(PackedVector2Array([Vector2(-30, -62.0 + 11.0 * float(rib)), Vector2(2, -62.0 + 11.0 * float(rib))]), bone, 3.0)
				c.line(PackedVector2Array([Vector2(-14, -68), Vector2(-14, -20), Vector2(22, -4)]), bone, 4.0)
				for bar in 7:
					var bx := -66.0 + 22.0 * float(bar)
					c.line(PackedVector2Array([Vector2(bx, -205), Vector2(bx, 0)]), Color("#6a6674"), 6.0)
				c.line(PackedVector2Array([Vector2(-76, -120), Vector2(76, -120)]), Color("#6a6674"), 6.0)
			1:
				_chain(c, Vector2(-50, -300), 11, Color("#777284"))
				_chain(c, Vector2(50, -300), 14, Color("#777284"))
				_ring(c, Vector2(-50, -150), Vector2(14, 10), Color("#8a8496"), 5.0)
				_ring(c, Vector2(50, -111), Vector2(14, 10), Color("#8a8496"), 5.0)
				d._torch(c, Vector2(0, -190))
			2:
				d._torch(c, Vector2(0, -170))
				# Telaraña y grietas.
				var corner := Vector2(-90, -310)
				for spoke in 5:
					c.line(PackedVector2Array([corner, corner + Vector2.from_angle(float(spoke) * PI / 8.0) * 90.0]), Color(0.8, 0.8, 0.85, 0.3), 1.5)
				for loop in 3:
					var web := PackedVector2Array()
					for spoke in 5:
						web.append(corner + Vector2.from_angle(float(spoke) * PI / 8.0) * (28.0 + 24.0 * float(loop)))
					c.line(web, Color(0.8, 0.8, 0.85, 0.3), 1.5)
				c.line(PackedVector2Array([Vector2(60, -250), Vector2(84, -210), Vector2(66, -170), Vector2(94, -130)]), Color("#0d0b12"), 3.0)
	)
	d._spread(520.0, func(c: DecorChunk, i: int) -> void:
		for k in 4:
			var at := Vector2(16.0 * float(k), -5.0 - float((i + k) % 3) * 4.0)
			c.line(PackedVector2Array([at + Vector2(-14, 4), at + Vector2(14, -4)]), Color("#8f8978"), 5.0)
		c.ellipse(Vector2(76, -10), Vector2(11, 10), Color("#b9b3a0"), 12)
		c.ellipse(Vector2(180, -2), Vector2(50, 7), Color("#2f4a52"), 18)
	)


static func _catapults(d: ThemeDecor) -> void:
	# Interior de las murallas: sillares, contrafuertes, andamios y munición.
	_backdrop(d, Color("#54483f"), Color("#2e2620"))
	_masonry(d, Color("#40362f"), Vector2(110, 52))
	_wall_items(d, 520.0, func(c: DecorChunk, i: int) -> void:
		var stone := Color("#6e6055")
		# Contrafuerte y arco.
		c.poly(PackedVector2Array([Vector2(-190, 0), Vector2(-180, -400), Vector2(-136, -400), Vector2(-122, 0)]), stone)
		c.line(PackedVector2Array([Vector2(-180, -400), Vector2(-190, 0)]), stone.lightened(0.25), 4.0)
		_arch(c, 40.0, 0.0, 100.0, 170.0, Color("#2a221d"))
		for k in 9:
			var angle := PI + PI * float(k) / 8.0
			var from := Vector2(40, -170) + Vector2.from_angle(angle) * 100.0
			c.line(PackedVector2Array([from, Vector2(40, -170) + Vector2.from_angle(angle) * 128.0]), stone.lightened(0.15), 8.0)
		match i % 3:
			0:
				# Ventana con cielo y almenas.
				_arch(c, 40.0, -90.0, 34.0, 80.0, Color("#8fb4d8"))
				c.rect(36.0, -204.0, 8.0, 114.0, Color("#40362f"))
				c.rect(6.0, -140.0, 68.0, 7.0, Color("#40362f"))
			1:
				d._banner(c, Vector2(40, -230), Color("#8a2f3a"))
				for blade in [-1.0, 1.0]:
					c.line(PackedVector2Array([Vector2(40 - 44 * blade, -60), Vector2(40 + 44 * blade, -130)]), Color("#aeb6c0"), 6.0)
				c.ellipse(Vector2(40, -95), Vector2(30, 34), Color("#7a5632"), 20)
				_ring(c, Vector2(40, -95), Vector2(30, 34), Color("#c9a85a"), 4.0)
			2:
				# Andamio de madera.
				var wood := Color("#7a5632")
				for post in [-30.0, 110.0]:
					c.rect(40 + post - 40.0, -190.0, 12.0, 190.0, wood)
				c.rect(-40.0, -196.0, 170.0, 12.0, wood.lightened(0.1))
				c.line(PackedVector2Array([Vector2(-28, -10), Vector2(108, -180)]), wood.darkened(0.2), 7.0)
				c.line(PackedVector2Array([Vector2(40, -184), Vector2(40, -120)]), Color("#b59a6a"), 3.0)
				_boulder(c, Vector2(40, -104), 20.0, Color("#837466"))
		d._torch(c, Vector2(190, -200))
	)
	d._spread(600.0, func(c: DecorChunk, i: int) -> void:
		if i % 2 == 0:
			# Pirámide de proyectiles.
			for row in 3:
				for k in 4 - row:
					_boulder(c, Vector2(34.0 * float(k) + 17.0 * float(row), -16.0 - 28.0 * float(row)), 17.0, Color("#7d6d5c"))
		else:
			_barrel(c, 0.0)
			_barrel(c, 50.0)
			_ring(c, Vector2(130, -36), Vector2(36, 36), Color("#6b4a2c"), 9.0)
			for spoke in 4:
				var arm := Vector2.from_angle(float(spoke) * PI / 4.0) * 32.0
				c.line(PackedVector2Array([Vector2(130, -36) - arm, Vector2(130, -36) + arm]), Color("#8a6238"), 4.0)
	)


static func _throne(d: ThemeDecor) -> void:
	_backdrop(d, Color("#35243e"), Color("#231628"))
	_masonry(d, Color("#43304c"), Vector2(150, 70))
	_wall_items(d, 400.0, func(c: DecorChunk, i: int) -> void:
		var marble := Color("#8a7896")
		var gold := Color("#d4ad4e")
		c.rect(-182.0, -380.0, 44.0, 380.0, marble)
		for flute in 3:
			c.rect(-176.0 + 14.0 * float(flute), -366.0, 5.0, 352.0, marble.darkened(0.22))
		for cap in [-390.0, -16.0]:
			c.rect(-192.0, cap, 64.0, 16.0, gold)
		if i % 2 == 0:
			d._stained_window(c, Vector2(20, -190))
			_arch(c, 20.0, -150.0, 6.0, 4.0, gold)
		else:
			# Cortinaje con escudo.
			var cloth := Color("#7a1f33")
			c.poly(PackedVector2Array([Vector2(-60, -340), Vector2(100, -340), Vector2(84, -90), Vector2(52, -130), Vector2(20, -80), Vector2(-12, -130), Vector2(-44, -90)]), cloth)
			for fold in 4:
				c.line(PackedVector2Array([Vector2(-34.0 + 36.0 * float(fold), -336), Vector2(-26.0 + 30.0 * float(fold), -130)]), cloth.darkened(0.3), 6.0)
			c.rect(-70.0, -350.0, 180.0, 12.0, gold)
			c.poly(PackedVector2Array([Vector2(-8, -270), Vector2(48, -270), Vector2(44, -228), Vector2(20, -204), Vector2(-4, -228)]), gold)
			c.poly(PackedVector2Array([Vector2(2, -240), Vector2(4, -262), Vector2(12, -250), Vector2(20, -266), Vector2(28, -250), Vector2(36, -262), Vector2(38, -240)]), cloth)
		# Lámpara de araña.
		c.line(PackedVector2Array([Vector2(200, -400), Vector2(200, -330)]), gold.darkened(0.2), 3.0)
		_ring(c, Vector2(200, -316), Vector2(42, 12), gold, 5.0)
		for candle in 4:
			var cx := 164.0 + 24.0 * float(candle)
			c.rect(cx - 3.0, -338.0, 6.0, 18.0, Color("#efe6d2"))
			_glow(c, Vector2(cx, -344), 18.0, Color("#ffb52e"))
			c.ellipse(Vector2(cx, -344), Vector2(3, 7), Color("#ffcf5a"), 8)
	)
	d._spread(900.0, func(c: DecorChunk, i: int) -> void:
		var gold := Color("#b8923a")
		if i % 2 == 0:
			# Trono.
			c.rect(-52.0, -16.0, 104.0, 16.0, Color("#6a5a74"))
			c.poly(PackedVector2Array([Vector2(-34, -16), Vector2(-34, -120), Vector2(0, -150), Vector2(34, -120), Vector2(34, -16)]), gold)
			c.rect(-22.0, -112.0, 44.0, 70.0, Color("#7a1f33"))
			c.rect(-44.0, -54.0, 12.0, 38.0, gold.lightened(0.15))
			c.rect(32.0, -54.0, 12.0, 38.0, gold.lightened(0.15))
			c.rect(-34.0, -44.0, 68.0, 14.0, Color("#9a2f45"))
			c.ellipse(Vector2(0, -132), Vector2(7, 7), Color("#58c8e8"), 10)
		else:
			# Armadura de guardia.
			var steel := Color("#8d93a6")
			c.rect(-20.0, -50.0, 13.0, 50.0, steel.darkened(0.15))
			c.rect(7.0, -50.0, 13.0, 50.0, steel.darkened(0.15))
			c.poly(PackedVector2Array([Vector2(-26, -100), Vector2(26, -100), Vector2(18, -48), Vector2(-18, -48)]), steel)
			c.ellipse(Vector2(0, -114), Vector2(15, 17), steel, 14)
			c.rect(-12.0, -118.0, 24.0, 5.0, Color("#231628"))
			c.line(PackedVector2Array([Vector2(36, 0), Vector2(36, -150)]), Color("#7a5a36"), 5.0)
			c.poly(PackedVector2Array([Vector2(30, -148), Vector2(36, -172), Vector2(42, -148)]), Color("#cfd5de"))
	)
	d._band(Color("#6e1c30"), 648.0, 20.0, -15)


# --- Laboratorio -------------------------------------------------------------

## Pared de paneles metálicos con zócalo de franjas, común a la zona 7.
static func _lab_wall(d: ThemeDecor, upper: Color, seam: Color) -> void:
	_backdrop(d, upper, upper.darkened(0.45))
	_masonry(d, seam, Vector2(220, 140))
	var x := -200.0
	while x < d.level_width + 200.0:
		var c := d._chunk(d, x, GROUND, -17)
		_hazard_stripes(c, Vector2(0, -16), CHUNK)
		_pipe(c, Vector2(0, -470), Vector2(CHUNK, -470), 22.0, seam.lightened(0.15))
		for bolt in 8:
			c.ellipse(Vector2(55.0 + 110.0 * float(bolt), -420.0), Vector2(4, 4), seam.lightened(0.3), 8)
		x += CHUNK


static func _lasers(d: ThemeDecor) -> void:
	_lab_wall(d, Color("#232c40"), Color("#35425c"))
	_wall_items(d, 480.0, func(c: DecorChunk, i: int) -> void:
		var metal := Color("#5a6884")
		if i % 2 == 0:
			# Banco óptico: emisores enfrentados y haz encerrado en un tubo.
			var y := -250.0 + 50.0 * float(i % 3)
			c.rect(-170.0, y - 14.0, 340.0, 28.0, Color(0.5, 0.8, 1.0, 0.10))
			c.line(PackedVector2Array([Vector2(-150, y), Vector2(150, y)]), Color(1.0, 0.3, 0.35, 0.35), 9.0)
			c.line(PackedVector2Array([Vector2(-150, y), Vector2(150, y)]), Color(1.0, 0.7, 0.7, 0.6), 2.0)
			for side in [-1.0, 1.0]:
				c.rect(side * 175.0 - 24.0, y - 28.0, 48.0, 56.0, metal)
				c.ellipse(Vector2(side * 150.0, y), Vector2(9, 12), Color("#e8545f"), 14)
				c.rect(side * 175.0 - 6.0, y + 28.0, 12.0, -y - 28.0, metal.darkened(0.3))
		else:
			_screen(c, Vector2(-60, -230), Color("#58e0b0"))
			_screen(c, Vector2(80, -230), Color("#e8545f"))
			# Lente con retícula.
			c.ellipse(Vector2(10, -110), Vector2(44, 44), metal, 24)
			c.ellipse(Vector2(10, -110), Vector2(32, 32), Color("#101828"), 24)
			_ring(c, Vector2(10, -110), Vector2(20, 20), Color("#e8545f"), 2.0)
			c.line(PackedVector2Array([Vector2(-30, -110), Vector2(50, -110)]), Color("#e8545f"), 1.5)
			c.line(PackedVector2Array([Vector2(10, -150), Vector2(10, -70)]), Color("#e8545f"), 1.5)
	)


static func _portals(d: ThemeDecor) -> void:
	_lab_wall(d, Color("#241f3e"), Color("#3a3260"))
	_wall_items(d, 460.0, func(c: DecorChunk, i: int) -> void:
		var tint := Color("#5ad0ff") if i % 2 == 0 else Color("#ff9a4a")
		var center := Vector2(0, -180)
		_glow(c, center, 130.0, tint)
		c.ellipse(center, Vector2(70, 105), Color("#0e0b1e"), 28)
		for swirl in 4:
			_ring(c, center, Vector2(60.0 - 13.0 * float(swirl), 92.0 - 20.0 * float(swirl)), Color(tint, 0.25 + 0.15 * float(swirl)), 4.0)
		_ring(c, center, Vector2(78, 114), Color("#6f6890"), 16.0)
		for node in 8:
			var angle := TAU * float(node) / 8.0
			c.ellipse(center + Vector2(cos(angle) * 78.0, sin(angle) * 114.0), Vector2(8, 8), tint, 10)
		c.rect(-60.0, -62.0, 120.0, 16.0, Color("#6f6890"))
		c.rect(-40.0, -46.0, 18.0, 46.0, Color("#4a4468"))
		c.rect(22.0, -46.0, 18.0, 46.0, Color("#4a4468"))
		c.line(PackedVector2Array([Vector2(60, -54), Vector2(120, -40), Vector2(150, -90), Vector2(210, -80)]), Color("#171330"), 8.0)
		_screen(c, Vector2(205, -150), tint)
	)


static func _gravity(d: ThemeDecor) -> void:
	_lab_wall(d, Color("#22303a"), Color("#344854"))
	_wall_items(d, 520.0, func(c: DecorChunk, i: int) -> void:
		# Ventanal al espacio con planeta y estrellas.
		c.rect(-170.0, -360.0, 270.0, 200.0, Color("#070a18"))
		for star in 22:
			var at := Vector2(-160.0 + float((star * 97 + i * 31) % 250), -350.0 + float((star * 53) % 180))
			c.rect(at.x, at.y, 3.0, 3.0, Color(1, 1, 1, 0.8))
		var planet := Color("#b86a4a") if i % 2 == 0 else Color("#5a86c8")
		c.ellipse(Vector2(-40, -250), Vector2(52, 52), planet, 28)
		c.ellipse(Vector2(-54, -264), Vector2(24, 20), planet.lightened(0.25), 18)
		if i % 2 == 0:
			_ring(c, Vector2(-40, -250), Vector2(88, 20), Color("#e0c890", 0.8), 5.0)
		var frame := Color("#7c909c")
		c.line(PackedVector2Array([Vector2(-170, -360), Vector2(100, -360), Vector2(100, -160), Vector2(-170, -160), Vector2(-170, -360)]), frame, 12.0)
		c.line(PackedVector2Array([Vector2(-35, -360), Vector2(-35, -160)]), frame, 6.0)
		# Bobina antigravedad y flechas.
		c.rect(150.0, -190.0, 40.0, 190.0, Color("#4c5e68"))
		for coil in 6:
			_ring(c, Vector2(170, -34.0 - 28.0 * float(coil)), Vector2(36, 9), Color("#8a6cf0"), 5.0)
		_glow(c, Vector2(170, -220), 44.0, Color("#b49cff"))
		c.ellipse(Vector2(170, -220), Vector2(14, 14), Color("#c8b8ff"), 14)
		for arrow in 2:
			var tip := Vector2(-100.0 + 130.0 * float(arrow), -130.0 if arrow == 0 else -60.0)
			var sign := -1.0 if arrow == 0 else 1.0
			c.line(PackedVector2Array([tip - Vector2(0, 54 * sign), tip]), Color("#58e0b0", 0.7), 8.0)
			c.poly(PackedVector2Array([tip + Vector2(-16, -10 * sign), tip + Vector2(0, 14 * sign), tip + Vector2(16, -10 * sign)]), Color("#58e0b0", 0.7))
	)


static func _circuit(d: ThemeDecor) -> void:
	_lab_wall(d, Color("#1c2e28"), Color("#2c463c"))
	_wall_items(d, 430.0, func(c: DecorChunk, i: int) -> void:
		var trace := Color("#4f9a6a", 0.75)
		for k in 5:
			var y := -380.0 + 52.0 * float(k)
			var turn := -80.0 + float((i * 37 + k * 59) % 170)
			c.line(PackedVector2Array([Vector2(-200, y), Vector2(turn, y), Vector2(turn + 30, y + 30), Vector2(200, y + 30)]), trace, 4.0)
			c.ellipse(Vector2(turn, y), Vector2(6, 6), trace.lightened(0.3), 10)
		if i % 2 == 0:
			# Cuadro eléctrico reventado.
			c.rect(-60.0, -170.0, 120.0, 130.0, Color("#56665e"))
			c.rect(-50.0, -160.0, 100.0, 110.0, Color("#141e1a"))
			c.poly(PackedVector2Array([Vector2(60, -170), Vector2(118, -150), Vector2(112, -48), Vector2(60, -40)]), Color("#43524a"))
			for wire in 3:
				var from := Vector2(-30.0 + 30.0 * float(wire), -150)
				c.line(PackedVector2Array([from, from + Vector2(14, 40), from + Vector2(-8, 74), from + Vector2(10, 100)]), [Color("#c9583f"), Color("#d8b53a"), Color("#4a7ac8")][wire], 5.0)
			var spark := Vector2(8, -52)
			_glow(c, spark, 40.0, Color("#ffe56a"))
			for ray in 7:
				c.line(PackedVector2Array([spark, spark + Vector2.from_angle(float(ray) * 0.9) * (16.0 + float(ray % 3) * 9.0)]), Color("#fff2a0"), 2.0)
		else:
			# Transformador y cable colgando.
			c.rect(-70.0, -110.0, 140.0, 110.0, Color("#4c5a68"))
			for fin in 6:
				c.rect(-60.0 + 22.0 * float(fin), -104.0, 10.0, 96.0, Color("#35404c"))
			for pole in [-40.0, 40.0]:
				for disc in 3:
					c.ellipse(Vector2(pole, -120.0 - 12.0 * float(disc)), Vector2(13, 5), Color("#b8a890"), 12)
			c.line(PackedVector2Array([Vector2(-40, -148), Vector2(0, -126), Vector2(40, -148)]), Color("#9ad8ff"), 2.5)
			c.line(PackedVector2Array([Vector2(130, -420), Vector2(150, -300), Vector2(128, -230), Vector2(144, -190)]), Color("#0e1512"), 9.0)
			_glow(c, Vector2(144, -184), 22.0, Color("#9ad8ff"))
	)


static func _core(d: ThemeDecor) -> void:
	_lab_wall(d, Color("#2a2230"), Color("#443650"))
	_wall_items(d, 620.0, func(c: DecorChunk, i: int) -> void:
		var energy := Color("#58e0d0") if i % 3 != 2 else Color("#ff7a5a")
		var center := Vector2(0, -210)
		_glow(c, center, 190.0, energy)
		for side in [-1.0, 1.0]:
			_pipe(c, center + Vector2(side * 90, 0), center + Vector2(side * 260, 0), 30.0, Color("#6a5a78"))
			_pipe(c, center + Vector2(side * 70, 70), Vector2(side * 150, 0), 22.0, Color("#6a5a78"))
		c.ellipse(center, Vector2(92, 92), Color("#17121e"), 30)
		c.ellipse(center, Vector2(58, 58), Color(energy, 0.65), 28)
		c.ellipse(center, Vector2(30, 30), energy.lightened(0.55), 22)
		_ring(c, center, Vector2(96, 96), Color("#8a789a"), 14.0)
		_ring(c, center, Vector2(116, 40), Color(energy, 0.7), 4.0)
		_ring(c, center, Vector2(40, 116), Color(energy, 0.7), 4.0)
		c.rect(-80.0, -96.0, 160.0, 22.0, Color("#6a5a78"))
		c.rect(-56.0, -74.0, 112.0, 74.0, Color("#4a3e58"))
		_hazard_stripes(c, Vector2(-56, -50), 112.0)
		_screen(c, Vector2(250, -110), energy)
	)


# --- Volcán ------------------------------------------------------------------

static func _volcano_base(d: ThemeDecor, sky: Color, low: Color, rock: Color) -> void:
	_backdrop(d, sky, low)
	d._spread_far(520.0, func(c: DecorChunk, i: int) -> void:
		var height := 260.0 + 70.0 * float(i % 3)
		c.poly(PackedVector2Array([Vector2(-340, 10), Vector2(-90, -height * 0.7), Vector2(-46, -height), Vector2(46, -height), Vector2(100, -height * 0.66), Vector2(340, 10)]), rock)
		c.poly(PackedVector2Array([Vector2(-46, -height), Vector2(46, -height), Vector2(24, -height + 26), Vector2(-20, -height + 18)]), Color("#ff7a2a"))
		c.line(PackedVector2Array([Vector2(-10, -height + 20), Vector2(-34, -height * 0.62), Vector2(-16, -height * 0.4), Vector2(-52, -height * 0.1)]), Color("#e85a22", 0.85), 6.0)
		for smoke in 4:
			c.ellipse(Vector2(20.0 * float(smoke), -height - 30.0 - 34.0 * float(smoke)), Vector2(30.0 + 12.0 * float(smoke), 22.0 + 8.0 * float(smoke)), Color(0.3, 0.24, 0.28, 0.45), 18)
	)
	d._band(Color("#8a2a12"), 668.0, 60.0, -15)
	d._band(Color("#ff8a2a"), 668.0, 6.0, -15)


static func _basalt(c: DecorChunk, x: float, height: float, color: Color) -> void:
	for column in 3:
		var left := x + 26.0 * float(column)
		var top := -height * (1.0 - 0.22 * float((column + 1) % 3))
		c.rect(left, top, 25.0, -top, color.lightened(0.05 * float(column)))
		c.poly(PackedVector2Array([Vector2(left, top), Vector2(left + 7, top - 9), Vector2(left + 19, top - 9), Vector2(left + 25, top)]), color.lightened(0.22))
		c.line(PackedVector2Array([Vector2(left + 12, top), Vector2(left + 12, 0)]), color.darkened(0.35), 2.0)


static func _lava_fall(c: DecorChunk, x: float, top: float, width: float) -> void:
	c.rect(x - width, top, width * 2.0, -top, Color("#b8391a", 0.85))
	c.rect(x - width * 0.45, top, width * 0.9, -top, Color("#ff8a2a", 0.9))
	var y := top + 30.0
	while y < -20.0:
		c.line(PackedVector2Array([Vector2(x - width * 0.2, y), Vector2(x + width * 0.1, y + 26)]), Color("#ffd86a"), 4.0)
		y += 74.0
	_glow(c, Vector2(x, -6), width * 3.2, Color("#ff9a3a"))


static func _geysers(d: ThemeDecor) -> void:
	_volcano_base(d, Color("#4a2a3a"), Color("#2a1418"), Color("#3a242c"))
	d._spread(520.0, func(c: DecorChunk, i: int) -> void:
		# Terraza mineral con poza y columna de vapor.
		c.poly(PackedVector2Array([Vector2(-90, 0), Vector2(-60, -22), Vector2(-26, -26), Vector2(-14, -54), Vector2(16, -54), Vector2(28, -26), Vector2(64, -22), Vector2(94, 0)]), Color("#8a6a52"))
		c.ellipse(Vector2(1, -54), Vector2(18, 6), Color("#6ad0c0"), 14)
		c.ellipse(Vector2(-56, -22), Vector2(22, 5), Color("#6ad0c0"), 14)
		var height := 150.0 + 60.0 * float(i % 3)
		for puff in 7:
			var t := float(puff) / 6.0
			c.ellipse(Vector2(sin(float(puff + i)) * 14.0, -62.0 - height * t), Vector2(14.0 + 34.0 * t, 16.0 + 22.0 * t), Color(0.92, 0.9, 0.92, 0.34 - 0.2 * t), 16)
		_basalt(c, 170.0, 90.0, Color("#3d2a30"))
	)


static func _sinking(d: ThemeDecor) -> void:
	_volcano_base(d, Color("#3a2030"), Color("#2a1014"), Color("#31202a"))
	d._spread(430.0, func(c: DecorChunk, i: int) -> void:
		# Ruinas ladeadas que se hunden en la lava.
		var stone := Color("#5c4a52")
		var lean := (-1.0 if i % 2 == 0 else 1.0) * (30.0 + 14.0 * float(i % 3))
		var height := 150.0 + 40.0 * float(i % 3)
		c.poly(PackedVector2Array([Vector2(-26, 20), Vector2(-26 + lean, -height), Vector2(-6 + lean, -height + 22), Vector2(8 + lean, -height - 8), Vector2(26 + lean, -height + 10), Vector2(26, 20)]), stone)
		for joint in 4:
			var t := float(joint + 1) / 5.0
			c.line(PackedVector2Array([Vector2(-26 + lean * t, -height * t), Vector2(26 + lean * t, -height * t + 4)]), stone.darkened(0.35), 3.0)
		c.line(PackedVector2Array([Vector2(lean * 0.8, -height * 0.8), Vector2(lean * 0.5 - 12, -height * 0.55), Vector2(lean * 0.3 + 8, -height * 0.3)]), Color("#ff8a3a"), 3.0)
		c.poly(PackedVector2Array([Vector2(80, -6), Vector2(170, -44), Vector2(182, -24), Vector2(94, 16)]), stone.lightened(0.08))
		c.ellipse(Vector2(40, 0), Vector2(90, 9), Color("#e85a22", 0.8), 20)
		for bubble in 3:
			c.ellipse(Vector2(120.0 + 26.0 * float(bubble), -8.0 - 7.0 * float(bubble)), Vector2(5, 5), Color("#ffb85a"), 8)
	)


static func _elementals(d: ThemeDecor) -> void:
	_volcano_base(d, Color("#2e1c34"), Color("#220e18"), Color("#2c1c30"))
	d._spread(480.0, func(c: DecorChunk, i: int) -> void:
		var obsidian := Color("#2c2238")
		if i % 2 == 0:
			# Monolito rúnico.
			c.poly(PackedVector2Array([Vector2(-34, 0), Vector2(-28, -190), Vector2(0, -224), Vector2(28, -190), Vector2(34, 0)]), obsidian)
			c.line(PackedVector2Array([Vector2(-28, -190), Vector2(0, -224), Vector2(28, -190)]), obsidian.lightened(0.35), 4.0)
			for rune in 3:
				var at := Vector2(0, -160.0 + 54.0 * float(rune))
				_glow(c, at, 26.0, Color("#ff8a3a"))
				c.line(PackedVector2Array([at + Vector2(-10, 12), at + Vector2(0, -14), at + Vector2(10, 12), at + Vector2(-12, -4), at + Vector2(12, -4)]), Color("#ffb85a"), 3.0)
		else:
			# Altar con llama viva.
			c.rect(-48.0, -26.0, 96.0, 26.0, obsidian.lightened(0.1))
			c.rect(-30.0, -70.0, 60.0, 44.0, obsidian)
			c.rect(-44.0, -84.0, 88.0, 14.0, obsidian.lightened(0.2))
			_glow(c, Vector2(0, -124), 74.0, Color("#ff7a2a"))
			c.poly(PackedVector2Array([Vector2(-28, -84), Vector2(-34, -118), Vector2(-12, -108), Vector2(-4, -170), Vector2(14, -122), Vector2(30, -140), Vector2(28, -84)]), Color("#ff6a1e", 0.9))
			c.poly(PackedVector2Array([Vector2(-14, -84), Vector2(-2, -134), Vector2(14, -84)]), Color("#ffd05a"))
			c.rect(-12.0, -112.0, 6.0, 6.0, Color("#2c0e08"))
			c.rect(6.0, -112.0, 6.0, 6.0, Color("#2c0e08"))
		_basalt(c, 140.0, 70.0, Color("#33242e"))
	)


static func _rockfall(d: ThemeDecor) -> void:
	_volcano_base(d, Color("#44261e"), Color("#24100c"), Color("#3a221c"))
	d._spread(450.0, func(c: DecorChunk, i: int) -> void:
		var cliff := Color("#5a3a2c")
		if i % 3 == 0:
			_lava_fall(c, 0.0, -560.0, 24.0)
		else:
			# Pared escalonada con rocas desprendiéndose.
			var height := 270.0 + 50.0 * float(i % 3)
			c.poly(PackedVector2Array([Vector2(-130, 0), Vector2(-110, -height * 0.5), Vector2(-70, -height * 0.55), Vector2(-56, -height), Vector2(30, -height - 14), Vector2(46, -height * 0.7), Vector2(100, -height * 0.62), Vector2(130, 0)]), cliff)
			for strata in 4:
				var y := -height * (0.14 + 0.2 * float(strata))
				c.line(PackedVector2Array([Vector2(-96, y), Vector2(-20, y - 10), Vector2(96, y + 6)]), cliff.darkened(0.3), 5.0)
			for rock in 4:
				var at := Vector2(70.0 + 26.0 * float(rock), -height * (0.9 - 0.2 * float(rock)))
				_boulder(c, at, 17.0 - 2.0 * float(rock), Color("#6e5446"))
				c.line(PackedVector2Array([at + Vector2(-6, -24), at + Vector2(-12, -52)]), Color(1, 0.85, 0.7, 0.35), 2.0)
		for k in 6:
			_boulder(c, Vector2(120.0 + 24.0 * float(k), -10.0 - float(k % 2) * 12.0), 14.0 + float((i + k) % 3) * 4.0, Color("#4c3830"))
	)


static func _heart(d: ThemeDecor) -> void:
	# Cámara interior: paredes de basalto, coladas y el corazón de magma.
	_backdrop(d, Color("#2a0f14"), Color("#1a070a"))
	var x := -200.0
	while x < d.level_width + 200.0:
		var c := d._chunk(d, x, GROUND, -22)
		for column in 15:
			var left := 60.0 * float(column)
			var shade := Color("#3a161a").lightened(0.04 * float((column * 7) % 3))
			c.rect(left, -760.0, 56.0, 760.0, shade)
			c.line(PackedVector2Array([Vector2(left, -760), Vector2(left, 0)]), Color("#17070a"), 4.0)
		x += CHUNK
	d._spread(760.0, func(c: DecorChunk, i: int) -> void:
		var center := Vector2(0, -250)
		_glow(c, center, 200.0, Color("#ff5a2a"))
		for vein in 7:
			var angle := TAU * float(vein) / 7.0 + float(i)
			var mid := center + Vector2.from_angle(angle) * 130.0
			var end := center + Vector2.from_angle(angle + 0.35) * 240.0
			c.line(PackedVector2Array([center, mid, end]), Color("#c8401a"), 13.0)
			c.line(PackedVector2Array([center, mid, end]), Color("#ffae3a"), 4.0)
		c.poly(PackedVector2Array([center + Vector2(0, 92), center + Vector2(-92, -4), center + Vector2(-70, -68), center + Vector2(-26, -66), center + Vector2(0, -34), center + Vector2(26, -66), center + Vector2(70, -68), center + Vector2(92, -4)]), Color("#d8431c"))
		c.poly(PackedVector2Array([center + Vector2(0, 54), center + Vector2(-52, -4), center + Vector2(-36, -38), center + Vector2(0, -8), center + Vector2(36, -38), center + Vector2(52, -4)]), Color("#ffb03a"))
		c.ellipse(center + Vector2(0, 6), Vector2(18, 18), Color("#ffe89a"), 18)
		_lava_fall(c, 340.0, -700.0, 18.0)
		_basalt(c, -260.0, 130.0, Color("#2a1216"))
		_basalt(c, 130.0, 80.0, Color("#2a1216"))
	)
	d._band(Color("#9a2e10"), 668.0, 60.0, -15)
	d._band(Color("#ffa02a"), 668.0, 7.0, -15)
