@tool
extends Node2D
## Brief body-local wind during the existing forced launch, without extra stun.
const FRAME_COUNT := 16
const DURATION := 0.20
@export_range(0.0, 1.0, 0.01) var progress := 0.0:
	set(value):
		progress = clampf(value, 0.0, 1.0)
		queue_redraw()
@export var animate := true
var elapsed := 0.0

func _process(delta: float) -> void:
	if animate:
		elapsed = fposmod(elapsed + delta, 1.25)
		progress = minf(elapsed / DURATION, 1.0)

func _draw() -> void:
	var p := roundf(progress * (FRAME_COUNT - 1)) / float(FRAME_COUNT - 1)
	if p >= 1.0:
		return
	var random := RandomNumberGenerator.new()
	for i in 7:
		random.seed = 7451 + i * 104729
		var limit := random.randf_range(0.57, 0.96)
		if p >= limit:
			continue
		var age := p / limit
		var center := Vector2(random.randf_range(-3.0, 3.0), random.randf_range(-23.0, 23.0))
		var wide := random.randf_range(17.0, 24.0)
		var height := random.randf_range(2.0, 5.0)
		var phase := random.randf_range(-PI, PI) + age * 1.7
		for sample in 34:
			var t := float(sample) / 33.0
			var angle := phase + t * (2.2 - age * 1.3)
			var point := center + Vector2(cos(angle) * wide, sin(angle) * height)
			point.y -= age * random.randf_range(1.0, 5.0)
			var color := Color("eefdf4") if age < 0.15 and t > 0.6 else Color("b2f4dd") if age < 0.38 else Color("63cbbd") if age < 0.67 else Color("397f8d")
			draw_rect(Rect2(point.floor(), Vector2.ONE), color)
	for i in 10:
		random.seed = 6737 + i * 130363
		var age := p / random.randf_range(0.45, 0.96)
		if age >= 1.0:
			continue
		var point := Vector2(random.randf_range(-22.0, 20.0), random.randf_range(-23.0, 23.0))
		point += Vector2(age * random.randf_range(-7.0, 7.0), -age * 6.0)
		draw_rect(Rect2(point.floor(), Vector2.ONE), Color("b2f4dd") if age < 0.25 else Color("63cbbd") if age < 0.6 else Color("397f8d"))
