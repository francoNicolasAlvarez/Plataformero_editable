class_name FrontClouds
extends CanvasLayer
## Nubes que pasan por DELANTE de la cámara (2026-12-04, nivel de las nubes):
## cruzan la pantalla de derecha a izquierda y tapan la vista un momento.
## Van por debajo del HUD. Pertenecen al mundo: al avanzar o subir la cámara se
## quedan atrás (además de su propio viento) y reaparecen por el otro lado.

@export_range(1, 6) var count: int = 3
@export var speed: float = 150.0
@export_range(0.2, 1.0, 0.05) var opacity: float = 0.88

const SPACING := 640.0
const SPAN_MARGIN := 320.0

var _clouds: Array[Node2D] = []
var _last_camera: Vector2 = Vector2.INF


func _ready() -> void:
	layer = 9
	var radii := [Vector2(110, 62), Vector2(130, 90), Vector2(120, 70), Vector2(90, 48)]
	var offsets := [Vector2(-150, 20), Vector2(-20, -15), Vector2(110, 5), Vector2(210, 30)]
	for index in count:
		var cloud := Node2D.new()
		cloud.name = "FrontCloud%d" % index
		for puff in offsets.size():
			var polygon := Polygon2D.new()
			var points := PackedVector2Array()
			for step in 20:
				var angle := TAU * float(step) / 20.0
				points.append(Vector2(cos(angle) * radii[puff].x, sin(angle) * radii[puff].y) + offsets[puff])
			polygon.polygon = points
			polygon.color = Color(0.95, 0.97, 1.0)
			cloud.add_child(polygon)
		# CanvasGroup evita que los círculos solapados se vean como manchas.
		var group := CanvasGroup.new()
		group.self_modulate.a = opacity
		group.add_child(cloud)
		add_child(group)
		cloud.position = Vector2(900.0 + SPACING * float(index), 170.0 + float((index * 173) % 330))
		cloud.scale = Vector2.ONE * (0.8 + 0.2 * float(index % 3))
		_clouds.append(cloud)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	var moved := Vector2.ZERO
	if camera != null:
		var center := camera.get_screen_center_position()
		if _last_camera != Vector2.INF:
			moved = center - _last_camera
		_last_camera = center
	var size := get_viewport().get_visible_rect().size
	var span := maxf(size.x + SPAN_MARGIN * 2.0, SPACING * float(count))
	for cloud in _clouds:
		cloud.position.x = wrapf(cloud.position.x - speed * delta - moved.x, -SPAN_MARGIN, -SPAN_MARGIN + span)
		cloud.position.y = wrapf(cloud.position.y - moved.y, -150.0, size.y + 150.0)
