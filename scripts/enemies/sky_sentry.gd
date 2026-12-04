class_name SkySentry
extends Node2D
## Centinela del nivel 6 (2026-11-16): permanece fijo en la esquina superior
## derecha de la pantalla, se desplaza con la cǭmara y dispara un cono de
## proyectiles apuntado al jugador cada 2 s. No tiene vida ni colisi��n.

const PROJECTILE_SCENE := preload("res://scenes/enemies/enemy_projectile.tscn")

const PROJECTILE_LIFETIME := 30.0

## 2.0 s / 0.75 = 25 % menos frecuencia de disparo.
@export_range(0.5, 6.0, 0.01) var shoot_interval: float = 4.0 / 0.75
@export_range(80.0, 600.0, 10.0) var projectile_speed: float = 260.0
@export_range(0.0, 260.0, 1.0) var top_margin: float = 170.0
@export_range(0.0, 260.0, 1.0) var right_margin: float = 142.0
@export_range(0.0, 20.0, 0.5) var bob_amplitude: float = 4.0
## Si `zone_to > zone_from`, solo está activo (visible y disparando) mientras
## el jugador está en ese tramo horizontal (2026-11-24, nivel 5-3).
@export var zone_from: float = 0.0
@export var zone_to: float = 0.0

@onready var eye: Polygon2D = $Visual/Eye
@onready var muzzle: Marker2D = $Muzzle

var _cooldown: float = 0.0
var _rings: SentryRings
var _time: float = 0.0
## Copia del dibujo en una capa por encima del viñeteado (colores vivos).
var _front_layer: CanvasLayer
var _front: Node2D


func _ready() -> void:
	add_to_group("sky_sentries")
	_cooldown = shoot_interval
	_brighten()
	_lift_above_shading()
	_rings = SentryRings.new()
	_rings.name = "ChargeRings"
	add_child(_rings)
	_follow_screen_top()


func reset() -> void:
	## Al morir el jugador se cancela la carga en curso y se reinicia el ciclo.
	_cooldown = shoot_interval
	if _rings != null:
		_rings.stop()


func _process(delta: float) -> void:
	_time += delta
	_follow_screen_top()
	_sync_front()
	var in_zone := _player_in_zone()
	visible = in_zone
	_sync_front()
	if not in_zone:
		_cooldown = shoot_interval
		_rings.stop()
		return
	_cooldown -= delta
	# Tres círculos se cierran sobre el ojo (rápido, medio, lento); al cerrarse
	# el último se dispara.
	var charge_time := SentryRings.total_time()
	if _cooldown > 0.0 and _cooldown <= charge_time:
		_rings.position = to_local(eye.global_position) if eye != null else Vector2.ZERO
		_rings.set_elapsed(charge_time - _cooldown)
	if _cooldown <= 0.0:
		_rings.stop()
		_shoot_at_player()
		_cooldown = shoot_interval
	if eye != null:
		var pulse := 1.0 + 0.08 * sin(_time * 4.0)
		eye.scale = Vector2(pulse, pulse)


## Halo y bordes claros (2026-12-04): la esquina está oscurecida por el viñeteado
## y sin ellos los colores se apagan.
func _brighten() -> void:
	var body := get_node_or_null("Visual") as Node2D
	if body == null:
		return
	for ring in [[52.0, 0.14], [38.0, 0.2]]:
		var halo := Polygon2D.new()
		halo.name = "Halo%d" % int(ring[0])
		halo.polygon = EnemyArt.circle(Vector2.ZERO, ring[0], 24)
		halo.color = Color(1.0, 0.5, 0.95, ring[1])
		body.add_child(halo)
		body.move_child(halo, 0)
	for part_name in ["WingLeft", "WingRight", "HornLeft", "HornRight", "Body"]:
		var part := body.get_node_or_null(part_name) as Polygon2D
		if part == null:
			continue
		var edge := Line2D.new()
		edge.points = part.polygon
		edge.closed = true
		edge.width = 1.6
		edge.default_color = Color(1.0, 0.86, 1.0)
		part.add_child(edge)


## El viñeteado y el tinte del nivel apagaban los colores: se dibuja una copia
## por encima de ellos y por debajo del HUD. El `Visual` original queda
## transparente (sigue siendo el que usan el disparo y las pruebas).
func _lift_above_shading() -> void:
	var original := get_node_or_null("Visual") as Node2D
	if original == null:
		return
	_front_layer = CanvasLayer.new()
	_front_layer.name = "FrontLayer"
	_front_layer.layer = ScreenFx.VIGNETTE_LAYER + 1
	_front_layer.follow_viewport_enabled = true
	add_child(_front_layer)
	_front = original.duplicate() as Node2D
	_front_layer.add_child(_front)
	original.modulate.a = 0.0
	_sync_front()


func _sync_front() -> void:
	if _front == null:
		return
	_front_layer.visible = is_visible_in_tree()
	var original := get_node("Visual") as Node2D
	_front.global_transform = original.global_transform
	var front_eye := _front.get_node_or_null("Eye") as Node2D
	if front_eye != null and eye != null:
		front_eye.scale = eye.scale


func _player_in_zone() -> bool:
	if zone_to <= zone_from:
		return true
	var player := EnemySenses.player(self)
	return player != null and player.global_position.x >= zone_from and player.global_position.x <= zone_to


func _follow_screen_top() -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return
	var center := camera.get_screen_center_position()
	var viewport_size := get_viewport_rect().size
	var visible_width := viewport_size.x / maxf(camera.zoom.x, 0.01)
	var visible_height := viewport_size.y / maxf(camera.zoom.y, 0.01)
	var top_y := center.y - visible_height * 0.5 + top_margin
	var bob := sin(_time * 2.0) * bob_amplitude
	global_position = Vector2(center.x + visible_width * 0.5 - right_margin, top_y + bob)


func is_charging() -> bool:
	return _rings != null and _rings.active


func _shoot_at_player() -> void:
	var player := EnemySenses.player(self)
	if player == null:
		return
	var origin := global_position
	if muzzle != null:
		origin = muzzle.global_position
	var aim := (player.global_position - origin).normalized()
	if aim.is_zero_approx():
		return
	var parent := get_parent()
	if parent == null:
		return

	var count := 5
	var cone_angle := deg_to_rad(70.0)
	var step := cone_angle / float(count - 1)
	var start_angle := aim.angle() - cone_angle * 0.5
	for index in count:
		var angle := start_angle + step * float(index)
		var direction := Vector2(cos(angle), sin(angle))
		var projectile := PROJECTILE_SCENE.instantiate() as EnemyProjectile
		# Solo desaparece al tocar suelo, plataforma o jugador; la vida larga
		# es una red de seguridad si sale del mundo.
		projectile.lifetime = PROJECTILE_LIFETIME
		parent.add_child(projectile)
		projectile.use_sentry_style()
		projectile.global_position = origin
		projectile.direction = 1.0 if direction.x >= 0.0 else -1.0
		projectile.speed = projectile_speed
		projectile.velocity = direction * projectile_speed
		projectile.rotation = angle
	Sfx.play("sentry", -15.0)
