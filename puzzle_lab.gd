extends Node3D

# ESCAPE ROOM (Puzzle Lab): the timed challenge.
# Runs rounds of Predict, Light it up and Truth table puzzles from puzzle_brain.gd,
# shows them with circuit_view.gd, and handles lives, timer, score, hints, power cells,
# mistake review, game over and escape. game.gd calls start(difficulty) to begin.

signal solved
signal menu_requested
signal started

const LEVEL_TO_ESCAPE := 4
const CORRECT_BONUS := 10.0
const SAVE_PATH := "user://best_score.cfg"

# One row per difficulty: the menu decides which one is used.
const DIFFICULTIES := {
	"EASY":   {"time": 480.0, "lives": 5, "penalty": 10.0, "hint_cost": 0.0,  "streak": 2, "extra_flips": 2, "score_x": 1},
	"MEDIUM": {"time": 300.0, "lives": 3, "penalty": 15.0, "hint_cost": 10.0, "streak": 3, "extra_flips": 0, "score_x": 1},
	"HARD":   {"time": 180.0, "lives": 2, "penalty": 20.0, "hint_cost": 20.0, "streak": 3, "extra_flips": 0, "score_x": 2},
}

var difficulty := "MEDIUM"
var settings: Dictionary = DIFFICULTIES["MEDIUM"]

var brain := PuzzleBrain.new()
var level := 1
var streak := 0
var lives := 3
var score := 0
var time_left := 300.0
var round_number := 0
var mode := ""
var puzzle: Dictionary = {}
var waiting := false
var running := false
var flips_left := 0
var normal_light_color := Color.WHITE
var beep_timer := 0.0
var run_id := 0
var table_step := 0
var hint_used := false
var hint_text := ""
var warned := false
var hint_armed := false
# Mistake review: puzzles you got wrong are saved and come back in later runs.
const MAX_SAVED_MISTAKES := 10
var review_index := -1  # which saved mistake is on screen now (-1 = a new puzzle)
var review_note := ""   # what the player answered last time, shown during review
var your_answer := ""   # what the player answered just now, saved with a mistake

@onready var circuit_view = $CircuitView
@onready var answer_one = $AnswerOne
@onready var answer_zero = $AnswerZero
@onready var label_one = $LabelOne
@onready var label_zero = $LabelZero
@onready var retry_button = $RetryButton
@onready var menu_button = $MenuButton
@onready var retry_label = $RetryLabel
@onready var menu_label = $MenuLabel
@onready var hint_button = $HintButton
@onready var hint_label = $HintLabel
@onready var door = $Door
@onready var title_label = $LabRoom/InfoPanel/Title
@onready var text_label = $LabRoom/InfoPanel/Instructions
@onready var clock = $LabRoom/Clock
@onready var room_light = $LabRoom/Lights/RoomLight
@onready var doorway = $LabRoom/Shell/DoorwayVoid
@onready var power_cells = [$PowerCells/Cell1, $PowerCells/Cell2, $PowerCells/Cell3]


func _ready() -> void:
	answer_one.switched.connect(_on_answer.bind(true))
	answer_zero.switched.connect(_on_answer.bind(false))
	retry_button.switched.connect(_on_retry)
	menu_button.switched.connect(_on_menu)
	hint_button.switched.connect(_on_hint)
	circuit_view.switches_changed.connect(_on_circuit_switch_flipped)
	normal_light_color = room_light.light_color
	title_label.pixel_size = 0.0015
	title_label.font_size = 36
	_set_answer_buttons(false)
	_set_end_buttons(false)
	_set_hint_button(false)
	_update_power_cells()

