extends Node3D

# LAB ROOM: the walls, desk, light strips, info screen and clock that every room shares.
# Each room puts a copy of lab_room.tscn inside it and fills in these three settings.
# @export means the setting shows up in Godot's Inspector so each room can set its own.

@export var title: String = "ROOM"
@export_multiline var instructions: String = ""
@export var accent_color: Color = Color(0.3, 0.9, 1.0)

# _ready() is called by Godot automatically when the room appears.
# It writes the title and text onto the screen and paints the light strips
# and desk edge in this room's colour.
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
