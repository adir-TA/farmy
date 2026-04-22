extends Node3D

@onready var mesh_instance: MeshInstance3D = $Mesh

var object_id:   String     = ""
var fridge_data: Dictionary = {}

func _ready() -> void:
	add_to_group("interactable")
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.52, 0.88)
	mesh_instance.material_override = mat

func interact() -> void:
	var fui := get_node_or_null("/root/Main/HUD/FridgeUI")
	if not fui: return
	if fui.visible and fui.current_object_id == object_id:
		fui.close()
		return
	var shop := get_node_or_null("/root/Main/HUD/SeedShopUI")
	var cui  := get_node_or_null("/root/Main/HUD/ContractsUI")
	var zui  := get_node_or_null("/root/Main/HUD/ZonesUI")
	if shop and shop.visible: shop.close()
	if cui  and cui.visible:  cui.close()
	if zui  and zui.visible:  zui.close()
	fui.open(object_id, fridge_data)

func get_prompt_text() -> String:
	return "[E]  Open Fridge"
