extends Node3D

var is_open := false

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
