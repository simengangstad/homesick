extends Node3D

@export var you_died_screen: CanvasLayer = null
@export var skill_check_canvas_layer: CanvasLayer = null
@export var intro_screen_scene: PackedScene
@export var hud: CanvasLayer

func _ready() -> void:
	assert(you_died_screen)
	assert(skill_check_canvas_layer)

	if intro_screen_scene:
		var intro = intro_screen_scene.instantiate()
		add_child(intro)

	skill_check_canvas_layer.visible = true

func player_has_died() -> void:
	you_died_screen.visible = true
