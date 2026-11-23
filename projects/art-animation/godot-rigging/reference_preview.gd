extends Control
## Authoring preview: live/reference comparison, playback and isolated cutouts.

const RIG := preload("res://reference_mage/reference_mage.tscn")
const STAGE := preload("res://reference_mage/stage.gd")
var rig: Node2D
var player: AnimationPlayer
var timeline: HSlider
var play_button: Button
var comparison: HBoxContainer
var parts_scroll: ScrollContainer
var status: Label
var pose_label: Label
var mode: OptionButton
var frame_count := 0
var capture := false

func label(text: String, font_size: int = 16, color := Color("bec6d3")) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	return node

func button(text: String, action: Callable) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size.y = 40
	node.pressed.connect(action)
	return node

func panel() -> PanelContainer:
	var node := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("151c29")
	style.border_color = Color("2b3546")
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	node.add_theme_stylebox_override("panel", style)
	return node

func slider(parent: VBoxContainer, title: String, low: float, high: float, value: float, action: Callable) -> HSlider:
	parent.add_child(label(title, 14))
	var node := HSlider.new()
	node.min_value = low
	node.max_value = high
	node.step = 0.01
	node.value = value
	node.value_changed.connect(action)
	parent.add_child(node)
	return node

func make_stage(parent: HBoxContainer, title: String, is_rig: bool) -> void:
	var card := panel()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(card)
	var column := VBoxContainer.new()
	card.add_child(column)
	column.add_child(label(title, 15, Color("f1cb80") if is_rig else Color("8da0b8")))
	var stage := Control.new()
	stage.set_script(STAGE)
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(stage)
	if is_rig:
		rig = RIG.instantiate()
		stage.artwork = rig
		stage.add_child(rig)
		player = rig.get_node("AnimationPlayer")
		pose_label = label("4-second resting loop", 14)
		column.add_child(pose_label)
	else:
		var reference := Sprite2D.new()
		reference.texture = preload("res://reference_mage/source.png")
		reference.centered = false
		reference.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		stage.artwork = reference
		stage.add_child(reference)
		column.add_child(label("Original · unmodified artwork", 14))

func make_parts_grid(parent: Control) -> void:
	parts_scroll = ScrollContainer.new()
	parts_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(parts_scroll)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	parts_scroll.add_child(grid)
	for part in rig.get_node("Parts").get_children():
		var card := panel()
		card.custom_minimum_size = Vector2(205, 160)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(card)
		var column := VBoxContainer.new()
		card.add_child(column)
		var texture := TextureRect.new()
		texture.texture = part.texture
		texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		texture.custom_minimum_size = Vector2(160, 112)
		texture.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(texture)
		column.add_child(label(part.get_meta("label"), 13))
	parts_scroll.hide()

func _ready() -> void:
	capture = "--capture-reference" in OS.get_cmdline_user_args()
	var background := ColorRect.new()
	background.color = Color("0d121c")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	margin.add_child(page)
	page.add_child(label("WILD MAGIC ACADEMY  /  CHARACTER WORKSHOP", 13, Color("e2b66e")))
	page.add_child(label("The reference mage, in motion.", 30, Color("f4f0e8")))
	page.add_child(label("Original artwork · separate costume and body parts · connected motion", 15))
	var content := HBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 16)
	page.add_child(content)
	var workspace := VBoxContainer.new()
	workspace.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(workspace)
	comparison = HBoxContainer.new()
	comparison.size_flags_vertical = Control.SIZE_EXPAND_FILL
	comparison.add_theme_constant_override("separation", 12)
	workspace.add_child(comparison)
	make_stage(comparison, "ASSEMBLED RIG", true)
	make_stage(comparison, "REFERENCE", false)
	make_parts_grid(workspace)
	var controls_card := panel()
	controls_card.custom_minimum_size.x = 260
	content.add_child(controls_card)
	var controls := VBoxContainer.new()
	controls.add_theme_constant_override("separation", 12)
	controls_card.add_child(controls)
	controls.add_child(label("INSPECT & ANIMATE", 16, Color("f4f0e8")))
	mode = OptionButton.new()
	mode.add_item("Assembled + reference")
	mode.add_item("Separated parts")
	mode.item_selected.connect(func(index: int):
		comparison.visible = index == 0
		parts_scroll.visible = index == 1)
	controls.add_child(mode)
	play_button = button("Pause animation", toggle_play)
	controls.add_child(play_button)
	controls.add_child(button("Exact reference pose", show_neutral))
	controls.add_child(button("Restart idle", restart))
	slider(controls, "Motion strength", 0.0, 1.5, 1.0, func(value: float): rig.strength = value)
	slider(controls, "Playback speed", 0.25, 1.5, 1.0, func(value: float): player.speed_scale = value)
	timeline = slider(controls, "Scrub the 4-second loop", 0.0, 4.0, 0.0, func(value: float):
		player.play("idle")
		player.pause()
		player.seek(value, true)
		rig.apply_pose()
		pose_label.text = "Scrubbed idle   ·   %.2f / 4.00 s" % value
		play_button.text = "Play animation")
	controls.add_child(label("Isolate a part", 14))
	var isolate := OptionButton.new()
	isolate.add_item("All parts")
	for part in rig.get_node("Parts").get_children():
		isolate.add_item(part.get_meta("label"))
	isolate.item_selected.connect(func(index: int):
		for i in rig.get_node("Parts").get_child_count():
			rig.get_node("Parts").get_child(i).visible = index == 0 or i == index - 1)
	controls.add_child(isolate)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	controls.add_child(spacer)
	status = label("19 individual parts\nShared, continuous joints\nFeet stay planted", 14, Color("89c9ae"))
	controls.add_child(status)
	page.add_child(label("Breathing · delayed head motion · cape sway · hat follow-through", 14, Color("8696ae")))

func toggle_play() -> void:
	if player.is_playing():
		player.pause()
		play_button.text = "Play animation"
	else:
		player.play("idle")
		play_button.text = "Pause animation"

func show_neutral() -> void:
	rig.neutral()
	timeline.set_value_no_signal(0.0)
	play_button.text = "Play animation"
	pose_label.text = "Exact reference pose"

func restart() -> void:
	rig.neutral()
	player.play("idle")
	player.seek(0.0, true)
	play_button.text = "Pause animation"
	pose_label.text = "4-second resting loop"

func _process(_delta: float) -> void:
	if player == null:
		return
	if player.is_playing():
		timeline.set_value_no_signal(player.current_animation_position)
		pose_label.text = "Resting idle   ·   %.2f / 4.00 s" % player.current_animation_position
	frame_count += 1
	if capture and frame_count in [60, 90, 120]:
		if frame_count == 90:
			show_neutral()
		elif frame_count == 120:
			comparison.hide()
			parts_scroll.show()
			mode.select(1)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../.cache/reference-mage-%s.png" % frame_count))
		if frame_count == 120:
			get_tree().quit()
