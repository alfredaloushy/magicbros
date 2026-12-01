extends Node2D
const CONTACT_TIME := 0.65
var elapsed: float = 0.0
var running := true
var speed: float = 1.0
@onready var left: Node2D = $Left
@onready var right: Node2D = $Right
@onready var clash: Node2D = $Clash

func _ready() -> void:
	left.animate = false
	right.animate = false
	clash.animate = false
	left.scale = Vector2.ONE * preload("res://fireball.gd").WORLD_SCALE
	right.scale = left.scale
	caption("EXPERIMENT / FIREBALL CLASH", Vector2(20, 10), 13)
	caption("TWO FIREBALLS > BURST + SMALL FIREBALLS + SHOCKWAVE", Vector2(20, 32))
	caption("WAVE: HALF FIREBALL DAMAGE / EXPERIMENT", Vector2(20, 236))
	caption("SPACE pause | R replay | 1 slow | 2 normal", Vector2(20, 254))

func caption(text: String, at: Vector2, size: int = 8) -> void:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", size)
	label.modulate = Color("fff0ce") if size > 8 else Color("a5aaba")
	add_child(label)

func _process(delta: float) -> void:
	if running:
		elapsed = fposmod(elapsed + delta * speed, 2.15)
	var approach := minf(elapsed / CONTACT_TIME, 1.0)
	left.position = Vector2(70.0 + 163.0 * approach, 142)
	right.position = Vector2(410.0 - 163.0 * approach, 142)
	left.elapsed = elapsed
	right.elapsed = elapsed + 0.37
	left.visible = elapsed < CONTACT_TIME
	right.visible = left.visible
	clash.visible = not left.visible
	clash.progress = clampf((elapsed - CONTACT_TIME) / clash.DURATION, 0.0, 1.0)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_SPACE: running = not running
		KEY_R: elapsed = 0.0
		KEY_1: speed = 0.25
		KEY_2: speed = 1.0
