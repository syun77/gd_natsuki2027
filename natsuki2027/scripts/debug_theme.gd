@tool
extends Theme

const FONT_PATH := "res://assets/fonts/PixelMplus12-Regular.ttf"

func _init() -> void:
	# The editor initializes the project theme before the first font import.
	if ResourceLoader.exists(FONT_PATH):
		default_font = load(FONT_PATH)