# Reset everything for a new run with the chosen difficulty's settings.
func start(chosen_difficulty: String = "") -> void:
	if chosen_difficulty != "":
		difficulty = chosen_difficulty
	settings = DIFFICULTIES[difficulty]
	level = 1
	streak = 0
	lives = settings["lives"]
	score = 0
	time_left = settings["time"]
	round_number = 0
	run_id += 1
	warned = false
	door.close()
	doorway.material_override = null
	room_light.light_color = normal_light_color
	clock.modulate = Color(1, 0.2, 0.15)
	_set_end_buttons(false)
	_update_power_cells()
	running = true
	started.emit()
	Narrator.say("Warning. Lockdown initiated. Restore three power cells to open the exit. You have " + str(int(time_left / 60)) + " minutes.")
	_next_puzzle()

# _process is called by Godot every frame (about 72 times a second on the Quest).
# delta = seconds since the last frame, so the clock counts down in real time.
func _process(delta: float) -> void:
	if not running:
		return
	time_left -= delta
	clock.text = "LOCKDOWN  " + _format(time_left)
	if time_left <= 30.0:
		if not warned:
			warned = true
			Narrator.say("Thirty seconds remaining.")
		beep_timer -= delta
		if beep_timer <= 0.0:
			beep_timer = 1.0
			$BeepSound.play()
		var pulse := (sin(Time.get_ticks_msec() / 150.0) + 1.0) / 2.0
		room_light.light_color = normal_light_color.lerp(Color(1, 0, 0), pulse)
	if time_left <= 0.0:
		time_left = 0.0
		_game_over("TIME RAN OUT")


# ---------- starting a round ----------

# Rounds go Predict, Light it up, Truth table, Predict, ... using round_number % 3.
func _next_puzzle() -> void:
	if not running:
		return
	round_number += 1
	hint_used = false
	hint_text = ""
	_set_hint_button(true)
	match round_number % 3:
		1:
			_start_predict()
		2:
			_start_light_it_up()
		0:
			_start_table()

func _start_predict() -> void:
	mode = "PREDICT"
	puzzle = _take_mistake("PREDICT")
	if puzzle.is_empty():
		puzzle = brain.make_predict_puzzle(level)
	circuit_view.show_circuit(puzzle["circuit"], puzzle["switches"], false, false)
	_set_answer_buttons(true)
	waiting = true
	_show("PREDICT\n\nGreen switch = 1, red switch = 0.\nWill the light be ON (1) or OFF (0)?\n\nPress 1 or 0. One try only!\nWrong answers cost a life and " + str(int(settings["penalty"])) + " seconds.")

func _start_light_it_up() -> void:
	mode = "LIGHT"
	puzzle = _take_mistake("LIGHT")
	if puzzle.is_empty():
		puzzle = brain.make_light_puzzle(level)
	flips_left = puzzle["max_flips"] + settings["extra_flips"]
	circuit_view.show_circuit(puzzle["circuit"], puzzle["switches"], true, true)
	_set_answer_buttons(false)
	waiting = true
	_show_light_text()

func _show_light_text() -> void:
	_show("LIGHT IT UP\n\nPress the switches to turn the light ON.\nGreen wires carry a 1.\n\nFlips left: " + str(flips_left) + hint_text)

func _start_table() -> void:
	mode = "TABLE"
	puzzle = _take_mistake("TABLE")
	if puzzle.is_empty():
		puzzle = brain.make_table_puzzle(level)
	table_step = 0
	circuit_view.show_circuit(puzzle["circuit"], [false, false], false, false)
	_set_answer_buttons(true)
	waiting = true
	_show_table_text("")

func _show_table_text(note: String) -> void:
	var text := "TRUTH TABLE\nFill in the missing outputs with 1 or 0.\n(Ignore the switch colours: use the table.)\n\nA  B  ->  OUT\n"
	var hidden: Array = puzzle["hidden"]
	for i in range(4):
		var row: Array = puzzle["rows"][i]
		var out := "1" if puzzle["outputs"][i] else "0"
		var slot := hidden.find(i)
		if slot >= table_step:
			out = "?   <- this one" if slot == table_step else "?"
		text += ("1" if row[0] else "0") + "  " + ("1" if row[1] else "0") + "  ->  " + out + "\n"
	_show(text + note + hint_text)


# ---------- the player's moves ----------

