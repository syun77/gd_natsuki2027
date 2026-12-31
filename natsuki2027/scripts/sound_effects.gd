extends Node
## Global one-shots survive stage reloads, including immediate pit respawns.
var clips: Dictionary[StringName, AudioStreamWAV] = {
	&"door_open": load("res://assets/sounds/door1.wav"),
	&"door_close": load("res://assets/sounds/door2.wav"),
	&"crash": load("res://assets/sounds/crash.wav"),
	&"checkpoint_voice": load("res://assets/sounds/vo_checkpoint.wav"),
	&"checkpoint": load("res://assets/sounds/checkpoint.wav"),
	&"dead": load("res://assets/sounds/dead.wav"),
	&"hit": load("res://assets/sounds/hit.wav"),
	&"score_item": load("res://assets/sounds/item3.wav"),
	&"one_up_voice": load("res://assets/sounds/vo_1up.wav"),
	&"item": load("res://assets/sounds/item.wav"),
	&"jump": load("res://assets/sounds/jump.wav"),
	&"landing": load("res://assets/sounds/landing.wav"),
	&"pull": load("res://assets/sounds/pull.wav"),
	&"shoot": load("res://assets/sounds/shoot.wav"),
}
const MAX_VOICES := 24
signal played(cue: StringName)

func play(cue: StringName) -> AudioStreamPlayer:
	if get_child_count() >= MAX_VOICES:
		var oldest := get_child(0)
		remove_child(oldest)
		oldest.queue_free()
	var voice := AudioStreamPlayer.new()
	voice.stream = clips[cue]
	voice.bus = &"DUCKING" if cue in [&"checkpoint_voice", &"dead", &"one_up_voice"] else &"Master"
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()
	played.emit(cue)
	return voice
