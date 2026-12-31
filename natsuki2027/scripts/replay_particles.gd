extends Node2D
const Dots = preload("res://scripts/gum_particle_textures.gd")
var circles: Array = []

func _draw() -> void:
	for circle in circles:
		Dots.dot(self, circle[0], circle[1], circle[2])
