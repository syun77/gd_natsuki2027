extends Line2D
## Bake cumulative Gaussian coverage across the ribbon and its round markers.
var markers := PackedVector2Array()
var tip := Vector2.ZERO
var radius := 0.0
var pivot_mask: GradientTexture2D
var tip_mask: GradientTexture2D
# Half-pixel steps cover all exported widths without baking a texture each frame.
var strips: Dictionary[float, GradientTexture2D] = {}
const PEAK := 1.59
const SAMPLES := 24

func _init() -> void:
	hide()
	name = "GumBloom"
	show_behind_parent = true
	texture_mode = Line2D.LINE_TEXTURE_STRETCH
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = additive

func paint(canvas: Node2D, path: PackedVector2Array, pivots: PackedVector2Array, endpoint: Vector2,
		tint: Color, thickness: float, spread: float, opacity: float, brightness: float) -> void:
	_update_glow(path, pivots, endpoint, tint, thickness, spread, opacity)
	_shape(canvas, path, pivots, endpoint, tint, thickness, 1.0)
	var core := tint.lerp(Color(1, 1, 1, tint.a), brightness)
	_shape(canvas, path, pivots, endpoint, core, maxf(1.0, thickness * 0.75), 0.4)

func _shape(canvas: Node2D, path: PackedVector2Array, pivots: PackedVector2Array, endpoint: Vector2,
		tint: Color, thickness: float, marker_scale: float) -> void:
	if path.size() > 1:
		canvas.draw_polyline(path, tint, thickness, true)
	for pivot in pivots:
		canvas.draw_circle(pivot, 3.0 * marker_scale, tint, true, -1.0, true)
	canvas.draw_circle(endpoint, 5.0 * marker_scale, tint, true, -1.0, true)

func _update_glow(path: PackedVector2Array, pivots: PackedVector2Array, endpoint: Vector2,
		tint: Color, thickness: float, spread: float, opacity: float) -> void:
	if spread <= 0.0 or opacity <= 0.0:
		hide()
		return
	if radius != spread:
		radius = spread
		pivot_mask = _mask(3.0, true)
		tip_mask = _mask(5.0, true)
		strips.clear()
	var edge := snappedf(thickness * 0.5, 0.5)
	if not strips.has(edge):
		strips[edge] = _mask(edge, false)
	texture = strips[edge]
	width = thickness + 2.0 * spread
	points = path
	markers = pivots
	tip = endpoint
	self_modulate = Color(tint, tint.a * opacity * PEAK)
	show()
	queue_redraw()

func _mask(edge: float, radial: bool) -> GradientTexture2D:
	var mask := GradientTexture2D.new()
	mask.width = 64 if radial else 2
	mask.height = 64
	mask.fill_from = Vector2(0.5, 0.5)
	mask.fill_to = Vector2(0.5, 1.0)
	mask.fill = GradientTexture2D.FILL_RADIAL if radial else GradientTexture2D.FILL_LINEAR
	mask.repeat = GradientTexture2D.REPEAT_NONE if radial else GradientTexture2D.REPEAT_MIRROR
	var gradient := Gradient.new()
	gradient.set_color(1, Color(1, 1, 1, 0))
	gradient.set_color(0, Color.WHITE)
	var coverage := 0.0
	for i in range(SAMPLES, 0, -1):
		var fraction := i / float(SAMPLES)
		coverage += exp(-4.5 * fraction * fraction) / 6.0
		gradient.add_point((edge + radius * (fraction - 0.5 / float(SAMPLES))) / (edge + radius), Color(1, 1, 1, coverage / PEAK))
	mask.gradient = gradient
	return mask

func _draw() -> void:
	if not tip_mask:
		return
	for point in markers:
		_marker(point, 3.0 + radius, pivot_mask)
	_marker(tip, 5.0 + radius, tip_mask)

func _marker(center: Vector2, extent: float, mask: Texture2D) -> void:
	var offset := Vector2.ONE * extent
	draw_texture_rect(mask, Rect2(center - offset, offset * 2.0), false)
