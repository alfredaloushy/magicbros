@tool
extends Node2D
## Short cosmetic flame licks and shed sparks; this is not a burning status.

const FRAME_COUNT := 20
const DURATION := 0.65
@export_range(0.0, 1.0, 0.01) var progress: float = 0.0:
	set(value):
		progress = clampf(value, 0.0, 1.0)
		queue_redraw()
@export var animate: bool = true
var elapsed: float = 0.0

func _process(delta: float) -> void:
	if animate:
		elapsed = fposmod(elapsed + delta, 1.4)
		progress = minf(elapsed / DURATION, 1.0)

func _draw() -> void:
	var p := roundf(progress * (FRAME_COUNT - 1)) / float(FRAME_COUNT - 1)
	if p >= 1.0:
		return
	var random := RandomNumberGenerator.new()
	# Glowing flecks cling to clothing in actor-local coordinates as it moves.
	for i in 8:
		random.seed = 2311 + i * 104729
		var lifetime := random.randf_range(0.65, 0.98)
		if p >= lifetime:
			continue
		var point := Vector2(random.randf_range(-12.0, 12.0), random.randf_range(-7.0, 21.0)).floor()
		var heat := p / lifetime + sin(p * random.randf_range(8.0, 16.0) + random.randf_range(0.0, TAU)) * 0.06
		var color := Color("ffd65a") if heat < 0.15 else Color("ff982e") if heat < 0.48 else Color("ed4c24") if heat < 0.75 else Color("9e2928")
		draw_rect(Rect2(point, Vector2.ONE), color)
		if heat < 0.25 and random.randf() < 0.35:
			draw_rect(Rect2(point + Vector2.DOWN, Vector2.ONE), Color("ff982e"))
	# Small uneven licks at the silhouette, thinning quickly after the hit flash.
	for i in 9:
		random.seed = 7127 + i * 104729
		var limit := random.randf_range(0.40, 0.70)
		if p > limit:
			continue
		var side := -1.0 if random.randf() < 0.5 else 1.0
		var anchor := Vector2(side * random.randf_range(12.0, 17.0), random.randf_range(-18.0, 22.0))
		var height := random.randf_range(5.0, 10.0) * (1.0 - p / limit)
		var curl := sin(p * random.randf_range(8.0, 14.0) + random.randf_range(0.0, TAU)) * 1.5
		for y in range(-int(ceil(height)), 1):
			var t := -float(y) / maxf(height, 1.0)
			var width := (1.0 - t) * 2.2
			for x in range(-3, 4):
				if absf(float(x) - curl * t * t) > width:
					continue
				var color := Color("ffd65a") if p < 0.15 and t < 0.4 else Color("ff982e") if p < 0.35 else Color("ed4c24")
				draw_rect(Rect2((anchor + Vector2(x, y)).floor(), Vector2.ONE), color)
	# Independent fragments rise off different parts of the body and cool away.
	for i in 18:
		random.seed = 4231 + i * 130363
		var birth := random.randf_range(0.0, 0.25)
		var lifetime := minf(random.randf_range(0.42, 0.75), 0.98 - birth)
		var age := (p - birth) / lifetime
		if age < 0.0 or age >= 1.0:
			continue
		var point := Vector2(random.randf_range(-19.0, 19.0), random.randf_range(-26.0, 20.0))
		point.x += age * random.randf_range(-6.0, 6.0) + sin(age * random.randf_range(2.0, 5.0)) * random.randf_range(-2.0, 2.0)
		point.y -= age * random.randf_range(5.0, 15.0)
		var heat := age + random.randf_range(-0.08, 0.08)
		var color := Color("ffd65a") if heat < 0.15 else Color("ff982e") if heat < 0.45 else Color("ed4c24") if heat < 0.70 else Color("9e2928")
		draw_rect(Rect2(point.floor(), Vector2.ONE), color)
