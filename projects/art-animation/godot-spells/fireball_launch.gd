@tool
extends Node2D
## Hand-local, right-facing release flare. Gameplay never waits for this clip.

const FRAME_COUNT := 16
const DURATION := 0.18
@export_range(0.0, 1.0, 0.01) var progress: float = 0.0:
	set(value):
		progress = clampf(value, 0.0, 1.0)
		queue_redraw()
@export var animate := true
var elapsed := 0.0
const PALETTE := [Color("fffce9"), Color("fff2bd"), Color("ffd65a"), Color("ff982e"), Color("ed4c24"), Color("9e2928")]

func _process(delta: float) -> void:
	if animate:
		elapsed = fposmod(elapsed + delta, 1.0)
		progress = minf(elapsed / DURATION, 1.0)

func _draw() -> void:
	var p := roundf(progress * (FRAME_COUNT - 1)) / float(FRAME_COUNT - 1)
	if p >= 1.0:
		return
	# Loose heat motes gather from nearby air, on staggered curved paths rather
	# than synchronized spokes. Draw them first so they disappear into the core.
	var random := RandomNumberGenerator.new()
	for i in 17:
		random.seed = 17837 + i * 130363
		var birth := random.randf_range(-0.04, 0.06)
		var arrival := random.randf_range(0.20, 0.43)
		var age := (p - birth) / (arrival - birth)
		if age < 0.0 or age >= 1.0:
			continue
		var angle := random.randf_range(0.0, TAU)
		var start := Vector2(cos(angle), sin(angle)) * random.randf_range(14.0, 22.0)
		var tangent := Vector2(-sin(angle), cos(angle))
		var travel := pow(age, 1.45)
		var point := start * (1.0 - travel) + tangent * sin(age * PI) * random.randf_range(-3.6, 3.6)
		var color: Color = PALETTE[3] if age < 0.35 else PALETTE[2] if age < 0.78 else PALETTE[1]
		draw_rect(Rect2(point.floor(), Vector2.ONE), color)
		if age < 0.85 and random.randf() < 0.60:
			var fragment := point + start.normalized() * 1.5
			draw_rect(Rect2(fragment.floor(), Vector2.ONE), PALETTE[3])
	var growth := lerpf(0.22, 1.0, smoothstep(0.0, 0.30, p))
	var release := maxf(0.0, (p - 0.22) / 0.78)
	# A rounded bud sheds distinct curled lobes. Each has its own reach, bend
	# and extinction time, so the silhouette opens holes instead of shrinking
	# as one solid wedge. All deformation is continuous before pixel sampling.
	if release < 0.78:
		for y in range(-12, 13):
			for x in range(-13, 22):
				var point := Vector2(x + 0.5, y + 0.5)
				var center := Vector2(release * 18.0, sin(release * 9.0) * 0.7)
				var radii := Vector2(5.8 + release * 14.0, 4.7) * growth * maxf(0.05, 1.0 - release / 0.66)
				var depth := 1.0 - ((point - center) / radii).length()
				for lobe in 4:
					var limits := [0.65, 0.76, 0.44, 0.57]
					var life: float = limits[lobe]
					if release >= life:
						continue
					var starts := [Vector2(3, -2), Vector2(4, 2), Vector2(-3, -2), Vector2(0, 3)]
					var anchor: Vector2 = starts[lobe] * growth
					anchor.x += release * (30.0 - lobe * 6.1)
					anchor.y += (sin(release * 7.0 + lobe * 2.3) - sin(lobe * 2.3)) * (1.0 + lobe * 0.3)
					var extent := Vector2(3.8 + lobe * 0.2, 2.8) * growth * (1.0 - release / life)
					depth = maxf(depth, (1.0 - ((point - anchor) / extent).length()) * 0.75)
				depth += sin(point.x * 1.1 + point.y * 0.7 - p * 18.0) * 0.10
				depth += sin(point.y * 1.6 - point.x * 0.5 + p * 12.0) * 0.06
				if depth <= 0.0:
					continue
				var heat := depth - release * 0.6
				var color: Color = PALETTE[0] if heat > 0.78 else PALETTE[1] if heat > 0.62 else PALETTE[2] if heat > 0.43 else PALETTE[3] if heat > 0.22 else PALETTE[4] if heat > 0.02 else PALETTE[5]
				draw_rect(Rect2(Vector2(x, y), Vector2.ONE), color)
	# Independent staggered sparks, no evenly spaced spokes or repeated ribbons.
	for i in 7:
		random.seed = 9473 + i * 104729
		var birth := random.randf_range(0.28, 0.46)
		var lifetime := minf(random.randf_range(0.32, 0.54), 0.98 - birth)
		var age := (p - birth) / lifetime
		if age < 0.0 or age >= 1.0:
			continue
		var drag := (1.0 - exp(-age * 2.7)) / (1.0 - exp(-2.7))
		var point := Vector2(random.randf_range(-3.0, 2.0), random.randf_range(-4.0, 4.0))
		point.x -= drag * random.randf_range(5.0, 13.0)
		point.y += drag * random.randf_range(-5.0, 5.0) - age * age * 2.0
		point.y += sin(age * 4.0 + i) * age * random.randf_range(0.3, 1.3)
		var color: Color = PALETTE[2] if age < 0.18 else PALETTE[3] if age < 0.47 else PALETTE[4] if age < 0.73 else PALETTE[5]
		draw_rect(Rect2(point.floor(), Vector2.ONE), color)
