class_name Narrator
extends RefCounted

# Asking the headset for its list of voices is slow and freezes the game for a
# moment, so we only ask once and remember the answer.
static var voice_id := ""
static var looked_up := false

static func say(text: String) -> void:
	if not looked_up:
		looked_up = true
		var voices := DisplayServer.tts_get_voices_for_language("en")
		if not voices.is_empty():
			voice_id = voices[0]
	if voice_id == "":
		return
	DisplayServer.tts_speak(text, voice_id, 50, 1.0, 1.0, 0, true)
