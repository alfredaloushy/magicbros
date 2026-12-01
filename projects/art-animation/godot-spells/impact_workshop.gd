extends Node2D

const FLIGHT_SECONDS := 0.65
const CYCLE_SECONDS := 2.2
var elapsed: float = 0.0
var running := true
var speed: float = 1.0
@onready var flight: Node2D = $Flight
@onready var impact: Node2D = $Impact
@onready var hit: Node2D = $HitFeedback
var target: Node2D
var phase_label: Label
var scrubber: HSlider

func _ready() -> void:
	flight.animate = false
	flight.scale = Vector2.ONE * preload("res://fireball.gd").WORLD_SCALE
	impact.animate = false
	impact.scale = Vector2.ONE * 82.0 / impact.radius
	hit.animate = false
	target = Node2D.new()
	target.position = Vector2(303, 130)
	target.draw.connect(_draw_target)
	add_child(target)
	move_child(hit, get_child_count() - 1)
	caption("FIREBALL / IMPACT BASELINE 01", Vector2(20, 10), 13, Color("fff0ce"))
	caption("FLASH / BURST / RESIDUE + PLAYER HIT", Vector2(20, 32))
	phase_label = caption("", Vector2(20, 218))
	scrubber = HSlider.new()
	scrubber.position = Vector2(20, 234)
	scrubber.size = Vector2(440, 10)
	scrubber.min_value = 0.0
	scrubber.max_value = 1.0
	scrubber.step = 1.0 / float(preload("res://fireball_impact.gd").FRAME_COUNT - 1)
	scrubber.value_changed.connect(_scrub)
	add_child(scrubber)
	caption("SPACE pause | R replay | 1 slow | 2 normal | drag to inspect", Vector2(20, 254))

func caption(text: String, at: Vector2, size: int = 8, color: Color = Color("a5aaba")) -> Label:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", size)
	label.modulate = color
	add_child(label)
	return label

func _process(delta: float) -> void:
	if running:
		elapsed = fposmod(elapsed + delta * speed, CYCLE_SECONDS)
	var impact_time := elapsed - FLIGHT_SECONDS
	flight.visible = impact_time < 0.0
	flight.position = Vector2(90.0 + minf(elapsed / FLIGHT_SECONDS, 1.0) * 190.0, 130.0)
	flight.elapsed = elapsed
	impact.progress = clampf(impact_time / impact.DURATION, 0.0, 1.0)
	impact.visible = impact_time >= 0.0
	hit.progress = clampf(impact_time / hit.DURATION, 0.0, 1.0)
	hit.visible = impact_time >= 0.0
	# Move after contact to demonstrate the body-attached flecks separately from
	# the world-space residue at the fixed impact position.
	target.position = Vector2(303.0 + 42.0 * (1.0 - exp(-maxf(impact_time, 0.0) * 4.0)), 130.0)
	hit.position = target.position
	target.queue_redraw()
	scrubber.set_value_no_signal(impact.progress)
	var phase := "FLIGHT" if impact_time < 0.0 else "FLASH" if impact_time < 0.05 else "FLAME BURST" if impact_time < impact.BURST_SECONDS else "RESIDUE EMBERS" if impact.progress < 1.0 else "REPLAY"
	phase_label.text = "%s  /  %.2fx playback" % [phase, speed]

func _scrub(value: float) -> void:
	running = false
	elapsed = FLIGHT_SECONDS + value * preload("res://fireball_impact.gd").DURATION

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
	draw_line(Vector2(20, 212), Vector2(460, 212), Color("2b3548"))

func _draw_target() -> void:
	var since_hit := elapsed - FLIGHT_SECONDS
	var color := Color("ffb45e") if since_hit >= 0.0 and since_hit < 0.14 else Color("ada1ff")
	target.draw_rect(Rect2(-16, -10, 32, 37), color)
	target.draw_rect(Rect2(-12, -27, 24, 18), Color("f0c9a8"))
	target.draw_rect(Rect2(-18, -19, 36, 4), color)
	target.draw_rect(Rect2(-3, 11, 6, 4), Color("ffb45e"))
	target.draw_rect(Rect2(-9, -12, 4, 4), Color("242032"))
