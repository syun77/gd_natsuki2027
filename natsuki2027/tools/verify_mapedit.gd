extends SceneTree
const Exchange = preload("res://addons/mapedit/stage_exchange.gd")

# Run with --headless --editor to exercise the actual scene history.
func _initialize() -> void:
	create_timer(10.0).timeout.connect(func() -> void: quit(1))
	call_deferred("verify")

func verify() -> void:
	var plugin := EditorPlugin.new()
	await verify_title(plugin)
	for path in Exchange.WIDTHS:
		if path == "res://scenes/title.tscn":
			continue
		EditorInterface.open_scene_from_path(path)
		for i in 10:
			await process_frame
		var stage := EditorInterface.get_edited_scene_root()
		assert(stage != null and stage.scene_file_path == path)
		var before := Exchange.snapshot(stage)
		assert(before.layers.OneWayPlatforms.palette == Exchange.ATLAS_PALETTES.OneWayPlatforms)
		assert(before.layers.GumPassBarriers.palette == Exchange.ATLAS_PALETTES.GumPassBarriers)
		assert((stage.get_node("GumPassBarriers") as TileMapLayer).collision_enabled)
		assert((stage.get_node("OneWayPlatforms") as TileMapLayer).collision_enabled)
		assert(before.layers.Foods.palette.size() == 11)
		assert(before.layers.Foods.labels.has("+30秒"))
		assert(not before.layers.Foods.labels.has(""))
		assert(before.layers.Baguettes.labels == ["フランスパン"])
		assert(before.layers.MusicNotes.labels == ["音符"])
		assert(before.layers.GumBoxes.labels == ["軽いブロック"])
		assert(before.layers.Spikes.labels == ["即死トゲ"])
		assert(before.layers.TerrainTiles.palette.has([4, 0, 0, 0]))
		var brick := (stage.get_node("TerrainTiles") as TileMapLayer).tile_set.get_source(4) as TileSetAtlasSource
		assert(brick.texture.get_size() == Vector2(32, 32))
		assert(brick.has_tile(Vector2i.ZERO))
		var data := before.duplicate(true)
		data.base = Exchange.token(before)
		data = JSON.parse_string(JSON.stringify(data))
		assert(Exchange.validate(stage, before, data) == "")
		var no_op := Exchange.diff(before, data)
		assert(no_op.old.is_empty() and no_op.next.is_empty() and no_op.markers.is_empty())
		assert(no_op.checkpoints_added.is_empty() and no_op.checkpoints_removed.is_empty())
		var invalid := data.duplicate(true)
		invalid.cells.append(invalid.cells[0])
		assert(Exchange.validate(stage, before, invalid).contains("Duplicate"))
		invalid = data.duplicate(true)
		invalid.cells[0].tile[0] = 999
		assert(Exchange.validate(stage, before, invalid).contains("Unknown"))
		invalid = data.duplicate(true)
		invalid.stage = "res://other.tscn"
		assert(Exchange.validate(stage, before, invalid).contains("match"))
		data.cells.remove_at(0)
		var one_up_cell := Vector2i(5, 5)
		var foods := stage.get_node("Foods") as TileMapLayer
		assert(foods.get_cell_source_id(one_up_cell) == -1)
		data.cells.append({"kind": "Foods", "x": 5, "y": 5, "tile": [0, 0, 0, 5]})
		for kind in ["Baguettes", "MusicNotes", "GumBoxes", "Spikes"]:
			data.cells.append({"kind": kind, "x": 5, "y": 5, "tile": [0, 0, 0, 0]})
		data.cells.append({"kind": "GumPassBarriers", "x": 5, "y": 5, "tile": [3, 0, 0, 0]})
		data.markers["PlacementMarkers/PlayerSpawn"][0] += 32
		var checkpoints := stage.get_node("Checkpoints")
		var old_checkpoints := checkpoints.get_children()
		var old_checkpoint := str(stage.get_path_to(old_checkpoints[0]))
		data.markers.erase(old_checkpoint)
		var new_names: Array[String] = []
		var number := 1
		for x in [336.0, 528.0]:
			while checkpoints.has_node("CheckpointMapEdit_%d" % number):
				number += 1
			var checkpoint_name := "CheckpointMapEdit_%d" % number
			new_names.append(checkpoint_name)
			data.markers["Checkpoints/" + checkpoint_name] = [x, 576.0]
			number += 1
		assert(Exchange.validate(stage, before, data) == "")
		var stale := data.duplicate(true)
		stale.base = "stale"
		assert(Exchange.validate(stage, before, stale) == Exchange.STALE)
		var recovered := Exchange.checkpoint_additions_only(before, stale)
		assert(Exchange.validate(stage, before, recovered) == "")
		var recovered_changes := Exchange.diff(before, recovered)
		assert(recovered_changes.old.is_empty() and recovered_changes.next.is_empty())
		assert(recovered_changes.markers.is_empty() and recovered_changes.checkpoints_removed.is_empty())
		assert(recovered_changes.checkpoints_added.size() == 2)
		stale.source = {"cells": before.cells, "markers": before.markers, "movingPlatforms": before.movingPlatforms}
		var newer := before.duplicate(true)
		newer.markers["PlacementMarkers/Exit"][1] -= 32.0
		var combined := Exchange.merge_stale(stage, newer, stale)
		assert(combined.has("data"))
		assert(combined.data.markers["PlacementMarkers/Exit"] == newer.markers["PlacementMarkers/Exit"])
		assert(combined.data.markers["PlacementMarkers/PlayerSpawn"] == stale.markers["PlacementMarkers/PlayerSpawn"])
		newer.markers["PlacementMarkers/PlayerSpawn"][0] -= 32.0
		assert(Exchange.merge_stale(stage, newer, stale).has("error"))
		var after_send: Dictionary = combined.data
		var reverted := stale.duplicate(true)
		reverted.source = {"cells": stale.cells, "markers": stale.markers, "movingPlatforms": stale.movingPlatforms}
		reverted.cells = before.cells
		reverted.markers = before.markers.duplicate(true)
		# Keep the checkpoint set from the applied send. This test reverts tiles and the spawn.
		for marker_path in reverted.markers.keys():
			if marker_path.begins_with("Checkpoints/"):
				reverted.markers.erase(marker_path)
		for marker_path in stale.markers:
			if marker_path.begins_with("Checkpoints/"):
				reverted.markers[marker_path] = stale.markers[marker_path]
		var repeated := Exchange.merge_stale(stage, after_send, reverted)
		assert(repeated.has("data"))
		assert(repeated.data.cells.size() == before.cells.size())
		assert(repeated.data.markers["PlacementMarkers/PlayerSpawn"] == before.markers["PlacementMarkers/PlayerSpawn"])
		assert(repeated.data.markers["PlacementMarkers/Exit"] == newer.markers["PlacementMarkers/Exit"])
		var changes := Exchange.diff(before, data)
		assert(changes.checkpoints_removed == [old_checkpoint] and changes.checkpoints_added.size() == 2)
		assert(changes.terrain_changed)
		var history := plugin.get_undo_redo()
		var old_shapes := stage.get_node("Terrain").get_children()
		var old_children := stage.get_children()
		var decor := stage.get_node_or_null("BackgroundDecor") as TileMapLayer
		var decor_data := decor.tile_map_data if decor else PackedByteArray()
		Exchange.commit(history, stage, changes)
		assert(Exchange.snapshot(stage).cells.size() == data.cells.size())
		assert(foods.get_cell_alternative_tile(one_up_cell) == 5)
		for kind in ["Baguettes", "MusicNotes", "GumBoxes", "Spikes"]:
			assert(stage.get_node(kind).get_cell_source_id(one_up_cell) == 0)
		assert(stage.get_node("GumPassBarriers").get_cell_source_id(one_up_cell) == 3)
		assert(Exchange.snapshot(stage).markers == data.markers)
		assert(checkpoints.get_child_count() == old_checkpoints.size() + 1)
		for name in new_names:
			var checkpoint := checkpoints.get_node(name)
			assert(checkpoint.owner == stage and checkpoint.has_signal("reached"))
			assert(checkpoint.scene_file_path == "res://scenes/props/checkpoint.tscn")
		var packed := PackedScene.new()
		assert(packed.pack(stage) == OK)
		var copy := packed.instantiate()
		assert(copy.has_node("Checkpoints/" + new_names[1]))
		assert(copy.get_node("GumPassBarriers").get_cell_source_id(one_up_cell) == 3)
		var boxes := copy.get_node("GumBoxes") as TileMapLayer
		assert(boxes.get_cell_source_id(one_up_cell) == 0)
		var box_source := boxes.tile_set.get_source(0) as TileSetScenesCollectionSource
		var box := box_source.get_scene_tile_scene(0).instantiate() as RigidBody2D
		assert(box.collision_layer == 4 and is_equal_approx(box.mass, 0.4))
		box.free()
		copy.free()
		assert(not decor or decor.tile_map_data == decor_data)
		for child in stage.get_children():
			if child is Line2D and str(child.name).begins_with("Rim"):
				assert(child.owner == stage)
		assert(Exchange.validate(stage, Exchange.snapshot(stage), data).contains("changed"))
		var terrain_cells := {}
		for shape in stage.get_node("Terrain").get_children():
			assert(shape.owner == stage)
			var size: Vector2 = shape.shape.size
			var start := Vector2i((shape.position - size / 2) / 32)
			for y in int(size.y / 32):
				for x in int(size.x / 32):
					var pos := start + Vector2i(x, y)
					assert(not terrain_cells.has(pos))
					terrain_cells[pos] = true
		assert(terrain_cells == changes.terrain)
		var scene_history := history.get_history_undo_redo(history.get_object_history_id(stage))
		assert(scene_history.undo())
		assert(Exchange.snapshot(stage) == before)
		assert(stage.get_node("Terrain").get_children() == old_shapes)
		assert(stage.get_children() == old_children)
		assert(checkpoints.get_children() == old_checkpoints)
		assert(scene_history.redo())
		assert(stage.get_node("GumPassBarriers").get_cell_source_id(one_up_cell) == 3)
		assert(Exchange.snapshot(stage).markers == data.markers)
		assert(Exchange.snapshot(stage).cells.size() == data.cells.size())
		assert(foods.get_cell_alternative_tile(one_up_cell) == 5)
		for kind in ["Baguettes", "MusicNotes", "GumBoxes", "Spikes"]:
			assert(stage.get_node(kind).get_cell_source_id(one_up_cell) == 0)
		assert(scene_history.undo())
		print("MAPEDIT PASS ", path)
	plugin.free()
	quit()

