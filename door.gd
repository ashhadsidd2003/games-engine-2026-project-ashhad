extends Node3D

# DOOR: a metal slab that slides up when a room is solved.
# room.gd and puzzle_lab.gd call open() and close(). The door doesn't decide anything itself.

var is_open := false

# create_tween() is built into Godot: it changes a value smoothly over time.
# Here it moves the slab from height 1 to height 3 in 1 second.
func open() -> void:
	if is_open:
		return
	is_open = true
	$SolvedSound.play()
	$OpenSound.play()
	var tween := create_tween()
	tween.tween_property($MeshInstance3D, "position:y", 3.0, 1.0)

func close() -> void:
	if not is_open:
		return
	is_open = false
	var tween := create_tween()
	tween.tween_property($MeshInstance3D, "position:y", 1.0, 0.6)
