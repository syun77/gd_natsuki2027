extends RefCounted
## Collision-derived static polygon union boundary and visibility queries.
var polygons: Array[PackedVector2Array] = []
var corners: Array[Dictionary] = []
var unsupported := false
var _bounds: Array[Rect2] = []
var _shapes: Array[CollisionShape2D] = []
var _root_id := 0
var _signature: Array = []

func _on_tree_node_changed(node: Node) -> void:
	if node is CollisionShape2D and (node.get_parent() is StaticBody2D or node in _shapes):
		_root_id = 0

func _collect_candidates(root: Node) -> void:
	if root.is_inside_tree() and _root_id == root.get_instance_id():
		return
	_shapes.clear()
	_collect(root, _shapes)
	_root_id = 0
	if root.is_inside_tree():
		_root_id = root.get_instance_id()
		var tree := root.get_tree()
		if not tree.node_added.is_connected(_on_tree_node_changed):
			tree.node_added.connect(_on_tree_node_changed)
			tree.node_removed.connect(_on_tree_node_changed)

func refresh(root: Node, clearance: float) -> bool:
	# Transforms, masks and shape edits can change without tree notifications.
	_collect_candidates(root)
	var key := [clearance]
	var shapes: Array[CollisionShape2D] = []
	for node in _shapes:
		if node.disabled or node.shape == null or not (node.get_parent().collision_layer & 5):
			continue
		shapes.append(node)
		key.append(node.get_instance_id())
		key.append(node.global_transform)
		key.append(node.shape)
		if node.shape is RectangleShape2D:
			key.append(node.shape.size)
		elif node.shape is ConvexPolygonShape2D:
			key.append(node.shape.points)
	if key == _signature:
		return false
	_signature = key
	_bounds.clear()
	polygons.clear()
	corners.clear()
	unsupported = false
	for node in shapes:
		var points := PackedVector2Array()
		if node.shape is RectangleShape2D:
			var half: Vector2 = node.shape.size / 2.0
			points = PackedVector2Array([Vector2(-half.x, -half.y), Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)])
		elif node.shape is ConvexPolygonShape2D:
			points = node.shape.points
		else:
			unsupported = true
			continue
		if points.size() < 3:
			unsupported = true
			continue
		for i in points.size():
			points[i] = node.global_transform * points[i]
		if Geometry2D.is_polygon_clockwise(points):
			points.reverse()
		polygons.append(points)
		var bounds := Rect2(points[0], Vector2.ZERO)
		for point in points:
			bounds = bounds.expand(point)
		_bounds.append(bounds.grow(0.01))
	_build_corners(clearance)
	return true

func _collect(node: Node, result: Array[CollisionShape2D]) -> void:
	if node is CollisionShape2D and node.get_parent() is StaticBody2D:
		result.append(node)
	for child in node.get_children():
		_collect(child, result)

func inside(point: Vector2) -> bool:
	for index in polygons.size():
		if _bounds[index].has_point(point) and _contains(point, polygons[index]):
			return true
	return false

func _build_corners(clearance: float) -> void:
	# Split all collision edges at intersections; remove internal/shared edges.
	var edges: Array[Dictionary] = []
	for polygon in polygons:
		for i in polygon.size():
			var a := polygon[i]
			var b := polygon[(i + 1) % polygon.size()]
			var cuts: Array[Vector2] = [a, b]
			var edge_bounds := Rect2(a, b - a).abs()
			for index in polygons.size():
				if not _bounds[index].intersects(edge_bounds, true):
					continue
				var other := polygons[index]
				for j in other.size():
					var c := other[j]
					var d := other[(j + 1) % other.size()]
					var hit = Geometry2D.segment_intersects_segment(a, b, c, d)
					if hit != null:
						cuts.append(hit)
					for point in [c, d]:
						if Geometry2D.get_closest_point_to_segment(point, a, b).distance_to(point) < 0.001:
							cuts.append(point)
			cuts.sort_custom(func(x: Vector2, y: Vector2): return a.distance_squared_to(x) < a.distance_squared_to(y))
			var outward := Vector2((b-a).y, -(b-a).x).normalized()
			for j in range(cuts.size() - 1):
				if cuts[j].distance_to(cuts[j+1]) < 0.001:
					continue
				var mid := (cuts[j] + cuts[j+1]) / 2
				if not inside(mid + outward * 0.01):
					edges.append({"a": cuts[j], "b": cuts[j+1], "normal": outward})
	for edge in edges:
		for next in edges:
			if edge.b.distance_to(next.a) > 0.001:
				continue
			if (edge.b-edge.a).cross(next.b-next.a) <= 0.001:
				continue
			var normal: Vector2 = (edge.normal + next.normal).normalized()
			var point: Vector2 = edge.b + normal * clearance / maxf(normal.dot(edge.normal), 0.1)
			if inside(point):
				continue
			var duplicate := false
			for corner in corners:
				if corner.position.distance_to(point) < 0.001:
					duplicate = true
			if not duplicate:
				corners.append({"position": point, "vertex": edge.b, "normal": normal})
	corners.sort_custom(func(a: Dictionary, b: Dictionary): return a.position.x < b.position.x if not is_equal_approx(a.position.x, b.position.x) else a.position.y < b.position.y)