func verify_title(plugin: EditorPlugin) -> void:
	EditorInterface.open_scene_from_path("res://scenes/title.tscn")
	for i in 10:
		await process_frame
	var stage := EditorInterface.get_edited_scene_root()
	assert(stage.scene_file_path == "res://scenes/title.tscn")
	var before := Exchange.snapshot(stage)
	assert(before.width == 40 and before.height == 24)
	assert(before.layers.keys().size() == 4)
	var data := before.duplicate(true)
	data.base = Exchange.token(before)
	data.source = {"cells": before.cells, "markers": before.markers, "movingPlatforms": before.movingPlatforms}
	assert(Exchange.validate(stage, before, JSON.parse_string(JSON.stringify(data))) == "")
	var noop := Exchange.diff(before, data)
	assert(not noop.terrain_changed and noop.next.is_empty() and noop.markers.is_empty())
	FileAccess.open("/tmp/mapedit-title.json", FileAccess.WRITE).store_string(JSON.stringify(data))
	var invalid := data.duplicate(true)
	invalid.cells.append({"kind": "TerrainTiles", "x": 40, "y": 10, "tile": [0, 9, 3, 0]})
	assert(Exchange.validate(stage, before, invalid).contains("outside"))
	data.cells = data.cells.filter(func(cell: Dictionary) -> bool: return not (cell.kind == "TerrainTiles" and cell.x == 9 and cell.y == 13))
	data.cells.append({"kind": "TerrainTiles", "x": 6, "y": 18, "tile": [0, 9, 3, 0]})
	data.cells.append({"kind": "GumAnchors", "x": 6, "y": 15, "tile": [2, 0, 0, 0]})
	data.cells.append({"kind": "OneWayPlatforms", "x": 10, "y": 18, "tile": [1, 3, 0, 0]})
	data.markers["PlacementMarkers/PlayerSpawn"] = [192.0, 672.0]
	data.markers["PlacementMarkers/Exit"] = [1152.0, 608.0]
	data.markers["Checkpoints/CheckpointMapEdit_1"] = [640.0, 672.0]
	data.movingPlatforms.append({"id": "title_lift", "x": 18, "y": 18, "direction": "up", "travel_cells": 2, "width_cells": 2, "speed": 64.0, "endpoint_wait": 0.0})
	assert(Exchange.validate(stage, before, data) == "")
	var changes := Exchange.diff(before, data)
	var history := plugin.get_undo_redo()
	var old_shapes := stage.get_node("Terrain").get_children()
	var label := stage.get_node("TitleLabel")
	Exchange.commit(history, stage, changes)
	assert(Exchange.snapshot(stage).markers == data.markers)
	assert(Exchange.snapshot(stage).cells.size() == data.cells.size())
	assert(stage.get_node("TerrainTiles").get_cell_source_id(Vector2i(9, 13)) == -1)
	assert(stage.get_node("GumAnchors").get_cell_source_id(Vector2i(6, 15)) == 2)
	var covered := {}
	for shape in stage.get_node("Terrain").get_children():
		var size: Vector2 = shape.shape.size
		var origin := Vector2i((shape.position - size / 2) / 32)
		for y in int(size.y / 32):
			for x in int(size.x / 32):
				covered[origin + Vector2i(x, y)] = true
	assert(covered == changes.terrain)
	var packed := PackedScene.new()
	assert(packed.pack(stage) == OK)
	var copy := packed.instantiate()
	assert(copy.get_node("PlacementMarkers/PlayerSpawn").position == Vector2(192, 672))
	assert(copy.has_node("Checkpoints/CheckpointMapEdit_1"))
	assert(copy.get_node("MovingPlatforms").get_child_count() == before.movingPlatforms.size() + 1)
	assert(copy.has_node("MovingPlatforms/Platform_title_lift"))
	copy.free()
	assert(stage.get_node("TitleLabel") == label)
	var undo := history.get_history_undo_redo(history.get_object_history_id(stage))
	assert(undo.undo())
	assert(Exchange.snapshot(stage) == before and stage.get_node("Terrain").get_children() == old_shapes)
	assert(undo.redo())
	assert(Exchange.snapshot(stage).markers == data.markers)
	assert(undo.undo())
	print("MAPEDIT PASS res://scenes/title.tscn copy/transfer/terrain/markers/platforms/pack/undo/redo")
