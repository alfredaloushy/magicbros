@tool
extends Node2D
## Quiet, hand-local preparation while aiming. No gameplay charge or windup.
const FRAME_COUNT := 96
const DURATION := 4.0
const LOOP := true
@export_range(0.0, 1.0, 0.01) var progress := 0.0:
	set(value):
		progress = value
		queue_redraw()
@export var animate := true
var elapsed := 0.0

func _process(delta: float) -> void:
	if animate:
		elapsed += delta
		progress = fposmod(elapsed, DURATION) / DURATION

func _draw() -> void:
	var time := floorf(fposmod(progress, 1.0) * FRAME_COUNT) * DURATION / FRAME_COUNT
	var random := RandomNumberGenerator.new()
	# Independent arrivals on a periodic ring preserve live particles at the seam.
	for emitter in 7:
		var births := 3 + emitter % 3
		var period := DURATION / births
		for birth in births:
			random.seed = 37217 + emitter * 104729 + birth * 130363
			var start_time := birth * period + random.randf_range(0.0, period * 0.8)
			var lifetime := period * random.randf_range(0.61, 0.91)
			var age := fposmod(time - start_time, DURATION) / lifetime
			if age >= 1.0:
				continue
			var start := Vector2(random.randf_range(-23.0, 23.0), random.randf_range(-17.0, 17.0))
			if start.length() < 11.0:
				start += start.normalized() * 10.0
			var tangent := Vector2(-start.y, start.x).normalized()
			var curl := random.randf_range(-5.0, 5.0)
			var phase := random.randf_range(0.0, TAU)
			var eddy := Vector2(sin(age * 6.5 + phase) - sin(phase), cos(age * 4.0 + phase) - cos(phase))
			var point := start * (1.0 - pow(age, random.randf_range(1.65, 2.25)))
			point += tangent * sin(age * PI) * curl + eddy * sin(age * PI) * 1.2
			var heat := age + sin(age * 11.0 + phase) * 0.07
			var color := Color("9e2928") if heat < 0.10 else Color("ed4c24") if heat < 0.24 else Color("ff982e") if heat < 0.58 else Color("ffd65a") if heat < 0.90 else Color("fff2bd")
			draw_rect(Rect2(point.floor(), Vector2.ONE), color)
			if random.randf() < 0.27 and age < 0.72:
				draw_rect(Rect2((point + start.normalized() * 1.6).floor(), Vector2.ONE), Color("ed4c24"))
	# A small irregular pilot core receives the motes without hiding the hand.
	var pulse := sin(time * TAU * 3.0 / DURATION) * 0.55 + sin(time * TAU * 7.0 / DURATION + 1.3) * 0.3
	var core := Vector2(0, -1 if pulse > 0.48 else 0)
	draw_rect(Rect2(core, Vector2.ONE), Color("fff2bd"))
	draw_rect(Rect2(core + Vector2.LEFT, Vector2.ONE), Color("ffd65a"))
	if pulse > -0.3:
		draw_rect(Rect2(core + Vector2.DOWN, Vector2.ONE), Color("ff982e"))
