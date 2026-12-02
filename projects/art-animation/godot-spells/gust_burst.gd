@tool
extends Node2D
## Layered directional wind waves; cosmetic only. Gust resolves instantly.
const FRAME_COUNT := 48
const DURATION := 0.60
@export var radius := 96.0
@export_range(0, 256, 1) var particle_count := 144
@export_range(0, 12, 1) var swirl_count := 5
@export var highlight := Color("eefdf4")
@export var mint := Color("b2f4dd")
@export var teal := Color("63cbbd")
@export var shade := Color("397f8d")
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

func pixel(point: Vector2, color: Color) -> void:
	# Keep the artwork within the existing radial/cone footprint.
	if point.length() > radius or point.x < 0.0:
		return
	if point.length() > 6.0 and point.normalized().x < 0.35:
		return
	draw_rect(Rect2(point.floor(), Vector2.ONE), color)

func _draw() -> void:
	var p := roundf(progress * (FRAME_COUNT - 1)) / float(FRAME_COUNT - 1)
	if p >= 1.0:
		return
	# A restrained broken crest supports the mystical motes and loose eddies.
	var wave_age := (p + 0.035) / 0.94
	if wave_age < 1.0:
		var flow := 1.0 - pow(1.0 - wave_age, 4.0)
		var reach := 4.0 + (radius * 0.97 - 6.0) * (1.0 - pow(1.0 - wave_age, 4.5))
		var band := 2.0 + sin(wave_age * PI) * 1.8
		for y in range(-int(radius), int(radius) + 1):
			for x in range(0, int(radius) + 1):
				var point := Vector2(x + 0.5, y + 0.5)
				var distance := point.length()
				if distance > radius or point.normalized().x < 0.35:
					continue
				var angle := point.angle()
				var phase := 0.0
				var bend := sin(angle * 3.1 + phase + flow * 2.2) * reach * 0.065
				bend += sin(angle * 6.3 - flow * 3.5 + phase) * (0.8 + flow * 2.0)
				bend += sin(angle * 12.0 + phase) * 0.55
				var depth := reach + bend - distance
				var width := band * (0.77 + sin(angle * 4.4 + phase - wave_age * 2.0) * 0.28)
				var crest := sin(angle * 5.7 + phase + wave_age * 3.0) + sin(angle * 12.3 - phase - wave_age * 2.0) * 0.45
				var erosion := maxf(0.0, wave_age - 0.48) * 2.0
				if depth < 0.0 or depth > width + 3.0 or crest < erosion - 0.38:
					continue
				# Airy layers have open patches and soft-edged pixel clusters.
				var grain := sin(angle * 15.0 + depth * 0.63 + phase - wave_age * 4.0)
				grain += sin(angle * 8.5 - depth * 0.81 + wave_age * 3.0) * 0.65
				var tail := depth / maxf(width, 0.1)
				if tail > 0.25 and grain < (tail - 0.25) * 1.0 + erosion - 0.85:
					continue
				var color := shade if tail > 0.72 or wave_age > 0.79 else teal
				if depth < 1.7 and crest > 0.1 and wave_age < 0.70:
					color = highlight if wave_age < 0.30 and crest > 0.9 else mint
				elif tail < 0.45 and grain > 0.25 and wave_age < 0.52:
					color = mint
				pixel(Vector2(x, y), color)
	# A restrained hand puff joins the broad crest at release.
	if p * DURATION < 0.07:
		for y in range(-3, 4):
			for x in range(1, 7):
				if Vector2((x - 2.0) / 4.0, y / 2.8).length() < 1.0 - p:
					pixel(Vector2(x, y), highlight if abs(y) < 2 else mint)
	# Loose, open eddies curl between the pressure fronts without forming rings.
	var random := RandomNumberGenerator.new()
	for i in swirl_count:
		random.seed = 22739 + i * 104729
		var age := (p - random.randf_range(-0.06, 0.23)) / random.randf_range(0.61, 0.82)
		if age < 0.0 or age >= 1.0:
			continue
		var drift := 1.0 - pow(1.0 - age, 4.0)
		var distance := (7.0 + (radius - 18.0) * drift) * 0.72
		var angle := random.randf_range(-0.78, 0.78)
		var center := Vector2(cos(angle), sin(angle)) * distance
		var side := -1.0 if i % 2 == 0 else 1.0
		var wide := random.randf_range(8.0, 14.0)
		var bend := random.randf_range(4.0, 9.0) * side
		var a := center + Vector2(-wide, bend * 0.30)
		var b := center + Vector2(-wide * 0.30, -bend)
		var c := center + Vector2(wide * 0.90, -bend * 0.70)
		var end := center + Vector2(wide * 0.45, bend * 0.60)
		var front := 0.32 + drift * 0.68
		for sample in 90:
			var t := maxf(0.0, front - 0.72) + minf(front, 0.72) * float(sample) / 89.0
			var point := a.bezier_interpolate(b, c, end, t)
			point.y += sin(t * 5.0 - drift * 2.0 + i) * drift * 1.5
			if age > 0.73 and sin(t * 37.0 + i) < (age - 0.73) * 1.6:
				continue
			pixel(point, mint if t > front - 0.16 and age < 0.45 else teal if age < 0.74 else shade)
			if age < 0.30 and t < front - 0.12 and i % 3 == 0:
				pixel(point + Vector2.DOWN, teal)
	# Independent dust-like flecks retain the motion from the first study.
	for i in particle_count:
		random.seed = 8111 + i * 130363
		var birth := random.randf_range(-0.12, 0.28)
		var age := (p - birth) / random.randf_range(0.52, 0.74)
		if age < 0.0 or age >= 1.0:
			continue
		var angle := random.randf_range(-1.14, 1.14)
		var start := random.randf_range(5.0, 17.0)
		var drift := 1.0 - pow(1.0 - age, 4.5)
		var distance := start + drift * random.randf_range(48.0, 78.0)
		var point := Vector2(cos(angle), sin(angle)) * distance
		point.y += (sin(drift * 5.0 + i) - sin(float(i))) * random.randf_range(1.2, 5.0)
		var glint := sin(age * random.randf_range(8.0, 14.0) + i * 1.7)
		pixel(point, highlight if age < 0.34 and glint > 0.62 else mint if age < 0.49 else teal if age < 0.76 else shade)
		if random.randf() < 0.36 and age < 0.65:
			pixel(point + Vector2.LEFT, teal)
		if i % 9 == 0 and age > 0.12 and age < 0.43 and glint > 0.1:
			pixel(point + Vector2.UP, mint)
			pixel(point + Vector2.DOWN, teal)
