extends Node3D

signal map_win_game

func _on_bridge_bridge_win_game() -> void:
	map_win_game.emit()
