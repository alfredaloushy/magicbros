@tool
extends Node2D
## Accepted Fireball clash: Fireball + Fireball contact, burst, minis and shockwave.
const DURATION := 1.10
const FRAGMENTS := 12
@export_range(0.0, 1.0, 0.01) var progress: float = 0.0
@export var animate := true
@export var seed_value: int = 33
var elapsed: float = 0.0
var fragments: Array[Node2D] = []
@onready var burst: Node2D = $Burst
@onready var wave: Node2D = $Wave

func _ready() -> void:
	burst.animate = false
	burst.scale = Vector2.ONE * 82.0 / burst.radius
	wave.animate = false
	wave.scale = Vector2.ONE * 2.0
	for i in FRAGMENTS:
		var shard := preload("res://fireball.tscn").instantiate() as Node2D
		shard.animate = false
		add_child(shard)
		fragments.append(shard)

func _process(delta: float) -> void:
	if animate:
		elapsed = fposmod(elapsed + delta, 2.0)
		progress = minf(elapsed / DURATION, 1.0)
	var time := progress * DURATION
	burst.progress = progress
	wave.progress = clampf(time / wave.DURATION, 0.0, 1.0)
	var phase := float(seed_value % 97) * 0.17
	for i in fragments.size():
		var shard := fragments[i]
		var variation := sin(float(i) * 7.31 + phase)
		var angle := float(i) * TAU / FRAGMENTS + variation * 0.12
		var lifetime := 0.55 + cos(float(i) * 4.17 + phase) * 0.10
		shard.visible = time < lifetime
		if not shard.visible:
			continue
		var fraction := time / lifetime
		var distance := 9.0 + time * (240.0 + variation * 45.0) * (1.0 - fraction * 0.30)
		shard.position = Vector2.from_angle(angle) * distance
		shard.rotation = angle
		shard.scale = Vector2.ONE * preload("res://fireball.gd").WORLD_SCALE * 0.48 * (1.0 - fraction * fraction * 0.65)
		shard.elapsed = time + float(i) * 0.17