# The 1 or 0 button was pressed (true = 1, false = 0).
func _on_answer(player_says: bool) -> void:
	if not running or not waiting:
		return
	if mode == "TABLE":
		_on_table_answer(player_says)
		return
	if mode != "PREDICT":
		return
	waiting = false
	circuit_view.reveal()
	var steps := brain.explain(puzzle["circuit"]["root"], puzzle["switches"])
	if player_says == puzzle["answer"]:
		_correct(steps)
	else:
		your_answer = "you pressed " + ("1" if player_says else "0")
		_wrong("Work through it gate by gate:\n" + steps)

func _on_table_answer(player_says: bool) -> void:
	var row_index: int = puzzle["hidden"][table_step]
	var row: Array = puzzle["rows"][row_index]
	var steps := brain.switches_text(row) + "\n" + brain.explain(puzzle["circuit"]["root"], row)
	if player_says == puzzle["outputs"][row_index]:
		table_step += 1
		if table_step >= 2:
			waiting = false
			_correct("Table complete!\n" + steps)
		else:
			answer_one.set_state(false)
			answer_zero.set_state(false)
			$CorrectSound.play()
			_show_table_text("\nRight! Now the next one.")
	else:
		waiting = false
		your_answer = "for " + brain.switches_text(row) + " you pressed " + ("1" if player_says else "0")
		_wrong("That row works like this:\n" + steps)

# First tap asks "are you sure?", a second tap within 3 seconds gives the hint.
func _on_hint() -> void:
	if not running or not waiting or hint_used:
		return
	if not hint_armed:
		hint_armed = true
		hint_label.text = "SURE? TAP AGAIN"
		hint_label.modulate = Color(1, 0.6, 0.2)
		hint_button.set_state(false)
		var my_round := round_number
		await get_tree().create_timer(3.0).timeout
		if hint_armed and my_round == round_number:
			hint_armed = false
			_reset_hint_label()
		return
	hint_armed = false
	hint_used = true
	time_left -= settings["hint_cost"]
	_set_hint_button(false)
	var root: Dictionary = puzzle["circuit"]["root"]
	match mode:
		"PREDICT":
			text_label.text += "\n\nHINT" + _hint_cost_text() + ":\n" + brain.rules_used(root)
		"LIGHT":
			var target := brain.nearest_solution(root, circuit_view.switch_values)
			for i in range(target.size()):
				if target[i] != circuit_view.switch_values[i]:
					hint_text = "\n\nHINT" + _hint_cost_text() + ": try flipping switch " + PuzzleBrain.LETTERS[i] + "."
					break
			_show_light_text()
		"TABLE":
			hint_text = "\n\nHINT" + _hint_cost_text() + ":\n" + brain.rules_used(root)
			_show_table_text("")

func _hint_cost_text() -> String:
	if settings["hint_cost"] <= 0.0:
		return " (free)"
	return " (-" + str(int(settings["hint_cost"])) + " s)"

func _on_circuit_switch_flipped() -> void:
	if not running or not waiting or mode != "LIGHT":
		return
	flips_left -= 1
	if circuit_view.output():
		waiting = false
		circuit_view.lock()
		_correct(brain.explain(puzzle["circuit"]["root"], circuit_view.switch_values))
	elif flips_left <= 0:
		waiting = false
		circuit_view.lock()
		var solution: Array = puzzle["solution"]
		your_answer = "you ended with " + brain.switches_text(circuit_view.switch_values)
		_wrong("Out of flips. One way to do it:\n" + brain.switches_text(solution) + "\n" + brain.explain(puzzle["circuit"]["root"], solution))
	else:
		_show_light_text()


# ---------- results ----------

