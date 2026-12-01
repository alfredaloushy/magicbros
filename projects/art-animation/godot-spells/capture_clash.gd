extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var scene := load("res://clash_workshop.tscn").instantiate() as Node2D
	root.add_child(scene)
	scene.running = false
	var cache := ProjectSettings.globalize_path("res://../.cache/spells/")
	DirAccess.make_dir_recursive_absolute(cache)
	for time in [0.10, 0.28, 0.45]:
		scene.elapsed = scene.CONTACT_TIME + time
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(cache + "clash-%03dms.png" % int(time * 1000)) != OK:
			push_error("Could not capture clash preview")
			quit(1)
			return
	print("Captured three experimental Fireball-clash phases")
	quit()
