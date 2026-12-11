class_name Narrator
extends RefCounted

# The narrator plays a recorded voice file for each line.
# Each file is named after a code made from its sentence (an MD5 "fingerprint"),
# so say("Power cell restored.") finds res://voice/<fingerprint>.wav by itself.
# If a line has no recording, it falls back to the headset's text-to-speech.

static var current: AudioStreamPlayer = null
static var enabled := true  # the VOICE button on the menu turns this off
static var voice_id := ""
static var looked_up := false

static func say(text: String) -> void:
	if not enabled:
		return
	var path := "res://voice/" + text.md5_text() + ".wav"
	if ResourceLoader.exists(path):
		_play(load(path))
	else:
		_speak(text)

static func _play(stream: AudioStream) -> void:
	# Stop the line that is still talking, if there is one.
	if current != null and is_instance_valid(current):
		current.queue_free()
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.autoplay = true  # starts by itself as soon as it is added to the game
	player.finished.connect(player.queue_free)
	current = player
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child.call_deferred(player)

static func _speak(text: String) -> void:
	if not looked_up:
		looked_up = true
		var voices := DisplayServer.tts_get_voices_for_language("en")
		if not voices.is_empty():
			voice_id = voices[0]
	if voice_id == "":
		return
	DisplayServer.tts_speak(text, voice_id, 50, 1.0, 1.0, 0, true)
