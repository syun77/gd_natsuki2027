extends SceneTree
## Runs only inside the disposable test project. Game owns every simulation step.
const ACTIONS := [&"move_left", &"move_right", &"aim_left", &"aim_right",
	&"aim_up", &"aim_down", &"jump", &"gum_action"]
const RING := Vector2i(9, 16)
const OPENING_TICKS := 162
const SCENE := "res://scenes/game_time_attack.tscn"

class TickHook extends Node:
	var callback: Callable
	func _physics_process(_delta: float) -> void:
		callback.call()

var game
var tape: Array[PackedFloat32Array] = []
var tick := -1
var frames := 0
enum Phase { APPROACH, ATTACHED, AIRBORNE, LANDED, DONE }
var phase := Phase.APPROACH
var active := false
var events: Array[Dictionary] = []
var samples: Array[Dictionary] = []
const FrameMeter = preload("res://frame_meter.gd")
var meter: FrameMeter
var stable_ticks := 0
var output: String
var full_run := false
var section := 0
var exit_tick := -1
const SECTIONS := {832: "first_climb", 2176: "spike_crossing", 3776: "box_corridor",
	4416: "moving_platforms", 5248: "high_rings", 6890: "final_shaft", 7072: "goal_ledge"}

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 4 or OS.get_user_data_dir().simplify_path() != args[0] or Engine.physics_ticks_per_second != 60:
		push_error("Unexpected user directory or physics frequency")
		quit(2)
		return
	output = args[1]
	full_run = args[2] == "sprint_clear"
	if args[3] != "logic":
		if DisplayServer.get_name() == "headless":
			push_error("Graphical playtest requires a display")
			quit(2)
			return
		meter = FrameMeter.new(root, args[3])
		RenderingServer.frame_post_draw.connect(record_frame)
	var file := FileAccess.open(output + "/inputs.bin", FileAccess.READ)
	if not file or file.get_buffer(4).get_string_from_ascii() != "NS01" or file.get_32() != 60:
		push_error("Invalid input header")
		quit(2)
		return
	seed(file.get_32())
	while file.get_position() < file.get_length():
		var duration := file.get_32()
		var values := file.get_buffer(32).to_float32_array()
		if duration < 1 or duration + tape.size() > 10800 or values.size() != ACTIONS.size():
			push_error("Invalid input span")
			quit(2)
			return
		for i in duration:
			tape.append(values)
	call_deferred("start")

func start() -> void:
	if change_scene_to_file(SCENE) != OK:
		quit(2)
		return
	await scene_changed
	game = current_scene
	for priority in [-100, 100]:
		var hook := TickHook.new()
		hook.process_mode = Node.PROCESS_MODE_ALWAYS
		hook.process_physics_priority = priority
		hook.callback = drive if priority < 0 else observe
		root.add_child(hook)
	for action in ACTIONS:
		Input.action_release(action)

func drive() -> void:
	if phase == Phase.DONE:
		return
	frames += 1
	if not is_instance_valid(game) or current_scene != game:
		finish("scene_changed")
		return
	if game.entrance.active:
		if frames > 600:
			finish("entrance_timeout")
		return
	tick += 1
	if tick >= tape.size():
		finish("route_timeout")
		return
	active = true
	for i in ACTIONS.size():
		var previous := tape[tick - 1][i] if tick else 0.0
		var strength := tape[tick][i]
		if not is_equal_approx(Input.get_action_strength(ACTIONS[i]), previous):
			finish("unexpected_input")
			return
		if strength != previous:
			if strength > 0.0:
				Input.action_press(ACTIONS[i], strength)
			else:
				Input.action_release(ACTIONS[i])

	if meter:
		meter.begin_step()

func record_frame() -> void:
	if active and exit_tick < 0:
		meter.sample(tick, section)

func point(v: Vector2) -> Array:
	return [v.x, v.y]

func mark(name: String) -> void:
	var event := {"event": name, "tick": tick, "position": point(game.player.position)}
	events.append(event)
	print("PLAYTEST ", JSON.stringify(event))

func observe() -> void:
	if not active:
		return
	if meter:
		meter.end_step()
	var player = game.player
	var gum = game.gum
	var connected: bool = gum.connected()
	var pos: Vector2 = player.position
	samples.append({
		"tick": tick, "position": point(pos), "velocity": point(player.velocity),
		"external": point(player.external_velocity), "floor": player.is_on_floor(),
		"gum": gum.State.keys()[gum.state], "tension": gum.tension,
		"target": str(game.get_path_to(gum.target)) if connected else "",
		"endpoint": point(gum.endpoint()) if connected else null,
		"path_length": gum.path.length if connected else 0.0,
		"elapsed": game.elapsed, "lives": game.lives_remaining, "score": game.score
	})
	if game.debug_checkpoint_used:
		finish("debug_checkpoint")
		return
	if game.game_over:
		finish("time_up" if game.elapsed >= game.TIME_LIMIT else "game_over")
		return
	if game.dying or game.restarting:
		finish("death" if game.dying else "restart")
		return
	if tick >= OPENING_TICKS and full_run:
		observe_course(pos)
		return
	observe_opening(player, gum, pos, connected)

