extends SceneTree
## Actual GPU captures of the burst, player feedback and lingering residue.

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var scene := load("res://impact_workshop.tscn").instantiate() as Node2D
	root.add_child(scene)
	scene.running = false
	var cache := ProjectSettings.globalize_path("res://../.cache/spells/")
	DirAccess.make_dir_recursive_absolute(cache)
	for time in [0.10, 0.45, 0.85]:
		scene.elapsed = scene.FLIGHT_SECONDS + time
		await process_frame
		await RenderingServer.frame_post_draw
		var destination := cache + "impact-%03dms.png" % int(time * 1000)
		if root.get_texture().get_image().save_png(destination) != OK:
			push_error("Could not save " + destination)
			quit(1)
			return
	print("Captured burst, player fire-hit and residue phases in ", cache)
	quit()
