extends SceneTree
var failures := 0
const Layout = preload("res://scripts/stage_layout.gd")
func _initialize() -> void:
	call_deferred("verify")
func check(value: bool, message: String) -> void:
	if not value:
		push_error(message)
		failures += 1
func ticks(count := 4) -> void:
	for i in count:
		await physics_frame
func verify_visual_clock() -> void:
	var clock = preload("res://scripts/stage_visuals.gd").new()
	var note = load("res://scenes/items/music_note.tscn").instantiate()
	var hat = load("res://scenes/items/one_up.tscn").instantiate()
	var point = load("res://scenes/props/checkpoint.tscn").instantiate()
	for node in [note, hat, point]:
		node.position = Vector2(4000, 300)
		root.add_child(node)
	var idle = hat.idle_effect
	var effect = point.get_node("Effect")
	clock.track(note, note.advance_visual)
	clock.track(idle, idle.advance_visual, true)
	clock.track(effect, effect.advance_visual)
	var note_phase: float = note.turn_elapsed
	var hat_phase: float = idle.elapsed
	var view := Rect2(0, 0, 1280, 768)
	clock.step(1.25, view)
	check(note.turn_elapsed == note_phase and idle.elapsed == hat_phase and effect.loop_elapsed == 0, "Distant visuals do not advance")
	check(note.monitoring and hat.monitoring and point.monitoring, "Off-screen sensors stay active")
	clock.restart(effect)
	point.activate()
	hat.being_pulled = true
	hat.position = Vector2(500, 300)
	clock.step(0.125, view)
	hat.being_pulled = false
	clock.step(0.125, view)
	check(is_equal_approx(idle.elapsed, fposmod(hat_phase + 1.5, 2.0)), "Canceled reel follows the new column and catches up")
	view.position.x = 4001
	clock.step(0.125, view)
	check(is_equal_approx(note.turn_elapsed, fposmod(note_phase + 1.625, 4.0)), "Partial sprite at the edge resumes in phase")
	check(effect.burst_playing and effect.burst.frame == 11, "Activation starts its own clock while offscreen")
	clock.step(2.0, Rect2(0, 0, 100, 100))
	clock.step(0.1, view)
	check(not effect.burst_playing and effect.idle.visible, "Expired activation never restarts on re-entry")
	for node in [note, hat, point]:
		node.free()
	clock.step(0.1, view)

