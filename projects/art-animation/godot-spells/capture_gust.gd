extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var scene := load("res://gust_workshop.tscn").instantiate() as Node2D
	root.add_child(scene)
	if scene.burst == null or scene.hit == null:
		push_error("Gust workshop failed to initialize; refusing an empty capture")
		quit(1)
		return
	scene.running = false
	var cache := ProjectSettings.globalize_path("res://../.cache/spells/")
	DirAccess.make_dir_recursive_absolute(cache)
	for time in [0.0, 0.06, 0.12, 0.19, 0.30, 0.45, 0.53, 0.70]:
		scene.elapsed = scene.CAST_TIME + time
		await process_frame
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(cache + "gust-%03dms.png" % int(time * 1000)) != OK:
			quit(1)
			return
	scene.return_mode = true
	for time in [-0.10, 0.08]:
		scene.elapsed = scene.CAST_TIME + time
		await process_frame
		await RenderingServer.frame_post_draw
		var suffix := "incoming" if time < 0.0 else "returned"
		if root.get_texture().get_image().save_png(cache + "gust-" + suffix + ".png") != OK:
			quit(1)
			return
	print("Captured Gust onset, wind flow, player response and clean ending in ", cache)
	quit()
