class_name ChannelReveal
extends Node2D
## Efecto de interruptor sobre otros nodos (2026-12-01, mundo 6). Cuando todos
## los botones/palancas de su `channel` están activos, los nodos de `targets`
## (rutas relativas a este nodo) APARECEN (resorte, grupo de plataformas, zona
## de gravedad...) o, con `disappear`, DESAPARECEN. Mientras están ocultos no
## se ven, no colisionan y no se procesan. El estado se conserva al morir (los
## interruptores tampoco se reinician). Regla de uso: un BOTÓN para un cambio
## inmediato y varias PALANCAS para cambios mayores.
## Muestra "PALABRA n/total" sobre el nodo mientras falta algo.

signal revealed

@export var channel: String = "A"
@export var targets: Array[NodePath] = []
@export var disappear: bool = false
@export var counter_word: String = "BOTÓN"

var is_revealed: bool = false

var _label: Label
var _fade: float = 1.0


func _ready() -> void:
	add_to_group("channel_reveals")
	_label = Label.new()
	_label.name = "Counter"
	_label.position = Vector2(-90.0, -44.0)
	_label.size = Vector2(180.0, 22.0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 14)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 5)
	add_child(_label)
	set_process(false)
	_bind.call_deferred()


func _bind() -> void:
	for lever in get_tree().get_nodes_in_group("levers"):
		if lever is LeverSwitch and (lever as LeverSwitch).channel == channel and not (lever as LeverSwitch).activated.is_connected(_on_activated):
			(lever as LeverSwitch).activated.connect(_on_activated)
	# Estado inicial: lo que debe aparecer empieza oculto.
	_apply(disappear)
	_refresh()


func nodes() -> Array[Node]:
	var result: Array[Node] = []
	for path in targets:
		var node := get_node_or_null(path)
		if node != null:
			result.append(node)
	return result


func counts() -> Vector2i:
	var total := 0
	var active := 0
	for lever in get_tree().get_nodes_in_group("levers"):
		if lever is LeverSwitch and (lever as LeverSwitch).channel == channel:
			total += 1
			if (lever as LeverSwitch).is_on:
				active += 1
	return Vector2i(active, total)


func _on_activated(_lever: LeverSwitch) -> void:
	_refresh()


func _refresh() -> void:
	if is_revealed:
		return
	var c := counts()
	_label.text = "%s %d/%d" % [counter_word, c.x, c.y]
	if c.y > 0 and c.x >= c.y:
		reveal()


func reveal() -> void:
	if is_revealed:
		return
	is_revealed = true
	_apply(not disappear)
	_label.text = ""
	_label.visible = false
	Sfx.play("portal", -10.0)
	_fade = 0.0
	set_process(true)
	revealed.emit()


## Enciende o apaga todos los objetivos.
func _apply(active: bool) -> void:
	for node in nodes():
		_set_active(node, active)


func _set_active(node: Node, active: bool) -> void:
	node.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	if node is CanvasItem:
		(node as CanvasItem).visible = active
	# Los objetos sujetables se reponen al morir: que no se vean si siguen ocultos.
	if active:
		if node.has_meta("channel_hidden"):
			node.remove_meta("channel_hidden")
	else:
		node.set_meta("channel_hidden", true)


## Fundido de entrada de lo que aparece.
func _process(delta: float) -> void:
	_fade = minf(1.0, _fade + delta * 2.0)
	for node in nodes():
		if node is CanvasItem and not disappear:
			(node as CanvasItem).modulate.a = _fade
	if _fade >= 1.0:
		set_process(false)
