extends SceneTree
## Run with a GPU: compare actual 1:1 Godot rendering, then capture the idle.

func _initialize() -> void:
	call_deferred("capture")

func viewport() -> SubViewport:
	var view := SubViewport.new()
	view.size = Vector2i(1293, 1217)
	view.transparent_bg = true
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	return view

func capture() -> void:
	var rig_view := viewport()
	var rig := load("res://reference_mage/reference_mage.tscn").instantiate() as Node2D
	rig_view.add_child(rig)
	rig.neutral()
	var source_view := viewport()
	var source := Sprite2D.new()
	source.texture = load("res://reference_mage/source.png")
	source.centered = false
	source.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	source_view.add_child(source)
	await process_frame
	await RenderingServer.frame_post_draw
	var actual := rig_view.get_texture().get_image()
	var expected := source_view.get_texture().get_image()
	var actual_bytes := actual.get_data()
	var expected_bytes := expected.get_data()
	var mismatched := 0
	for i in 1293 * 1217:
		for channel in 4:
			if actual_bytes[i * 4 + channel] != expected_bytes[i * 4 + channel]:
				mismatched += 1
				if mismatched <= 12:
					var point := Vector2i(i % 1293, i / 1293)
					print("  ", point, " rig=", actual.get_pixelv(point), " source=", expected.get_pixelv(point))
				break
	print("Native GPU rest-pose comparison: %s differing pixels" % mismatched)
	var cache := ProjectSettings.globalize_path("res://../.cache/")
	actual.save_png(cache + "reference-mage-native-rest.png")
	expected.save_png(cache + "reference-mage-native-source.png")
	if mismatched > 0:
		push_error("Rendered rest pose differs from reference")
		quit(1)
		return
	# Render animation deterministically, not by wall-clock delays.
	var player := rig.get_node("AnimationPlayer") as AnimationPlayer
	player.play("idle")
	player.pause()
	for frame in 8:
		player.seek(frame * 0.5, true)
		rig.apply_pose()
		await process_frame
		await RenderingServer.frame_post_draw
		rig_view.get_texture().get_image().save_png(cache + "reference-mage-pose-%02d.png" % frame)
	print("PASS: native GPU reference equality and eight half-second idle captures")
	quit()
