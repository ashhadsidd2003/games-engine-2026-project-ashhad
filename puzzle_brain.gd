class_name PuzzleBrain
extends RefCounted

const MAX_SWITCHES := 4
const STOP_EARLY_CHANCE := 0.33
const GATES := ["AND", "OR", "NOT"]
const LETTERS := ["A", "B", "C", "D"]

var _switch_count := 0
var _gate_count := 0


# ---------- building a random circuit ----------

func make_circuit(max_depth: int, min_gates: int) -> Dictionary:
	while true:
		_switch_count = 0
		_gate_count = 0
		var root := _build(max_depth, true, "")
		if _switch_count <= MAX_SWITCHES and _gate_count >= min_gates:
			return {"root": root, "switch_count": _switch_count}
	return {}

func _build(depth: int, is_top: bool, parent_gate: String) -> Dictionary:
	if depth == 0 or (not is_top and randf() < STOP_EARLY_CHANCE):
		var switch_node := {"type": "SWITCH", "index": _switch_count}
		_switch_count += 1
		return switch_node
	var gate: String = GATES.pick_random()
	while parent_gate == "NOT" and gate == "NOT":
		gate = GATES.pick_random()
	_gate_count += 1
	var gate_node := {"type": gate, "inputs": []}
	gate_node["inputs"].append(_build(depth - 1, false, gate))
	if gate != "NOT":
		gate_node["inputs"].append(_build(depth - 1, false, gate))
	return gate_node


# ---------- working out the answer ----------

func evaluate(node: Dictionary, switches: Array) -> bool:
	match node["type"]:
		"SWITCH":
			return switches[node["index"]]
		"NOT":
			return not evaluate(node["inputs"][0], switches)
		"AND":
			return evaluate(node["inputs"][0], switches) and evaluate(node["inputs"][1], switches)
		"OR":
			return evaluate(node["inputs"][0], switches) or evaluate(node["inputs"][1], switches)
	return false


# ---------- puzzles ----------

func depth_for_level(level: int) -> int:
	if level <= 1:
		return 1
	if level <= 3:
		return 2
	return 3

func min_gates_for_level(level: int) -> int:
	if level <= 1:
		return 1
	if level <= 3:
		return 2
	return 3

func make_predict_puzzle(level: int) -> Dictionary:
	var circuit := make_circuit(depth_for_level(level), min_gates_for_level(level))
	var wanted_answer := randf() < 0.5
	var switches := _random_switches(circuit["switch_count"])
	while evaluate(circuit["root"], switches) != wanted_answer:
		switches = _random_switches(circuit["switch_count"])
	return {"circuit": circuit, "switches": switches, "answer": wanted_answer}

func make_light_puzzle(level: int) -> Dictionary:
	var circuit := make_circuit(depth_for_level(level), min_gates_for_level(level))
	var count: int = circuit["switch_count"]
	var start := _random_switches(count)
	while evaluate(circuit["root"], start):
		start = _random_switches(count)
	var fewest_flips := count + 1
	for combo in all_combinations(count):
		if evaluate(circuit["root"], combo):
			fewest_flips = min(fewest_flips, _differences(start, combo))
	return {"circuit": circuit, "switches": start, "max_flips": fewest_flips}


# ---------- helpers ----------

func all_combinations(count: int) -> Array:
	var result := []
	for number in range(1 << count):
		var combo := []
		for i in range(count):
			combo.append((number >> i) & 1 == 1)
		result.append(combo)
	return result

func _random_switches(count: int) -> Array:
	var switches := []
	for i in range(count):
		switches.append(randf() < 0.5)
	return switches

func _differences(a: Array, b: Array) -> int:
	var total := 0
	for i in range(a.size()):
		if a[i] != b[i]:
			total += 1
	return total

func to_text(node: Dictionary) -> String:
	if node["type"] == "SWITCH":
		return LETTERS[node["index"]]
	var parts := []
	for input in node["inputs"]:
		parts.append(to_text(input))
	return node["type"] + "(" + ", ".join(parts) + ")"

func switches_text(switches: Array) -> String:
	var parts := []
	for i in range(switches.size()):
		parts.append(LETTERS[i] + "=" + ("1" if switches[i] else "0"))
	return " ".join(parts)
