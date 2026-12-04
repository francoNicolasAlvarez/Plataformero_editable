extends Control
## Despedida del nivel 51 (2026-12-04): sobre negro, el mensaje de gracias con
## marco de bombillas, fuegos artificiales, globos, carpas, payasos, confeti y
## la firma del autor.

const MAIN_MENU_PATH := "res://scenes/ui/main_menu.tscn"
const MESSAGE := "Muchas gracias por llegar hasta aquí\ny haberle dado una oportunidad a mi juego.\n¡Espero que te haya gustado! :D"
const SIGNATURE := "Franco Nicolas Alvarez San Emeterio"
const FRAME := Rect2(146.0, 170.0, 860.0, 300.0)

var _time: float = 0.0


func _ready() -> void:
	Sfx.stop_music(0.4)
	_label("Header", "★  ¡LO LOGRASTE!  ★", 40, Color("#ffd23f"), Rect2(0.0, 100.0, 1152.0, 56.0))
	_label("Message", MESSAGE, 31, Color("#fff6e0"), Rect2(FRAME.position.x, 205.0, FRAME.size.x, 150.0))
	_label("Signature", SIGNATURE, 27, Color("#43d9c5"), Rect2(FRAME.position.x, 385.0, FRAME.size.x, 44.0))
	var back := Button.new()
	back.name = "MenuButton"
	back.text = "VOLVER AL MENÚ"
	back.position = Vector2(446.0, 560.0)
	back.size = Vector2(260.0, 46.0)
	MenuStyle.style_button(back)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(MAIN_MENU_PATH))
	add_child(back)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 1.6)
	back.grab_focus.call_deferred()


func _label(node_name: String, text: String, size: int, color: Color, rect: Rect2) -> void:
	var label := Label.new()
	label.name = node_name
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("#3a0f52"))
	label.add_theme_constant_override("outline_size", 8)
	add_child(label)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(1152.0, 648.0)), Color.BLACK)
	for index in 7:
		var clock := _time / 1.8 + index * 0.31
		var round_number := int(floor(clock))
		var center := Vector2(fposmod(index * 191.0 + round_number * 137.0, 1100.0) + 26.0, 50.0 + fposmod(index * 83.0 + round_number * 59.0, 130.0))
		CircusArt.firework(self, center, 60.0, fposmod(clock, 1.0), CircusArt.color(index + round_number))
	# Confeti.
	for index in 110:
		var point := Vector2(fposmod(index * 113.0 + sin(_time + index) * 18.0, 1152.0), fposmod(_time * (30.0 + index % 7 * 9.0) + index * 61.0, 660.0) - 8.0)
		draw_set_transform(point, _time * 2.0 + index, Vector2.ONE)
		draw_rect(Rect2(-4.0, -2.0, 8.0, 4.0), CircusArt.color(index))
	draw_set_transform(Vector2.ZERO)
	CircusArt.tent(self, Vector2(100.0, 640.0), 170.0, Color("#c92f4d"), Color("#f4e9d0"))
	CircusArt.tent(self, Vector2(1052.0, 640.0), 170.0, Color("#3b5fd0"), Color("#f4e9d0"))
	CircusArt.clown(self, Vector2(262.0, 636.0), 120.0, Color("#43a95c"), Color("#ff8a3d"), _time * 4.0)
	CircusArt.clown(self, Vector2(890.0, 636.0), 120.0, Color("#a557c9"), Color("#ff4d6d"), _time * 4.0 + 2.0)
	for index in 6:
		var left := index < 3
		var x := (36.0 if left else 1040.0) + (index % 3) * 40.0
		var y := 250.0 + (index % 3) * 55.0 + sin(_time * 1.4 + index) * 10.0
		CircusArt.balloon(self, Vector2(x, y), 20.0, CircusArt.color(index))
	# Marco del mensaje con bombillas.
	draw_rect(FRAME, Color("#1c0b33", 0.94))
	draw_rect(FRAME, Color("#ffd23f"), false, 5.0)
	draw_rect(FRAME.grow(-12.0), Color("#d56cf0"), false, 2.0)
	var bulbs: Array[Vector2] = []
	for step in 22:
		var x := FRAME.position.x + FRAME.size.x * step / 21.0
		bulbs.append(Vector2(x, FRAME.position.y))
		bulbs.append(Vector2(x, FRAME.end.y))
	for step in range(1, 7):
		var y := FRAME.position.y + FRAME.size.y * step / 7.0
		bulbs.append(Vector2(FRAME.position.x, y))
		bulbs.append(Vector2(FRAME.end.x, y))
	for index in bulbs.size():
		var lit := (index + int(_time * 4.0)) % 3 != 0
		draw_circle(bulbs[index], 7.0, Color("#fff3a8") if lit else Color("#8a6a1e"))
	CircusArt.bunting(self, Vector2(0.0, 8.0), Vector2(576.0, 8.0), 40.0, 16)
	CircusArt.bunting(self, Vector2(576.0, 8.0), Vector2(1152.0, 8.0), 40.0, 16)
	# Subrayado de la firma.
	draw_line(Vector2(360.0, 436.0), Vector2(792.0, 436.0), Color("#ff4d6d"), 3.0)
