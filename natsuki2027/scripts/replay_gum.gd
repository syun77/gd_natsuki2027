extends Node2D
## Draw the recorded ribbon; no connection state or physics is reconstructed.
var data: Dictionary = {}
@onready var ribbon := preload("res://scripts/gum_ribbon.gd").new()

func _ready() -> void:
	add_child(ribbon, false, Node.INTERNAL_MODE_BACK)

func _draw() -> void:
	if data.is_empty():
		ribbon.hide()
		return
	if data.ready:
		ribbon.hide()
		draw_dashed_line(data.points[0], data.endpoint, data.color, data.width, data.dash)
		draw_arc(data.endpoint, data.reticle_radius, 0, TAU, 20, data.color, data.reticle_width)
		return
	ribbon.paint(self, data.points, data.pivots, data.endpoint, data.color, data.width,
			data.glow_radius, data.glow_opacity, data.core)
