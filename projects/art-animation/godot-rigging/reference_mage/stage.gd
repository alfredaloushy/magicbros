extends Control
## Fit source coordinates into a resizable, clipped inspection panel.

var artwork: Node2D

func _ready() -> void:
	clip_contents = true
	resized.connect(fit_artwork)
	call_deferred("fit_artwork")

func fit_artwork() -> void:
	if artwork == null:
		return
	var zoom := minf((size.x - 20.0) / 1293.0, (size.y - 20.0) / 1217.0)
	artwork.scale = Vector2.ONE * zoom
	artwork.position = (size - Vector2(1293, 1217) * zoom) * 0.5
