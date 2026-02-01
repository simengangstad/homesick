extends Node3D

@onready var label: Label = $CanvasLayer/Label

signal monitor_win_game

var player_in_area := false

func _ready() -> void:
	label.visible = false

func _process(_delta: float) -> void:
	if player_in_area and Input.is_action_just_pressed("interact"):
		win_game()

func _on_area_3d_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") or body.is_in_group("crew"):
		player_in_area = true
		label.visible = true

func _on_area_3d_body_exited(body: Node3D) -> void:
	if body.is_in_group("player") or body.is_in_group("crew"):
		player_in_area = false
		label.visible = false

func win_game() -> void:
	monitor_win_game.emit()
	Engine.time_scale = 0.0  # avoids the player dying after winning
	get_tree().change_scene_to_file("res://scenes/win_screen.tscn")
