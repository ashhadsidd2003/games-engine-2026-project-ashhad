extends Node3D

# CIRCUIT VIEW: draws any circuit on the desk, built entirely from code.
# Give it a circuit tree (from puzzle_brain.gd or room.gd) and it makes the switches,
# gate blocks, wires and lamp, then keeps the wires and lamp coloured correctly.
# Used by every training room and by the escape room.

signal switches_changed

const SWITCH_SCENE := preload("res://switch.tscn")
const LAMP_SCENE := preload("res://lamp.tscn")
const COLUMN_GAP := 0.18
const ROW_GAP := 0.12
const WIRE_OFF := Color(0.12, 0.12, 0.16)
const WIRE_ON := Color(0.2, 1.0, 0.4)

var brain := PuzzleBrain.new()
var circuit: Dictionary = {}
var switch_values: Array = []
var interactive := false
var show_values := false

var _wires: Array = []
var _switches: Array = []
var _lamp = null
var _offset := Vector3.ZERO


# Wipe whatever was drawn before, then lay out and build the new circuit.
# can_press = can the player flip the switches? reveal_now = show green wires yet?
func show_circuit(new_circuit: Dictionary, values: Array, can_press: bool, reveal_now: bool) -> void:
	for child in get_children():
		child.queue_free()
	_wires.clear()
	_switches.clear()
	circuit = new_circuit
	switch_values = values.duplicate()
	interactive = can_press
	show_values = reveal_now
	var root: Dictionary = circuit["root"]
	_layout(root)
	var width: float = (root["col"] + 1) * COLUMN_GAP
	var height: float = (circuit["switch_count"] - 1) * ROW_GAP
	_offset = Vector3(-width / 2.0, height / 2.0, 0)
	_build_visuals(root)
	_lamp = LAMP_SCENE.instantiate()
	add_child(_lamp)
	_lamp.position = _pos(root) + Vector3(COLUMN_GAP, 0, 0)
	_add_wire(_pos(root), _lamp.position, root)
	_refresh()

func reveal() -> void:
	show_values = true
	_refresh()

func lock() -> void:
	for sw in _switches:
		sw.monitoring = false

func output() -> bool:
	return brain.evaluate(circuit["root"], switch_values)


# ---------- layout: where each piece goes ----------

# Decides WHERE each piece goes. Switches go in column 0, one per row.
# A gate goes one column to the right of its furthest input,
# and halfway between its inputs vertically. Recursive, like the generator.
func _layout(node: Dictionary) -> void:
	if node["type"] == "SWITCH":
		node["col"] = 0
		node["row"] = float(node["index"])
		return
	var max_col := 0
	var row_sum := 0.0
	for input in node["inputs"]:
		_layout(input)
		max_col = max(max_col, input["col"])
		row_sum += input["row"]
	node["col"] = max_col + 1
	node["row"] = row_sum / node["inputs"].size()

func _pos(node: Dictionary) -> Vector3:
	return Vector3(node["col"] * COLUMN_GAP, -node["row"] * ROW_GAP, 0) + _offset


# ---------- making the objects ----------

# Walks the tree and creates the 3D objects: a switch scene for each switch,
# a dark block with a label for each gate, and a wire to each gate from its inputs.
func _build_visuals(node: Dictionary) -> void:
	var pos := _pos(node)
	if node["type"] == "SWITCH":
		var sw = SWITCH_SCENE.instantiate()
		add_child(sw)
		sw.position = pos
		sw.scale = Vector3(0.6, 0.6, 0.6)
		sw.set_state(switch_values[node["index"]])
		sw.monitoring = interactive
		_switches.append(sw)
		if interactive:
			sw.switched.connect(_on_switch_pressed.bind(node["index"], sw))
		_add_label(PuzzleBrain.LETTERS[node["index"]], pos + Vector3(-0.06, 0, 0), 40)
		return
	for input in node["inputs"]:
		_build_visuals(input)
		_add_wire(_pos(input), pos, input)
	_add_gate_block(node["type"], pos)

func _add_gate_block(gate_type: String, pos: Vector3) -> void:
	var block := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.11, 0.07, 0.03)
	block.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.1, 0.12, 0.18)
	block.material_override = material
	add_child(block)
	block.position = pos
	_add_label(gate_type, pos + Vector3(0, 0, 0.02), 36)

func _add_label(text: String, pos: Vector3, size: int) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = 0.001
	label.modulate = Color(0.6, 0.95, 1.0)
	add_child(label)
	label.position = pos

func _add_wire(from: Vector3, to: Vector3, source: Dictionary) -> void:
	var wire := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(from.distance_to(to), 0.008, 0.008)
	wire.mesh = mesh
	add_child(wire)
	wire.position = (from + to) / 2.0 + Vector3(0, 0, -0.02)
	wire.rotation.z = atan2(to.y - from.y, to.x - from.x)
	_wires.append({"mesh": wire, "source": source})


# ---------- colours ----------

# Colours each wire green if the value flowing through it is 1, and lights the lamp.
func _refresh() -> void:
	for wire in _wires:
		var on: bool = show_values and brain.evaluate(wire["source"], switch_values)
		wire["mesh"].material_override = _wire_material(on)
	if _lamp:
		_lamp.set_on(show_values and output())

func _wire_material(on: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	if on:
		material.albedo_color = WIRE_ON
		material.emission_enabled = true
		material.emission = WIRE_ON
	else:
		material.albedo_color = WIRE_OFF
	return material

# A switch was pressed: remember its new value, recolour, and tell the room.
func _on_switch_pressed(index: int, sw) -> void:
	switch_values[index] = sw.is_on
	_refresh()
	switches_changed.emit()
