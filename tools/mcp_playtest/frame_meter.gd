extends RefCounted
## Only the isolated graphical player loads a meter. Sample after each actual draw.
const MAX_FRAMES := 200000
const STRIDE := 9
var physics_start := 0
var peak_step_us := 0
var rows := PackedInt64Array()
var count := 0
var previous_us := 0
var previous_tick := -1
var last_update := 0
var last_count := 0
var slowest_us := 0
var trial_label: String
var info: Dictionary
var flags: Dictionary = {}
var window: Window

func _init(root: Window, label: String) -> void:
	window = root
	trial_label = "菜月さん  |  自動プレイ  " + label
	window.title = trial_label
	rows.resize(MAX_FRAMES * STRIDE)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	info = {
		"display": DisplayServer.get_name(), "audio": AudioServer.get_driver_name(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"gpu": RenderingServer.get_video_adapter_name(), "os": OS.get_name(),
		"cpu": OS.get_processor_name(), "max_fps": Engine.max_fps,
	}
	window.focus_exited.connect(flag.bind("focus_lost"))
	window.size_changed.connect(flag.bind("window_resized"))

func begin_step() -> void:
	physics_start = Time.get_ticks_usec()

func end_step() -> void:
	peak_step_us = maxi(peak_step_us, Time.get_ticks_usec() - physics_start)

func flag(reason: String) -> void:
	if previous_us and not flags.has(reason):
		flags[reason] = previous_tick

func sample(tick: int, section: int) -> void:
	var now := Time.get_ticks_usec()
	if not previous_us:
		var size := DisplayServer.window_get_size()
		var viewport := window.get_texture().get_size()
		info["window"] = [size.x, size.y]
		info["viewport"] = [viewport.x, viewport.y]
		info["vsync"] = DisplayServer.window_get_vsync_mode()
		peak_step_us = 0
		last_update = now
		previous_us = now
		previous_tick = tick
		return
	if count >= MAX_FRAMES:
		flag("buffer_full")
		return
	if not window.has_focus():
		flag("focus_lost")
	if window.mode == Window.MODE_MINIMIZED:
		flag("minimized")
	if DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED:
		flag("vsync_enabled")
	var base := count * STRIDE
	var interval := now - previous_us
	rows[base] = interval
	rows[base + 1] = previous_tick
	rows[base + 2] = tick
	rows[base + 3] = section
	rows[base + 4] = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	rows[base + 5] = peak_step_us
	rows[base + 6] = int(Performance.get_monitor(Performance.PHYSICS_2D_ACTIVE_OBJECTS))
	rows[base + 7] = int(Performance.get_monitor(Performance.PHYSICS_2D_COLLISION_PAIRS))
	rows[base + 8] = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	peak_step_us = 0
	count += 1
	previous_us = now
	previous_tick = tick
	slowest_us = maxi(slowest_us, interval)
	if now - last_update >= 1000000:
		var fps := (count - last_count) * 1000000.0 / (now - last_update)
		window.title = "%s  |  %.1f FPS  |  最大 %.1f ms" % [trial_label, fps, slowest_us / 1000.0]
		print("PLAYTEST ", JSON.stringify({"event": "render", "tick": tick, "fps": fps,
			"max_ms": slowest_us / 1000.0, "section": section, "flags": flags}))
		last_count = count
		last_update = now
		slowest_us = 0

func save(output: String, reason: String) -> Dictionary:
	window.title = trial_label + "  |  " + reason.to_upper()
	var file := FileAccess.open(output + "/frames.csv", FileAccess.WRITE)
	file.store_line("interval_us,start_tick,end_tick,section,draw_calls,peak_step_us,active_objects,collision_pairs,nodes")
	for i in count:
		var base := i * STRIDE
		file.store_line("%d,%d,%d,%d,%d,%d,%d,%d,%d" % [rows[base], rows[base + 1], rows[base + 2],
			rows[base + 3], rows[base + 4], rows[base + 5], rows[base + 6],
			rows[base + 7], rows[base + 8]])
	file.close()
	info["flags"] = flags.duplicate()
	return info
