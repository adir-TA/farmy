extends Node3D

enum State { EMPTY, PLANTED, GROWING, READY }

@onready var mesh_instance: MeshInstance3D = $Mesh
@onready var label: Label3D = $Label3D

var plot_id:   String = ""
var crop_type: String = "wheat"
var state:     State  = State.EMPTY

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("farm_plot")
	_update_visuals()

func set_server_state(state_str: String, crop_type_str: String = "wheat") -> void:
	crop_type = crop_type_str
	match state_str:
		"empty":   state = State.EMPTY
		"planted": state = State.PLANTED
		"growing": state = State.GROWING
		"ready":   state = State.READY
	_update_visuals()

func interact() -> void:
	match state:
		State.EMPTY:
			if GameState.selected_crop == "":
				return
			GameLogic.plant(plot_id, GameState.selected_crop)
		State.READY:
			GameLogic.harvest(plot_id)

func get_prompt_text() -> String:
	match state:
		State.EMPTY:
			var crop := GameState.selected_crop
			if crop == "":
				return "Hotbar slot %d is empty  (press TAB to assign a crop)" % (GameState.selected_hotbar_slot + 1)
			if not GameState.has_seeds(crop):
				return "No %s seeds  (need 1 to plant)" % GameConfig.get_crop_label(crop)
			return "[E]  Plant %s  (%d left)" % [GameConfig.get_crop_label(crop), GameState.get_item_count(crop)]
		State.PLANTED: return "Planted..."
		State.GROWING: return "Growing..."
		State.READY:
			var label := GameConfig.get_crop_label(crop_type)
			if GameState.is_inventory_full(crop_type):
				return "Inventory full!  (%s x20 max)" % label
			return "[E]  Harvest %s" % label
	return ""

func _update_visuals() -> void:
	var mat := StandardMaterial3D.new()
	match state:
		State.EMPTY:
			mat.albedo_color = Color(0.40, 0.25, 0.10)
			label.text = "Empty"
		State.PLANTED:
			mat.albedo_color = Color(0.25, 0.18, 0.08)
			label.text = "Planted"
		State.GROWING:
			mat.albedo_color = GameConfig.get_crop_color(crop_type).darkened(0.3)
			label.text = "Growing..."
		State.READY:
			mat.albedo_color = GameConfig.get_crop_color(crop_type)
			label.text = "Ready!"
	mesh_instance.set_surface_override_material(0, mat)
