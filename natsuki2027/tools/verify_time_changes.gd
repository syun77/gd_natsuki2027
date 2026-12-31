extends SceneTree
var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func check(value: bool, message: String) -> void:
	if not value:
		push_error(message)
		failures += 1

func frames() -> void:
	for i in 5:
		await process_frame
		await physics_frame

func loaded_game() -> Node:
	await frames()
	var game := current_scene
	game.set_physics_process(false)
	if game.entrance.active:
		game._physics_process(game.entrance.TOTAL_TIME)
	return game

func find_button(host: Node, caption: String) -> Button:
	for child in host.get_children():
		if child is Button and child.text == caption:
			return child
		var found := find_button(child, caption)
		if found != null:
			return found
	return null

func verify() -> void:
	root.get_node("ReplayStore").save_path = "/tmp/verify-time-changes-replay.dat"
	change_scene_to_file("res://scenes/game_time_attack.tscn")
	var game = await loaded_game()
	check(not game.has_node("HUD/Lives") and game._remaining_seconds() == 180, "Starts with only a timer")
	var layer = game.get_node("TheaterStage/Foods")
	var count: int = layer.get_child_count()
	var pickup = layer.get_child(0)
	var previous_replay: Dictionary = root.get_node("ReplayStore").latest.duplicate(true)
	var best: float = game.best_time
	var score: int = game.score
	pickup.global_position += Vector2(17, -9)
	var audio := root.get_node("SoundEffects")
	var voice_count: int = audio.get_child_count()
	pickup.collect()
	pickup.collect()
	check(audio.get_child_count() == voice_count + 1 and audio.get_child(-1).stream == audio.clips[&"item"], "One pickup sound")
	check(game._remaining_seconds() == 210 and game.score == score and game.elapsed == 0, "Single uncapped bonus, unchanged run time")
	check(game.timer_label.text == "TIME 3:30" and game.timer_gauge.value == 210, "Extended HUD")
	var text_found := false
	for child in game.get_node("TheaterStage").get_children():
		if child is Label and child.text == "+30秒": text_found = true
	check(text_found, "Pickup popup is +30秒")
	game.restart(true)
	game = await loaded_game()
	check(game._remaining_seconds() == 210, "Checkpoint reload preserves bonus")
	check(game.get_node("TheaterStage/Foods").get_child_count() == count - 1, "Moved pickup remains absent")
	game.elapsed = 180.0
	game._physics_process(0.5)
	check(not game.game_over and game._remaining_seconds() == 30, "Extra time is playable beyond three minutes")
	game._clear_stage()
	check(game.result_data.time_bonus == 300 and game.result_data.elapsed == 180.5, "Adjusted bonus and independent run time")
	game.restart()
	game = await loaded_game()
	check(game._remaining_seconds() == 180 and game.elapsed == 0.0, "Retry resets timer")
	for expected in [150, 120, 90, 60]:
		game._die_on_spikes(game.player.global_position)
		game._die_on_spikes(game.player.global_position)
		check(game.time_limit == expected, "Repeated spikes deduct once")
		var item = game.get_node("TheaterStage/Foods").get_child(0)
		item.collect()
		check(not item.is_collected and game.time_limit == expected, "Death blocks pickups")
		game._physics_process(2.0)
		game = await loaded_game()
		check(game.time_limit == expected and game.get_node("HUD/TimeChange").text == "-30秒", "Respawn keeps penalty and shows feedback")
	game.elapsed = 35.0
	game.player.position.y = game.settings.restart_y + game.fall_restart_offset + 1.0
	game._physics_process(1.0 / 60.0)
	check(game.game_over and game._remaining_seconds() == 0 and paused, "Low-time fall ends run and freezes world")
	var time: float = game.elapsed
	game._physics_process(1.0)
	check(game.elapsed == time and game._remaining_seconds() == 0, "Game over stops timer and repeat deaths")
	check(not game._begin_death(), "No duplicate death after game over")
	check(game.best_time == best and root.get_node("ReplayStore").latest == previous_replay, "Game over preserves completed records")
	var entries: Array = game._debug_checkpoint_entries()
	if not entries.is_empty():
		game._debug_move_to_checkpoint(entries[0].path)
	check(not game.restarting, "Game-over debug navigation cannot revive player")
	check(not game.has_node("HUD/ClearResults"), "Game over waits for death SE")
	check(game.death_voice.playing and game.death_voice.can_process(), "Death SE continues during game-over pause")
	await game.death_voice.finished
	var result := game.get_node("HUD/ClearResults")
	check(result.data.bonus == 0 and result.data.time_bonus == 0 and result.data.score == game.score, "Game-over result preserves score without bonuses")
	check(result.data.notes == game.note_count and result.data.stars == game.star_count, "Game-over result snapshots pickups")
	var text := ""
	for label in result.find_children("*", "Label", true, false):
		text += label.text
	check(text.contains("TIME UP") and text.contains("TOTAL SCORE") and not text.contains("ボーナス") and not text.contains("BEST TIME"), "Game-over summary excludes clear rewards and best")
	var title := find_button(result, "タイトルへ")
	check(title != null and not title.has_focus() and title.disabled and title.can_process(), "Game-over title waits for reveal without focus")
	game._show_game_over()
	game._clear_stage()
	check(game.score == result.data.score, "Repeated ending cannot award bonuses")
	game.restart()
	game = await loaded_game()
	check(not paused and game._remaining_seconds() == 180 and game.score == 0, "Retry resumes clean run")
	game.elapsed = 150.0
	game._update_timer()
	game.get_node("TheaterStage/Foods").get_child(0).collect()
	check(game._remaining_seconds() == 60 and game.timer_gauge.modulate == game.normal_gauge_color, "Pickup clears warning")
	game.elapsed = 180.0
	game._die_on_spikes(game.player.global_position)
	check(game.game_over and game.timer_gauge.value == 0, "Exactly thirty seconds left ends on spike")
	Input.action_press("restart")
	await physics_frame
	game._physics_process(1.0 / 60.0)
	Input.action_release("restart")
	await frames()
	game = current_scene
	game.set_physics_process(false)
	check(paused and game.game_over and game._remaining_seconds() == 0, "R cannot bypass game-over result")
	game.restart()
	game = await loaded_game()
	game.elapsed = 151.0
	game._die_on_spikes(game.player.global_position)
	game._physics_process(2.0)
	if not game.has_node("HUD/ClearResults"):
		await game.death_voice.finished
	game.get_node("HUD/ClearResults").reveal_tween.custom_step(10.0)
	find_button(game.get_node("HUD"), "タイトルへ").pressed.emit()
	await frames()
	check(not paused and current_scene.scene_file_path == "res://scenes/title.tscn", "Game-over title navigation unpauses")
	print("Time changes: ", "PASS" if failures == 0 else "FAIL")
	quit(1 if failures else 0)
