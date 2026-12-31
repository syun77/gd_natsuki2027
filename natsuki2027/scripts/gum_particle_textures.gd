extends RefCounted
## Two shared masks keep the normal and additive passes independently batchable.
static var core := _mask([0.0, 0.5, 1.0], [1.0, 1.0, 0.0])
static var bloom := _mask([0.0, 0.45, 0.7, 1.0], [1.0, 1.0, 0.62, 0.0])

static func _mask(offsets: PackedFloat32Array, alpha: PackedFloat32Array) -> GradientTexture2D:
	var mask := GradientTexture2D.new()
	mask.width = 32
	mask.height = 32
	mask.fill = GradientTexture2D.FILL_RADIAL
	mask.fill_from = Vector2(0.5, 0.5)
	mask.fill_to = Vector2(1.0, 0.5)
	var gradient := Gradient.new()
	var colors := PackedColorArray()
	for value in alpha:
		colors.append(Color(1, 1, 1, value))
	gradient.offsets = offsets
	gradient.colors = colors
	mask.gradient = gradient
	return mask

static func dot(canvas: Node2D, center: Vector2, radius: float, color: Color) -> void:
	var extent := Vector2.ONE * (radius + 0.5)
	canvas.draw_texture_rect(core, Rect2(center - extent, extent * 2.0), false, color)

static func halo(canvas: Node2D, center: Vector2, radius: float, alpha: float) -> void:
	var extent := Vector2.ONE * radius
	canvas.draw_texture_rect(bloom, Rect2(center - extent, extent * 2.0), false, Color(1.0, 0.45, 0.72, alpha * 0.135))