# Right answer: points, +10 seconds, and every few in a row restores a power cell.
func _correct(steps: String) -> void:
	if review_index >= 0:
		_remove_mistake(review_index)
		steps = "You fixed an old mistake!\n\n" + steps
	streak += 1
	var points: int = 100 * level * streak * settings["score_x"]
	score += points
	time_left += CORRECT_BONUS
	var message := "CORRECT!  +" + str(points) + " points, +10 seconds\n\n" + steps
	if streak >= settings["streak"]:
		level += 1
		streak = 0
		_update_power_cells()
		_flash(Color(0.2, 1, 0.3))
		message += "\n\nLEVEL UP! Exit power " + str(level - 1) + "/3 restored."
		Narrator.say("Power cell restored.")
	$CorrectSound.play()
	_set_hint_button(false)
	_show(message)
	if level >= LEVEL_TO_ESCAPE:
		_escape()
		return
	_wait_then_next(5.0)

# Wrong answer: lose a life and time, save the mistake for review, maybe game over.
func _wrong(message: String) -> void:
	if review_index < 0:
		_save_mistake()
		message += "\n\n(Saved: this puzzle will come back for review.)"
	streak = 0
	lives -= 1
	time_left -= settings["penalty"]
	$WrongSound.play()
	_set_hint_button(false)
	_flash(Color(1, 0.1, 0.1))
	_show("WRONG!  -1 life, -" + str(int(settings["penalty"])) + " seconds\n\n" + message)
	if lives <= 0:
		running = false
		var my_run := run_id
		await get_tree().create_timer(4.0).timeout
		if my_run == run_id:
			_game_over("SYSTEM FAILURE: no lives left")
		return
	_wait_then_next(8.0)

# run_id stops an old timer from starting a puzzle after the player pressed Retry.
func _wait_then_next(seconds: float) -> void:
	var my_run := run_id
	await get_tree().create_timer(seconds).timeout
	if my_run == run_id:
		_next_puzzle()


# ---------- endings ----------

func _game_over(reason: String) -> void:
	running = false
	waiting = false
	circuit_view.lock()
	_set_answer_buttons(false)
	_set_hint_button(false)
	room_light.light_color = Color(1, 0, 0)
	clock.text = "LOCKED IN"
	Narrator.say("System failure. The lab is sealed.")
	$WrongSound.play()
	title_label.text = "GAME OVER"
	text_label.text = reason + "\nThe lab has sealed itself.\n\nScore: " + str(score) + "\nBest score: " + str(_best_score()) + "\nMistakes saved for review: " + str(_load_mistakes().size()) + "\n\nPress RETRY to try again,\nor MENU to go back."
	_set_end_buttons(true)

func _escape() -> void:
	running = false
	waiting = false
	circuit_view.lock()
	_set_answer_buttons(false)
	_set_hint_button(false)
	door.open()
	Narrator.say("Exit unlocked. You escaped.")
	var daylight := StandardMaterial3D.new()
	daylight.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	daylight.albedo_color = Color(1, 1, 0.9)
	doorway.material_override = daylight
	var time_bonus := int(time_left) * 10
	var lives_bonus: int = lives * 500 * settings["score_x"]
	var final_score := score + time_bonus + lives_bonus
	var best := _save_best(final_score)
	clock.modulate = Color(0.3, 1, 0.4)
	clock.text = "ESCAPED!"
	title_label.text = "ESCAPED (" + difficulty + ")   RANK " + _rank()
	text_label.text = "Puzzle points: " + str(score) + "\nTime bonus: " + str(time_bonus) + "\nLives bonus: " + str(lives_bonus) + "\n\nFINAL SCORE: " + str(final_score) + "\nBest score: " + str(best) + "\n\nPress RETRY to play again,\nor MENU to go back."
	_set_end_buttons(true)
	solved.emit()

func _rank() -> String:
	var full_lives: int = settings["lives"]
	if lives == full_lives and time_left > 120.0:
		return "S"
	if lives >= full_lives - 1 and time_left > 60.0:
		return "A"
	if lives >= full_lives - 1:
		return "B"
	return "C"

func _on_retry() -> void:
	if running:
		return
	start()

func _on_menu() -> void:
	if running:
		return
	menu_requested.emit()


