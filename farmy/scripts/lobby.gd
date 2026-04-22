extends Control

@onready var status_label: Label = $VBox/StatusLabel

func _ready() -> void:
	status_label.text = "Loading farm..."
	GameLogic.farm_state_received.connect(_on_farm_state)
	GameLogic.initialize()

func _on_farm_state(_data: Dictionary) -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")