func verify() -> void:
	verify_visual_clock()
	var game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	game._physics_process(game.entrance.TOTAL_TIME)
	current_scene = game
	game.set_physics_process(false)
	await ticks()
	var points = game.get_node("TheaterStage/Checkpoints").get_children()
	check(points.size() == Layout.CHECKPOINTS.size(), "Saved checkpoint placements match layout")
	for i in points.size():
		check(points[i].position == Layout.CHECKPOINTS[i], "Placement matches layout")
		check(points[i].collision_layer == 0 and points[i].collision_mask == 2, "Checkpoint is non-solid player-only trigger")
		var floor_ray := PhysicsRayQueryParameters2D.create(points[i].global_position + Vector2(0,-2), points[i].global_position + Vector2(0,4), 1)
		check(not game.get_world_2d().direct_space_state.intersect_ray(floor_ray).is_empty(), "Checkpoint respawn has solid floor support")
		var ray := PhysicsRayQueryParameters2D.create(points[i].global_position + Vector2(0,-80), points[i].global_position + Vector2(0,-4), 53)
		ray.collide_with_areas = true
		var hit: Dictionary = game.get_world_2d().direct_space_state.intersect_ray(ray)
		check(hit.is_empty() or hit.collider != points[i], "Gum ignores checkpoint")
	var art: Sprite2D = points[0].get_node("Sprite2D")
	var image := art.texture.get_image()
	var cell_size := Vector2(image.get_size()) / Vector2(art.hframes, art.vframes)
	for frame_index in 8:
		art.frame = frame_index
		var start := Vector2(frame_index % 4, frame_index / 4) * cell_size
		var bottom := 0
		for y in range(ceili(start.y), floori(start.y + cell_size.y)):
			for x in range(ceili(start.x), floori(start.x + cell_size.x)):
				if image.get_pixel(x, y).a >= 0.5:
					bottom = y + 1
		var visible_bottom := art.position.y + (bottom - start.y - cell_size.y * 0.5) * art.scale.y
		check(absf(visible_bottom) < 0.15, "Every animation frame base touches checkpoint floor origin")
	art.frame = 0
	var point = points[0]
	check(not point.activated and point.get_node("Sprite2D").frame == 0, "Initial inactive flag face")
	var effect = point.get_node("Effect")
	game.set_process(false) # Advance the managed effect manually below.
	var burst_image: Image = effect.BURST.get_image()
	check(not burst_image.is_empty(), "Activation sheet imported")
	var final_cell := burst_image.get_region(Rect2i(512, 384, 128, 96))
	check(final_cell.is_invisible(), "Activation final frame is transparent")
	check(effect.idle.texture == effect.IDLE and not effect.burst.visible, "Inactive checkpoint has warm idle only")
	effect._process(2.05)
	check(effect.idle.frame < 60, "Idle wraps within its sixty frames")
	game.player.global_position = point.respawn_position()
	await ticks(6)
	check(point.activated and game.active_checkpoint == game.get_path_to(point), "Actual player contact activates checkpoint")
	check(effect.burst_playing and effect.burst.visible and not effect.idle.visible, "Contact starts one activation burst")
	effect._process(0.4)
	check(effect.burst.frame == 12, "Stars start at completed-check timing")
	point.activate()
	check(effect.burst.frame == 12, "Repeated contact does not restart burst")
	effect._process(0.4)
	check(not effect.burst.visible and effect.idle.visible and effect.idle.texture == effect.ACTIVE, "Burst hands off to registered idle")
	point.set_process(false)
	point.elapsed = 0.0
	check(point.get_node("Sprite2D").hframes == 4 and point.get_node("Sprite2D").vframes == 2, "Eight-frame sheet without rebound")
	for frame in 8:
		point._process(0.055)
		check(point.get_node("Sprite2D").frame == mini(frame + 1,7), "Animation traverses flip frames")
	check(not point.is_processing(), "Animation settles on check")
	point._process(1.0)
	check(point.get_node("Sprite2D").frame == 7, "Final check remains stationary")
	game.player.external_velocity = Vector2(120,500)
	game.player.position.y = game.settings.restart_y + 1
	game._physics_process(1.0/60.0)
	check(game.restarting, "Pit death requests reload")
	game.restart()
	await scene_changed
	game = current_scene
	game.set_physics_process(false)
	point = game.get_node("TheaterStage/Checkpoints/Checkpoint01")
	check(game.player.global_position.distance_to(point.respawn_position()) < 4, "Pit death restores checkpoint instead of entrance")
	var restored_effect = game.get_node(game.active_checkpoint).get_node("Effect")
	check(restored_effect.idle.texture == restored_effect.ACTIVE and not restored_effect.burst_playing and not restored_effect.burst.visible, "Respawn restores registered sparkle without celebration")
	check(point.activated and point.get_node("Sprite2D").frame == 7, "Reload preserves activated face")
	check(game.player.external_velocity.is_zero_approx() and not game.gum.connected(), "Respawn clears velocity and gum")
	check(not has_meta(game.RESPAWN_META), "Reload handoff consumed")
	var second = game.get_node("TheaterStage/Checkpoints/Checkpoint02")
	game.player.global_position = second.respawn_position()
	await ticks(6)
	check(game.active_checkpoint == game.get_path_to(second), "Most recently touched checkpoint replaces earlier one")
	# Real stationary spike overlap uses the same checkpoint death route.
	var spike = load("res://scenes/hazards/spikes.tscn").instantiate()
	spike.position = game.player.global_position + Vector2(0,-26)
	game.add_child(spike)
	await ticks()
	game._physics_process(1.0/60.0)
	check(is_instance_valid(game.death_effect), "Spike overlap starts disappearance")
	game._physics_process(0.61)
	await scene_changed
	game = current_scene
	game.set_physics_process(false)
	second = game.get_node("TheaterStage/Checkpoints/Checkpoint02")
	check(game.player.global_position.distance_to(second.respawn_position()) < 4, "Spike death uses latest checkpoint")
	game.restart()
	await scene_changed
	game = current_scene
	game.set_physics_process(false)
	check(game.active_checkpoint.is_empty(), "Manual restart clears checkpoint")
	check(game.player.global_position.distance_to(game.entrance.global_position) < 4, "Manual restart returns to floor-aligned entrance")
	game._physics_process(game.entrance.TOTAL_TIME)
	game.player.position.y = game.settings.restart_y + 1
	game._physics_process(1.0/60.0)
	await scene_changed
	game = current_scene
	game.set_physics_process(false)
	check(game.active_checkpoint.is_empty(), "Death before first checkpoint retains entrance")
	print("Checkpoint verification: ", "PASS" if failures == 0 else "FAIL %d" % failures)
	quit(0 if failures == 0 else 1)
