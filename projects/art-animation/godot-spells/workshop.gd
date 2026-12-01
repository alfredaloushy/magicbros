extends Node2D

var running := true
var speed: float = 1.0
var travel_time: float = 0.0
@onready var hero: Node2D = $Study
@onready var flight: Node2D = $Flight

func _ready() -> void:
	flight.scale = Vector2.ONE * preload("res://fireball.gd").WORLD_SCALE
	var title := Label.new()
	title.text = "FIREBALL / FLIGHT STUDY 01"
	title.position = Vector2(20, 12)
	title.add_theme_font_size_override("font_size", 13)
	title.modulate = Color("fff0ce")
	add_child(title)
	caption("ENLARGED 5x  /  12 FPS FLAME LOOP", Vector2(20, 36))
	caption("GAME SCALE  /  TRAVEL PREVIEW", Vector2(20, 179))
	caption("SPACE pause  |  R restart  |  1 slow  |  2 normal", Vector2(20, 250))

func caption(text: String, at: Vector2) -> void:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", 8)
	label.modulate = Color("a5aaba")
	add_child(label)

func _process(delta: float) -> void:
	var step := delta * speed if running else 0.0
	travel_time += step
	flight.position = Vector2(70.0 + fposmod(travel_time * 150.0, 340.0), 216.0)
	hero.animate = false
	flight.animate = false
	hero.elapsed += step
	flight.elapsed += step

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_SPACE: running = not running
		KEY_R:
			travel_time = 0.0
			hero.restart()
			flight.restart()
		KEY_1: speed = 0.25
		KEY_2: speed = 1.0

func _draw() -> void:
	for x in range(20, 461, 10):
		for y in range(56, 165, 10):
			draw_rect(Rect2(x, y, 1, 1), Color("202a3b"))
	draw_line(Vector2(20, 170), Vector2(460, 170), Color("2b3548"))
	draw_line(Vector2(20, 237), Vector2(460, 237), Color("2b3548"))
