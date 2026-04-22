extends Node3D

var player_id   := ""
var player_name := ""
var target_pos  := Vector3.ZERO

@onready var mesh_instance: MeshInstance3D = $Mesh
@onready var label: Label3D = $Label3D

func _ready() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.4, 1.0)
	mesh_instance.set_surface_override_material(0, mat)
	label.text = player_name
	target_pos = position

func _process(delta: float) -> void:
	position = position.lerp(target_pos, delta * 12.0)
