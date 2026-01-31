extends Node3D

@export var you_died_screen: CanvasLayer = null
@export var skill_check_canvas_layer: CanvasLayer = null

func _ready() -> void:
	assert(you_died_screen)
	assert(skill_check_canvas_layer)
	skill_check_canvas_layer.visible = true

func player_has_died() -> void:
	you_died_screen.visible = true
