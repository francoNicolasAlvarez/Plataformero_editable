class_name WindField
extends Node2D
## Viento del nivel (2026-11-17). Divide el recorrido en tramos con su propia
## dirección e intensidad; dentro de cada tramo el viento sopla a ráfagas
## (oscila entre el 40 % y el 100 % de su fuerza con periodo `gust_period`).
## Cada frame de física escribe `Player.wind_speed`. Dibuja rayas de viento en
## pantalla y una etiqueta con la dirección. Los tramos son diccionarios
## {"from": x, "to": x, "speed": px/s con signo}; fuera de ellos no hay viento.
## 2026-12-03: líneas de viento onduladas con cola que se desvanece, remolinos y
## hojas/arena arrastradas; más largas y rápidas cuanto más fuerte sopla.
## 2026-12-04: menos líneas y aparición gradual: la intensidad dibujada sube y
## baja poco a poco (también al cambiar de sentido) y cada línea se desvanece
## cerca de los bordes de la pantalla.

@export var segments: Array[Dictionary] = []
@export var gust_period: float = 7.0
@export_range(0.0, 1.0, 0.05) var gust_min: float = 0.4
@export var show_effects: bool = true

var current_speed: float = 0.0

var _time: float = 0.0
var _layer: CanvasLayer
var _label: Label
var _streaks: Array[Line2D] = []
var _streak_offsets: Array[float] = []
var _motes: Array[Polygon2D] = []
## Intensidad y sentido con los que se dibuja ahora (siguen al viento despacio).
var shown_strength: float = 0.0
var _shown_direction: float = 1.0

const STREAKS := 14
const MOTES := 7
## Cambio máximo por segundo de la intensidad dibujada (0..1): ~2,5 s en llegar.
const FADE_SPEED := 0.4
const STREAK_POINTS := 14


func _ready() -> void:
	add_to_group("wind_fields")
	if show_effects:
		_build_effects()


func speed_at(x: float) -> float:
	## Fuerza del viento en la coordenada x, con la ráfaga actual aplicada.
	for segment in segments:
		if x >= float(segment["from"]) and x < float(segment["to"]):
			return float(segment["speed"]) * gust_factor()
	return 0.0


func gust_factor() -> float:
	var wave := 0.5 + 0.5 * sin(TAU * _time / maxf(gust_period, 0.1))
	return gust_min + (1.0 - gust_min) * wave


func _physics_process(delta: float) -> void:
	_time += delta
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return
	current_speed = 0.0 if player.health.is_dead else speed_at(player.global_position.x)
	player.wind_speed = current_speed


func _process(delta: float) -> void:
	if not show_effects or _layer == null:
		return
	var size := get_viewport().get_visible_rect().size
	var strength := clampf(absf(current_speed) / 140.0, 0.0, 1.0)
	var wanted := signf(current_speed)
	if shown_strength <= 0.0 and wanted != 0.0:
		_shown_direction = wanted
	# Al cambiar de sentido primero se apaga y luego vuelve a aparecer.
	var target := strength if wanted == _shown_direction else 0.0
	shown_strength = move_toward(shown_strength, target, FADE_SPEED * delta)
	_layer.visible = shown_strength > 0.0
	if not _layer.visible:
		return
	strength = shown_strength
	var direction := _shown_direction
	_label.text = "VIENTO " + ("»»»" if direction > 0.0 else "«««")
	_label.modulate.a = clampf(strength * 2.0, 0.0, 1.0)
	var span := size.x + 400.0
	var area := size.y - 140.0
	for index in _streaks.size():
		var streak := _streaks[index]
		var depth := 0.55 + 0.45 * float(index % 4) / 3.0
		var length := (70.0 + 190.0 * strength) * depth
		_streak_offsets[index] += direction * (260.0 + 700.0 * strength) * depth * delta
		var head := fposmod(_streak_offsets[index], span) - 200.0
		var y := fposmod(float(index) * 227.0, area) + 90.0
		var points := PackedVector2Array()
		for step in STREAK_POINTS:
			# De la cola (0) a la cabeza (1).
			var t := float(step) / float(STREAK_POINTS - 1)
			var x := head - direction * length * (1.0 - t)
			var point := Vector2(x, y + sin(x * 0.022 + float(index)) * 9.0 * depth)
			# Una de cada seis acaba en un remolino.
			if index % 6 == 0 and t > 0.7:
				var curl := (t - 0.7) / 0.3
				var angle := curl * TAU * 0.85
				point += Vector2(direction * sin(angle), cos(angle) - 1.0) * 13.0 * depth
			points.append(point)
		streak.points = points
		streak.width = 1.5 + 2.5 * depth * strength
		var edge := clampf(sin(PI * clampf(head / size.x, 0.0, 1.0)) * 1.6, 0.0, 1.0)
		streak.modulate.a = 0.75 * strength * edge
	for index in _motes.size():
		var mote := _motes[index]
		var x := fposmod(_time * (direction * (320.0 + 520.0 * strength)) + float(index) * 211.0, span) - 200.0
		var y := fposmod(float(index) * 61.0, area) + 90.0 + sin(_time * 3.0 + float(index)) * 18.0
		mote.position = Vector2(x, y)
		mote.rotation = _time * (4.0 + float(index % 3)) * direction
		mote.modulate.a = 0.8 * strength * clampf(sin(PI * clampf(x / size.x, 0.0, 1.0)) * 1.6, 0.0, 1.0)


func _build_effects() -> void:
	_layer = CanvasLayer.new()
	_layer.visible = false
	_layer.layer = 3
	add_child(_layer)
	_label = Label.new()
	_label.position = Vector2(24.0, 108.0)
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_color_override("font_color", Color("#dff3ff"))
	_label.add_theme_color_override("font_outline_color", Color("#16303f"))
	_label.add_theme_constant_override("outline_size", 5)
	_layer.add_child(_label)
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.85))
	for index in STREAKS:
		var streak := Line2D.new()
		streak.name = "Streak%d" % index
		streak.gradient = fade
		streak.begin_cap_mode = Line2D.LINE_CAP_ROUND
		streak.end_cap_mode = Line2D.LINE_CAP_ROUND
		_layer.add_child(streak)
		_streaks.append(streak)
		_streak_offsets.append(float(index) * 163.0)
	for index in MOTES:
		var mote := Polygon2D.new()
		mote.polygon = PackedVector2Array([Vector2(-5, 0), Vector2(0, -2.5), Vector2(5, 0), Vector2(0, 2.5)])
		mote.color = Color("#d8b56a") if index % 3 != 0 else Color("#8fbf5a")
		_layer.add_child(mote)
		_motes.append(mote)
