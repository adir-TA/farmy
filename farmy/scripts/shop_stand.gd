extends Node3D

# Shop stands disabled — upgrades removed, zones handle progression now
@export var shop_type: int = 0

func _ready() -> void:
	pass

func interact() -> void:
	pass

func get_prompt_text() -> String:
	return ""
