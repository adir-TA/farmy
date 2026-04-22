extends CharacterBody3D

const SPEED   := 3.0
const GRAVITY := 9.8

var worker_id:  String  = ""
var target_pos: Vector3 = Vector3.ZERO

@onready var mesh_instance: MeshInstance3D = $Mesh
@onready var label: Label3D = $Label3D

func _ready() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.5, 0.1)
	mesh_instance.set_surface_override_material(0, mat)
	target_pos = position
	label.text = "Idle"

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	var dir := (target_pos - global_position)
	dir.y = 0.0
	if dir.length() > 0.2:
		dir = dir.normalized()
		velocity.x = dir.x * SPEED
		velocity.z = dir.z * SPEED
		mesh_instance.rotation.y = lerp_angle(mesh_instance.rotation.y, atan2(dir.x, dir.z), delta * 10.0)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
	move_and_slide()

func apply_update(data: Dictionary) -> void:
	target_pos = Vector3(data.x, data.y, data.z)
	label.text  = (data.state as String).capitalize()