func observe_opening(player, gum, pos: Vector2, connected: bool) -> void:
	if tick == 0:
		mark("start")
	if connected and phase != Phase.ATTACHED:
		var rings: TileMapLayer = game.get_node("TheaterStage/GumAnchors")
		if gum.target != rings or rings.get_coords_for_body_rid(gum.target_rid) != RING or phase != Phase.APPROACH:
			finish("unexpected_target")
			return
		phase = Phase.ATTACHED
		mark("ring_attached")
	if phase == Phase.ATTACHED and not connected:
		if gum.release_reason != "RELEASED" or player.velocity.y >= 0 or not Input.is_action_just_pressed("jump"):
			finish("unexpected_release")
			return
		phase = Phase.AIRBORNE
		mark("jump_detached")
	if tick >= 65 and phase == Phase.APPROACH:
		finish("missed_ring")
		return
	if tick >= 90 and phase == Phase.ATTACHED:
		finish("missed_jump")
		return
	var on_ledge: bool = player.is_on_floor() and pos.x >= 394 and pos.x <= 534 and absf(pos.y - 576) < 1
	if phase == Phase.AIRBORNE and on_ledge:
		phase = Phase.LANDED
		mark("upper_landing")
	if phase == Phase.LANDED:
		if not on_ledge:
			finish("lost_platform")
			return
		stable_ticks += 1
	if tick == OPENING_TICKS - 1:
		if stable_ticks < 12 or player.velocity.length() >= 1:
			finish("unstable_landing")
		elif not full_run:
			finish("pass")

func observe_course(pos: Vector2) -> void:
	if section < SECTIONS.size():
		var boundary: int = SECTIONS.keys()[section]
		if pos.x >= boundary:
			mark(SECTIONS[boundary])
			section += 1
	if game.exit_door.started and exit_tick < 0:
		exit_tick = tick
		mark("exit_entered")
	if game.cleared:
		var result: Dictionary = game.result_data
		var panel = game.get_node_or_null("HUD/ClearResults")
		if section != SECTIONS.size() or exit_tick < 0 or game.exit_door.active:
			finish("incomplete_route")
		elif not result.get("cleared", false) or result.get("debug", true) or result.elapsed >= game.TIME_LIMIT:
			finish("invalid_result")
		elif panel == null or panel.data != result or result.caption != "STAGE CLEAR!":
			finish("invalid_result")
		else:
			mark("stage_clear")
			finish("pass")
	elif meter == null and game.exit_door.active and game.exit_door.elapsed >= game.exit_door.TOTAL_TIME:
		# The dummy audio driver runs on wall time even in fixed-FPS playback.
		OS.delay_msec(10)
	elif tick == tape.size() - 1:
		finish("missed_exit")

func finish(reason: String) -> void:
	phase = Phase.DONE
	active = false
	for action in ACTIONS:
		Input.action_release(action)
	var log_file := FileAccess.open(output + "/events.jsonl", FileAccess.WRITE)
	for sample in samples:
		log_file.store_line(JSON.stringify(sample))
	log_file.close()
	var result := FileAccess.open(output + "/summary.json", FileAccess.WRITE)
	var summary := {"gameplay": "pass" if reason == "pass" else "fail",
		"reason": reason, "tick": tick, "events": events, "stable_ticks": stable_ticks}
	if meter:
		summary["display"] = meter.save(output, reason)
		summary["sections"] = ["opening"] + SECTIONS.values()
	if full_run and is_instance_valid(game):
		summary["result"] = game.result_data
		summary["lives"] = game.lives_remaining
		summary["exit_tick"] = exit_tick
		if section < SECTIONS.size():
			summary["next_section"] = SECTIONS.values()[section]
	result.store_string(JSON.stringify(summary))
	result.close()
	call_deferred("shutdown")

func shutdown() -> void:
	if meter:
		await create_timer(3.0, true).timeout
	# Fixed FPS can finish before the dummy audio mixer releases its playbacks.
	unload_current_scene()
	root.get_node("BackgroundMusic").stop()
	for voice in root.get_node("SoundEffects").get_children():
		voice.stop()
	var deadline := Time.get_ticks_msec() + 150
	while Time.get_ticks_msec() < deadline:
		OS.delay_msec(5)
		await process_frame
	quit()
