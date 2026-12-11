extends Node3D

# MAIN MENU: LEARN or ESCAPE, and if ESCAPE, then EASY / MEDIUM / HARD.
# It only shows buttons and emits 'chosen'. game.gd decides what happens next.

# Sent to game.gd. choice is "learn" or "escape".
# difficulty is "EASY", "MEDIUM" or "HARD" (empty for learn).
signal chosen(choice: String, difficulty: String)
# Sent to game.gd when the MUSIC button is pressed.
signal music_changed(on: bool)

# SETTINGS: two on/off switches at the far corners of the desk.
# Green = on, red = off. They are saved, so they stay set next time you play.
const SAVE_PATH := "user://best_score.cfg"
var music_on := true
var voice_on := true

var step := 0

@onready var info = $LabRoom/InfoPanel/Instructions

func _ready() -> void:
	$LearnButton.switched.connect(_on_mode.bind("learn"))
	$EscapeButton.switched.connect(_on_mode.bind("escape"))
	$EasyButton.switched.connect(_on_difficulty.bind("EASY"))
	$MediumButton.switched.connect(_on_difficulty.bind("MEDIUM"))
	$HardButton.switched.connect(_on_difficulty.bind("HARD"))
	$LabRoom/Clock.modulate = Color(0.4, 0.9, 1)
	$LabRoom/Clock.text = "LOGIC ESCAPE XR"
	_load_settings()
	$MusicButton.switched.connect(_on_music_pressed)
	$VoiceButton.switched.connect(_on_voice_pressed)
	_show_step(1)

# Step 1 = LEARN / ESCAPE.  Step 2 = EASY / MEDIUM / HARD.  Step 0 = nothing (already chosen).
func _show_step(new_step: int) -> void:
	step = new_step
	for node in [$LearnButton, $EscapeButton, $LearnLabel, $EscapeLabel]:
		node.visible = step == 1
	for node in [$LearnButton, $EscapeButton]:
		node.monitoring = step == 1
		node.set_state(false)
	for node in [$EasyButton, $MediumButton, $HardButton, $EasyLabel, $MediumLabel, $HardLabel]:
		node.visible = step == 2
	for node in [$EasyButton, $MediumButton, $HardButton]:
		node.monitoring = step == 2
		node.set_state(false)
	if step == 1:
		info.text = "You wake up inside a sealed logic lab.\nThe only way out: master the logic gates.\n\nLEARN: 6 training rooms, one gate each.\n\nESCAPE: go straight to the lockdown.\n\nPress a button with your finger." + _best_text()
	elif step == 2:
		info.text = "Choose your difficulty:\n\nEASY: 8 minutes, 5 lives, free hints\n\nMEDIUM: 5 minutes, 3 lives\n\nHARD: 3 minutes, 2 lives, double points" + _best_text()

# game.gd calls this when the player comes back after the training rooms.
func show_difficulty() -> void:
	_show_step(2)

func _best_text() -> String:
	var config := ConfigFile.new()
	if config.load("user://best_score.cfg") == OK:
		return "\n\nBest score: " + str(config.get_value("scores", "best", 0))
	return ""

func _on_mode(choice: String) -> void:
	if step != 1:
		return
	if choice == "learn":
		_show_step(0)
		chosen.emit("learn", "")
	else:
		_show_step(2)
		Narrator.say("Choose your difficulty.")

func _on_difficulty(choice: String) -> void:
	if step != 2:
		return
	_show_step(0)
	chosen.emit("escape", choice)


# ---------- settings ----------

func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		music_on = config.get_value("settings", "music", true)
		voice_on = config.get_value("settings", "voice", true)
	$MusicButton.set_state(music_on)
	$VoiceButton.set_state(voice_on)
	Narrator.enabled = voice_on

func _save_settings() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)  # keep the best score and saved mistakes already in there
	config.set_value("settings", "music", music_on)
	config.set_value("settings", "voice", voice_on)
	config.save(SAVE_PATH)

# The switch has already flipped itself, so we just read its new state.
func _on_music_pressed() -> void:
	music_on = $MusicButton.is_on
	_save_settings()
	music_changed.emit(music_on)

func _on_voice_pressed() -> void:
	voice_on = $VoiceButton.is_on
	Narrator.enabled = voice_on
	_save_settings()
