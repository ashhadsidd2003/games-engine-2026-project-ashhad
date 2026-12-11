extends Node3D

# Sent to game.gd. choice is "learn" or "escape".
# difficulty is "EASY", "MEDIUM" or "HARD" (empty for learn).
signal chosen(choice: String, difficulty: String)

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
