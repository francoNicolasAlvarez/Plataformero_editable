class_name LevelInfoPopup
extends Control
## Ventana emergente "Info de nivel" (2026-12-03): fondo atenuado y tarjeta que
## aparece con un rebote corto. Cabecera con el color de la zona y una fila por
## característica (icono, nombre y explicación).

signal closed

const POP_TIME := 0.22

var _dim: ColorRect
var _card: PanelContainer
var _header: PanelContainer
var _title: Label
var _subtitle: Label
var _list: VBoxContainer
var _close: Button


func _init() -> void:
	name = "LevelInfoPopup"
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim = ColorRect.new()
	_dim.color = Color(0.0, 0.03, 0.08, 0.7)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_card = PanelContainer.new()
	_card.name = "Card"
	_card.custom_minimum_size = Vector2(640.0, 0.0)
	_card.add_theme_stylebox_override("panel", MenuStyle.panel_box())
	center.add_child(_card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_card.add_child(box)
	_header = PanelContainer.new()
	box.add_child(_header)
	var titles := VBoxContainer.new()
	_header.add_child(titles)
	_title = _label(24, MenuStyle.INK)
	_title.name = "Title"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titles.add_child(_title)
	_subtitle = _label(13, MenuStyle.INK)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titles.add_child(_subtitle)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(620.0, 340.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.name = "Features"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)
	_close = Button.new()
	_close.name = "CloseButton"
	_close.text = "CERRAR"
	_close.custom_minimum_size = Vector2(0.0, 40.0)
	MenuStyle.style_button(_close, MenuStyle.Variant.SECONDARY)
	_close.pressed.connect(close)
	box.add_child(_close)


func open(number: int) -> void:
	var config := LevelRegistry.get_level(number)
	var world := LevelRegistry.get_world_for_level(number)
	if config == null:
		return
	var header := StyleBoxFlat.new()
	header.bg_color = world.accent.lightened(0.25)
	header.set_corner_radius_all(10)
	header.content_margin_top = 6.0
	header.content_margin_bottom = 6.0
	_header.add_theme_stylebox_override("panel", header)
	_title.text = "NIVEL %s · %s" % [config.code(), config.display_name]
	_subtitle.text = "ZONA %d · %s" % [world.number, world.display_name]
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for feature in LevelGuide.features_for(number):
		_list.add_child(_row(feature))
	visible = true
	_dim.modulate.a = 0.0
	_card.modulate.a = 0.0
	_card.scale = Vector2(0.8, 0.8)
	_card.pivot_offset = _card.get_combined_minimum_size() * 0.5
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_dim, "modulate:a", 1.0, POP_TIME)
	tween.tween_property(_card, "modulate:a", 1.0, POP_TIME * 0.7)
	tween.tween_property(_card, "scale", Vector2.ONE, POP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if is_inside_tree():
		_close.grab_focus()


func feature_count() -> int:
	return _list.get_child_count()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _row(feature: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var icon := PanelContainer.new()
	icon.custom_minimum_size = Vector2(38.0, 38.0)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = feature["color"]
	style.set_corner_radius_all(19 if feature["category"] == "ENEMIGO" else 6)
	icon.add_theme_stylebox_override("panel", style)
	var letter := _label(17, MenuStyle.INK)
	letter.text = {"REGLA": "!", "MECÁNICA": "»", "PUZLE": "?", "PELIGRO": "▲", "ENEMIGO": "☻"}[feature["category"]]
	letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.add_child(letter)
	row.add_child(icon)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 0)
	row.add_child(texts)
	var title := _label(15, MenuStyle.ACCENT)
	title.text = "%s  ·  %s" % [feature["title"], String(feature["category"]).to_lower()]
	texts.add_child(title)
	var body := _label(13, MenuStyle.CREAM)
	body.text = feature["text"]
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(540.0, 0.0)
	texts.add_child(body)
	return row


func _label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
