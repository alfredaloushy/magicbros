@tool
extends Node2D
## A short blast of scalloped cloud streams, carried outward by the wind.
const FRAME_COUNT := 48
const DURATION := 0.60
@export var radius := 96.0
@export_range(3, 9, 1) var stream_count := 6
@export var highlight := Color("f4fcfa")
@export var cloud := Color("dcece9")
@export var shadow := Color("a1c7ca")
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

func stream_point(distance: float, angle: float, bend: float, phase: float) -> Vector2:
	var sideways := sin(distance * 0.065 + phase) * bend * minf(distance / 30.0, 1.0)
	return Vector2(distance, sideways).rotated(angle)

func _draw() -> void:
	var p := roundf(progress * (FRAME_COUNT - 1)) / float(FRAME_COUNT - 1)
	if p >= 1.0:
		return
	var random := RandomNumberGenerator.new()
	for i in stream_count:
		random.seed = 52183 + i * 104729
		var birth := 0.0 if i == stream_count / 2 else random.randf_range(0.01, 0.15)
		var lifetime := random.randf_range(0.77, 0.84)
		var age := (p - birth) / lifetime
		if age < 0.0 or age >= 1.0:
			continue
		var lane := float(i) / float(stream_count - 1)
		var angle := lerpf(-0.87, 0.87, lane) + random.randf_range(-0.10, 0.10)
		var bend := random.randf_range(6.0, 12.0) * (-1.0 if i % 2 == 0 else 1.0)
		var phase := random.randf_range(-0.8, 0.8)
		var flow := 1.0 - pow(1.0 - age, 2.5)
		var reach := random.randf_range(73.0, 86.0)
		var head := 7.0 + flow * reach
		# The rear catches up: stretch first, then pull free of the hand.
		var length := (15.0 + sin(age * PI) * 43.0) * (1.0 - age * 0.40)
		var tail := maxf(2.0, head - length)
		var thickness := random.randf_range(3.8, 5.5)
		var dissolve := clampf((age - 0.48) / 0.52, 0.0, 1.0)
		# Continuous shaded undersides and scalloped lit bodies.
		for layer in 2:
			for sample in 25:
				var t := float(sample) / 24.0
				var distance := lerpf(tail, head, t)
				var scallop := 0.76 + sin(t * 24.0 + i * 2.1) * 0.23
				var width := thickness * (0.18 + t * 0.82) * scallop
				width *= maxf(0.13, 1.0 - dissolve * 1.1)
				# Stable gaps open as the moving cloudlets disperse.
				if dissolve > 0.0 and sin(t * 32.0 + i * 3.7) < dissolve * 1.8 - 1.0:
					continue
				var point := stream_point(distance, angle, bend, phase)
				var offset := Vector2(0.0, 1.0).rotated(angle)
				if layer == 0:
					puff(point + offset, 3.2, width + 0.6, angle, shadow)
				else:
					puff(point, 3.4, width, angle, cloud)
					if t > 0.35 and dissolve < 0.65:
						puff(point - offset * width * 0.4, 2.0, maxf(0.6, width * 0.43), angle, highlight)
		# Leading cloud lobes roll sideways and separate into wisps.
		for lobe in 3:
			var distance := head - float(lobe) * 4.0
			var point := stream_point(distance, angle, bend, phase)
			point += Vector2(0.0, sin(age * 5.0 + lobe * 2.2 + i) * (1.5 + age * 3.0)).rotated(angle)
			var size := (4.6 - lobe * 0.6) * (0.6 + sin(age * PI) * 0.4) * (1.0 - dissolve)
			if size > 0.65:
				puff(point + Vector2.DOWN, size * 1.4, size, angle, shadow)
				puff(point, size * 1.4, size * 0.8, angle, cloud)
				puff(point + Vector2.UP, size, size * 0.4, angle, highlight)
		for fragment in 3:
			var fragment_age := age - float(fragment) * 0.06
			if fragment_age < 0.12 or fragment_age > 0.87:
				continue
			var point := stream_point(tail - 3.0 - fragment * 4.0, angle, bend, phase)
			point += Vector2(0.0, sin(i + fragment * 2.0) * age * 5.0).rotated(angle)
			var size := (1.7 - fragment * 0.3) * (1.0 - fragment_age)
			puff(point, size * 2.0, maxf(0.6, size), angle, cloud)
