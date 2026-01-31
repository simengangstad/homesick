extends Node3D

@export var you_died_screen: CanvasLayer = null

func _ready() -> void:
	assert(you_died_screen)

func player_has_died() -> void:
	you_died_screen.visible = true
