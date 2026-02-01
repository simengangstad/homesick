extends Node3D

signal bridge_win_game

func _on_monitor_monitor_win_game() -> void:
	bridge_win_game.emit()
