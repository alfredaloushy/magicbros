@tool
extends Node2D
## Pressure-wave artwork for the accepted half-damage clash; no push.
const FRAME_COUNT := 20
const DURATION := 0.35
@export var radius: float = 64.0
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
	var reach := 5.0 + (radius - 5.0) * (1.0 - pow(1.0 - p, 2.0))
	var thickness := 0.7 + 2.2 * (1.0 - p)
	for y in range(-int(radius) - 3, int(radius) + 4):
		for x in range(-int(radius) - 3, int(radius) + 4):
			var point := Vector2(x + 0.5, y + 0.5)
			var angle := point.angle()
			var ripple := (sin(angle * 5.0 + p * 3.0) + sin(angle * 9.0 - 0.6)) * 0.45 * p
			var distance := absf(point.length() - reach - ripple)
			if distance > thickness:
				continue
			if p > 0.7 and sin(angle * 11.0 + 0.4) * 0.5 + 0.5 < (p - 0.7) * 2.0:
				continue
			var color := Color("fff2bd") if p < 0.40 and distance < thickness * 0.5 else Color("ffd65a") if p < 0.55 else Color("ff982e") if p < 0.76 else Color("9e2928")
			draw_rect(Rect2(Vector2(x, y), Vector2.ONE), color)
