extends Node2D

const CAST_TIME := 0.65
const CYCLE_SECONDS := 2.1
const GAME_SCALE := 0.55
var elapsed := 0.0
var running := true
var speed := 1.0
var study: Node2D
var burst: Node2D
var hit: Node2D
var caster: Node2D
var target: Node2D
var scrubber: HSlider
var phase: Label
var return_mode := false
var fireball: Node2D
var return_marker: Node2D

func _ready() -> void:
	study = preload("res://gust_burst.tscn").instantiate()
	study.position = Vector2(48, 132)
	study.scale = Vector2.ONE
	study.animate = false
	add_child(study)
	burst = preload("res://gust_burst.tscn").instantiate()
	burst.position = Vector2(270, 142)
	burst.scale = Vector2.ONE * 190.0 / burst.radius * GAME_SCALE
	burst.animate = false
	add_child(burst)
	caster = Node2D.new()
	caster.position = burst.position
	caster.scale = Vector2.ONE * GAME_SCALE
	caster.draw.connect(_draw_caster)
	add_child(caster)
	target = Node2D.new()
	target.scale = caster.scale
	target.draw.connect(_draw_target)
	add_child(target)
	hit = preload("res://gust_hit.tscn").instantiate()
	hit.animate = false
	hit.scale = caster.scale
	add_child(hit)
	fireball = preload("res://fireball.tscn").instantiate()
	fireball.animate = false
	fireball.scale = Vector2.ONE * fireball.WORLD_SCALE * GAME_SCALE
	add_child(fireball)
	return_marker = Node2D.new()
	return_marker.draw.connect(_draw_return_marker)
	add_child(return_marker)
	caption("GUST / WIND BASELINE 01", Vector2(20, 10), 13)
	caption("MYSTICAL MINT WIND / MOTES + LOOSE SWIRLS", Vector2(20, 31))
	caption("ISOLATED BURST", Vector2(28, 54))
	caption("CAST + FORCED LAUNCH (0.55x)", Vector2(240, 54))
	phase = caption("", Vector2(20, 219))
	scrubber = HSlider.new()
	scrubber.position = Vector2(20, 236)
	scrubber.size = Vector2(440, 10)
	scrubber.max_value = 0.65
	scrubber.step = 0.002
	scrubber.value_changed.connect(_scrub)
	add_child(scrubber)
	caption("SPACE pause | R replay | 1 slow | 2 normal | T target/return", Vector2(20, 254))

func caption(text: String, at: Vector2, font_size: int = 8) -> Label:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", font_size)
	label.modulate = Color("e6f5ed") if font_size > 8 else Color("a5b9ba")
	add_child(label)
	return label

func _process(delta: float) -> void:
	if running:
		elapsed = fposmod(elapsed + delta * speed, CYCLE_SECONDS)
	var age := elapsed - CAST_TIME
	study.visible = age >= 0.0
	burst.visible = study.visible
	study.progress = age / study.DURATION
	burst.progress = study.progress
	hit.visible = age >= 0.0 and not return_mode
	hit.progress = age / hit.DURATION
	# An illustrative trajectory for the existing 850 push / 500 lift.
	var travel := maxf(age, 0.0)
	target.position = Vector2(minf(343 + 850.0 * travel * GAME_SCALE, 450.0), 142 - maxf(0.0, (500.0 * travel - 900.0 * travel * travel) * GAME_SCALE))
	if return_mode:
		target.position = Vector2(447, 142)
	fireball.visible = return_mode and age > -0.30 and age < 0.30
	fireball.position = Vector2(343 + absf(age) * 650.0 * GAME_SCALE, 142)
	fireball.rotation = PI if age < 0.0 else 0.0
	fireball.elapsed = elapsed
	fireball.queue_redraw()
	return_marker.position = fireball.position
	return_marker.visible = fireball.visible and age >= 0.0
	return_marker.queue_redraw()
	hit.position = target.position
	target.queue_redraw()
	caster.queue_redraw()
	scrubber.set_value_no_signal(clampf(age, 0.0, scrubber.max_value))
	phase.text = "%s / %s / %.2fx" % ["RETURN" if return_mode else "TARGET", "AIM" if age < 0.0 else "INSTANT CAST" if age < 0.20 else "COAST / DISSIPATE" if age < burst.DURATION else "REPLAY", speed]

func _scrub(value: float) -> void:
	running = false
	elapsed = CAST_TIME + value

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
		KEY_T:
			return_mode = not return_mode
			elapsed = 0.0
			running = true

func _draw() -> void:
	for x in range(20, 461, 10):
		for y in range(55, 211, 10):
			draw_rect(Rect2(x, y, 1, 1), Color("202a3b"))
	draw_line(Vector2(226, 54), Vector2(226, 211), Color("2b3548"))

func wizard(node: Node2D, color: Color) -> void:
	node.draw_rect(Rect2(-16, -10, 32, 37), color)
	node.draw_rect(Rect2(-12, -27, 24, 18), Color("f0c9a8"))
	node.draw_rect(Rect2(-18, -19, 36, 4), color)
	node.draw_rect(Rect2(-3, 11, 6, 4), Color("63cbbd"))

func _draw_caster() -> void:
	wizard(caster, Color("ada1ff"))
	caster.draw_rect(Rect2(20, -3, 7, 7), Color("f0c9a8"))

func _draw_target() -> void:
	var age := elapsed - CAST_TIME
	wizard(target, Color("b2f4dd") if not return_mode and age >= 0.0 and age < 0.09 else Color("f0918b"))

func _draw_return_marker() -> void:
	return_marker.draw_arc(Vector2.ZERO, 10.0 * fireball.WORLD_SCALE * GAME_SCALE, 0.0, TAU, 40, Color("7ee8d8"), 1.0)
