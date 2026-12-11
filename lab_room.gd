extends Node3D

@export var title: String = "ROOM"
@export_multiline var instructions: String = ""
@export var accent_color: Color = Color(0.3, 0.9, 1.0)

func _ready() -> void:
	$InfoPanel/Title.text = title
	$InfoPanel/Instructions.text = instructions
	var material := StandardMaterial3D.new()
	material.albedo_color = accent_color
	material.emission_enabled = true
	material.emission = accent_color
	material.emission_energy_multiplier = 2.0
	for strip in $Lights.get_children():
		if String(strip.name).contains("Strip"):
			strip.material_override = material
	$Desk/DeskEdge.material_override = material
	$Lights/RoomLight.light_color = accent_color.lerp(Color.WHITE, 0.6)
