@tool
extends Node2D
## One native pixel per drawn cell. Preview-only motion; no combat behavior.

@export_range(4.0, 16.0, 0.5) var radius: float = 7.0
@export_range(12.0, 64.0, 1.0) var tail_length: float = 20.0
@export_range(0, 64, 1) var ember_count: int = 14
@export_range(4.0, 64.0, 1.0) var ember_trail_length: float = 24.0
@export_range(0.1, 2.0, 0.05) var ember_lifetime: float = 0.65
@export_range(1.0, 24.0, 1.0) var frames_per_second: float = 12.0
@export var animate: bool = true
@export var outer_color := Color("9e2928")
@export var flame_color := Color("ed4c24")
@export var orange_color := Color("ff982e")
@export var gold_color := Color("ffd65a")
@export var core_color := Color("fff2bd")
@export var hot_color := Color("fffce9")

var elapsed: float = 0.0
var last_frame: int = -1

func _process(delta: float) -> void:
	if animate:
		elapsed += delta
	var frame := int(floor(elapsed * frames_per_second)) % 12
	if frame != last_frame or Engine.is_editor_hint():
		last_frame = frame
		queue_redraw()

func restart() -> void:
	elapsed = 0.0
	last_frame = -1
	queue_redraw()

func _draw() -> void:
	_draw_embers()
	var phase := float(int(floor(elapsed * frames_per_second)) % 12) * TAU / 12.0
	for y in range(-int(radius) - 5, int(radius) + 6):
		for x in range(-int(tail_length) - 2, int(radius) + 2):
			var point := Vector2(x + 0.5, y + 0.5)
			var head := Vector2(point.x / (radius + 0.5), point.y / radius).length()
			var behind := clampf(-point.x / tail_length, 0.0, 1.0)
			var wave := sin(behind * 10.0 - phase) * (1.0 + behind * 2.0)
			var width := radius * pow(1.0 - behind, 0.85)
			width += sin(behind * 22.0 - phase * 2.0) * behind * 1.8
			var distance := absf(point.y - wave * behind)
			var in_tail := point.x < 0.0 and behind < 1.0 and distance < width
			if head > 1.0 and not in_tail:
				continue
			var depth := 1.0 - head
			if in_tail:
				depth = maxf(depth, (1.0 - distance / maxf(width, 0.1)) * (1.0 - behind * 0.8))
			depth += sin(point.x * 0.6 + point.y * 0.8 + phase) * 0.055
			var color := outer_color
			if depth > 0.12: color = flame_color
			if depth > 0.30: color = orange_color
			if depth > 0.50: color = gold_color
			if depth > 0.67: color = core_color
			if depth > 0.85: color = hot_color
			draw_rect(Rect2(Vector2(x, y), Vector2.ONE), color)

func _draw_embers() -> void:
	# Each emitter has its own timing; each birth gets fresh, repeatable variation.
	# Drawing behind the flame lets sparks emerge from it instead of popping over it.
	var random := RandomNumberGenerator.new()
	for i in ember_count:
		random.seed = 17389 + i * 104729
		var period := ember_lifetime * random.randf_range(0.85, 1.35)
		var local_time := elapsed + random.randf_range(0.0, period)
		var birth := int(floor(local_time / period))
		random.seed = 7919 + i * 104729 + birth * 130363
		var lifetime := period * random.randf_range(0.80, 0.99)
		var age := fposmod(local_time, period) / lifetime
		if age >= 1.0:
			continue
		var start_x := -radius * random.randf_range(0.9, 1.8)
		var start_y := random.randf_range(-radius * 0.8, radius * 0.8)
		var reach := (radius + ember_trail_length + start_x) * random.randf_range(0.60, 1.0)
		var drift := random.randf_range(-4.0, 3.0)
		var curl_phase := random.randf_range(0.0, TAU)
		var curl_rate := random.randf_range(2.0, 5.0)
		var curl_strength := random.randf_range(0.5, 2.0)
		var spread := random.randf_range(-3.0, 1.5)
		# Drag slows horizontal drift; independent curls and buoyancy bend each path.
		var travel := (1.0 - exp(-1.6 * age)) / (1.0 - exp(-1.6))
		var x := start_x - reach * travel
		var curl := (sin(curl_phase + age * curl_rate) - sin(curl_phase)) * curl_strength
		var y := start_y + drift * age + spread * age * age + curl
		var heat := clampf(age + random.randf_range(-0.12, 0.12), 0.0, 1.0)
		var color := gold_color if heat < 0.18 else orange_color if heat < 0.48 else flame_color if heat < 0.72 else outer_color
		var point := Vector2(floor(x), floor(y))
		draw_rect(Rect2(point, Vector2.ONE), color)
		# Occasional hot fragments shrink to a single pixel as they cool.
		if random.randf() < 0.28 and age < 0.45:
			draw_rect(Rect2(point + Vector2.RIGHT, Vector2.ONE), color)
			if random.randf() < 0.4:
				draw_rect(Rect2(point + Vector2.DOWN, Vector2.ONE), flame_color)
