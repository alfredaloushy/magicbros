extends Node2D

const CYCLE_SECONDS := 1.1
var elapsed := 0.0
var running := true
var speed := 1.0
var study: Node2D
var launch: Node2D
var flight: Node2D
var scrubber: HSlider
var phase: Label

func _ready() -> void:
	study = preload("res://fireball_launch.tscn").instantiate()
	study.position = Vector2(120, 115)
	study.scale = Vector2.ONE * 4.0
	study.animate = false
	add_child(study)
	launch = preload("res://fireball_launch.tscn").instantiate()
	launch.position = Vector2(283, 147)
	launch.animate = false
	add_child(launch)
	flight = preload("res://fireball.tscn").instantiate()
	flight.animate = false
	flight.scale = Vector2.ONE * flight.WORLD_SCALE
	add_child(flight)
	caption("FIREBALL / CAST + RELEASE", Vector2(20, 10), 13)
	caption("AIR / GATHER / RELEASE (4x)", Vector2(40, 53))
	caption("GAME SCALE / IMMEDIATE SHOT", Vector2(244, 53))
	phase = caption("", Vector2(20, 217))
	scrubber = HSlider.new()
	scrubber.position = Vector2(20, 235)
	scrubber.size = Vector2(440, 10)
	scrubber.max_value = 0.48
	scrubber.step = 0.002
	scrubber.value_changed.connect(_scrub)
	add_child(scrubber)
	caption("SPACE pause | R replay | 1 slow | 2 normal | drag to inspect", Vector2(20, 254))

func caption(text: String, at: Vector2, font_size: int = 8) -> Label:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", font_size)
	label.modulate = Color("fff0ce")
	add_child(label)
	return label

func _process(delta: float) -> void:
	if running:
		elapsed = fposmod(elapsed + delta * speed, CYCLE_SECONDS)
	study.progress = elapsed / study.DURATION
	launch.progress = study.progress
	# Match the game's center spawn and 650 units/s; the hand is 23 units out.
	flight.position = Vector2(260.0 + elapsed * 650.0, 147)
	flight.visible = elapsed > 0.035 and flight.position.x < 455.0
	flight.elapsed = elapsed
	flight.queue_redraw()
	scrubber.set_value_no_signal(minf(elapsed, 0.48))
	phase.text = "%s / %.3fs / %.2fx" % ["GATHER" if elapsed < 0.075 else "RELEASE" if elapsed < study.DURATION else "FLIGHT" if elapsed < 0.3 else "REPLAY", elapsed, speed]

func _scrub(value: float) -> void:
	running = false
	elapsed = value

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_SPACE: running = not running
		KEY_R:
			elapsed = 0.0
			running = true
		KEY_1: speed = 0.25
		KEY_2: speed = 1.0

func _draw() -> void:
	for x in range(20, 461, 10):
		for y in range(52, 211, 10):
			draw_rect(Rect2(x, y, 1, 1), Color("202a3b"))
	draw_line(Vector2(226, 52), Vector2(226, 210), Color("2b3548"))
	draw_rect(Rect2(244, 137, 32, 37), Color("ada1ff"))
	draw_rect(Rect2(248, 120, 24, 18), Color("f0c9a8"))
	draw_rect(Rect2(242, 128, 36, 4), Color("ada1ff"))
	draw_rect(Rect2(280, 144, 7, 7), Color("f0c9a8"))
