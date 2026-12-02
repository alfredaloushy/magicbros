extends SceneTree
## Bake one-shot effects or the seamless aiming-gather loop.

const COLUMNS := 4

func _initialize() -> void:
	call_deferred("export_animation")

func export_animation() -> void:
	var specs := [["fireball_impact", Vector2i(80, 80), Vector2i(40, 40), "fireball-impact-v1"], ["fireball_hit", Vector2i(64, 96), Vector2i(32, 64), "fireball-hit-v1"]]
	if OS.get_cmdline_user_args().has("--clash"):
		specs = [["fireball_clash_wave", Vector2i(144, 144), Vector2i(72, 72), "fireball-clash-wave-v1"]]
	if OS.get_cmdline_user_args().has("--launch"):
		specs = [["fireball_launch", Vector2i(64, 56), Vector2i(28, 28), "fireball-launch-v1"]]
	if OS.get_cmdline_user_args().has("--ready"):
		specs = [["fireball_ready", Vector2i(64, 56), Vector2i(32, 28), "fireball-ready-v1"]]
	if OS.get_cmdline_user_args().has("--gust"):
		specs = [["gust_burst", Vector2i(128, 208), Vector2i(12, 104), "gust-burst-v1"], ["gust_hit", Vector2i(72, 80), Vector2i(36, 40), "gust-hit-v1"]]
	for spec in specs:
		if not await bake(spec[0], spec[1], spec[2], spec[3]):
			quit(1)
			return
	quit()

func bake(source: String, size: Vector2i, pivot: Vector2i, stem: String) -> bool:
	var view := SubViewport.new()
	view.size = size
	view.transparent_bg = true
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var effect := load("res://%s.tscn" % source).instantiate() as Node2D
	view.add_child(effect)
	effect.animate = false
	effect.position = Vector2(pivot)
	var frames: int = effect.FRAME_COUNT
	var looping := source == "fireball_ready"
	var first_image: Image
	var atlas := Image.create(size.x * COLUMNS, size.y * (frames / COLUMNS), false, Image.FORMAT_RGBA8)
	atlas.fill(Color.TRANSPARENT)
	for frame in frames:
		effect.progress = float(frame) / float(frames if looping else frames - 1)
		await process_frame
		await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		if frame == 0:
			first_image = image
		var opaque := 0
		for y in size.y:
			for x in size.x:
				var alpha := image.get_pixel(x, y).a
				if alpha != 0.0 and alpha != 1.0:
					push_error("Impact soft alpha at frame %s" % frame)
					return false
				if alpha != 0.0:
					opaque += 1
					if x == 0 or y == 0 or x == size.x - 1 or y == size.y - 1:
						push_error("Impact clipped at frame %s" % frame)
						return false
		if (frame == 0 and opaque == 0) or (not looping and frame == frames - 1 and opaque != 0):
			push_error("Impact must start visible and finish completely transparent")
			return false
		atlas.blit_rect(image, Rect2i(Vector2i.ZERO, size), Vector2i((frame % COLUMNS) * size.x, (frame / COLUMNS) * size.y))
	if looping:
		effect.progress = 1.0
		await process_frame
		await RenderingServer.frame_post_draw
		var ending := view.get_texture().get_image()
		ending.convert(Image.FORMAT_RGBA8)
		if ending.get_data() != first_image.get_data():
			push_error("Loop seam does not match")
			return false
	var destination := ProjectSettings.globalize_path("res://../exports/spells/" + stem)
	DirAccess.make_dir_recursive_absolute(destination.get_base_dir())
	if atlas.save_png(destination + ".png") != OK:
		push_error("Could not save impact atlas")
		return false
	var raw := FileAccess.open(destination + ".rgba", FileAccess.WRITE)
	if raw == null:
		push_error("Could not write " + stem)
		return false
	raw.store_buffer(atlas.get_data())
	raw.close()
	var metadata := {
		"image": stem + ".png", "pixels": stem + ".rgba", "format": "RGBA8",
		"width": atlas.get_width(), "height": atlas.get_height(),
		"frame_width": size.x, "frame_height": size.y,
		"frames": frames, "columns": COLUMNS, "duration_seconds": effect.DURATION,
		"loop": looping,
		"pivot": {"x": pivot.x, "y": pivot.y},
		"source": "../../godot-spells/%s.tscn" % source,
		"timing": "Normalize authoritative effect elapsed time to the clip; never wrap.",
		"scale": "Blast radius / reference_radius for impact; one world unit per pixel for player hit."
	}
	if source in ["fireball_impact", "fireball_clash_wave", "gust_burst"]:
		metadata["reference_radius"] = effect.radius
	if source in ["fireball_launch", "fireball_ready"]:
		metadata["scale"] = "One world unit per native pixel; hand pivot, rotate along cast aim."
	if looping:
		metadata["timing"] = "Loop using authoritative tick time; 24 FPS across four seconds."
		metadata["scale"] = "One world unit per pixel; center on current hand, fixed world orientation."
	if source == "fireball_impact":
		metadata["burst_seconds"] = effect.BURST_SECONDS
	if source == "fireball_clash_wave":
		metadata["accepted"] = true
		metadata["scale"] = "128 world-unit visual reach / reference_radius."
	if source == "gust_burst":
		metadata["scale"] = "Gust radius / reference_radius; caster-body pivot; rotate along cast aim."
	if source == "gust_hit":
		metadata["scale"] = "One world unit per pixel; current player-body pivot; existing forced-launch timer."
	var json := FileAccess.open(destination + ".json", FileAccess.WRITE)
	if json == null:
		push_error("Could not write JSON metadata")
		return false
	json.store_string(JSON.stringify(metadata, "\t") + "\n")
	json.close()
	var rust := FileAccess.open(destination + ".rs", FileAccess.WRITE)
	if rust == null:
		push_error("Could not write Rust metadata")
		return false
	var export_flag := "--export-ready" if looping else "--export-launch" if source == "fireball_launch" else "--export-clash" if source == "fireball_clash_wave" else "--export-impact"
	if source in ["gust_burst", "gust_hit"]:
		export_flag = "--export-gust"
	rust.store_string("// Generated by Godot export_impact.gd; regenerate with spell-godot.sh %s.\n" % export_flag)
	for entry in [["WIDTH", size.x], ["HEIGHT", size.y], ["COLUMNS", COLUMNS], ["FRAMES", frames], ["PIVOT_X", pivot.x], ["PIVOT_Y", pivot.y]]:
		rust.store_string("pub const %s: usize = %d;\n" % entry)
	if source in ["fireball_impact", "fireball_clash_wave", "gust_burst"]:
		rust.store_string("pub const REFERENCE_RADIUS: f32 = %s;\n" % effect.radius)
	rust.store_string("pub const PIXELS: &[u8; WIDTH * HEIGHT * FRAMES * 4] = include_bytes!(\"%s.rgba\");\n" % stem)
	rust.close()
	view.queue_free()
	print("PASS: %s exported %s frames; hard alpha, clear borders, %s" % [stem, frames, "exact loop seam" if looping else "visible onset and transparent ending"])
	return true
