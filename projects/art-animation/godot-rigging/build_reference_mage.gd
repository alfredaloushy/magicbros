extends SceneTree
## Lossless source partition and native Godot authoring scene builder.

const DEST := "res://reference_mage/"
const STEP := 16
var scene: Node2D

func _initialize() -> void:
	call_deferred("build")

func add_owned(node: Node, parent: Node) -> void:
	parent.add_child(node)
	node.owner = scene

func make_mesh(info: Dictionary, texture: Texture2D, bounds: Rect2i) -> void:
	var mesh := Polygon2D.new()
	mesh.name = info.name
	mesh.texture = texture
	mesh.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mesh.set_meta("label", info.label)
	mesh.set_meta("source_bounds", bounds)
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var triangles: Array[PackedInt32Array] = []
	var start := Vector2i(floori(float(bounds.position.x) / STEP), floori(float(bounds.position.y) / STEP)) * STEP
	var finish := Vector2i(ceili(float(bounds.end.x) / STEP), ceili(float(bounds.end.y) / STEP)) * STEP
	var cols := (finish.x - start.x) / STEP + 1
	var rows := (finish.y - start.y) / STEP + 1
	for y in rows:
		for x in cols:
			var point := Vector2(start + Vector2i(x, y) * STEP)
			vertices.append(point)
			uvs.append(point - Vector2(bounds.position))
	for y in rows - 1:
		for x in cols - 1:
			var a := y * cols + x
			triangles.append(PackedInt32Array([a, a + 1, a + cols + 1]))
			triangles.append(PackedInt32Array([a, a + cols + 1, a + cols]))
	mesh.polygon = vertices
	mesh.uv = uvs
	mesh.polygons = triangles
	mesh.set_meta("rest_vertices", vertices)
	add_owned(mesh, scene.get_node("Parts"))

func wave(t: float, delay: float) -> float:
	return (sin(TAU * t / 4.0 - delay) + sin(delay)) / (1.0 + absf(sin(delay)))

func distance_to_region(point: Vector2, region: PackedVector2Array) -> float:
	var distance := INF
	for i in region.size():
		var nearest := Geometry2D.get_closest_point_to_segment(point, region[i], region[(i + 1) % region.size()])
		distance = minf(distance, point.distance_squared_to(nearest))
	return distance

func add_animation() -> void:
	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	player.process_priority = -10
	var library := AnimationLibrary.new()
	var idle := Animation.new()
	idle.length = 4.0
	idle.loop_mode = Animation.LOOP_LINEAR
	var reset := Animation.new()
	reset.length = 0.0
	var channels := ["breath", "head_sway", "cape_sway", "hat_sway", "arm_sway"]
	for channel in channels.size():
		var track := idle.add_track(Animation.TYPE_VALUE)
		idle.track_set_path(track, NodePath(".:" + channels[channel]))
		reset.add_track(Animation.TYPE_VALUE)
		reset.track_set_path(channel, NodePath(".:" + channels[channel]))
		reset.track_insert_key(channel, 0.0, 0.0)
		for sample in 121:
			var t := sample / 30.0
			var values := [0.5 - 0.5 * cos(TAU * t / 4.0), wave(t, 0.35), wave(t, 0.85), wave(t, 1.2), wave(t, 0.55)]
			idle.track_insert_key(track, t, values[channel])
	library.add_animation("RESET", reset)
	library.add_animation("idle", idle)
	player.add_animation_library("", library)
	player.autoplay = "idle"
	add_owned(player, scene)

func build() -> void:
	var definition: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DEST + "regions.json"))
	var source_path := ProjectSettings.globalize_path("res://../references/red-mage-reference-v1.png")
	var source := Image.load_from_file(source_path)
	assert(source != null and source.get_size() == Vector2i(1293, 1217))
	source.convert(Image.FORMAT_RGBA8)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DEST + "parts"))
	assert(source.save_png(DEST + "source.png") == OK)
	var images: Array[Image] = []
	var masks: Array[PackedVector2Array] = []
	var counts: Array[int] = []
	var residue := Image.create(1293, 1217, false, Image.FORMAT_RGBA8)
	for part in definition.parts:
		images.append(Image.create(1293, 1217, false, Image.FORMAT_RGBA8))
		var polygon := PackedVector2Array()
		for point in part.region:
			polygon.append(Vector2(point[0], point[1]))
		masks.append(polygon)
		counts.append(0)
	for y in source.get_height():
		for x in source.get_width():
			var color := source.get_pixel(x, y)
			if color.a == 0.0:
				residue.set_pixel(x, y, color)
				continue
			var owner_index := -1
			var point := Vector2(x + 0.5, y + 0.5)
			for i in masks.size():
				if Geometry2D.is_point_in_polygon(point, masks[i]):
					owner_index = i
					break
			if owner_index == -1:
				var distance := INF
				for i in masks.size():
					var candidate := distance_to_region(point, masks[i])
					if candidate < distance:
						distance = candidate
						owner_index = i
				if distance > 24.0 * 24.0 and color.a < 0.1:
					residue.set_pixel(x, y, color)
					continue
			# The far sleeve is visible behind the cape. Its coarse selection
			# must not steal the cape's red fabric or gold edging.
			if definition.parts[owner_index].name == "RearArm":
				if (color.r > 0.25 and color.r - color.g > 0.12) or (color.r > 0.6 and color.g > 0.35 and color.b < 0.42):
					owner_index = definition.parts.size() - 2 # Cape
			images[owner_index].set_pixel(x, y, color)
			counts[owner_index] += 1
	scene = Node2D.new()
	scene.name = "ReferenceMage"
	scene.set_script(load(DEST + "rig.gd"))
	root.add_child(scene)
	var parts := Node2D.new()
	parts.name = "Parts"
	add_owned(parts, scene)
	# Preserve the generated reference's faint, distant pixels without giving
	# the tunic a full-canvas crop. This is source residue, not a costume part.
	assert(residue.save_png(DEST + "source_residue.png") == OK)
	var residue_sprite := Sprite2D.new()
	residue_sprite.name = "SourceResidue"
	residue_sprite.centered = false
	var residue_texture := ImageTexture.create_from_image(residue)
	residue_texture.take_over_path(DEST + "source_residue.png")
	residue_sprite.texture = residue_texture
	add_owned(residue_sprite, scene)
	var manifest := {"source_sha256": FileAccess.get_sha256(source_path), "size": [1293, 1217], "grid_step": STEP, "parts": []}
	for i in images.size():
		assert(counts[i] > 0, "Empty part " + definition.parts[i].name)
		var bounds := images[i].get_used_rect().grow(2).intersection(Rect2i(0, 0, 1293, 1217))
		var image := images[i].get_region(bounds)
		var path: String = DEST + "parts/" + definition.parts[i].name + ".png"
		assert(image.save_png(path) == OK)
		# Portable external texture resources, with no dependency on import timing.
		var texture := ImageTexture.create_from_image(image)
		texture.take_over_path(path)
		make_mesh(definition.parts[i], texture, bounds)
		manifest.parts.append({"name": definition.parts[i].name, "label": definition.parts[i].label, "rect": [bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y], "visible_pixels": counts[i]})
	add_animation()
	var packed := PackedScene.new()
	assert(packed.pack(scene) == OK)
	assert(ResourceSaver.save(packed, DEST + "reference_mage.tscn") == OK)
	var file := FileAccess.open(DEST + "manifest.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest, "  ") + "\n")
	print("Saved original-reference mage: %s exclusive cutouts, shared seam grid, editable 4s idle" % images.size())
	quit()
