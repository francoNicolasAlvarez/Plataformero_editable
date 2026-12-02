class_name ElectricFloor
extends Hazard
## Suelo eléctrico (2026-12-01, mundo 7). Una franja de `floor_width` px a ras
## de la superficie que se electrifica por ciclo: aviso (chispas que parpadean,
## `warning_time` >= 0,8 s), descarga (quita un golpe a quien la pise o roce) y
## enfriamiento. Saltando a más de 10 px de la superficie no se toca. El nodo
## está en el centro de la franja, a ras del suelo; el suelo sólido debajo lo
## pone el nivel. Se construye por código.
## LLAMARADAS (2026-12-02): además del ciclo, cada `flame_interval` s (2,5 por
## defecto) la franja lanza una llamarada: una marca de brasas avisa 0,7 s en un
## punto por delante del jugador y después sube una columna de fuego de 280 px
## (0,5 s) que quita un golpe. Nunca cae a menos de `safe_half_width` px del
## centro (ahí está la plataforma segura de los tramos largos). Solo actúa con
## el jugador cerca de la franja.

@export_range(80.0, 1200.0, 10.0) var floor_width: float = 360.0
@export_range(1, 99, 1) var damage: int = 20
## Segundos entre llamaradas (0 = sin llamaradas).
@export_range(0.0, 10.0, 0.1) var flame_interval: float = 2.5
## Mitad del ancho libre de llamaradas alrededor del centro de la franja.
@export_range(0.0, 600.0, 10.0) var safe_half_width: float = 170.0

const FLAME_WARNING := 0.7
const FLAME_BURST := 0.5
const FLAME_HEIGHT := 280.0
const FLAME_WIDTH := 54.0

var _time: float = 0.0
var _flame_timer: float = 1.2
## Llamaradas vivas: [{"x": posición local, "age": segundos}].
var _flames: Array = []


func _ready() -> void:
	super._ready()
	add_to_group("electric_floors")
	z_index = 1


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_update_flames(delta)


func _on_reset() -> void:
	_flames.clear()
	_flame_timer = 1.2


## Lanza, avanza y daña con las llamaradas.
func _update_flames(delta: float) -> void:
	for flame in _flames:
		flame["age"] = float(flame["age"]) + delta
	_flames = _flames.filter(func(flame: Dictionary) -> bool: return float(flame["age"]) < FLAME_WARNING + FLAME_BURST)
	var player := EnemySenses.player(self) as Player  # caché común (2026-12-02)
	if player == null or player.health.is_dead:
		return
	if flame_interval > 0.0:
		_flame_timer -= delta
		if _flame_timer <= 0.0:
			_flame_timer = flame_interval
			_launch_flame(player)
	for flame in _flames:
		if float(flame["age"]) >= FLAME_WARNING and flame_touches(player.global_position, float(flame["x"])):
			player.take_damage(damage, self)


func _launch_flame(player: Player) -> void:
	var local := to_local(player.global_position)
	var half := floor_width * 0.5
	if absf(local.x) > half + 500.0:
		return  # el jugador no está cerca de esta franja
	var ahead := 1.0 if player.velocity.x >= -20.0 else -1.0
	var target := clampf(local.x + ahead * randf_range(140.0, 460.0), -half + 50.0, half - 50.0)
	if safe_half_width > 0.0 and absf(target) < safe_half_width:
		target = safe_half_width * (1.0 if target >= 0.0 else -1.0)
	if target > half - 50.0 or target < -half + 50.0:
		return
	_flames.append({"x": target, "age": 0.0})


## Un cuerpo de ~20 px de radio dentro de la columna de una llamarada.
func flame_touches(point: Vector2, flame_x: float) -> bool:
	var local := to_local(point)
	return absf(local.x - flame_x) < FLAME_WIDTH * 0.5 + 18.0 and local.y > -FLAME_HEIGHT - 20.0 and local.y < 30.0