func visible(a: Vector2, b: Vector2, margin := 0.0) -> bool:
	if a.distance_to(b) < 0.001:
		return true
	var segment_bounds := Rect2(a, b - a).abs()
	var direction := (b-a).normalized()
	for index in polygons.size():
		# Expanded miter corners may extend beyond the original bounding box.
		if margin <= 0.0 and not _bounds[index].intersects(segment_bounds, true):
			continue
		var polygon := polygons[index]
		var tests: Array[PackedVector2Array] = [polygon]
		if margin > 0.0:
			tests = []
			for expanded in Geometry2D.offset_polygon(polygon, margin, Geometry2D.JOIN_MITER):
				tests.append(expanded)
		for test in tests:
			# Only boundary endpoints get a tolerance, never an entire collider.
			var start := a
			var end := b
			if _boundary_distance(a, polygon) <= margin + 0.01:
				start += direction * minf(margin * 3.0 + 0.02, a.distance_to(b) * 0.1)
			if _boundary_distance(b, polygon) <= margin + 0.01:
				end -= direction * minf(margin * 3.0 + 0.02, a.distance_to(b) * 0.1)
			var cuts: Array[float] = [0.0, 1.0]
			for i in test.size():
				var hit = Geometry2D.segment_intersects_segment(start, end, test[i], test[(i+1)%test.size()])
				if hit != null:
					cuts.append(start.distance_to(hit) / maxf(start.distance_to(end), 0.001))
			cuts.sort()
			for i in range(cuts.size()-1):
				if cuts[i+1] - cuts[i] > 0.000001 and _contains(start.lerp(end, (cuts[i]+cuts[i+1])/2), test):
					return false
	return true

func _boundary_distance(point: Vector2, polygon: PackedVector2Array) -> float:
	var distance := INF
	for i in polygon.size():
		distance = minf(distance, Geometry2D.get_closest_point_to_segment(point, polygon[i], polygon[(i+1)%polygon.size()]).distance_to(point))
	return distance

func _contains(point: Vector2, polygon: PackedVector2Array) -> bool:
	# All registered polygons are convex and counterclockwise. Work relative to
	# each edge; absolute-coordinate ray parity loses boundary precision far from 0.
	for i in polygon.size():
		var edge := polygon[(i + 1) % polygon.size()] - polygon[i]
		var relative := point - polygon[i]
		if float(edge.x) * float(relative.y) - float(edge.y) * float(relative.x) < -0.00001:
			return false
	return true

func contact_endpoint(point: Vector2, tolerance: float) -> Vector2:
	if not inside(point):
		return point
	var result := point
	var nearest := tolerance
	# Only exposed union edges can resolve contact; internal seams are not exits.
	for polygon in polygons:
		for i in polygon.size():
			var a := polygon[i]
			var b := polygon[(i + 1) % polygon.size()]
			var outward := Vector2((b-a).y, -(b-a).x).normalized()
			var candidate := Geometry2D.get_closest_point_to_segment(point, a, b) + outward * 0.01
			var distance := point.distance_to(candidate)
			if distance <= nearest and not inside(candidate):
				nearest = distance
				result = candidate
	return result
