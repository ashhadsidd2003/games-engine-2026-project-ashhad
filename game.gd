extends Node3D

# GAME: the boss script on the main scene.
# All rooms sit side by side in main.tscn. This script moves the player (XROrigin3D)
# from room to room, fading the screen to black during the move.
# It listens to the menu's 'chosen', each training room's 'solved' and the lab's signals,
# and it owns the music and the MENU button that follows the player.

@onready var player = $XROrigin3D
@onready var camera = $XROrigin3D/XRCamera3D
@onready var menu = $Menu
@onready var lab = $Room4

var tutorial_rooms: Array = []
var current_room := 0
var difficulty := "MEDIUM"

# Background music: calm for the menu and training, tense for the escape.
const CALM_MUSIC := preload("res://sounds/calm.wav")
const TENSE_MUSIC := preload("res://sounds/tense.wav")
var music: AudioStreamPlayer

# A "back to menu" button on the right end of the desk, in every room.
# It belongs to the player, so it moves with them from room to room.
const SWITCH_SCENE := preload("res://switch.tscn")
var quit_button
var quit_label: Label3D
var quit_armed := false

# A black screen stuck to the player's face, used to fade out and in
# when we move them to another room, so the jump doesn't feel like a lurch.
var fade_screen: MeshInstance3D
var fade_material: StandardMaterial3D

func _ready() -> void:
	tutorial_rooms = [$Room1, $Room2, $Room3, $RoomXOR, $RoomNAND, $RoomNOR]
	for room in tutorial_rooms:
		room.solved.connect(_on_tutorial_room_solved)
	menu.chosen.connect(_on_menu_choice)
	lab.menu_requested.connect(_on_menu_requested)
	_make_fade_screen()
	# Recenter again whenever the headset is put back on or the player recenters.
	var xr = XRServer.find_interface("OpenXR")
	if xr:
		xr.pose_recentered.connect(_recenter)
		xr.session_focussed.connect(_recenter)
	music = AudioStreamPlayer.new()
	music.volume_db = -14.0
	add_child(music)
	music.finished.connect(music.play)  # when the song ends, start it again (loop)
	lab.solved.connect(_play_music.bind(CALM_MUSIC))
	lab.started.connect(_play_music.bind(TENSE_MUSIC))
	menu.music_changed.connect(_set_music_on)
	_set_music_on(menu.music_on)  # the menu already loaded the saved setting
	_play_music(CALM_MUSIC)
	_make_quit_button()
	_show_quit_button(false)
	_move_to(menu)
	Narrator.say("Welcome to Logic Escape. You are trapped in a sealed lab. Press learn to train first, or escape to go straight to the lockdown.")

func _make_fade_screen() -> void:
	fade_material = StandardMaterial3D.new()
	fade_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fade_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fade_material.no_depth_test = true
	fade_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	fade_material.render_priority = 127
	fade_material.albedo_color = Color(0, 0, 0, 0)
	var mesh := QuadMesh.new()
	mesh.size = Vector2(2, 2)
	fade_screen = MeshInstance3D.new()
	fade_screen.mesh = mesh
	fade_screen.material_override = fade_material
	fade_screen.position = Vector3(0, 0, -0.1)
	fade_screen.visible = false
	camera.add_child(fade_screen)

func _make_quit_button() -> void:
	quit_button = SWITCH_SCENE.instantiate()
	player.add_child(quit_button)
	quit_button.position = Vector3(0.55, 0.95, -0.9)
	quit_button.switched.connect(_on_quit_pressed)
	quit_label = Label3D.new()
	quit_label.pixel_size = 0.0012
	quit_label.font_size = 40
	quit_label.modulate = Color(0.75, 0.75, 0.8)
	player.add_child(quit_label)
	quit_label.position = Vector3(0.55, 1.06, -0.9)
	_reset_quit_label()

func _show_quit_button(on: bool) -> void:
	quit_button.visible = on
	quit_button.monitoring = on
	quit_label.visible = on
	quit_armed = false
	_reset_quit_label()

func _reset_quit_label() -> void:
	quit_label.text = "MENU"
	quit_label.modulate = Color(0.75, 0.75, 0.8)
	quit_button.set_state(false)

# First tap asks "are you sure?", a second tap within 3 seconds quits.
func _on_quit_pressed() -> void:
	if quit_armed:
		_on_menu_requested()
		return
	quit_armed = true
	quit_label.text = "SURE? TAP AGAIN"
	quit_label.modulate = Color(1, 0.6, 0.2)
	await get_tree().create_timer(3.0).timeout
	if quit_armed:
		quit_armed = false
		_reset_quit_label()

func _fade(to_alpha: float, seconds: float) -> void:
	fade_screen.visible = true
	var tween := create_tween()
	tween.tween_property(fade_material, "albedo_color:a", to_alpha, seconds)
	await tween.finished
	if to_alpha == 0.0:
		fade_screen.visible = false

func _move_to(place: Node3D) -> void:
	player.global_position = place.global_position
	_recenter()

# Put the player back in the middle of the room, facing the desk, wherever
# they physically are. Without this, the headset's own idea of "the middle"
# (where it was switched on) can leave you in a corner or outside the room.
func _recenter() -> void:
	XRServer.center_on_hmd(XRServer.RESET_BUT_KEEP_TILT, true)

# Fade to black, move, fade back in.
# Fade out, move the player, wait a moment, fade back in.
# await pauses this function until the fade has finished, without freezing the game.
func _travel_to(place: Node3D) -> void:
	await _fade(1.0, 0.4)
	_move_to(place)
	_show_quit_button(place != menu)
	await get_tree().create_timer(0.2).timeout
	await _fade(0.0, 0.5)

func _on_menu_choice(choice: String, chosen_difficulty: String) -> void:
	if choice == "learn":
		current_room = 0
		_enter_tutorial_room()
	else:
		difficulty = chosen_difficulty
		_start_lab()

# Music off = turn the volume right down; the song keeps its place underneath.
func _set_music_on(on: bool) -> void:
	music.volume_db = -14.0 if on else -80.0

func _play_music(song: AudioStream) -> void:
	if music.stream == song and music.playing:
		return
	music.stream = song
	music.play()

func _start_lab() -> void:
	await _travel_to(lab)
	lab.start(difficulty)

func _on_tutorial_room_solved() -> void:
	await get_tree().create_timer(2.0).timeout
	current_room += 1
	if current_room < tutorial_rooms.size():
		_enter_tutorial_room()
	else:
		# Training done: back to the menu to pick a difficulty for the escape.
		await _travel_to(menu)
		menu.show_difficulty()
		Narrator.say("Training complete. Choose your difficulty for the escape.")

func _on_menu_requested() -> void:
	await _fade(1.0, 0.4)
	get_tree().reload_current_scene()

func _enter_tutorial_room() -> void:
	var room = tutorial_rooms[current_room]
	await _travel_to(room)
	Narrator.say(room.voice_line)
