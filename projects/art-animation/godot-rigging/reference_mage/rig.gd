@tool
extends Node2D
## All cutouts sample one continuous deformation field on the same UV grid.
## This keeps coincident seams coincident; parts never translate independently.

@export_range(0.0, 1.0) var breath: float = 0.0
@export_range(-1.0, 1.0) var head_sway: float = 0.0
@export_range(-1.0, 1.0) var cape_sway: float = 0.0
@export_range(-1.0, 1.0) var hat_sway: float = 0.0
@export_range(-1.0, 1.0) var arm_sway: float = 0.0
@export_range(0.0, 1.5) var strength: float = 1.0

func _process(_delta: float) -> void:
	apply_pose()

func deform(point: Vector2) -> Vector2:
	# The sole/cuff region is outside every moving influence.
	if point.y >= 984.0:
		return point
	var planted := 1.0 - smoothstep(950.0, 984.0, point.y)
	var chest := 1.0 - smoothstep(720.0, 810.0, point.y)
	var head := 1.0 - smoothstep(610.0, 680.0, point.y)
	var delta := Vector2(1.5 * breath * chest, -6.0 * breath * chest)
	var pivot := Vector2(715, 647)
	delta += ((point - pivot).rotated(head_sway * 0.006) - (point - pivot)) * head
	delta.x += 2.5 * head_sway * head
	var tip := (1.0 - smoothstep(350.0, 620.0, point.x)) * (1.0 - smoothstep(420.0, 480.0, point.y))
	delta += Vector2(9.0, 13.0) * hat_sway * tip
	var cloth := smoothstep(720.0, 900.0, point.y) * (1.0 - smoothstep(550.0, 660.0, point.x))
	delta += Vector2(23.0, -7.0) * cape_sway * cloth
	var arm := smoothstep(755.0, 815.0, point.x) * smoothstep(745.0, 880.0, point.y)
	delta += Vector2(2.5, 1.5) * arm_sway * arm
	return point + delta * strength * planted

func apply_pose() -> void:
	for child in $Parts.get_children():
		var mesh := child as Polygon2D
		var rest: PackedVector2Array = mesh.get_meta("rest_vertices")
		var posed := PackedVector2Array()
		posed.resize(rest.size())
		for i in rest.size():
			posed[i] = deform(rest[i])
		mesh.polygon = posed

func neutral() -> void:
	$AnimationPlayer.stop()
	breath = 0.0
	head_sway = 0.0
	cape_sway = 0.0
	hat_sway = 0.0
	arm_sway = 0.0
	apply_pose()
