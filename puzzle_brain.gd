class_name PuzzleBrain
extends RefCounted

# PUZZLE BRAIN: makes random circuits and works out their answers. No 3D at all, pure logic.
# A circuit is a TREE stored as nested Dictionaries:
#   a switch is {type: SWITCH, index: 0}
#   a gate is   {type: AND, inputs: [ <another node>, <another node> ]}
# RefCounted means it's a plain object, not something placed in the 3D world.

const MAX_SWITCHES := 4
const STOP_EARLY_CHANCE := 0.33
const BASIC_GATES := ["AND", "OR", "NOT"]
const ALL_GATES := ["AND", "OR", "NOT", "XOR", "NAND", "NOR"]
const LETTERS := ["A", "B", "C", "D"]
const RULES := {
	"NOT": "NOT flips its input.",
	"AND": "AND is 1 only when BOTH inputs are 1.",
	"OR": "OR is 1 when AT LEAST ONE input is 1.",
	"XOR": "XOR is 1 when the inputs are DIFFERENT.",
	"NAND": "NAND is 0 only when BOTH inputs are 1.",
	"NOR": "NOR is 1 only when BOTH inputs are 0.",
}

var _switch_count := 0
var _gate_count := 0
var _gates: Array = BASIC_GATES


# ---------- building a random circuit ----------

# GENERATE AND TEST: keep building random trees until one has at most 4 switches
# and enough gates for this level.
func make_circuit(max_depth: int, min_gates: int, gates: Array = BASIC_GATES) -> Dictionary:
	_gates = gates
	while true:
		_switch_count = 0
		_gate_count = 0
		var root := _build(max_depth, true, "")
		if _switch_count <= MAX_SWITCHES and _gate_count >= min_gates:
			return {"root": root, "switch_count": _switch_count}
	return {}

# RECURSIVE: a node is either a switch (stop) or a gate whose inputs are built
# by calling _build again with one less depth. The random 'stop early' roll
# makes lopsided circuits like OR(AND(A, B), C) instead of perfectly even ones.
# NOT straight into NOT is rerolled because it would cancel itself out.
func _build(depth: int, is_top: bool, parent_gate: String) -> Dictionary:
	if depth == 0 or (not is_top and randf() < STOP_EARLY_CHANCE):
		var switch_node := {"type": "SWITCH", "index": _switch_count}
		_switch_count += 1
		return switch_node
	var gate: String = _gates.pick_random()
	while parent_gate == "NOT" and gate == "NOT":
		gate = _gates.pick_random()
	_gate_count += 1
	var gate_node := {"type": gate, "inputs": []}
	gate_node["inputs"].append(_build(depth - 1, false, gate))
	if gate != "NOT":
		gate_node["inputs"].append(_build(depth - 1, false, gate))
	return gate_node


# ---------- working out the answer ----------

# RECURSIVE: a switch gives its value; a gate works out its inputs first,
# then combines them with its rule.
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
		"XOR":
			return evaluate(node["inputs"][0], switches) != evaluate(node["inputs"][1], switches)
		"NAND":
			return not (evaluate(node["inputs"][0], switches) and evaluate(node["inputs"][1], switches))
		"NOR":
			return not (evaluate(node["inputs"][0], switches) or evaluate(node["inputs"][1], switches))
	return false


# ---------- puzzles ----------

func depth_for_level(level: int) -> int:
	if level <= 2:
		return 2
	return 3

func min_gates_for_level(level: int) -> int:
	if level <= 2:
		return 2
	return 3

func gates_for_level(level: int) -> Array:
	if level <= 1:
		return BASIC_GATES
	return ALL_GATES

func min_flips_for_level(level: int) -> int:
	if level <= 1:
		return 1
	return 2

# Pick ON or OFF at random first, then find switch settings that give it,
# so the right answer is 1 half the time and 0 half the time.
func make_predict_puzzle(level: int) -> Dictionary:
	var circuit := make_circuit(depth_for_level(level), min_gates_for_level(level), gates_for_level(level))
	var wanted_answer := randf() < 0.5
	var switches := _random_switches(circuit["switch_count"])
	while evaluate(circuit["root"], switches) != wanted_answer:
		switches = _random_switches(circuit["switch_count"])
	return {"circuit": circuit, "switches": switches, "answer": wanted_answer}

# Start with the light OFF. Try every switch combination (at most 16) to find
# the fewest flips that light it. That number becomes the flip limit.
func make_light_puzzle(level: int) -> Dictionary:
	while true:
		var circuit := make_circuit(depth_for_level(level), min_gates_for_level(level), gates_for_level(level))
		var count: int = circuit["switch_count"]
		var start := _random_switches(count)
		while evaluate(circuit["root"], start):
			start = _random_switches(count)
		var fewest_flips := count + 1
		var solution: Array = []
		for combo in all_combinations(count):
			if evaluate(circuit["root"], combo):
				var flips := _differences(start, combo)
				if flips < fewest_flips:
					fewest_flips = flips
					solution = combo
		if fewest_flips >= min_flips_for_level(level):
			return {"circuit": circuit, "switches": start, "max_flips": fewest_flips, "solution": solution}
	return {}


# A 2-switch circuit, its 4-row truth table, and 2 rows hidden for the player.
func make_table_puzzle(level: int) -> Dictionary:
	var min_gates: int = min(min_gates_for_level(level), 2)
	while true:
		var circuit := make_circuit(depth_for_level(level), min_gates, gates_for_level(level))
		if circuit["switch_count"] != 2:
			continue
		var rows := all_combinations(2)
		var outputs := []
		for row in rows:
			outputs.append(evaluate(circuit["root"], row))
		var hidden := [0, 1, 2, 3]
		hidden.shuffle()
		hidden = hidden.slice(0, 2)
		hidden.sort()
		return {"circuit": circuit, "rows": rows, "outputs": outputs, "hidden": hidden}
	return {}


# ---------- hints ----------

func rules_used(node: Dictionary) -> String:
	var found := []
	_collect_gates(node, found)
	var lines := []
	for gate in found:
		lines.append(RULES[gate])
	return "\n".join(lines)

func _collect_gates(node: Dictionary, found: Array) -> void:
	if node["type"] == "SWITCH":
		return
	if not found.has(node["type"]):
		found.append(node["type"])
	for input in node["inputs"]:
		_collect_gates(input, found)

# Used by the hint: the winning switch setting closest to where the player is now.
func nearest_solution(root: Dictionary, current: Array) -> Array:
	var best: Array = []
	var best_flips := 999
	for combo in all_combinations(current.size()):
		if evaluate(root, combo):
			var flips := _differences(current, combo)
			if flips < best_flips:
				best_flips = flips
				best = combo
	return best


# ---------- helpers ----------

# Every ON/OFF setting for 'count' switches, by counting in binary:
# 0 = 00, 1 = 01, 2 = 10, 3 = 11. Bit i of the number is switch i.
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

# Writes the working gate by gate, e.g. 'AND(1, 0) = 0', for the feedback screen.
func explain(node: Dictionary, switches: Array) -> String:
	var lines := []
	_explain_into(node, switches, lines)
	return "\n".join(lines)

func _explain_into(node: Dictionary, switches: Array, lines: Array) -> void:
	if node["type"] == "SWITCH":
		return
	var values := []
	for input in node["inputs"]:
		_explain_into(input, switches, lines)
		values.append("1" if evaluate(input, switches) else "0")
	var result := "1" if evaluate(node, switches) else "0"
	lines.append(node["type"] + "(" + ", ".join(values) + ") = " + result)
