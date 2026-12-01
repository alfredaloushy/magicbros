extends SceneTree
## Capture the actual GPU-rendered workshop to the ignored art cache.

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var scene := load("res://workshop.tscn").instantiate() as Node2D
	root.add_child(scene)
	scene.running = false
	scene.get_node("Study").elapsed = 0.25
	scene.get_node("Flight").elapsed = 0.25
	scene.travel_time = 0.8
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var destination := ProjectSettings.globalize_path("res://../.cache/spells/fireball-flight.png")
	DirAccess.make_dir_recursive_absolute(destination.get_base_dir())
	var result := image.save_png(destination)
	if result != OK:
		push_error("Could not save Fireball capture: %s" % result)
		quit(1)
		return
	print("Captured Fireball workshop: ", destination)
	quit()
