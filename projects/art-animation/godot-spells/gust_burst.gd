@tool
extends Node2D
## Newly drawn, flowing pixel-cloud ribbons in the original Gust palette.
const FRAME_COUNT := 48
const DURATION := 0.60
@export var radius := 96.0
@export var highlight := Color("eefdf4")
@export var cloud := Color("b2f4dd")
@export var teal := Color("63cbbd")
@export var shadow := Color("397f8d")
# Different sweeping paths rather than evenly spaced radial spokes.
const STREAMS := [
	[Vector2(2, -3), Vector2(26, -24), Vector2(59, -8), Vector2(76, -42), 0.0, 0.96, 2.9],
	[Vector2(3, 1), Vector2(27, 12), Vector2(58, -29), Vector2(90, -5), 0.035, 0.91, 3.4],
	[Vector2(2, 4), Vector2(21, 25), Vector2(52, -2), Vector2(80, 26), 0.08, 0.85, 2.7],
	[Vector2(5, 5), Vector2(27, 18), Vector2(38, 48), Vector2(67, 48), 0.015, 0.92, 2.0],
	[Vector2(5, -6), Vector2(22, -30), Vector2(39, -42), Vector2(58, -37), 0.11, 0.81, 1.7],
]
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

func puff(center: Vector2, wide: float, tall: float, angle: float, color: Color) -> void:
	# Rasterize filled, hard-edged clusters rather than translucent smoke.
	var extent := int(ceil(maxf(wide, tall))) + 1
	var cosine := cos(angle)
	var sine := sin(angle)
	for y in range(-extent, extent + 1):
		for x in range(-extent, extent + 1):
			var local_x := (x * cosine + y * sine) / maxf(wide, 0.6)
			var local_y := (-x * sine + y * cosine) / maxf(tall, 0.6)
			if local_x * local_x + local_y * local_y > 1.0:
				continue
			var point := center.floor() + Vector2(x, y)
			if point.x < 1.0 or point.length() > radius - 2.0:
				continue
			draw_rect(Rect2(point, Vector2.ONE), color)

func stream_point(path: Array, t: float) -> Vector2:
	return path[0].bezier_interpolate(path[1], path[2], path[3], t) * radius / 96.0

func _draw() -> void:
	var p := roundf(progress * (FRAME_COUNT - 1)) / float(FRAME_COUNT - 1)
	if p >= 1.0:
		return
	for i in STREAMS.size():
		var path: Array = STREAMS[i]
		var age: float = (p - path[4]) / path[5]
		if age < 0.0 or age >= 1.0:
			continue
		# Fast initial travel, then a smooth coast to zero end velocity.
		var flow := 1.0 - pow(1.0 - age, 3.8)
		var head := 0.12 + flow * 0.85
		var dissolve := smoothstep(0.18, 1.0, age)
		# The rear dissolves early, leaving a short drifting wisp at the front.
		var span := (0.14 + sin(age * PI) * 0.48) * (1.0 - smoothstep(0.10, 0.82, age) * 0.72)
		var tail := maxf(0.0, head - span)
		for layer in 3:
			for sample in 54:
				var along := float(sample) / 53.0
				var t := lerpf(tail, head, along)
				var point := stream_point(path, t)
				var tangent := stream_point(path, minf(1.0, t + 0.006)) - point
				var angle := tangent.angle()
				var normal := Vector2(-sin(angle), cos(angle))
				# Stable cloud lobes move with the ribbon instead of flickering.
				var lobes := 0.85 + sin(along * 23.0 + i * 2.3) * 0.15
				var taper := pow(maxf(0.0, sin(along * PI)), 0.65)
				var width: float = path[6] * taper * lobes * (1.0 - dissolve)
				if width < 0.34:
					continue
				# Gaps start at the rear, then gently eat into the remaining cloud.
				var erosion := dissolve * (1.0 - along) * 1.4
				if sin(along * 31.0 + i * 4.1) < erosion * 2.0 - 1.0:
					continue
				match layer:
					0:
						puff(point + normal * 0.6, 1.7, width + 0.45, angle, teal if age < 0.55 else shadow)
					1:
						puff(point, 1.8, width, angle, cloud if age < 0.62 else teal)
					2:
						if width > 0.8 and sin(along * 17.0 + i) > -0.25 and age < 0.64:
							puff(point - normal * width * 0.45, 1.5, width * 0.32, angle, highlight if age < 0.32 else cloud)
		# Two little cloud shreds follow each stream, close to its fading rear.
		for shred in 2:
			if age < 0.12 or age > 0.65 - shred * 0.08:
				continue
			var t := maxf(0.0, tail - 0.04 - shred * 0.045)
			var point := stream_point(path, t)
			var tangent := stream_point(path, t + 0.01) - point
			point.y += sin(i * 2.1 + shred) * age * 3.0
			puff(point, 1.6, 0.7, tangent.angle(), teal)
