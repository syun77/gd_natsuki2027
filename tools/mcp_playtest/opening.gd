extends SceneTree
## Runs only inside the disposable test project. Game owns every simulation step.
const ACTIONS := [&"move_left", &"move_right", &"aim_left", &"aim_right",
	&"aim_up", &"aim_down", &"jump", &"gum_action"]
const RING := Vector2i(9, 16)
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
var samples := PackedStringArray()
var stable_ticks := 0
var output: String

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or OS.get_user_data_dir().simplify_path() != args[0] or Engine.physics_ticks_per_second != 60:
		push_error("Unexpected user directory or physics frequency")
		quit(2)
		return
	output = args[1]
	var file := FileAccess.open(output + "/inputs.bin", FileAccess.READ)
	if not file or file.get_buffer(4).get_string_from_ascii() != "NS01" or file.get_32() != 60:
		push_error("Invalid input header")
		quit(2)
		return
	seed(file.get_32())
	while file.get_position() < file.get_length():
		var duration := file.get_32()
		var values := file.get_buffer(32).to_float32_array()
		if duration < 1 or duration + tape.size() > 600 or values.size() != ACTIONS.size():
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
		hook.process_physics_priority = priority
		hook.callback = drive if priority < 0 else observe
		root.add_child(hook)
	for action in ACTIONS:
		Input.action_release(action)

func drive() -> void:
	if phase == Phase.DONE:
		return
	frames += 1
	if not is_instance_valid(game) or current_scene != game or frames > 600:
		finish("scene_changed" if frames <= 600 else "entrance_timeout")
		return
	if game.entrance.active:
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

func point(v: Vector2) -> Array:
	return [v.x, v.y]

func mark(name: String) -> void:
	var event := {"event": name, "tick": tick, "position": point(game.player.position)}
	events.append(event)
	print("PLAYTEST ", JSON.stringify(event))

func observe() -> void:
	if not active:
		return
	var player = game.player
	var gum = game.gum
	var connected: bool = gum.connected()
	var pos: Vector2 = player.position
	samples.append(JSON.stringify({
		"tick": tick, "position": point(pos), "velocity": point(player.velocity),
		"external": point(player.external_velocity), "floor": player.is_on_floor(),
		"gum": gum.State.keys()[gum.state], "tension": gum.tension,
		"target": str(game.get_path_to(gum.target)) if connected else "",
		"endpoint": point(gum.endpoint()) if connected else null,
		"path_length": gum.path.length if connected else 0.0,
		"elapsed": game.elapsed, "lives": game.lives_remaining, "score": game.score
	}))
	if game.debug_checkpoint_used or game.dying or game.game_over or game.restarting:
		finish("invalid_progress")
		return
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
	if tick == tape.size() - 1:
		finish("pass" if stable_ticks >= 12 and player.velocity.length() < 1 else "unstable_landing")

func finish(reason: String) -> void:
	phase = Phase.DONE
	active = false
	for action in ACTIONS:
		Input.action_release(action)
	var log_file := FileAccess.open(output + "/events.jsonl", FileAccess.WRITE)
	log_file.store_string("\n".join(samples) + "\n")
	log_file.close()
	var result := FileAccess.open(output + "/summary.json", FileAccess.WRITE)
	result.store_string(JSON.stringify({"gameplay": "pass" if reason == "pass" else "fail",
		"reason": reason, "tick": tick, "events": events, "stable_ticks": stable_ticks}))
	result.close()
	call_deferred("shutdown")

func shutdown() -> void:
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
