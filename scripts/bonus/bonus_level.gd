class_name BonusLevel
extends Node2D
## Nivel 51, bonus por terminar el juego (2026-12-04). Es 50 veces más largo que
## uno normal, sin curas ni controles y con una sola vida: al caer se muestra el
## porcentaje recorrido. El mapa sale de `BonusPlan` y se construye por tramos
## alrededor del jugador (lo que queda lejos se libera). No guarda marcas ni
## toca el progreso de los 40 niveles.

const MAIN_MENU_PATH := "res://scenes/ui/main_menu.tscn"
const ENDING_PATH := "res://scenes/ui/bonus_ending.tscn"
const LEVEL_NUMBER := 51
const AHEAD := 2800.0
const BEHIND := 2800.0
const START := Vector2(120.0, 600.0)

@onready var player: Player = $Player
@onready var portal: ExitPortal = $ExitPortal
@onready var camera: HorizontalCamera = $Camera

var segments: Array[Dictionary] = []
## Índice de sección -> nodo construido.
var built: Dictionary = {}
var best_x: float = START.x
var elapsed: float = 0.0
var _over: bool = false
var _sentry: Node2D
var _sentry_kind: String = ""
var _percent_label: Label
var _death_layer: CanvasLayer


func _ready() -> void:
	SaveGame.ensure_loaded()
	GameSettings.ensure_loaded()
	GameSettings.apply_brightness($Brightness)
	GameSettings.apply_audio()
	segments = BonusPlan.build()
	set_meta("start_point", START)
	var backdrop := CircusBackdrop.new()
	backdrop.name = "CircusBackdrop"
	add_child(backdrop)
	player.global_position = START
	portal.position = Vector2(BonusPlan.LENGTH - 160.0, 592.0)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(BonusPlan.LENGTH)
	camera.limit_bottom = 720
	camera.snap_to_target()
	_add_wall("LeftWall", -20.0)
	_add_wall("RightWall", BonusPlan.LENGTH + 20.0)
	player.health.health_changed.connect(_on_health_changed)
	player.health.damaged.connect(_on_damaged)
	player.health.died.connect(_on_player_died)
	portal.reached.connect(_on_portal_reached)
	_setup_hud()
	ScreenFx.add_vignette(self)
	_stream()
	Sfx.start_music(LEVEL_NUMBER)


func _setup_hud() -> void:
	HudLayout.apply($HUD, "NIVEL 51 · LA GRAN FIESTA", HudTheme.Style.CRYSTAL)
	$HUD/LivesLabel.text = "VIDA ÚNICA"
	$HUD/PortalHint.text = "Sin curas ni controles: llega tan lejos como puedas"
	$HUD/MedalLabel.text = "BONUS"
	for name_ in ["Completed", "GameOver", "DamageFlash"]:
		($HUD.get_node(name_) as CanvasItem).visible = false
	var bar := $HUD/LevelProgress as ProgressBar
	bar.max_value = 100.0
	bar.step = 0.01
	bar.show_percentage = false
	_percent_label = $HUD/LevelProgress/ProgressLabel
	_on_health_changed(player.health.current_health, player.health.max_health)
	_update_hud()


func _add_wall(wall_name: String, x: float) -> void:
	var body := StaticBody2D.new()
	body.name = wall_name
	body.position = Vector2(x, 0.0)
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(40.0, 2400.0)
	shape.shape = rectangle
	body.add_child(shape)
	add_child(body)


func _process(delta: float) -> void:
	if _over:
		return
	elapsed += delta
	best_x = maxf(best_x, player.global_position.x)
	_stream()
	_update_sentry()
	_update_hud()
	if player.global_position.y > 860.0:
		player.health.take_damage(9999)


## Porcentaje (0-100) del mapa alcanzado.
func progress_percent() -> float:
	return clampf((best_x - START.x) / (portal.position.x - START.x) * 100.0, 0.0, 100.0)


static func format_percent(value: float) -> String:
	return ("%.2f %%" % value).replace(".", ",")


func _update_hud() -> void:
	var value := progress_percent()
	($HUD/LevelProgress as ProgressBar).value = value
	_percent_label.text = format_percent(value)
	$HUD/TimerLabel.text = SaveGame.format_time(elapsed)


func segment_index_at(x: float) -> int:
	for index in segments.size():
		if x < float(segments[index]["x0"]) + float(segments[index]["width"]):
			return index
	return segments.size() - 1


