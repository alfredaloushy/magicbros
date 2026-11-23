extends SceneTree
## Validate source fidelity and seam/foot/loop constraints on the actual rig.

const BASE := "res://reference_mage/"
var rig: Node2D
var player: AnimationPlayer
var minimum_area_ratio := INF
var maximum_displacement := 0.0
var failure := false

func require(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
		failure = true
	return condition

func _initialize() -> void:
	call_deferred("check")

func check_source() -> void:
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BASE + "manifest.json"))
	var original_path := ProjectSettings.globalize_path("res://../references/red-mage-reference-v1.png")
	require(FileAccess.get_sha256(original_path) == manifest.source_sha256, "Source changed since rig was built")
	var original := Image.load_from_file(original_path)
	original.convert(Image.FORMAT_RGBA8)
	var joined := Image.load_from_file(ProjectSettings.globalize_path(BASE + "source_residue.png"))
	joined.convert(Image.FORMAT_RGBA8)
	var ownership := PackedByteArray()
	ownership.resize(1293 * 1217)
	var residue_bytes := joined.get_data()
	for i in ownership.size():
		if residue_bytes[i * 4 + 3] > 0:
			ownership[i] = 1
	for part in manifest.parts:
		var image := Image.load_from_file(ProjectSettings.globalize_path(BASE + "parts/" + part.name + ".png"))
		var origin := Vector2i(part.rect[0], part.rect[1])
		var count := 0
		for y in image.get_height():
			for x in image.get_width():
				var color := image.get_pixel(x, y)
				if color.a == 0.0:
					continue
				var point := origin + Vector2i(x, y)
				var index := point.y * 1293 + point.x
				if not require(ownership[index] == 0, "Duplicated source pixel: " + part.name):
					return
				ownership[index] = 1
				joined.set_pixelv(point, color)
				count += 1
		require(count == int(part.visible_pixels), "Incorrect part pixel count: " + part.name)
	require(joined.get_data() == original.get_data(), "Reassembled RGBA differs from original reference")
	var local_source := Image.load_from_file(ProjectSettings.globalize_path(BASE + "source.png"))
	local_source.convert(Image.FORMAT_RGBA8)
	require(local_source.get_data() == original.get_data(), "Preview source differs from original reference")
	if not failure:
		print("PASS: 19 cutouts + preserved source residue; zero duplicate pixels; byte-exact original RGBA reconstruction")

func seek(time: float) -> void:
	player.play("idle")
	player.seek(time, true)
	player.pause()
	rig.apply_pose()

func check_seams() -> void:
	var shared := {}
	for part in rig.get_node("Parts").get_children():
		var rest: PackedVector2Array = part.get_meta("rest_vertices")
		for i in rest.size():
			var point := rest[i]
			if shared.has(point):
				require(shared[point] == part.polygon[i], "Separated seam: " + str(point))
			else:
				shared[point] = part.polygon[i]
			if point.y >= 984.0:
				require(part.polygon[i] == point, "Foot/cuff vertex moved")
			maximum_displacement = maxf(maximum_displacement, point.distance_to(part.polygon[i]))

func check_grid() -> void:
	# This covers the whole character, including the empty space between parts.
	# A common, unfolded triangulation preserves the exclusive texture masks.
	for y in range(160, 1104, 16):
		for x in range(240, 1008, 16):
			var a: Vector2 = rig.deform(Vector2(x, y))
			var b: Vector2 = rig.deform(Vector2(x + 16, y))
			var c: Vector2 = rig.deform(Vector2(x + 16, y + 16))
			var d: Vector2 = rig.deform(Vector2(x, y + 16))
			var area_1 := (b - a).cross(c - a) / 256.0
			var area_2 := (c - a).cross(d - a) / 256.0
			minimum_area_ratio = minf(minimum_area_ratio, minf(area_1, area_2))
			if not require(area_1 > 0.45 and area_2 > 0.45, "Folded or over-compressed mesh triangle"):
				return

func check() -> void:
	check_source()
	if failure:
		quit(1)
		return
	rig = load(BASE + "reference_mage.tscn").instantiate()
	root.add_child(rig)
	player = rig.get_node("AnimationPlayer")
	require(rig.get_node("SourceResidue").texture != null, "Source residue texture did not import")
	require(rig.get_node("Parts").get_child_count() == 19, "Missing character part")
	for part in rig.get_node("Parts").get_children():
		require(part.texture != null, "Part texture did not import: " + part.name)
		var settings := ConfigFile.new()
		require(settings.load(part.texture.resource_path + ".import") == OK, "Missing import settings")
		require(settings.get_value("params", "process/fix_alpha_border") == false, "Cutout edge colors would be changed by import")
		require(settings.get_value("params", "mipmaps/generate") == false, "Cutout mipmaps enabled")
		require(settings.get_value("params", "compress/mode") == 0, "Cutout texture is not lossless")
		require(part.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "Filtered source cutout")
		var rest: PackedVector2Array = part.get_meta("rest_vertices")
		var bounds: Rect2i = part.get_meta("source_bounds")
		for i in rest.size():
			require(rest[i] == part.uv[i] + Vector2(bounds.position), "Unregistered source UV")
			require(int(rest[i].x) % 16 == 0 and int(rest[i].y) % 16 == 0, "Unregistered seam grid")
	# Every authoring key at the strongest allowed motion setting.
	rig.strength = 1.5
	for frame in 121:
		seek(frame / 30.0)
		check_seams()
		check_grid()
		if failure:
			quit(1)
			return
	print("PASS: 121 strongest-motion poses, shared seams, planted boots; minimum triangle area ratio %.3f, max travel %.2fpx" % [minimum_area_ratio, maximum_displacement])
	var points := [Vector2(300, 370), Vector2(500, 230), Vector2(780, 590), Vector2(320, 880), Vector2(600, 900)]
	seek(0.0)
	var start := PackedVector2Array()
	for point in points:
		start.append(rig.deform(point))
	seek(4.0)
	for i in points.size():
		require(rig.deform(points[i]).distance_to(start[i]) < 0.001, "Loop pose jumps")
	seek(0.001)
	var right := PackedVector2Array()
	for i in points.size():
		right.append((rig.deform(points[i]) - start[i]) / 0.001)
	seek(3.999)
	for i in points.size():
		var left: Vector2 = (start[i] - rig.deform(points[i])) / 0.001
		require(left.distance_to(right[i]) < 2.0, "Loop velocity jumps")
	rig.neutral()
	for part in rig.get_node("Parts").get_children():
		require(part.polygon == part.get_meta("rest_vertices"), "Neutral pose is not exact")
	if not failure:
		print("PASS: neutral reset and loop position/velocity continuity")
	quit(1 if failure else 0)
