extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var scene := load("res://launch_workshop.tscn").instantiate() as Node2D
	root.add_child(scene)
	scene.running = false
	var cache := ProjectSettings.globalize_path("res://../.cache/spells/")
	DirAccess.make_dir_recursive_absolute(cache)
	for time in [0.20, 0.60, 0.85, 0.88, 0.91, 0.97, 1.05]:
		scene.elapsed = time
		await process_frame
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(cache + "launch-%03dms.png" % int(time * 1000)) != OK:
			quit(1)
			return
	print("Captured launch onset, stretch, sparks and clean flight in ", cache)
	quit()