## Construye lo que está cerca del jugador y libera lo lejano.
func _stream() -> void:
	var from := player.global_position.x - BEHIND
	var to := player.global_position.x + AHEAD
	if not built.has("start"):
		built["start"] = _flat("StartPad", 0.0, BonusPlan.START_PAD)
	var last: Dictionary = segments.back()
	var end_x := float(last["x0"]) + float(last["width"])
	if to >= end_x and not built.has("end"):
		built["end"] = _flat("EndPad", end_x, BonusPlan.LENGTH)
	var first := segment_index_at(from)
	var final := segment_index_at(to)
	for index in range(first, final + 1):
		if not built.has(index) and float(segments[index]["x0"]) <= to:
			built[index] = BonusBuilder.build(self, segments[index], index)
	for key in built.keys():
		if key is int and (key < first - 1 or key > final + 1):
			_free_segment(built[key])
			built.erase(key)


func _flat(node_name: String, from: float, to: float) -> Node2D:
	var world := Node2D.new()
	world.name = node_name
	add_child(world)
	LevelKit.ground(world, from, to, Color("#7a2f6b"), 200.0)
	return world


func _free_segment(node: Node2D) -> void:
	# El resorte que el jugador lleva encima no se pierde con su tramo.
	var item: Node = player.held_item
	if item != null and node.is_ancestor_of(item):
		item.reparent(self)
	node.queue_free()


## Los centinelas siguen a la pantalla: hay como mucho uno, según la porción.
func _update_sentry() -> void:
	var segment := segments[segment_index_at(player.global_position.x)]
	var kind: String = segment["ambient"]
	if kind == _sentry_kind:
		return
	_sentry_kind = kind
	if _sentry != null:
		_sentry.queue_free()
		_sentry = null
	if kind == "sky_sentry":
		_sentry = (load("res://scenes/enemies/sky_sentry.tscn") as PackedScene).instantiate()
		_sentry.name = "SkySentry"
	elif kind == "vacuum_sentry":
		_sentry = VacuumSentry.new()
		_sentry.name = "VacuumSentry"
	if _sentry != null:
		add_child(_sentry)


func _on_health_changed(current: int, maximum: int) -> void:
	var hits := clampi(ceili(float(current) / float(maximum) * 3.0), 0, 3)
	$HUD/HealthIcons.text = "♥".repeat(hits) + "♡".repeat(3 - hits)


func _on_damaged(_amount: int, _source: Node) -> void:
	camera.shake(9.0, 0.25)


func is_run_over() -> bool:
	return _over


func _freeze() -> void:
	_over = true
	for key in built:
		(built[key] as Node).process_mode = Node.PROCESS_MODE_DISABLED
	if _sentry != null:
		_sentry.process_mode = Node.PROCESS_MODE_DISABLED


func _on_player_died() -> void:
	if _over:
		return
	best_x = maxf(best_x, player.global_position.x)
	_freeze()
	_update_hud()
	Sfx.stop_music(0.4)
	_show_death_screen()


func _show_death_screen() -> void:
	_death_layer = CanvasLayer.new()
	_death_layer.name = "DeathScreen"
	_death_layer.layer = 20
	add_child(_death_layer)
	var shade := ColorRect.new()
	shade.color = Color(0.06, 0.01, 0.12, 0.86)
	_death_layer.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.name = "Box"
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	_death_layer.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_add_label(box, "Title", "¡SE ACABÓ LA FIESTA!", 40, Color("#ffd23f"))
	_add_label(box, "Caption", "Llegaste hasta el", 20, Color("#fff6e0"))
	_add_label(box, "Percent", format_percent(progress_percent()), 84, Color("#43d9c5"))
	_add_label(box, "Time", "del mapa en %s" % SaveGame.format_time_precise(elapsed), 18, Color("#fff6e0"))
	var retry := _add_button(box, "RetryButton", "VOLVER A INTENTARLO", func() -> void: get_tree().reload_current_scene())
	_add_button(box, "MenuButton", "MENÚ PRINCIPAL", func() -> void: get_tree().change_scene_to_file(MAIN_MENU_PATH))
	retry.grab_focus.call_deferred()


func _add_label(parent: Control, node_name: String, text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8)
	parent.add_child(label)
	return label


func _add_button(parent: Control, node_name: String, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size = Vector2(300.0, 46.0)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	MenuStyle.style_button(button)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _on_portal_reached() -> void:
	if _over:
		return
	_freeze()
	player.goal_reached = true
	Sfx.stop_music(0.6)
	var black := CanvasLayer.new()
	black.name = "FadeOut"
	black.layer = 30
	add_child(black)
	var rect := ColorRect.new()
	rect.color = Color.BLACK
	rect.modulate.a = 0.0
	black.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tween := create_tween()
	tween.tween_property(rect, "modulate:a", 1.0, 1.2)
	tween.tween_callback(func() -> void: get_tree().change_scene_to_file(ENDING_PATH))
