extends RefCounted
## Stage-local, pausable clock. Only presentation callbacks are scheduled here.
const CheckpointEffect = preload("res://scripts/checkpoint_effect.gd")
const COLUMN := 512.0
const PADDING := 96.0 # Includes the checkpoint burst above its feet and sprite edges.

class Loop:
	var node: Node2D
	var last_update: float
	var advance: Callable

	func update(view: Rect2, now: float, delta: float) -> void:
		if node.visible and view.has_point(node.global_position):
			advance.call(delta + (now - last_update))
			last_update = now + delta

var _columns: Dictionary[int, Array] = {}
var _movable: Array[Loop] = []
var _time := 0.0
var checkpoint_phase := 0.0

func track(node: Node2D, advance: Callable, movable := false) -> void:
	var loop := Loop.new()
	loop.node = node
	loop.advance = advance
	loop.last_update = _time
	node.set_process(false)
	if node is CheckpointEffect:
		node.stage_clock = self
	var bucket: Array = _movable
	if not movable:
		var column := floori(node.global_position.x / COLUMN)
		if not _columns.has(column):
			_columns[column] = []
		bucket = _columns[column]
	bucket.append(loop)
	node.tree_exiting.connect(bucket.erase.bind(loop), CONNECT_ONE_SHOT)

func restart(node: Node2D) -> void:
	var column := floori(node.global_position.x / COLUMN)
	for loop: Loop in _columns.get(column, []):
		if loop.node == node:
			loop.last_update = _time
			return

func step(delta: float, view: Rect2) -> void:
	# Unactivated flags share one phase. Accumulate in the same order as the
	# standalone animation so re-entry at a frame boundary picks the same cell.
	checkpoint_phase = fposmod(checkpoint_phase + delta, CheckpointEffect.LOOP_SECONDS)
	var padded := view.grow(PADDING)
	for column in range(floori(padded.position.x / COLUMN), floori(padded.end.x / COLUMN) + 1):
		if _columns.has(column):
			for loop: Loop in _columns[column]:
				loop.update(padded, _time, delta)
	# A canceled reel can leave a hat in a different column.
	for loop in _movable:
		loop.update(padded, _time, delta)
	_time += delta
