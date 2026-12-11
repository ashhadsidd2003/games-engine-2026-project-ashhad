extends Node3D

# LAMP: the light at the end of every circuit.
# It knows nothing about gates. Whoever owns it (circuit_view.gd) just calls set_on().

func _ready() -> void:
	set_on(false)

# Built-in Godot pieces used: StandardMaterial3D (how a surface looks),
# albedo_color (its colour) and emission (makes it glow).
func set_on(on: bool) -> void:
	var material := StandardMaterial3D.new()
	if on:
		material.albedo_color = Color.YELLOW
		material.emission_enabled = true
		material.emission = Color.YELLOW
	else:
		material.albedo_color = Color.DIM_GRAY
	$MeshInstance3D.material_override = material