# ---------- mistake review ----------
# Saved mistakes live in the same save file as the best score, as a list of
# {"mode": "PREDICT"/"LIGHT"/"TABLE", "puzzle": the whole puzzle Dictionary}.

func _load_mistakes() -> Array:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return []
	return config.get_value("review", "mistakes", [])

func _store_mistakes(mistakes: Array) -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)  # keep the best score that is already in there
	config.set_value("review", "mistakes", mistakes)
	config.save(SAVE_PATH)

# Half the time, if there is a saved mistake of this puzzle type, bring it back.
func _take_mistake(puzzle_mode: String) -> Dictionary:
	review_index = -1
	review_note = ""
	var mistakes := _load_mistakes()
	if randf() < 0.5:
		return {}
	for i in range(mistakes.size()):
		if mistakes[i]["mode"] == puzzle_mode:
			review_index = i
			review_note = mistakes[i].get("answer", "")
			return mistakes[i]["puzzle"].duplicate(true)
	return {}

func _save_mistake() -> void:
	var mistakes := _load_mistakes()
	mistakes.append({"mode": mode, "puzzle": puzzle.duplicate(true), "answer": your_answer})
	while mistakes.size() > MAX_SAVED_MISTAKES:
		mistakes.pop_front()  # forget the oldest one
	_store_mistakes(mistakes)

func _remove_mistake(index: int) -> void:
	var mistakes := _load_mistakes()
	if index < mistakes.size():
		mistakes.remove_at(index)
		_store_mistakes(mistakes)
	review_index = -1


# ---------- saving the best score ----------

func _best_score() -> int:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return 0
	return config.get_value("scores", "best", 0)

func _save_best(new_score: int) -> int:
	var best: int = max(new_score, _best_score())
	var config := ConfigFile.new()
	config.load(SAVE_PATH)  # keep the saved mistakes that are already in there
	config.set_value("scores", "best", best)
	config.save(SAVE_PATH)
	return best


# ---------- helpers ----------

func _update_power_cells() -> void:
	for i in range(power_cells.size()):
		var material := StandardMaterial3D.new()
		if level - 1 > i:
			material.albedo_color = Color(0.3, 1, 0.4)
			material.emission_enabled = true
			material.emission = Color(0.3, 1, 0.4)
			material.emission_energy_multiplier = 2.0
		else:
			material.albedo_color = Color(0.15, 0.15, 0.18)
		power_cells[i].material_override = material

func _flash(color: Color) -> void:
	var tween := create_tween()
	tween.tween_property(room_light, "light_color", color, 0.1)
	tween.tween_property(room_light, "light_color", normal_light_color, 0.8)

func _format(seconds: float) -> String:
	var total := int(max(seconds, 0.0))
	return "%d:%02d" % [total / 60, total % 60]

func _set_answer_buttons(on: bool) -> void:
	for node in [answer_one, answer_zero, label_one, label_zero]:
		node.visible = on
	answer_one.monitoring = on
	answer_zero.monitoring = on
	answer_one.set_state(false)
	answer_zero.set_state(false)

func _set_end_buttons(on: bool) -> void:
	for node in [retry_button, menu_button, retry_label, menu_label]:
		node.visible = on
	retry_button.monitoring = on
	menu_button.monitoring = on
	retry_button.set_state(false)
	menu_button.set_state(false)

func _set_hint_button(on: bool) -> void:
	hint_button.visible = on
	hint_label.visible = on
	hint_button.monitoring = on
	hint_button.set_state(false)
	hint_armed = false
	_reset_hint_label()

func _reset_hint_label() -> void:
	hint_label.text = "HINT" + _hint_cost_text()
	hint_label.modulate = Color(1, 0.85, 0.3)

func _show(message: String) -> void:
	title_label.text = difficulty + "  LEVEL " + str(level) + "   LIVES " + str(lives) + "   SCORE " + str(score)
	if review_index >= 0 and waiting:
		var header := "REVIEW: you got this one wrong before!"
		if review_note != "":
			header += "\nLast time " + review_note + "."
		message = header + "\n\n" + message
	text_label.text = message
