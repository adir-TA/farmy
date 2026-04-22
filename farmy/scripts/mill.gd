extends Node3D

@onready var mesh_instance: MeshInstance3D = $Mesh
@onready var label: Label3D = $Label3D

var machine_id:   String = ""
var machine_type: String = "mill"
var state:        String = "idle"
var output_item:  String = ""
var output_qty:   int    = 0

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("machine")
	_update_visuals()

func apply_update(data: Dictionary) -> void:
	var s  = data.get("state",       "idle")
	var oi = data.get("output_item", null)
	state       = s  if s  is String else "idle"
	output_item = oi if oi is String else ""
	output_qty  = data.get("output_qty", 0)
	_update_visuals()

func interact() -> void:
	match state:
		"idle":
			GameLogic.load_machine(machine_id)
		"done":
			GameLogic.collect_machine(machine_id)

func get_prompt_text() -> String:
	var def: Dictionary = GameConfig.MACHINES.get(machine_type, {})
	var machine_label   := def.get("label", machine_type.capitalize()) as String
	match state:
		"idle":
			var inp  : String = def.get("input",     "wheat")
			var qty  : int    = def.get("input_qty",  3)
			var out  : String = def.get("output",    "flour")
			var oqty : int    = def.get("output_qty", 2)
			var have : int    = GameState.get_item_count(inp)
			if have < qty:
				return "%s  (need %d %s — you have %d)" % [
					machine_label, qty, GameConfig.get_item_label(inp), have
				]
			return "[E]  Load %s  (%d %s → %d %s)" % [
				machine_label, qty, GameConfig.get_item_label(inp),
				oqty, GameConfig.get_item_label(out)
			]
		"processing":
			return "%s  — processing..." % machine_label
		"done":
			return "[E]  Collect %d %s  from %s" % [
				output_qty, GameConfig.get_item_label(output_item), machine_label
			]
	return machine_label

func _update_visuals() -> void:
	var mat := StandardMaterial3D.new()
	var def : Dictionary = GameConfig.MACHINES.get(machine_type, {})
	var lbl : String     = def.get("label", machine_type.capitalize())
	match state:
		"idle":
			mat.albedo_color = Color(0.55, 0.42, 0.28)
			label.text = lbl + "\nIdle"
		"processing":
			mat.albedo_color = Color(0.75, 0.62, 0.18)
			label.text = lbl + "\nWorking..."
		"done":
			mat.albedo_color = Color(0.25, 0.75, 0.30)
			label.text = lbl + "\nDone!"
	mesh_instance.set_surface_override_material(0, mat)
