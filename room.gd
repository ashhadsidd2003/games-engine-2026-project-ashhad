extends Node3D

signal solved

@export var gate_type: String = "AND"
@export var start_switches: Array = [false, false]
@export var target_output: bool = true
@export var voice_line: String = ""

@onready var circuit_view = $CircuitView
@onready var door = $Door

func _ready() -> void:
	var inputs := []
	for i in range(start_switches.size()):
		inputs.append({"type": "SWITCH", "index": i})
	var circuit := {"root": {"type": gate_type, "inputs": inputs}, "switch_count": start_switches.size()}
	circuit_view.show_circuit(circuit, start_switches, true, true)
	circuit_view.switches_changed.connect(_on_switches_changed)

func _on_switches_changed() -> void:
	if circuit_view.output() == target_output and not door.is_open:
		door.open()
		$LabRoom/InfoPanel/Instructions.text = "UNLOCKED!\n\nWell done. The door is open.\nMoving to the next room..."
		solved.emit()
