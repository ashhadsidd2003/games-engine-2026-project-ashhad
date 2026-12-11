extends Node3D

# TRAINING ROOM: one gate, its switches, a light and a door.
# Each training room scene (room_1, room_2, room_xor...) uses this script with different
# settings: which gate, how the switches start, and whether the light must be ON or OFF.
# When the light is right, the door opens and the room emits 'solved', which game.gd hears.

signal solved

@export var gate_type: String = "AND"
@export var start_switches: Array = [false, false]
@export var target_output: bool = true
@export var voice_line: String = ""

@onready var circuit_view = $CircuitView
@onready var door = $Door

# Builds a tiny circuit by hand: one gate whose inputs are all switches,
# e.g. {type: AND, inputs: [switch 0, switch 1]}, and asks circuit_view to draw it.
func _ready() -> void:
	var inputs := []
	for i in range(start_switches.size()):
		inputs.append({"type": "SWITCH", "index": i})
	var circuit := {"root": {"type": gate_type, "inputs": inputs}, "switch_count": start_switches.size()}
	circuit_view.show_circuit(circuit, start_switches, true, true)
	circuit_view.switches_changed.connect(_on_switches_changed)

# circuit_view emits switches_changed every time a switch is pressed.
# We check the light against the target and open the door if it matches.
func _on_switches_changed() -> void:
	if circuit_view.output() == target_output and not door.is_open:
		door.open()
		$LabRoom/InfoPanel/Instructions.text = "UNLOCKED!\n\nWell done. The door is open.\nMoving to the next room..."
		solved.emit()
