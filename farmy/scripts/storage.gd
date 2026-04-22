extends Node3D

func _ready() -> void:
	add_to_group("interactable")

func interact() -> void:
	pass

func get_prompt_text() -> String:
	return ""