## Dibuja las llamaradas (las subclases lo llaman al final de su `_draw`).
func _draw_flames() -> void:
	for flame in _flames:
		var x := float(flame["x"])
		var age := float(flame["age"])
		if age < FLAME_WARNING:
			var progress := age / FLAME_WARNING
			draw_circle(Vector2(x, -4.0), 10.0 + 22.0 * progress, Color(1.0, 0.45, 0.1, 0.25 + 0.35 * absf(sin(_time * (10.0 + 24.0 * progress)))))
			for ember in 3:
				draw_circle(Vector2(x + sin(_time * 7.0 + float(ember) * 2.0) * 14.0, -8.0 - fposmod(_time * 80.0 + float(ember) * 19.0, 36.0 * progress + 6.0)), 3.0, Color(1.0, 0.75, 0.25, 0.9))
		else:
			var rise := minf(1.0, (age - FLAME_WARNING) / 0.12)
			var height := FLAME_HEIGHT * rise
			var sway := sin(_time * 16.0) * 5.0
			var column := PackedVector2Array([Vector2(x - FLAME_WIDTH * 0.5, 0.0), Vector2(x - FLAME_WIDTH * 0.35 + sway, -height * 0.6), Vector2(x - FLAME_WIDTH * 0.12, -height), Vector2(x + FLAME_WIDTH * 0.12, -height), Vector2(x + FLAME_WIDTH * 0.35 + sway, -height * 0.6), Vector2(x + FLAME_WIDTH * 0.5, 0.0)])
			draw_colored_polygon(column, Color(1.0, 0.42, 0.08, 0.92))
			draw_colored_polygon(PackedVector2Array([Vector2(x - FLAME_WIDTH * 0.2, 0.0), Vector2(x + sway * 0.5, -height * 0.9), Vector2(x + FLAME_WIDTH * 0.2, 0.0)]), Color(1.0, 0.88, 0.4, 0.95))


func _process(delta: float) -> void:
	_time += delta
	if EnemySenses.on_screen(self, floor_width * 0.5 + 100.0):
		queue_redraw()


func _on_state_entered(new_state: int) -> void:
	if new_state == State.ACTIVE:
		Sfx.play("sentry", -16.0)


func _on_active_tick(_delta: float) -> void:
	var player := EnemySenses.player(self) as Player  # caché común (2026-12-02)
	if player != null and not player.health.is_dead and touches(player.global_position):
		player.take_damage(damage, self)


## Los pies del jugador están ~24 px bajo su centro.
func touches(point: Vector2) -> bool:
	var local := to_local(point)
	return absf(local.x) < floor_width * 0.5 + 8.0 and local.y + 24.0 > -10.0 and local.y < 30.0


func _draw() -> void:
	var half := floor_width * 0.5
	var plate := Color("#2c3a4a")
	draw_rect(Rect2(-half, -6.0, floor_width, 10.0), plate, true)
	var count := int(floor_width / 40.0)
	for index in count:
		var x := -half + (float(index) + 0.5) * floor_width / float(count)
		var lit := false
		var color := Color(0.4, 0.9, 0.9, 0.5)
		if state == State.WARNING:
			lit = sin(_time * (12.0 + 24.0 * warning_progress()) + float(index) * 2.0) > 0.0
			color = Color(1.0, 0.8, 0.3, 0.9)
		elif state == State.ACTIVE:
			lit = true
			color = Color(0.7, 0.95, 1.0, 1.0)
		draw_rect(Rect2(x - 12.0, -5.0, 24.0, 5.0), color if lit else Color(0.4, 0.9, 0.9, 0.35), true)
		if state == State.ACTIVE:
			var jag := PackedVector2Array([Vector2(x - 8.0, -6.0), Vector2(x, -22.0 - 6.0 * sin(_time * 40.0 + float(index))), Vector2(x + 4.0, -12.0), Vector2(x + 10.0, -28.0), Vector2(x + 14.0, -6.0)])
			draw_polyline(jag, Color(0.85, 0.97, 1.0, 0.95), 2.5)
	draw_rect(Rect2(-half, -6.0, floor_width, 10.0), Color.BLACK, false, 2.0)
	_draw_flames()
