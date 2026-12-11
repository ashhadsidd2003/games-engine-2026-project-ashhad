extends Area3D

# SWITCH: a button you press with your finger.
# It is an Area3D (built into Godot): an invisible box that notices when another box enters it.
# The fingertips (from the lecturer's hand kit) are in the group 'finger_tip'.
# When a fingertip enters, the switch flips ON/OFF, clicks, animates, and emits 'switched'.

signal switched

# How long the switch ignores fingers after it appears or is reset (seconds).
const SAFETY_DELAY := 1.2
# How long after a press before the same switch can be pressed again.
const COOLDOWN := 0.6

var is_on := false
var _fingers_inside := 0
var _ignore_until := 0.0

func _ready() -> void:
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)
	_ignore_until = _now() + SAFETY_DELAY
	_update_colour()

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

func _on_area_entered(area: Area3D) -> void:
	if not area.is_in_group("finger_tip"):
		return
	_fingers_inside += 1
	# Only a NEW touch counts: a finger already inside, or one that wobbles
	# out and back in, does nothing.
	if _fingers_inside > 1:
		return
	if _now() < _ignore_until:
		return
	_ignore_until = _now() + COOLDOWN
	is_on = not is_on
	_update_colour()
	_press_animation()
	$Click.play()
	switched.emit()

func _on_area_exited(area: Area3D) -> void:
	if area.is_in_group("finger_tip"):
		_fingers_inside = max(_fingers_inside - 1, 0)

func _press_animation() -> void:
	var tween := create_tween()
	tween.tween_property($MeshInstance3D, "position:z", -0.012, 0.06)
	tween.tween_property($MeshInstance3D, "position:z", 0.0, 0.12)

func _update_colour() -> void:
	var material := StandardMaterial3D.new()
	if is_on:
		material.albedo_color = Color.GREEN
		material.emission_enabled = true
		material.emission = Color(0.1, 0.8, 0.2)
	else:
		material.albedo_color = Color(0.8, 0.1, 0.1)
	$MeshInstance3D.material_override = material

# The game uses this to reset a switch. It also starts the safety delay,
# so a hand that is still resting there can't press it by accident.
func set_state(on: bool) -> void:
	is_on = on
	_fingers_inside = 0
	_ignore_until = _now() + SAFETY_DELAY
	_update_colour()
