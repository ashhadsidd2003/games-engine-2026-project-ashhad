@tool
extends EditorScript

func _run() -> void:
	var brain := PuzzleBrain.new()
	for level in [1, 2, 3, 4, 5]:
		var p := brain.make_predict_puzzle(level)
		print("Level ", level, "  PREDICT      ", brain.to_text(p["circuit"]["root"]),
			"   ", brain.switches_text(p["switches"]),
			"   answer = ", 1 if p["answer"] else 0)
		var q := brain.make_light_puzzle(level)
		print("Level ", level, "  LIGHT IT UP  ", brain.to_text(q["circuit"]["root"]),
			"   start ", brain.switches_text(q["switches"]),
			"   max flips = ", q["max_flips"])
