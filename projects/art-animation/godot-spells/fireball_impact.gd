@tool
extends Node2D
## Baseline pixel impact. Progress is visual only; Bevy owns the hit and blast.

const FRAME_COUNT := 44
const DURATION := 1.10
const BURST_SECONDS := 0.28
@export_range(8.0, 36.0, 1.0) var radius: float = 32.0
@export_range(0, 48, 1) var spark_count: int = 24
@export_range(0.0, 1.0, 0.01) var progress: float = 0.0:
	set(value):
		progress = clampf(value, 0.0, 1.0)
		queue_redraw()
@export var animate: bool = true
@export var outer_color := Color("9e2928")
@export var flame_color := Color("ed4c24")
@export var orange_color := Color("ff982e")
@export var gold_color := Color("ffd65a")
@export var core_color := Color("fff2bd")
@export var hot_color := Color("fffce9")
var elapsed: float = 0.0

func _process(delta: float) -> void:
	if animate:
		elapsed = fposmod(elapsed + delta, 1.4)
		progress = minf(elapsed / DURATION, 1.0)

func _draw() -> void:
	var time := roundf(progress * (FRAME_COUNT - 1)) / float(FRAME_COUNT - 1) * DURATION
	if time >= DURATION:
		return
	_draw_residue(time)
	var p := time / BURST_SECONDS
	if p >= 1.0:
		return
	_draw_sparks(p)
	var expansion := 1.0 - pow(1.0 - minf(p / 0.45, 1.0), 2.0)
	var extent := radius * (0.22 + expansion * 0.64)
	var hollow := radius * maxf((p - 0.22) / 0.50, 0.0) * 0.72
	for y in range(-int(radius), int(radius) + 1):
		for x in range(-int(radius), int(radius) + 1):
			var point := Vector2(x + 0.5, y + 0.5)
			var distance := point.length()
			var angle := point.angle()
			var edge := extent * (0.88 + sin(angle * 5.0 + p * 4.0) * 0.10 + sin(angle * 9.0 - p * 3.0 + 0.7) * 0.07)
			var opening := hollow * (0.9 + sin(angle * 6.0 + 1.4) * 0.22)
			var breakup := (sin(float(x) * 0.21 + float(y) * 0.27) + sin(float(x) * 0.39 - float(y) * 0.17)) * 0.25 + 0.5
			var burning := p < 0.76 and distance < edge and distance > opening
			if p > 0.36 and breakup < (p - 0.36) * 1.7:
				burning = false
			var flash := p < 0.19 and distance < radius * (0.24 - p * 0.35)
			var flare := p < 0.10 and ((absf(point.x) < 1.5 and absf(point.y) < radius * 0.47) or (absf(point.y) < 1.5 and absf(point.x) < radius * 0.39))
			if not burning and not flash and not flare:
				continue
			var heat := 0.63 + (1.0 - distance / maxf(edge, 1.0)) * 0.50 - p * 0.91 + breakup * 0.13
			var color := outer_color
			if heat > 0.20: color = flame_color
			if heat > 0.38: color = orange_color
			if heat > 0.57: color = gold_color
			if heat > 0.76: color = core_color
			if flash: color = hot_color
			if flare and not flash: color = gold_color
			draw_rect(Rect2(Vector2(x, y), Vector2.ONE), color)

func _draw_sparks(p: float) -> void:
	var random := RandomNumberGenerator.new()
	for i in spark_count:
		random.seed = 9413 + i * 104729
		var birth := random.randf_range(0.015, 0.16)
		var lifetime := random.randf_range(0.54, 0.80)
		var age := (p - birth) / lifetime
		if age < 0.0 or age >= 1.0:
			continue
		var angle := random.randf_range(0.0, TAU)
		var direction := Vector2.from_angle(angle)
		var reach := radius * random.randf_range(0.60, 0.96)
		var travel := 0.12 + (1.0 - exp(-2.0 * age)) / (1.0 - exp(-2.0)) * 0.88
		var curl := sin(age * random.randf_range(2.0, 4.0)) * random.randf_range(-2.0, 2.0)
		var point := direction * reach * travel + direction.orthogonal() * curl
		point.y -= age * age * random.randf_range(0.0, 2.0)
		point = point.floor()
		var heat := age + random.randf_range(-0.10, 0.10)
		var color := gold_color if heat < 0.22 else orange_color if heat < 0.52 else flame_color if heat < 0.72 else outer_color
		draw_rect(Rect2(point, Vector2.ONE), color)
		if age < 0.40 and random.randf() < 0.4:
			draw_rect(Rect2(point + Vector2.RIGHT, Vector2.ONE), color)

func _draw_residue(time: float) -> void:
	var random := RandomNumberGenerator.new()
	for i in 19:
		random.seed = 19237 + i * 104729
		var birth := random.randf_range(0.10, 0.26)
		var lifetime := minf(random.randf_range(0.42, 0.90), DURATION - birth - 0.025)
		var age := (time - birth) / lifetime
		if age < 0.0 or age >= 1.0:
			continue
		var point := Vector2(random.randf_range(-radius * 0.70, radius * 0.70), random.randf_range(-radius * 0.40, radius * 0.42))
		var bend := random.randf_range(-2.5, 2.5) * sin(age * random.randf_range(2.0, 4.5))
		point.x += age * random.randf_range(-3.0, 3.0) + bend
		point.y -= age * random.randf_range(2.0, 7.0)
		var flicker := sin(age * random.randf_range(9.0, 17.0) + random.randf_range(0.0, TAU)) * 0.07
		var heat := age + flicker
		var color := gold_color if heat < 0.12 else orange_color if heat < 0.40 else flame_color if heat < 0.68 else outer_color
		draw_rect(Rect2(point.floor(), Vector2.ONE), color)
		if age < 0.22 and random.randf() < 0.25:
			draw_rect(Rect2(point.floor() + Vector2.RIGHT, Vector2.ONE), orange_color)
